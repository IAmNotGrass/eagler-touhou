local practice_code=0;
local practice_stage=4,practice_slot=1,practice_native=true;
local trained_murasa_final_a=[[46560, 5], [47040, 0], [47520, 4], [48000, 11], [48480, 4], [48960, 0], [49440, 3], [49920, 2], [50400, 0], [50880, 2], [51360, 3], [51840, 0], [52320, 0]];
local trained_murasa_story_b=[[22080, 0], [22560, 0], [23040, 5], [23520, 5], [24000, 0], [24480, 0], [24960, 0], [25440, 0], [25920, 0], [26400, 6], [26880, 0], [27360, 2], [27840, 1], [28320, 3], [28800, 8], [29280, 0], [29760, 7], [30240, 0], [30720, 0], [31200, 0], [31680, 0], [32160, 0], [32640, 0], [33120, 6], [33600, 3], [34080, 0], [34560, 1], [35040, 1], [35520, 8], [36000, 4], [36480, 4], [36960, 4], [37440, 8], [37920, 0], [38400, 0], [38880, 0], [39360, 0], [39840, 0], [40320, 6], [40800, 5], [41280, 2], [41760, 0], [42240, 2], [42720, 2], [43200, 0], [43680, 0], [44160, 8], [44640, 0], [45120, 0], [45600, 0]];
local verified_actions=[[5280, 0], [5760, 4], [6240, 4], [6720, 1], [7200, 7], [7680, 0], [8160, 0], [8640, 0], [9120, 0], [9600, 7], [10080, 2], [10560, 5], [11040, 0], [11520, 0], [12000, 0], [12480, 0], [12960, 0], [13440, 2], [13920, 4], [14400, 1], [14880, 1], [15360, 0], [15840, 0], [16320, 0], [16800, 0], [17280, 0], [17760, 3], [18240, 2], [18720, 0], [19200, 7], [19680, 2], [20160, 0], [20640, 1], [21120, 0], [21600, 7]];
goal_character <- "kanako"; goal_variant <- 0;
local choice=goal_character;
local function read(x,k){if(x==null)return null;try{return x[k];}catch(e){return null;}}
local function num(x,k,fallback=0){local v=read(x,k);return typeof v=="integer"||typeof v=="float" ? v : fallback;}
local function str(x,k,fallback="-"){local v=read(x,k);return typeof v=="string" ? v : fallback;}
local function match(obj,name){local c=read(obj,name);return c!=null&&read(obj,"func_update")==c;}
local function abs(v){return v<0 ? -v:v;}
local function scalar(v){local t=typeof v;return t=="string"||t=="integer"||t=="float"||t=="bool" ? ""+v : "-";}
local wait_for=1456;
local chosen=false;
local entered=false;
local roster_shown=false;
local moves=0;
local old_stage=-1;
local old_event="";
local old_player_life=-1;
local num_kos=0;
local continues_high=0;
local last_combat="";
local lower_bound=0;
local run_ended=false;
local end_at=0;
local reported_complete=false;
local difficulty="";
local previous_step="";
local last_enemy_max=-1;
local last_enemy_life=-1;
local phase=0;
local study=0;
local learn_begin=0;
local last_hit=-1000;
local function tap(n,key,delay=23){wait_for=n+delay;return [key];}
local names=["tutorial_start","tutorial_graze_move","tutorial_graze_jump","tutorial_attack","tutorial_pole","tutorial_pole_graze","tutorial_flight","tutorial_spell","tutorial_end","tutorial_1","tutorial_2","tutorial_3","tutorial_4","tutorial_5","tutorial_6","tutorial_7","tutorial_8"];
local function lesson_step(enemy){
    local fn=read(enemy,"com_state");
    if(fn!=null)foreach(step in names) if(read(enemy,step)==fn)return step;
    return "";
}

local learned_at=0;
local function actor_info(n,x){
    if(n%120!=0 || x<610)return;
    local actor=::_gameobject_get_root(),limit=0;
    while(actor!=null && limit<350){
        ++limit;
        local handle=read(actor,"native_handle");
        local cls="-";
        try {cls=actor.get_classname();}catch(e){}
        local ax=num(actor,"x",-10000);
        if (abs(ax-x)<850 && typeof cls=="string" && (cls.find("tutorial")!=null ||
             cls.find("dummy")!=null || cls.find("notice")!=null || cls.find("point")!=null))
            ::print("AUTOPLAY_OBJECT "+n+" "+cls+" "+ax+" "+num(actor,"y",-1)+" "+num(actor,"life",-1)+" "+num(actor,"tag",-1)+" "+scalar(read(actor,"enable_collision"))+" "+scalar(read(actor,"type"))+" "+scalar(read(actor,"state"))+"\n");
        actor=handle!=null ? ::_gameobject_get_nextrecursive(handle):null;
    }
}
local function seed_action(frame, spans){
    local keys=[];
    foreach(row in spans){
        if(row[0]>frame)break;
        if(frame<row[0]+row[2])keys.append(row[1]);
    }
    return keys;
}

local function find_dummy(x){
    local actor=::_gameobject_get_root(),picks=[],limit=0;
    while(actor!=null && limit<400){
        ++limit;
        local handle=read(actor,"native_handle");
        local cls="-";
        try {cls=actor.get_classname();}catch(e){}
        if(cls=="tutorial_dummy" && num(actor,"life")>0 && abs(num(actor,"x")-x)<800)
            picks.append([num(actor,"tag"),num(actor,"x"),num(actor,"y")]);
        actor=handle!=null ? ::_gameobject_get_nextrecursive(handle):null;
    }
    local picked=null;
    foreach(candidate in picks)
        if(picked==null||abs(x-candidate[1])<abs(x-picked[1]))picked=candidate;
    return picked;
}
local murasa_refill=false;
local function tutorial(n,player,enemy,variant){
    local name=lesson_step(enemy),clear=num(enemy,"clear_count"),x=num(player,"x"),y=num(player,"y");
    local dx=num(enemy,"x",x+30)-x,dy=num(enemy,"y",y)-y;
    local t=n%160;
    local ground=read(player,"ground")==true;
    local direction=dx<0 ? "LEFT":"RIGHT";
    actor_info(n,x);

    local lesson=num(enemy,"com_val");
    local full=num(player,"water_charge_max",100), wet=num(player,"water_pre_charge");
    if(n%120==0 && (lesson>=1600))::print("AUTOPLAY_CHARGE "+n+" "+lesson+" "+x+" "+y+" "+wet+" "+full+" "+num(player,"water_reload")+" "+num(player,"pilar_cycle")+" "+num(player,"pole_shot")+"\n");
    if (choice=="murasa" && lesson>=2240 && lesson<3000 && num(enemy,"com_count")>0) {
        local h=(n+variant*31)%200;
        local collect_x=variant==0 ? 2397 : 2430;
        local aim_x=variant==0 ? 2698 : 2720;
        if(wet>=full){
            local keys=[];
            if(x<aim_x-12 || (num(player,"direction_h")<0))keys.append("RIGHT");
            if(abs(aim_x-x)<58 && h<37) keys.append("C");
            return keys;
        }
        if(x>collect_x+18)return ["LEFT"];
        if(x<collect_x-18)return ["RIGHT"];
        return h<170 ? ["C"] : null;
    }

    if(choice=="murasa" && lesson==3200 && x>=3200){
        if(wet<240)murasa_refill=true;
        if(wet>=700)murasa_refill=false;
        if(murasa_refill){
            local fountain=3520+(variant%3==0 ? 0 : variant%3==1 ? 19 : -19);
            if(x<fountain-5)return ["RIGHT"];
            if(x>fountain+5)return ["LEFT"];
            if(y>145 && (variant%3==1) && n%140<31)return ["UP"];
            return n%140<116 ? ["C"] : null;
        }
    }
    local task=find_dummy(x);
    if(task!=null && x>=900){
        local target_x=task[1], target_y=task[2], tag=task[0];
        local bx=target_x-x, by=target_y-y;
        if(n%210==0)::print("AUTOPLAY_TARGET "+n+" "+tag+" "+target_x+" "+target_y+"\n");
        local k=[],facing=num(player,"direction_h"),toward=bx>=0 ? "RIGHT":"LEFT";

        if(choice=="kanako" && tag>=128) {
            local k=[];
            local beat=(n+variant*11)%135;
            local range=variant%3==0 ? 66 : variant%3==1 ? 95 : 39;
            if(abs(bx)>range || (bx>=0&&facing<0)||(bx<0&&facing>0))k.append(toward);
            if(beat>=11 && beat<=17){k.append("DOWN");k.append("X");return k;}
            if(beat>=25 && beat<91 && (beat+variant*3)%14<5)k.append("X");
            if((lesson>1600 || variant>=4) && beat>=53 && beat<105){
                if(k.find(toward)==null)k.append(toward);
                if(by< -24 || variant%2==0) k.append("UP");
                k.append(variant%3==1 ? "Z" : "C");
            }
            return k;
        }

        if(choice=="murasa" && tag==256) {
            local count=num(player,"count",-1), t=(n+variant*9)%110;
            local right=x<target_x;
            local desired=target_x-91;
            local above=target_y < y-48;
            if(n%180==0)::print("AUTOPLAY_MURASA_COMBO "+n+" "+x+" "+y+" "+target_x+" "+target_y+" "+count+" "+wet+"\n");
            if(count>=601 && count<=635) {
                local combo=[];
                if(above && count>=612)combo.append("UP");
                if(n%7<3 && count<623)combo.append("X");
                return combo;
            }
            if(x>desired+15)return ["LEFT"];
            if(x<desired-24 || num(player,"direction_h")<0)return ["RIGHT"];
            if(t<11)return ["RIGHT","X"];
            if(t>18 && t<63)return above ? ["UP","X"] : ["X"];
            return null;
        }
        local reach=tag==36 ? 38 : 58;
        if(abs(bx)>reach || (bx>=0&&facing<0)||(bx<0&&facing>0))k.append(toward);
        if(tag==18 || (variant==2 && tag==9))k.append("DOWN");
        if(tag==36 || by < -75 || (variant==1 && tag==18))k.append("UP");
        if(abs(bx)<=reach+45 && (abs(by)<105 || tag==36) && (n+variant*4)%25<9)k.append("X");
        if(tag!=9 && tag!=18 && tag!=36 && t<42 && k.find("X")==null)k.append("Z");
        return k;
    }

    if(name=="tutorial_attack"){
        local result=[];
        if(abs(dx)>37)result.append(direction);
        if(dy < -50 || (!ground && n%48<22)) result.append("UP");
        else if(ground && variant%3==1 && n%73<28)result.append("DOWN");
        if(n % 25 < (variant%2 ? 15:8)) result.append("X");
        if(variant%4==3 && t<30)result.append("Z");
        return result;
    }
    if(name=="tutorial_pole"){
        local result=abs(dx)>56 && t>65 ? [direction] : [];
        if(t<42 || variant%3==1)result.append("DOWN");
        if(n%32<15)result.append("X");
        if(variant%3==2 && t>120)result.append("UP");
        return result;
    }
    if(name=="tutorial_pole_graze"){
        if(t<42)return n%22<7 ? ["DOWN","X"] : ["DOWN"];
        if(t<98)return [direction,"Z"];
        return n%28<7 ? [direction,"X"] : [direction];
    }
    if(name=="tutorial_flight" || name=="tutorial_graze_jump")return n%90<60 ? ["UP","RIGHT","Z"] : ["RIGHT"];
    if(name=="tutorial_graze_move")return n%90<60 ? ["RIGHT","Z"] : ["RIGHT"];
    if(name=="tutorial_spell"){
        if(n%150<70)return ["C"];
        return n%28<8 ? ["X","C"] : ["RIGHT"];
    }
    local result=["RIGHT"];
    if (x<920) {
        if (t>=28 && t<124) result.append("UP");
        if (t>=32 && t<96) result.append("Z");
        return result;
    }
    if (x<1520) {
        if (t<70) result.append("UP");
        if (t<52) result.append("Z");
        return result;
    }
    if (x<1800 && clear<3 && num(enemy,"com_val")==960) {
        local actions=[];
        if (abs(dx)>60) actions.append(direction);
        if (t>=50 && t<78) actions.append("UP");
        if (t>=105 && t<150 && ground) actions.append("DOWN");
        if (n%26<10)actions.append("X");
        return actions;
    }
    if (t<50) { result.append("UP");result.append("Z"); }
    if (t>=110 && t<148) result.append("C");
    if (n%27<12 && t>=50 && t<104) result.append("X");
    return result;
}
local practice_knobs=[84,16,22,22,100,0,65];
// A read-only combat controller. The trainer adjusts spacing, prediction
// horizon, and attack and absorption thresholds between attempts.
local knobs = practice_knobs;
local projectiles = [];
local scan_frame = -5;
local last_combat_event = "";
local dodge_until = 0;
local dodge = [];
local attack_until = 0;
local next_attack = 0;
local next_lift = 0;
local lift_until = 0;
local absorb_until = 0;
local next_absorb = 0;

local function field(object, key, fallback = null) {
    if (object == null) return fallback;
    try {
        local value = object[key];
        return value == null ? fallback : value;
    } catch (error) {
        return fallback;
    }
}

local function magnitude(value) {
    return value < 0 ? -value : value;
}

local function scan_projectiles(n, player, enemy, x, y) {
    if (n < scan_frame + 5) return;
    scan_frame = n;
    projectiles.clear();
    local actor = ::_gameobject_get_root();
    for (local scanned = 0; actor != null && scanned < 460; ++scanned) {
        if (actor != player && actor != enemy && field(actor, "attack_power", 0) > 0 &&
            field(actor, "enable_collision") != false) {
            local ax = field(actor, "x"), ay = field(actor, "y");
            if (ax != null && ay != null && magnitude(ax - x) < 330 && magnitude(ay - y) < 260) {
                local kind = "";
                try { kind = actor.get_classname(); } catch (error) {}
                if (typeof kind == "string" && kind.find("p_") != 0 && kind.find("player_") != 0) {
                    projectiles.append([ax, ay, field(actor, "vx", 0), field(actor, "vy", 0)]);
                }
            }
        }
        local handle = field(actor, "native_handle");
        actor = handle == null ? null : ::_gameobject_get_nextrecursive(handle);
    }
}

local function risk_components(n, x, y, movement, enemy_x, enemy_y) {
    local projectile_pressure = 0.0, contact_pressure = 0.0;
    foreach (step in [6, knobs[1]]) {
        local px = x + movement[0] * step, py = y + movement[1] * step;
        local dt = n - scan_frame + step;
        foreach (shot in projectiles) {
            local dx = shot[0] + shot[2] * dt - px, dy = shot[1] + shot[3] * dt - py;
            local distance = magnitude(dx) + magnitude(dy) * 1.2;
            if (distance < 84) projectile_pressure += (84 - distance) / 19;
        }
        local contact = magnitude(enemy_x - px) + magnitude(enemy_y - py);
        if (contact < 44) contact_pressure += (44 - contact) / 17;
    }
    return [projectile_pressure, contact_pressure];
}

local function risk(n, x, y, movement, enemy_x, enemy_y) {
    local parts = risk_components(n, x, y, movement, enemy_x, enemy_y);
    if (knobs.len() < 7) return parts[0] + parts[1];
    return (parts[0] * knobs[4] + parts[1] * knobs[5]) / 100.0;
}

if ("practice_collect_risk" in this && this.practice_collect_risk) {
    practice_risk_observation <- function(n, story, player, enemy) {
        if (n % 9 != 0 || field(story, "scene_id", 0) != 1 ||
            !field(player, "enable_input", false) || field(player, "damage_time", 0) > 0) return;
        local x = field(player, "x"), y = field(player, "y");
        local ex = field(enemy, "x"), ey = field(enemy, "y");
        if (x == null || y == null || ex == null || ey == null) return;
        scan_projectiles(n, player, enemy, x, y);
        local parts = risk_components(n, x, y, [field(player, "vx", 0) * 0.35, field(player, "vy", 0) * 0.35], ex, ey);
        ::print("AUTOPLAY_RISK " + n + " " + parts[0] + " " + parts[1] + "\n");
    };
}

local function evade_and_press(n, contents, story, battle, player, enemy) {
    local event = field(story, "event_id", "");
    local title = field(contents, "title");
    if (event.find("ending/") == 0 && field(title, "state", 0) != 0) return null;
    if (field(story, "scene_id", 0) != 1 || field(field(contents, "talk"), "state", 0) == 1 ||
        field(field(contents, "stage_result"), "state", 0) == 2) {
        return n % 23 < 2 ? ["Z"] : null;
    }
    if (!field(player, "enable_input", false) || field(player, "damage_time", 0) > 0) return null;
    local x = field(player, "x"), y = field(player, "y");
    local ex = field(enemy, "x"), ey = field(enemy, "y");
    if (x == null || y == null) return null;
    if (ex == null || ey == null || field(enemy, "is_dead", false)) return ["RIGHT"];

    if (event != last_combat_event) {
        last_combat_event = event;
        scan_frame = n - 5;
        dodge_until = attack_until = lift_until = absorb_until = n;
    }
    local dx = ex - x, dy = ey - y, distance = magnitude(dx);
    local toward = dx >= 0 ? "RIGHT" : "LEFT", away = dx >= 0 ? "LEFT" : "RIGHT";
    local grounded = field(player, "ground", false);
    local vx = field(player, "vx", 0), vy = field(player, "vy", 0);
    scan_projectiles(n, player, enemy, x, y);
    local current_risk = risk(n, x, y, [vx * 0.35, vy * 0.35], ex, ey);
    if (n < dodge_until) return dodge;
    if (current_risk >= (knobs.len() >= 7 ? knobs[6] / 100.0 : 2.2)) {
        local candidates = [[[6.0, 0.0], ["RIGHT", "Z"]], [[-6.0, 0.0], ["LEFT", "Z"]],
                            [[dx >= 0 ? 2.5 : -2.5, -5.0], ["UP", toward, "Z"]],
                            [[0.0, -5.0], ["UP", "Z"]]];
        local best_risk = null;
        foreach (choice in candidates) {
            local r = risk(n, x, y, choice[0], ex, ey);
            if (best_risk == null || r < best_risk) {
                best_risk = r;
                dodge = choice[1];
            }
        }
        dodge_until = n + 7;
        absorb_until = attack_until = n;
        return dodge;
    }

    local keys = [];
    local space = knobs[0];
    local facing = field(player, "direction_h", 0);
    if (distance < space - 34) keys.append(away);
    else if (distance > space + 54 || (dx > 0 && facing < 0) || (dx < 0 && facing > 0)) keys.append(toward);
    if (dy < -55 && n >= next_lift) {
        next_lift = n + 34;
        lift_until = n + (grounded ? 16 : 8);
    }
    if (n < lift_until) keys.append("UP");

    local water = field(player, "water", 0);
    if (n >= next_absorb && n >= attack_until && current_risk < 0.8 &&
        water < knobs[3] && distance > space + 16) {
        next_absorb = n + 105;
        absorb_until = n + 17;
    }
    if (n < absorb_until) {
        keys.append("C");
        return keys;
    }
    if (n >= next_attack && distance <= space + 110 && distance >= 22 && magnitude(dy) < 107) {
        attack_until = n + 7;
        next_attack = n + knobs[2];
    }
    if (n < attack_until) {
        if (grounded && dy >= -65 && (water > 5 || distance > 100)) keys.append("DOWN");
        keys.append("X");
    }
    return keys;
}

local function battle(n, player, enemy, variant){
    local x=num(player,"x"),y=num(player,"y"),dx=num(enemy,"x")-x,dy=num(enemy,"y")-y;
    local dist=abs(dx);
    local dir=dx<0 ? "LEFT":"RIGHT",away=dx<0 ? "RIGHT":"LEFT";
    local facing=num(player,"direction_h");
    local ground=read(player,"ground")==true;
    local guarded=num(enemy,"baria_life")>0;
    local reach=variant%3==0 ? 85 : variant%3==1 ? 133 : 55;
    local t=(n+37*variant)%140;
    local keys=[];
    if(dist>reach+24 || (dx<0&&facing>0)||(dx>=0&&facing<0))keys.append(dir);
    else if(dist<reach-28 && guarded && variant%2==0)keys.append(away);
    if(dy < -44 && n%49<(variant%2==0 ? 31:21))keys.append("UP");
    else if(ground && dist>=32 && variant%3==1 && t<93) keys.append("DOWN");
    if(dist>120 && t<40 && variant%4!=1)keys.append("Z");
    if(dist<225&&dist>14&&abs(dy)<145&&n%23<(variant%2==0?8:12))keys.append("X");
    if(variant%5>=3 && dist>160 && t>109 && num(player,"water")<50)keys.append("C");
    return keys;
}
local function blazinghell_terrain_cost(map,world,player,dx,dy) {
    local x=num(player,"x"), y=num(player,"y");
    local next_x=x+dx*12, next_y=y+dy*12;
    local left_block=read(map,"damage_block_L"), right_block=read(map,"damage_block_R");
    local left_edge=num(left_block,"x",num(world,"left"))+num(left_block,"left")+num(left_block,"width");
    local right_edge=num(right_block,"x",num(world,"right",640))+num(right_block,"left");
    local margin=left_edge+24-next_x;
    if(next_x>right_edge-24)margin=next_x-right_edge+24;
    local cost=margin>0 ? margin/11.0+2.0 : 0.0;

    local fall=num(map,"fall_distance"), border=num(map,"scroll_border_y",280);
    if(dy<=0 || (read(map,"fall_lock")!=true && fall<130 && next_y<border+42))return cost;

    local parts=read(map,"mapparts"), best_drop=500;
    if(typeof parts=="array"){
        foreach(part in parts){
            if(part==null || read(part,"is_broken")==true)continue;
            local floor=num(part,"y",10000)+num(part,"top"), drop=floor-y;
            if(drop < -3 || drop>=best_drop)continue;
            local edge=num(part,"x")+num(part,"left");
            if(next_x>=edge+6 && next_x<=edge+num(part,"width")-6)best_drop=drop;
        }
    }
    if(best_drop>76){
        cost+=1.0+fall/90.0;
        if(read(map,"fall_lock")==true)cost+=6.0;
    }
    return cost;
}

local function murasa_with_terrain(n, player, enemy, map, world, variant) {
    local x=num(player,"x"), y=num(player,"y"), ex=num(enemy,"x"), ey=num(enemy,"y");
    local dx=ex-x, dy=ey-y, dist=abs(dx), speed=num(player,"vy");
    local toward=dx>=0 ? "RIGHT":"LEFT";
    local facing=num(player,"direction_h");
    local ground=read(player,"ground")==true;
    local t=(n+variant*13)%107, wet=num(player,"water_pre_charge"), full=num(player,"water_charge_max",1000);
    scan_projectiles(n,player,enemy,x,y);
    local drift=speed>0 ? speed : 0;
    local terrain=blazinghell_terrain_cost(map,world,player,num(player,"vx")*0.6,drift);
    local pressure=risk(n,x,y,[num(player,"vx")*0.45,speed*0.45],ex,ey);
    if((terrain>2.0 || pressure>(variant%2==0?1.5:2.8)) && num(player,"graze_time")>1 &&
       (ground || num(player,"dash_limit")<1)) {
        local picks=[[-4.7,0.4,["LEFT","Z"]],[4.7,0.4,["RIGHT","Z"]],
                     [-3.1,-5.0,["LEFT","UP","Z"]],[3.1,-5.0,["RIGHT","UP","Z"]]];
        local best=null,best_score=10000;
        foreach(pick in picks){
            local score=blazinghell_terrain_cost(map,world,player,pick[0],pick[1])+
                risk(n,x,y,[pick[0],pick[1]],ex,ey)+abs(ex-x-pick[0]*13)/190.0;
            if(score<best_score){best=pick[2];best_score=score;}
        }
        return best;
    }

    local keys=[], reach=variant%4==0 ? 85 : variant%4==1 ? 120 : variant%4==2 ? 65 : 155;
    local wanted=dx>=0 ? 4.0 : -4.0;
    if((dist>reach+26 || dx*facing<0) && blazinghell_terrain_cost(map,world,player,wanted,drift)<3.0)keys.append(toward);
    if(dy < -46 && (ground || (speed>1.5 && t<30)))keys.append("UP");
    if(dist<230 && abs(dy)<120 && wet>=full && t<35){keys.append("C");return keys;}
    if(variant>=20 && pressure<0.9 && terrain<2 && wet<full && ::_liquid_hitcount(x-45,y-70,90,120)>7 && t>75){
        keys.append("C");return keys;
    }
    if(dist<reach+95 && abs(dy)<155 && n%22<8)keys.append("X");
    return keys;
}

local native_action_until=0;
local native_action=[];
local native_next_graze=0;
local native_next_attack=0;

local function native_blazinghell_play(n,player,enemy,map,world,profile){
    local x=num(player,"x"),y=num(player,"y"),vx=num(player,"vx"),vy=num(player,"vy");
    local ex=num(enemy,"x"),ey=num(enemy,"y"),evx=num(enemy,"vx"),evy=num(enemy,"vy");
    local dx=ex-x,dy=ey-y;
    local toward=dx<0 ? "LEFT":"RIGHT",away=dx<0 ? "RIGHT":"LEFT";
    local ground=read(player,"ground")==true;
    local danger=player.life<=30;
    local graze_ready=num(player,"graze_time")>2 && (ground || num(player,"dash_limit")<2);
    local facing=num(player,"direction_h")*dx>=0;
    local attack_ready=num(player,"attack_cooltime")==0 &&
        (read(player,"state")==null || num(player,"enable_cancel")>0);
    local edge_cost=blazinghell_terrain_cost(map,world,player,vx*0.6,vy*0.5);
    scan_projectiles(n,player,enemy,x,y);
    local seen=risk_components(n,x,y,[vx*0.45,vy*0.5],ex+evx*4,ey+evy*4);
    local pressure=seen[0]+seen[1]*0.55;
    if(n<native_action_until && edge_cost<4 && pressure<4.5)return native_action;

    local wanted=profile==1 ? 75.0 : 131.0;
    if(num(enemy,"life")<24)wanted=60.0;
    local gap_x=abs(dx), gap_y=abs(dy);
    local evasive=pressure>(danger ? 1.7 : profile==1 ? 2.9 : 2.1) || edge_cost>2.7;
    local lifting=dy < -72 && (gap_x<wanted+70 || y>245);
    local may_graze=graze_ready && n>=native_next_graze;
    if(may_graze && (evasive || lifting)){
        local choices=[[-5.9,0.0,["LEFT","Z"]],[5.9,0.0,["RIGHT","Z"]],
                      [-2.8,-5.6,["LEFT","UP","Z"]],[2.8,-5.6,["RIGHT","UP","Z"]],
                      [0.0,-6.0,["UP","Z"]]];
        local best=100000.0;
        foreach(option in choices){
            local px=x+option[0]*12,py=y+option[1]*12;
            local projected_dx=abs(ex+evx*8-px),projected_dy=abs(ey+evy*8-py);
            local cost=blazinghell_terrain_cost(map,world,player,option[0],option[1]);
            local collision=risk_components(n,x,y,[option[0],option[1]],ex+evx*4,ey+evy*4);
            local vertical=profile==1 ? 0.025 : 0.013;
            local score=cost*(danger ? 2.3:1.6)+collision[0]+0.6*collision[1]+
                abs(projected_dx-wanted)*0.011+projected_dy*vertical;
            if(score<best){best=score;native_action=option[2];}
        }
        native_action_until=n+(profile==1 ? 10 : 16);
        native_next_graze=n+(profile==1 ? 19 : 27);
        return native_action;
    }

    local keys=[];
    local move=dx<0 ? -3.4 : 3.4;
    if(edge_cost>2.7){
        local center=num(world,"left",0)+num(world,"right",640);
        keys.append(x*2<center ? "RIGHT":"LEFT");
    } else if((gap_x>wanted+17 || !facing) &&
        blazinghell_terrain_cost(map,world,player,move,vy*0.5)<3.1)keys.append(toward);
    else if(profile==2 && gap_x<48 && pressure>0.7 &&
        blazinghell_terrain_cost(map,world,player,-move,vy*0.45)<2.1)keys.append(away);

    if(num(player,"water_pre_charge")>=num(player,"water_charge_max",1000) &&
        gap_x<181 && gap_y<111 && num(player,"water_reload")==0 && n>=native_next_attack){
        keys.append("C");
        native_next_attack=n+14;
        return keys;
    }
    if(attack_ready && n>=native_next_attack && gap_x<wanted+65 && gap_y<(dy<0 ? 152 : 106)){
        if(dy < -31)keys.append("UP");
        else if(dy>44 && !ground && profile==2)keys.append("DOWN");
        keys.append("X");
        native_next_attack=n+(profile==1 ? 10 : 17);
        return keys;
    }
    if(ground && dy< -70 && !graze_ready)keys.append("UP");
    return keys;
}

local oil_event="";
local oil_until=0, oil_next_graze=0, oil_next_attack=0;
local oil_action=[];
local function native_oil_play(n,event,player,enemy,world,profile){
    if(oil_event!=event){
        oil_event=event;
        oil_until=oil_next_graze=oil_next_attack=n;
    }
    local x=num(player,"x"), y=num(player,"y");
    local vx=num(player,"vx"), vy=num(player,"vy");
    local ex=num(enemy,"x"),ey=num(enemy,"y");
    local dx=ex-x,dy=ey-y, dist=abs(dx);
    local direction=dx<0 ? -1.0 : 1.0;
    local toward=dx<0 ? "LEFT":"RIGHT";
    local ground=read(player,"ground")==true;
    local left=num(world,"left",0),right=num(world,"right",1040);
    if(right<=left){left=0;right=1040;}
    local center=(left+right)*0.5;
    local low=num(player,"life")<=40;
    local movement=[vx*0.4,vy*0.4];
    scan_projectiles(n,player,enemy,x,y);
    local pressure=risk(n,x,y,movement,ex,ey);
    local reach=profile==1 ? 103.0 : 150.0;
    local at_edge=x<left+60 || x>right-60;
    local graze_ready=n>=oil_next_graze && (ground || num(player,"dash_limit")<2);
    local need_up=dy< -64 && (dist<225 || y>282);
    local danger=pressure>(low ? 1.05 : profile==1 ? 1.65 : 1.35);
    if(n<oil_until && !at_edge && pressure<4.5)return oil_action;

    if(graze_ready && (danger || need_up)){
        local choices=[
            [-6.2,0.0,["LEFT","Z"]],[6.2,0.0,["RIGHT","Z"]],
            [-3.8,-5.7,["LEFT","UP","Z"]],[3.8,-5.7,["RIGHT","UP","Z"]],
            [0.0,-6.1,["UP","Z"]]
        ];
        local score=100000.0;
        foreach(candidate in choices){
            local x1=x+candidate[0]*15,y1=y+candidate[1]*15;
            local edge=abs(x1-center)/(0.5*(right-left));
            local spread=abs((ex+num(enemy,"vx")*7)-x1);
            local cost=risk(n,x,y,[candidate[0],candidate[1]],ex,ey)*(low ? 2.5 : 1.7)
                + abs(reach-spread)*0.018 + abs(ey-y1)*(profile==1 ? 0.025 : 0.016)
                + edge*edge*(low ? 4.0 : 2.8);
            if(x1<left+28 || x1>right-28)cost+=6.0;
            if(y1<38)cost+=2.0;
            if(cost<score){score=cost;oil_action=candidate[2];}
        }
        oil_until=n+10;
        oil_next_graze=n+21;
        return oil_action;
    }

    local keys=[];
    local near_attack=dist<reach+78 && abs(dy)<151;
    local correct_side=num(player,"direction_h")*direction>0;
    local above_border=(x<left+54 && direction<0) || (x>right-54 && direction>0);
    if(at_edge && (above_border || danger))keys.append(x<center ? "RIGHT":"LEFT");
    else if(dist>reach+19 || !correct_side)keys.append(toward);
    else if(dist<reach-45 && pressure>0.7)keys.append(dx<0 ? "RIGHT":"LEFT");

    if(need_up && (ground || n%57<31))keys.append("UP");
    local water=num(player,"water_pre_charge"), full=num(player,"water_charge_max",1000);
    if(n>=oil_next_attack && num(player,"water_reload")==0 && water>=full &&
        dist<199 && abs(dy)<111){
        keys.append("C");
        oil_next_attack=n+16;
        return keys;
    }
    if(n>=oil_next_attack && near_attack && num(player,"attack_cooltime")==0 &&
        (!danger || abs(dy)<63)){
        keys.append("X");
        oil_next_attack=n+(profile==1 ? 11 : 15);
        return keys;
    }
    if(n>=oil_next_attack && !danger && dist>185 && water<full &&
        num(player,"water_reload")==0 && ::_liquid_hitcount(x-39,y-61,78,92)>7){
        keys.append("C");
        oil_next_attack=n+30;
    }
    return keys;
}



local native_stage7_begin=0,native_stage7_continues=-1;
local native_stage7_phase=0,native_phase_begin=0;
local native_phase_enemy_max=-1,native_phase_enemy_life=-1;
local stage7_reference_frames=[45960,46848,48888,48960];
local stage7_reference_ends=[46847,48887,48959,52320];
local function stage7_baseline_frame(n){
    local variant=goal_variant;
    foreach(span in verified_actions){
        if(n<=span[0]){variant=span[1];break;}
    }
    if(n>21600){
        foreach(choice in trained_murasa_story_b){
            if(n<=choice[0]){variant=choice[1];break;}
        }
    }
    local root=::getroottable(),contents=read(read(root,"scene"),"contents");
    local title=read(contents,"title"),picker=read(contents,"story_select");
    local session=read(read(root,"lib"),"session_data");
    local diff=str(session,"difficulty_name");
    local story=read(contents,"story_event"),arena=read(contents,"battle_stage");
    local objects=read(arena,"obj"),player=read(objects,"player"),enemy=read(objects,"enemy");
    local event=str(story,"event_id"), actual=str(story,"player_char");
    local stage=num(session,"stage_number",-1),playerLife=num(player,"life",-1),enemyLife=num(enemy,"life",-1),enemyMax=num(enemy,"life_max",-1);
    local clear=num(enemy,"clear_count"),scene=num(story,"scene_id",-1),continued=num(session,"continue_count");
    if(event.find("ending/")==0 && actual==choice && !run_ended){
        run_ended=true; end_at=n;
        ::print("AUTOPLAY_GOAL_END "+n+" "+choice+" "+diff+" "+num_kos+" "+continues_high+"\n");
    }
    if(run_ended){
        if((read(title,"state")==1 || read(title,"state")==2 || n>end_at+650&&stage==0) && !reported_complete){
            reported_complete=true;
            ::print("AUTOPLAY_GOAL_COMPLETE "+n+" "+choice+"\n");
        }
        return !reported_complete && n%29<2 ? ["Z"] : null;
    }
    if(actual==choice && read(story,"state")==1){
        local action_frame=n;
        if(stage==7){
            if(native_stage7_begin==0){
                native_stage7_begin=n;
                ::print("AUTOPLAY_STAGE7_CLOCK "+n+" 44732\n");
            }
            action_frame=44732+n-native_stage7_begin;
            if(continued!=native_stage7_continues){
                native_stage7_continues=continued;
                native_stage7_phase=0;
                native_phase_begin=0;
                native_phase_enemy_max=native_phase_enemy_life=-1;
            }
            if(scene==1 && enemyMax>1 && playerLife>0){
                if(native_phase_begin==0){
                    native_phase_begin=n;
                }else if(enemyMax!=native_phase_enemy_max ||
                    (native_phase_enemy_life<=0 && enemyLife>0)){
                    if(native_stage7_phase<3)++native_stage7_phase;
                    native_phase_begin=n;
                }
                native_phase_enemy_max=enemyMax;
                native_phase_enemy_life=enemyLife;
            }
            local policy_frame=action_frame;
            if(native_phase_begin>0){
                action_frame=stage7_reference_frames[native_stage7_phase]+n-native_phase_begin;
                local last=stage7_reference_ends[native_stage7_phase];
                policy_frame=action_frame<last?action_frame:last;
            }
            variant=goal_variant;
            if(policy_frame>46080){
                foreach(pick in trained_murasa_final_a){
                    if(policy_frame<=pick[0]){variant=pick[1];break;}
                }
            }
        }

        if(diff!=difficulty){
            difficulty=diff;
            ::print("AUTOPLAY_DIFFICULTY "+n+" "+choice+" "+diff+"\n");
        }
        if(continued>continues_high){
            continues_high=continued;
            ::print("AUTOPLAY_CONTINUES "+n+" "+continued+"\n");
        }
        if(scene==1 && stage>0){
            if(old_player_life>0 && playerLife>=0 && playerLife<old_player_life){
                ::print("AUTOPLAY_HIT "+n+" "+(old_player_life-playerLife)+"\n");
                last_hit=n;
                if(playerLife==0){++num_kos;::print("AUTOPLAY_KNOCKDOWN "+n+"\n");}
            }
            old_player_life=playerLife;
        } else old_player_life=-1;
        local step=stage==0 ? lesson_step(enemy) : "-";
        if(stage!=old_stage){phase=0;last_enemy_max=-1;last_enemy_life=-1;}
        if(stage>0 && scene==1 && enemyMax>1 && playerLife>0){
            if(last_enemy_max>1 && (enemyMax!=last_enemy_max ||
                (last_enemy_life<=0&&enemyLife>0)))++phase;
            last_enemy_max=enemyMax;last_enemy_life=enemyLife;
        }
        if(event!=old_event || stage!=old_stage || step!=previous_step || n%60==0){
            ::print("AUTOPLAY_STATE "+n+" "+event+" "+stage+" "+phase+" "+clear+" "+enemyLife+" "+enemyMax+" "+playerLife+" "+num(enemy,"baria_life")+" "+continued+" "+num_kos+" "+num(player,"x")+" "+num(player,"y")+" "+num(enemy,"x")+" "+num(enemy,"y")+" "+step+" "+num(enemy,"com_count")+" "+num(enemy,"com_val")+" "+num(player,"water")+"\n");
            previous_step=step;
        }
        old_stage=stage;old_event=event;
        if(!entered){
            entered=true;
            ::print("AUTOPLAY_GOAL_BEGIN "+n+" "+actual+" "+diff+" "+stage+"\n");
        }
        if(n%12==0)::print("AUTOPLAY_METRIC "+n+" "+event+" "+stage+" "+phase+" "+clear+" "+enemyLife+" "+enemyMax+" "+playerLife+" "+num(enemy,"baria_life")+" "+continued+" "+num_kos+" "+num(player,"x")+" "+num(enemy,"com_val")+" "+num(player,"y")+" "+num(player,"water_pre_charge")+" "+num(player,"water_reload")+" "+num(player,"water_charge_max")+" "+num(enemy,"weak_time")+"\n");

        if(stage==7 && enemyMax<=1){
            if(n%180==0) {
                local active="";
                foreach(name in ["talk","help","story_event","pause","fader","trial_event_stage","stage_result","menu_frame"]){
                    local pane=read(contents,name);
                    active+=" "+name+"="+scalar(read(pane,"state"));
                }

                local talk=read(contents,"talk"), program=read(talk,"plvm");
                local routine="-",program_state="-";
                try { routine=scalar(program.getroutinename()); program_state=scalar(program.getstate()); } catch(e){}
                local load=::_composition_get_delayloadstatus();
                ::print("AUTOPLAY_ARENA_GATE "+n+" x="+num(player,"x")+" scene="+scene+" input="+scalar(read(player,"enable_input"))+
                    " subtitle="+scalar(read(read(contents,"subtitle"),"state"))+" frame="+num(talk,"frame",-1)+" skip="+scalar(read(talk,"enable_skip"))+
                    " loading="+num(load,"finished")+"/"+num(load,"total")+"/"+num(load,"active")+" program="+program_state+"/"+routine+active+"\n");

            }

            if(read(read(contents,"talk"),"state")==2){
                if(action_frame%95<62)return ["C"];
                if(action_frame%95<68)return ["X"];
                if(action_frame%95<74)return ["Z"];
                return null;
            }
            return action_frame%23<3 ? ["RIGHT","Z"] : ["RIGHT"];

        }
        if(read(read(contents,"talk"),"state")==1 || scene!=1 || read(player,"enable_input")!=true)
            return n%21<2 ? ["Z"] : null;
        if(num(player,"damage_time")>0)return null;
        if(stage==0)return tutorial(n,player,enemy,variant);
        if(enemyMax<=0)return ["RIGHT"];


        if(stage==7 && variant>=9){
            local x=num(player,"x"),y=num(player,"y"),ex=num(enemy,"x"),ey=num(enemy,"y");
            local dx=ex-x,dy=ey-y,dist=abs(dx);
            local toward=dx>=0 ? "RIGHT":"LEFT",away=dx<0 ? "RIGHT":"LEFT";
            local grounded=read(player,"ground")==true,count=num(player,"count"), shield=num(enemy,"baria_life");
            local water=num(player,"water_pre_charge"),full=num(player,"water_charge_max",1000);
            local p=(action_frame+variant*19)%137, facing=num(player,"direction_h");
            scan_projectiles(n,player,enemy,x,y);
            local left=risk(n,x,y,[-5.6,0],ex,ey),right=risk(n,x,y,[5.6,0],ex,ey);
            local stay=risk(n,x,y,[0,0],ex,ey);
            local ascent=risk(n,x,y,[dx>=0 ? 3.4 : -3.4,-5.1],ex,ey);
            if(!field(player,"is_graze",false) && stay>(variant==10?1.4:2.2)){
                if(ascent<left && ascent<right)return ["UP",toward,"Z"];
                return [left<right?"LEFT":"RIGHT","Z"];
            }
            local keys=[], at=variant==9?90:variant==10?122:variant==11?62:135;
            if(dist>at+35 || (dx>=0&&facing<0)||(dx<0&&facing>0))keys.append(toward);
            else if(dist<at-35 && shield>0)keys.append(away);
            if(dy< -45 && (grounded||variant==11||count>=610&&count<=630))keys.append("UP");
            if(dist<285&&abs(dy)<132&&water>=full&&p<55){keys.append("C");return keys;}
            if(water<full && stay<1.0 && dist>90 && p>99 &&
                 ::_liquid_hitcount(x-45,y-78,90,128)>3){keys.append("C");return keys;}
            if(dist>150 && dy< -55 && p<45 && variant%2==0){keys.append("Z");return keys;}
            if(dist<240 && abs(dy)<178 && (action_frame%24<(variant%2?8:14)||water>=200&&count>=605&&count<=625&&action_frame%7<3))
               keys.append("X");
            return keys;
        }
        if(stage==5 && n>32640) {
            local terrain_variant=("branch" in this)?this.branch:16;
            if(terrain_variant>=16) {
                local map=read(root,"map");
                if(read(map,"damage_block_L")==null) {
                    local object=::_gameobject_get_root();
                    for(local i=0;i<80&&object!=null;++i) {
                        local class_name="-";
                        try {class_name=object.get_classname();}catch(error){}
                        if(class_name=="stage_blazinghell"){map=object;break;}
                        local handle=read(object,"native_handle");
                        object=handle==null ? null : ::_gameobject_get_nextrecursive(handle);
                    }
                }
                if(read(map,"damage_block_L")!=null) {
                    if(n%120==0)::print("AUTOPLAY_TERRAIN_POLICY "+n+" "+terrain_variant+" "+num(map,"fall_distance")+" "+num(map,"scroll_border_y")+"\n");
                    return native_blazinghell_play(n,player,enemy,map,read(root,"world"),1);
                }
            }
        }
        if(stage==6)return native_oil_play(n,event,player,enemy,read(root,"world"),1);
        if(n>21600 && variant==4)
            return evade_and_press(n,contents,story,arena,player,enemy);
        if(n>21600 && variant>=5){
            local x=num(player,"x"),y=num(player,"y"),ex=num(enemy,"x"),ey=num(enemy,"y");
            local dx=ex-x,dy=ey-y,dist=abs(dx);
            local hand=dx>=0 ? "RIGHT":"LEFT",away=dx<0 ? "RIGHT":"LEFT";
            local facing=num(player,"direction_h"),wet=num(player,"water_pre_charge");
            local full=num(player,"water_charge_max",1000);
            local grounded=read(player,"ground")==true, t=(action_frame+variant*9)%120, count=num(player,"count");
            local reach=variant==5 ? 82 : variant==6 ? 122 : variant==7 ? 107 : 58;
            local k=[];
            scan_projectiles(n,player,enemy,x,y);
            local current=risk(n,x,y,[num(player,"vx")*0.3,num(player,"vy")*0.3],ex,ey);
            if(!field(player,"is_graze",false) && current>(variant%2==0 ? 1.8 : 2.8)){
                local left=risk(n,x,y,[-6.0,0],ex,ey),right=risk(n,x,y,[6.0,0],ex,ey);
                return [left<right ? "LEFT":"RIGHT","Z"];
            }
            if(dist>reach+25 || (dx>=0&&facing<0)||(dx<0&&facing>0))k.append(hand);
            else if(dist<reach-45 && variant%2==0)k.append(away);
            if(abs(dy)<110 && dist<220 && wet>=full && t<32){k.append("C");return k;}
            if(t>82 && current<0.8 && wet<600 && dist>100 &&
                ::_liquid_hitcount(x-55,y-70,110,120)>6){k.append("C");return k;}
            if(dy < -62 && (t<50 || (count>=612 && count<=630)))k.append("UP");
            else if(grounded && dy>=-36 && variant==8 && t<79)k.append("DOWN");
            if(dist>160 && t<33 && variant>=6){k.append("Z");return k;}
            if(dist<235 && abs(dy)<168 && (action_frame%23<(variant%2==0?12:7) || wet>=200&&count>=604&&count<630&&action_frame%5<2))
                k.append("X");
            return k;
        }
        return battle(action_frame,player,enemy,variant);
    }
    if(entered)return n%20<2 ? ["Z"] : null;
    if(n<wait_for)return null;
    if(match(title,"update_menu1")){
        if(num(title,"difficulty")>0)return tap(n,"LEFT");if(num(title,"difficulty")<0)return tap(n,"RIGHT");
        ::print("AUTOPLAY_EASY_READY "+n+" "+num(title,"difficulty")+"\n");
        return tap(n,"Z",75);
    }
    if(match(title,"update_demo0")||match(title,"update_demo1")||match(title,"update_menu"))return tap(n,"Z");
    if(match(picker,"update_select_char")){
        local selector=read(picker,"selector"),tbl=read(picker,"charname_tbl");
        local count=num(selector,"num_items"),idx=num(selector,"index");
        if(!roster_shown){
            roster_shown=true;
            for(local i=0;i<count;++i) ::print("AUTOPLAY_ROSTER "+i+" "+scalar(read(tbl,i))+"\n");
        }
        local current=read(tbl,idx);
        if(current==choice){
            chosen=true;
            return tap(n,"Z",85);
        }
        if(moves>=count+1){if(moves==count+1)::print("AUTOPLAY_UNAVAILABLE "+n+" "+choice+"\n");++moves;return null;}
        ++moves;
        return tap(n,"RIGHT");
    }
    if(match(picker,"update_stage_select")&&chosen){
        local selector=read(picker,"sel_stage");
        local index=num(selector,"index",-1),count=num(selector,"num_items",-1);
        if(n%30==0)::print("AUTOPLAY_PRACTICE_MENU "+n+" "+index+" "+count+" "+practice_slot+"\n");
        if(index<0 || count<=practice_slot)return null;
        if(index==practice_slot)return tap(n,"Z",75);
        return tap(n,"DOWN",28);
    }
    return null;
}






local guard_seen=-5;
local guard_shots=[],guard_warning="";
local guard_plan_score=0.0,guard_safe_score=0.0;
local guard_positions={};
local guard_held_until=0,guard_keys=null;
local guard_idle=0;
local guard_prev_x=-10000.0,guard_z_wait=0,guard_last_keys=null;

local function stage7_scan(n,player,enemy,x,y){
    if(n<guard_seen+3)return;
    guard_seen=n;
    guard_shots.clear();
    guard_warning="";
    local warning_distance=900.0;
    local positions={};
    local actor=::_gameobject_get_root();
    for(local visited=0;actor!=null&&visited<256;++visited){
        local handle=read(actor,"native_handle");
        if(actor!=player && actor!=enemy && read(actor,"enable_collision")!=false){
            local ax=num(actor,"x",20000),ay=num(actor,"y",20000);
            if(abs(ax-x)<380 && abs(ay-y)<264){
                local kind="";
                try {kind=actor.get_classname();} catch(error) {}
                if(typeof kind=="string" && (kind=="danger" || kind=="danger_big" || kind=="danger_signal")){
                    local dx=ax-x,dy=ay-y,distance=abs(dx)+abs(dy);
                    if(distance<warning_distance){
                        warning_distance=distance;
                        guard_warning=kind+","+dx.tointeger()+","+dy.tointeger();
                    }
                }
                if(typeof kind=="string" && kind.find("p_")!=0 && kind.find("player_")!=0){
                    local laser=kind.find("laser")!=null || kind.find("beam")!=null;
                    local large=kind.find("toutetu")==0 && kind.find("bubble")!=null;
                    local wave=kind.find("toutetu_spell12_groundwave")==0;
                    local platform=kind=="toutetu_step_bloodbubble";
                    local active=num(actor,"attack_power")>0;
                    if(active || laser || wave || large && !platform){
                        local width=num(actor,"width",0);
                        local radius=laser?61.0:wave?47.0:large?52.0:34.0;
                        if(width>radius && width<140)radius=width;
                        local vx=num(actor,"vx"),vy=num(actor,"vy");
                        if(handle!=null){
                            if(handle in guard_positions){
                                local previous=guard_positions[handle],elapsed=n-previous[2];
                                if(elapsed>0 && elapsed<=6 && previous[3]==kind){
                                    local observed_x=(ax-previous[0])/elapsed,observed_y=(ay-previous[1])/elapsed;
                                    if(abs(observed_x)<50 && abs(observed_y)<50){
                                        vx=observed_x;vy=observed_y;
                                    }
                                }
                            }
                            positions[handle]<-[ax,ay,n,kind];
                        }
                        guard_shots.append([ax,ay,vx,vy,radius,laser,active,kind]);
                    }
                }
            }
        }
        actor=handle==null?null: ::_gameobject_get_nextrecursive(handle);
    }
    guard_positions=positions;
}

local function stage7_path_risk(n,x,y,vx,vy,left,right,ex,ey,dx0=0.0,dy0=0.0,delay=0){
    local score=0.0,age=n-guard_seen,world_bottom=num(read(::getroottable(),"world"),"bottom",352);
    foreach(t in [3,6,9,12,16,21,25]){
        local control=t<delay?t:delay;
        local point_x=x+dx0*control+vx*(t-control),point_y=y+dy0*control+vy*(t-control);
        if(point_x<left+24 || point_x>right-24)score+=1.35;
        if(point_y>world_bottom-16)point_y=world_bottom-16;
        foreach(hazard in guard_shots){
            local bx=hazard[0]+hazard[2]*(t+age),by=hazard[1]+hazard[3]*(t+age);
            local dx=abs(point_x-bx),dy=abs(point_y-by);
            if(hazard[5] && abs(hazard[3])>2*abs(hazard[2]))dy*=0.74;
            if(hazard[7].find("bloodpilar")!=null)dy=dy>64?dy-64:0.0;
            local clearance=dx+dy*1.18;
            if(clearance<hazard[4])score+=(hazard[4]-clearance)/(13+t)*(hazard[6]?1.0:0.42);
        }
        local contact=abs(ex-point_x)+abs(ey-point_y);
        if(contact<49)score+=(49-contact)/(20+t);
    }
    return score;
}


local groundwave_jump_until=0,groundwave_jump_keys=null;
local function stage7_groundwave(n,x,y,grounded,vy,left,right){
    local near_wave=null,least=9999.0;
    foreach(shot in guard_shots){
        if(shot[7].find("toutetu_spell12_groundwave")!=0)continue;
        if(y<shot[1]-97 || y>shot[1]+32)continue;
        local vx=shot[2],dx=shot[0]-x;
        local reach=shot[7]=="toutetu_spell12_groundwave" ? 98.0 : 64.0;
        local current=abs(dx);
        foreach(t in [6,12,18,24]){
            local distance=abs(dx+vx*t);
            if(distance<current)current=distance;
        }
        if(current<reach && abs(dx)<232 && current<least){
            least=current;near_wave=shot;
        }
    }
    if(near_wave!=null && (grounded || y>near_wave[1]-75 && vy>=0)){
        if(n>=groundwave_jump_until || groundwave_jump_keys==null){
            local left_margin=x-left,right_margin=right-x;
            local direction=near_wave[0]<x?"RIGHT":"LEFT";
            if(left_margin<72)direction="RIGHT";
            if(right_margin<72)direction="LEFT";
            groundwave_jump_keys=["UP",direction];
            groundwave_jump_until=n+17;
        }
    }
    if(n<groundwave_jump_until && groundwave_jump_keys!=null)return groundwave_jump_keys;
    return null;
}

local function stage7_guard(n,player,enemy,world,planned,recovering){
    local x=num(player,"x"),y=num(player,"y"),ex=num(enemy,"x"),ey=num(enemy,"y");
    local left=num(world,"left",0),right=num(world,"right",784);
    if(left>=right){left=0;right=784;}
    local floor=read(player,"ground")==true;
    stage7_scan(n,player,enemy,x,y);
    local jump=stage7_groundwave(n,x,y,floor,num(player,"vy"),left,right);
    if(jump!=null){guard_idle=0;return jump;}
    local initial=planned==null?[]:planned;
    local horiz=(initial.find("RIGHT")!=null?1:0)-(initial.find("LEFT")!=null?1:0);
    local vert=(initial.find("DOWN")!=null?1:0)-(initial.find("UP")!=null?1:0);
    local motion=scalar(read(player,"motion"));
    local in_graze=read(player,"is_graze")==true || motion.find("graze")!=null;
    local attack_lock=motion.find("attack_")==0 || motion.find("spell_")==0;
    local has_graze=initial.find("Z")!=null;
    local recoil_x=num(player,"vx"),recoil_y=num(player,"vy");
    local slow=guard_last_keys!=null && guard_last_keys.find("Z")!=null &&
               abs(x-guard_prev_x)<0.43 && !in_graze;
    guard_z_wait=slow?guard_z_wait+1:0;
    guard_prev_x=x;
    local delay=in_graze?2:attack_lock?9:guard_z_wait>=8?8:4;
    local c=initial.find("C")!=null;
    local base_x=num(player,"vx")*0.38+horiz*(has_graze?5.8:3.6);
    local base_y=num(player,"vy")*0.37+(floor && vert>0 ? 0:vert*4.4);
    if(c){base_x*=0.4;base_y*=0.55;}
    local likely=stage7_path_risk(n,x,y,base_x,base_y,left,right,ex,ey,recoil_x,recoil_y,delay);
    local best=-1,best_risk=100000.0;
    local paths=[["LEFT",null,-6.4,0.0],["RIGHT",null,6.4,0.0],
                 ["LEFT","UP",-4.6,-5.6],["RIGHT","UP",4.6,-5.6],
                 ["LEFT","DOWN",-4.6,5.1],["RIGHT","DOWN",4.6,5.1]];
    foreach(i,path in paths){
        if(i>=4 && floor)continue;
        local value=stage7_path_risk(n,x,y,path[2],path[3],left,right,ex,ey,recoil_x,recoil_y,delay);
        if(i>=2)value+=0.65;
        if(recovering && ((x<left+122 && path[2]<0) || (x>right-122 && path[2]>0)))value+=1.35;
        if(value<best_risk){best=i;best_risk=value;}
    }
    guard_plan_score=likely;guard_safe_score=best_risk;
    if(n<guard_held_until && in_graze && guard_keys!=null && likely<12.0)return guard_keys;
    local cautious=recovering && num(player,"life")<=40;
    local danger=likely>(cautious?3.6:4.9) && best_risk+(cautious?1.1:1.4)<likely*0.79;
    if(danger && best>=0){
        local chosen=paths[best];
        guard_keys=[chosen[0],"Z"];
        if(chosen[1]!=null)guard_keys.append(chosen[1]);
        guard_held_until=n+8;
        guard_idle=0;
        if(n%48==0)::print("AUTOPLAY_STAGE7_EVADE "+n+" "+likely+" "+best_risk+" "+guard_shots.len()+"\n");
        if(guard_z_wait>=10 && guard_z_wait%11==10){
            if(chosen[1]!=null)return [chosen[0],chosen[1]];
            return [chosen[0]];
        }
        return guard_keys;
    }
    if(initial.len()>0 || abs(num(player,"vx"))+abs(num(player,"vy"))>1.4){
        guard_idle=0;
        return planned;
    }
    ++guard_idle;
    if(guard_idle<14)return planned;
    local dx=ex-x,dy=ey-y,dist=abs(dx);
    local toward=dx<0?"LEFT":"RIGHT";
    local red=num(enemy,"weak_time")>0, layers=num(enemy,"baria_life");
    local charge=num(player,"water_pre_charge"),cap=num(player,"water_charge_max",1000);
    if(charge>=cap && cap>0 && num(player,"water_reload")<=0 && likely<2.3 &&
       dist<210 && abs(dy)<150 && (red || layers<=0))return ["C"];
    if(red && layers>0 && dist<134 && dy< -44 && likely<3.6)
        return ["UP",toward,"X"];
    if(likely>=3.4)return planned;
    if(dist>145){
        local crossing=stage7_path_risk(n,x,y,dx<0?-4.1:4.1,dy< -75?-3.9:0.0,left,right,ex,ey);
        if(crossing<3.2){
            if(dy< -75)return [toward,"UP"];
            return [toward];
        }
    }
    return planned;
}

local guard_old_hp=-1,guard_recent=[];
local function guard_observe(n,player,enemy,keys){
    local hp=num(player,"life",-1),x=num(player,"x"),y=num(player,"y");
    if(n%6==0 && hp>0) {
        local closest="",distance=1.0e6;
        foreach(s in guard_shots){
            local dx=s[0]-x,dy=s[1]-y,cost=abs(dx)+abs(dy);
            if(cost<distance){
                distance=cost;
                closest=s[7]+","+dx.tointeger()+","+dy.tointeger();
            }
        }
        local commands="";
        if(keys!=null)foreach(k in keys)commands+=k+"+";
        local row=n+","+x.tointeger()+","+y.tointeger()+","+commands+","+
            scalar(read(player,"motion"))+","+closest;
        guard_recent.append(row);
        if(guard_recent.len()>5)guard_recent.remove(0);
    }
    local note=null;
    if(guard_old_hp>hp && hp>=0){
        note="hp="+guard_old_hp+"/"+hp+" enemy="+num(enemy,"life")+
            " com="+num(enemy,"com_val")+" act="+scalar(read(player,"motion"))+
            " warning="+guard_warning+" risks="+guard_plan_score+"/"+guard_safe_score+" rows=";
        foreach(row in guard_recent)note+=row+";";
    }
    guard_old_hp=hp;
    return note;
}
local practice_started=false;

local function practice_residual(n,player,enemy,world,planned){
    if(practice_code<2)return planned;
    local q=practice_code-2;
    local keys=planned==null?[]:planned;
    if(keys.find("Z")!=null || n<groundwave_jump_until)return planned;
    local x=num(player,"x"),y=num(player,"y"),ex=num(enemy,"x"),ey=num(enemy,"y");
    local dx=ex-x,dy=ey-y,dist=abs(dx);
    local left=num(world,"left",0),right=num(world,"right",practice_stage==6?1600:960);
    if(left>=right){left=0;right=practice_stage==6?1600:960;}
    stage7_scan(n,player,enemy,x,y);
    local drift=num(player,"vx"),fall=num(player,"vy");
    local danger=stage7_path_risk(n,x,y,drift*0.35,fall*0.40,left,right,ex,ey);
    local take_risk=0.9+((q>>5)&31)*3.0/31.0;
    if(danger>=take_risk)return planned;
    local wet=num(player,"water_pre_charge"),full=num(player,"water_charge_max",1000);
    local weak=num(enemy,"weak_time")>0,shield=num(enemy,"baria_life");
    local dir=dx<0?"LEFT":"RIGHT";
    local qtime=(n+(q&2047))%112;
    local reach=110+((q>>10)&31)*4;
    if(num(player,"water_reload")<=0){
        if(wet>=full && full>0 && dist<reach && abs(dy)<124 && (weak || shield<=0))return [dir,"C"];
        if(wet<full && keys.find("X")==null && qtime>=94 &&
           ::_liquid_hitcount(x-51,y-80,102,128)>3+((q>>15)&31)/4)
            return ["C"];
    }
    if(weak && shield>0 && dy< -35 && dist<118 && qtime<18+((q>>20)&31))
        return [dir,"UP","X"];
    if(keys.len()==0 && dist>95 && (n/11+q)%23<3+(q&31)/8){
        local sx=dx<0?-4.2:4.2,sy=dy< -65?-5.2:0.0;
        if(stage7_path_risk(n,x,y,sx,sy,left,right,ex,ey)<take_risk){
            if(sy<0)return [dir,"UP"];
            return [dir];
        }
    }
    return planned;
}


local AE_ROLE="kanako";
local AE_DIFFICULTY="normal";
local AE_TARGET=4;
local AE_PRACTICE=false;
local AE_LAST_STAGE=7;
local AE_WIN="kanako_stage4_win";
local AE_NEXT="kanako_stage5";
local AE_ENDING="ending/kanako";
local AE_SEED=2106795;
local AE_EPSILON=0.35;
local AE_ALLOWED=0;
local AE_NEAR=155;
local AE_FAR=300;
local AE_DURATION=30;
local AE_CHARGE=96;
local AE_CAUTION=70;
local AE_CRITICAL=40;
local AE_GUARD=true;
local AE_PALETTE=[0,1,2,3,4,5];
local AE_CHECKPOINT={["stage"]=4.0,["phase"]=1.0,["ehp"]=30.0,["emax"]=260.0,["hp"]=70.0,["shield"]=1.0,["water"]=1000.0,["water_max"]=1000.0,["stock"]=0.0,["energy"]=1.0,["enabled"]=1.0,["event"]="kanako_stage4",["continues"]=0.0,["px"]=573.434,["py"]=89.7228,["ex"]=558.082,["ey"]=122.7,["com"]=0.0,["attack"]=0.0,["frame"]=32640};
local AE_EVALUATION=false;
local AE_Q={[127408181]=15.6681,[127411200]=22.0844,[127411251]=-39.1233,[127411584]=50.4414,[127411587]=5.68565,[127411608]=56.7184,[127411635]=32.4632,[127411636]=11.4299,[127411644]=7.37549,[127411645]=6.29932,[127411647]=21.8112,[127411968]=-21.5556,[127412031]=14.101,[127412352]=66.7368,[127412354]=19.6007,[127412355]=7.83563,[127412403]=38.8899,[127412405]=-17.9796,[127412415]=54.8977,[127412736]=55.152,[127412737]=54.3184,[127412738]=24.0042,[127412785]=-8.38774,[127412786]=-9.15438,[127412787]=17.5912,[127413120]=116.179,[127413171]=28.1216,[127413177]=67.0233,[127413195]=7.63962,[127440048]=16.1042,[127440400]=9.98323,[127440435]=12.6372,[127466880]=28.4929,[127467264]=19.2352,[127468416]=25.744,[127468466]=20.3312,[127518720]=46.3419,[127521793]=19.3017,[127521796]=63.1588,[127521816]=38.0303,[127521856]=6.44057,[127521857]=12.3783,[127522176]=80.6167,[127522181]=75.3886,[127522200]=21.2955,[127522226]=-19.8303,[127522228]=93.9861,[127522236]=29.4724,[127522239]=45.0038,[127522240]=11.6061,[127522251]=69.0066,[127522263]=42.9785,[127522560]=142.481,[127522561]=30.1991,[127522623]=17.6274,[127522946]=44.14,[127522948]=39.9022,[127522949]=131.781,[127522992]=90.5857,[127522995]=49.1052,[127523031]=68.2933,[127523328]=49.4823,[127523329]=109.209,[127523330]=95.1612,[127523353]=93.4876,[127523357]=31.9594,[127523376]=-18.6583,[127523377]=66.7156,[127523403]=60.6699,[127523712]=37.1887,[127523714]=123.897,[127523763]=5.44952,[127523786]=51.8944,[127523787]=0.578493,[127546392]=46.7125,[127549528]=31.1618,[127549853]=34.6493,[127549872]=97.2471,[127550592]=74.6136,[127550616]=-11.0913,[127550981]=-0.54326,[127551024]=35.9807,[127551363]=32.0581,[127551444]=12.9043,[127574400]=59.856,[127577856]=27.3569,[127577931]=33.4188,[127579009]=35.1941,[127579035]=33.846,[127600896]=33.8427,[127604760]=48.7962,[127606656]=45.481,[127628160]=75.7317,[127628544]=42.7864,[127629312]=60.0938,[127629316]=57.7155,[127629375]=28.4457,[127632384]=84.1481,[127632385]=87.2781,[127632386]=6.1983,[127632387]=27.007,[127632388]=105.821,[127632390]=52.9231,[127632408]=14.018,[127632442]=67.8006,[127632447]=38.1755,[127632449]=27.843,[127632768]=125.119,[127632769]=147.859,[127632771]=0.927204,[127632772]=24.6283,[127632774]=76.3366,[127632792]=159.501,[127632794]=12.4584,[127632796]=9.007,[127632819]=126.117,[127632821]=48.8866,[127632831]=13.1703,[127632843]=29.7964,[127633152]=170.843,[127633156]=29.8641,[127633176]=32.8135,[127633203]=57.3404,[127633209]=6.27406,[127633536]=90.345,[127633537]=43.424,[127633538]=32.5765,[127633539]=4.40898,[127633541]=84.4666,[127633542]=24.7282,[127633560]=52.7268,[127633566]=3.24175,[127633586]=29.5038,[127633588]=146.473,[127633593]=36.3127,[127633594]=-1.88713,[127633920]=75.1871,[127633921]=68.3065,[127633923]=107.574,[127633924]=105.277,[127633926]=36.0032,[127633928]=16.2852,[127633945]=68.7574,[127633948]=13.632,[127633968]=39.6754,[127633970]=-34.8157,[127633971]=30.8257,[127633977]=3.3837,[127633995]=52.7324,[127634307]=26.9854,[127634309]=159.899,[127634328]=14.3452,[127634379]=48.7608,[127655424]=26.7255,[127660056]=1.66312,[127660416]=44.2196,[127660422]=108.987,[127660464]=60.1611,[127660800]=62.5597,[127660848]=103.961,[127661190]=9.7564,[127661234]=-17.0526,[127661568]=127.604,[127661592]=72.7615,[127661952]=64.6917,[127661958]=142.163,[127662000]=50.2037,[127712690]=20.1778,[127739136]=72.5219,[127739907]=8.26119,[127742976]=14.1392,[127743027]=-5.90969,[127743360]=85.8305,[127743362]=53.9776,[127743363]=23.8644,[127743364]=33.8489,[127743365]=8.72225,[127743384]=39.2303,[127743410]=28.0909,[127743411]=35.9596,[127743420]=8.17001,[127743421]=23.6695,[127743422]=41.2229,[127743423]=43.0715,[127743424]=11.4116,[127743435]=61.9309,[127743744]=14.5649,[127743747]=27.3987,[127743749]=77.4262,[127743768]=14.3453,[127743807]=44.2823,[127743808]=17.948,[127744128]=119.04,[127744179]=21.941,[127744512]=64.093,[127744514]=33.3606,[127744515]=35.4648,[127744516]=10.1116,[127744560]=-20.8192,[127744563]=-27.6413,[127744896]=70.9623,[127744900]=14.4459,[127744947]=6.47603,[127770636]=39.4121,[127770663]=26.1498,[127771009]=48.9831,[127771020]=91.3773,[127771056]=68.1051,[127771421]=32.5057,[127771440]=65.9848,[127771442]=16.6748,[127771776]=20.4676,[127772162]=61.4216,[127772196]=1.30617,[127772201]=11.6336,[127772208]=52.5994,[127772220]=45.1332,[127795200]=22.1025,[127798658]=18.0718,[127798719]=2.18632,[127799040]=107.908,[127799808]=45.0755,[127800194]=14.9071,[127800195]=15.8424,[127800216]=44.252,[127849344]=100.961,[127849348]=-8.90936,[127849728]=127.691,[127850112]=64.8617,[127850520]=15.1474,[127850547]=19.5098,[127850570]=28.0318,[127850880]=72.7564,[127850885]=98.3833,[127853568]=75.8474,[127853619]=22.678,[127853622]=28.1882,[127853625]=-34.7422,[127853952]=73.7908,[127853953]=24.5874,[127853954]=31.4199,[127853955]=46.2793,[127853956]=19.2489,[127853957]=57.2233,[127853976]=61.7041,[127853977]=-10.3577,[127853978]=-36.0382,[127853980]=0.27824,[127854003]=73.7535,[127854009]=43.461,[127854010]=10.9604,[127854013]=9.25751,[127854015]=53.9934,[127854016]=17.511,[127854017]=15.6013,[127854026]=27.1826,[127854027]=67.9937,[127854028]=19.9852,[127854336]=153.052,[127854341]=21.1022,[127854360]=66.6662,[127854386]=-9.60177,[127854387]=9.70362,[127854399]=55.8456,[127854412]=29.021,[127854720]=86.5317,[127854746]=67.3178,[127854777]=-13.7988,[127855104]=76.869,[127855105]=109.834,[127855106]=128.606,[127855107]=-3.95325,[127855108]=34.8658,[127855109]=36.6243,[127855128]=28.494,[127855131]=44.6781,[127855152]=29.7809,[127855155]=16.188,[127855156]=18.2335,[127855158]=173.649,[127855161]=-11.9271,[127855162]=-1.38326,[127855166]=18.1296,[127855167]=43.1648,[127855179]=38.0975,[127855190]=12.7209,[127855191]=-4.44046,[127855488]=18.563,[127855489]=111.025,[127855490]=4.08887,[127855491]=22.2212,[127855512]=72.1478,[127855539]=13.4937,[127855574]=17.4345,[127855575]=13.5184,[127855923]=-6.62267,[127881264]=20.2051,[127881606]=52.2728,[127881607]=14.7147,[127881634]=29.8784,[127881984]=33.4802,[127882032]=6.03153,[127882416]=37.3303,[127882752]=29.6678,[127882757]=68.9923,[127882758]=76.3108,[127882764]=0.92901,[127882777]=83.6375,[127882782]=53.4125,[127882785]=63.611,[127882800]=70.6341,[127882812]=9.01755,[127882830]=68.4273,[127909683]=47.719,[127910784]=20.3027,[127910808]=29.6681,[127910859]=20.9709,[127938486]=48.0836,[127959936]=84.537,[127959938]=-20.8975,[127959960]=42.6943,[127959987]=40.6471,[127960320]=58.1413,[127960344]=45.3538,[127960767]=53.358,[127960791]=87.3116,[127961093]=20.3487,[127961472]=129.16,[127964160]=136.268,[127964162]=33.5742,[127964165]=66.5915,[127964166]=15.1514,[127964184]=25.8844,[127964211]=99.4266,[127964217]=55.0987,[127964235]=32.4623,[127964544]=26.2754,[127964546]=-49.8774,[127964547]=42.9691,[127964548]=42.1629,[127964549]=32.939,[127964550]=76.2445,[127964568]=31.0706,[127964569]=23.6942,[127964595]=120.664,[127964599]=108.611,[127964600]=45.3,[127964601]=13.0025,[127964602]=7.93609,[127964603]=78.0788,[127964607]=64.0839,[127964618]=17.917,[127964619]=84.0105,[127964928]=115.512,[127964929]=58.0878,[127964931]=22.1214,[127964933]=25.2971,[127964952]=46.5995,[127964979]=27.6212,[127964985]=-14.3848,[127964986]=18.5699,[127965312]=122.076,[127965314]=69.8523,[127965315]=36.4907,[127965316]=7.40921,[127965318]=17.7722,[127965323]=2.98203,[127965336]=-1.00393,[127965340]=97.5722,[127965360]=21.5203,[127965363]=107.906,[127965366]=14.3612,[127965369]=-14.1125,[127965375]=-26.4437,[127965387]=-14.5712,[127965388]=60.5498,[127965696]=43.3282,[127965697]=92.7026,[127965698]=4.44814,[127965699]=17.5498,[127965700]=97.4199,[127965701]=32.0388,[127965702]=51.1294,[127965720]=76.7609,[127965722]=-5.09888,[127965723]=-0.919243,[127965724]=22.662,[127965725]=96.1387,[127965747]=39.0865,[127965750]=8.96816,[127965751]=53.1452,[127965752]=187.435,[127965753]=108.782,[127965755]=26.7219,[127965771]=80.5704,[127965777]=15.5277,[127966080]=19.8601,[127966083]=19.7746,[127966084]=37.3809,[127966085]=131.41,[127966131]=19.8094,[127966137]=3.04958,[127966464]=94.9885,[127988364]=36.5389,[127991808]=-19.378,[127991814]=13.3339,[127991832]=18.6536,[127992192]=14.269,[127992198]=88.5903,[127992199]=59.753,[127992201]=28.6838,[127992240]=11.0557,[127992251]=19.2541,[127992583]=94.3091,[127992604]=18.7745,[127992606]=72.5047,[127992624]=10.5056,[127992630]=72.3431,[127992960]=-17.3193,[127993008]=50.2012,[127993345]=33.2145,[127993350]=151.589,[127993351]=15.8359,[127993355]=62.4627,[127993368]=26.3411,[127993392]=45.6116,[127993398]=16.1606,[127993404]=26.9015,[127993734]=94.0285,[127993754]=14.9071,[127993758]=104.763,[127993782]=73.8374,[127993786]=10.6313,[127994112]=57.3387,[127994136]=44.7235,[128020281]=96.1647,[128020298]=54.3157,[128047878]=24.7936,[128049030]=75.0413,[128074752]=20.0674,[128075136]=25.7753,[128075160]=1.78182,[128075186]=13.1817,[128075187]=42.1193,[128075571]=7.39754,[128075904]=32.8698,[128075955]=35.2274,[128075979]=16.2249,[128076288]=13.9232,[128076291]=5.5162,[128076312]=-27.7475,[128076336]=31.8354,[128076339]=-19.9194,[128076363]=4.92826,[128076672]=-10.206,[128076673]=63.1118,[128076688]=7.18528,[128076724]=15.194,[128104012]=25.8649,[128131251]=8.13222,[128131634]=9.16631,[128185347]=17.6984,[128185356]=15.6004,[128186115]=41.5306,[128186116]=36.5469,[128186496]=60.573,[128186520]=3.16482,[128186553]=-0.573738,[128186880]=39.9299,[128186883]=-12.0543,[128186884]=4.61249,[128186904]=3.95928,[128186908]=7.39856,[128186955]=-0.407628,[128186956]=-21.1942,[128187269]=14.7595,[128187327]=9.32573,[128210357]=36.4245,[128213040]=1.21469,[128213376]=26.9925,[128213808]=27.609,[128214150]=1.19316,[128214151]=1.69563,[128214534]=-0.487089,[128214539]=-0.444944,[128293248]=29.7909,[128293251]=38.2448,[128295936]=35.6058,[128295938]=53.8352,[128296011]=44.4667,[128296320]=5.17124,[128297088]=4.17763,[128297089]=-19.5876,[128297091]=4.41209,[128297092]=13.6769,[128297141]=-11.6961,[128297145]=-4.61593,[128297472]=-10.3762,[128297473]=38.9524,[128297523]=34.1114,[128297529]=-0.389594,[128297856]=-10.0155,[128297857]=85.1138,[128297861]=-0.406831,[128297905]=-1.39787,[128297913]=-0.35533,[128323608]=49.534,[128323633]=38.7577,[128323968]=74.2954,[128323971]=15.2227,[128324016]=46.9094,[128324742]=2.33969,[128325120]=24.5312,[128325122]=62.8387,[128325144]=-48.5244,[128325146]=8.81833,[128325168]=27.9625,[128325192]=11.1188,[128325504]=38.2831,[128325528]=43.7719,[128325576]=47.5504,[128406528]=51.4641,[128406540]=-4.4162,[128406541]=14.0181,[128406585]=-32.8556,[128406912]=48.2587,[128406963]=-10.273,[128406987]=54.5682,[128407296]=7.80511,[128407320]=32.8978,[128407347]=6.78883,[128407683]=20.9837,[128408064]=34.3161,[128408065]=17.2899,[128408068]=23.7256,[128408069]=42.5602,[128408088]=12.4872,[128408115]=43.4484,[128408139]=35.6274,[128408449]=52.8421,[128408452]=5.18151,[128408499]=18.3484,[128434560]=1.99047,[128434572]=58.4717,[128434573]=13.8613,[128434574]=22.0045,[128434575]=20.9773,[128434576]=11.8169,[128434596]=43.0955,[128434610]=19.6987,[128434620]=59.1918,[128434622]=29.6369,[128434625]=35.232,[128434992]=44.0651,[128435006]=15.0851,[128435328]=3.42158,[128435340]=15.5083,[128435712]=65.8553,[128435748]=19.8173,[128435763]=20.3371,[128435764]=18.3983,[128436100]=6.5658,[128436108]=16.5934,[128461824]=-7.10828,[128462208]=8.267,[128462592]=21.5717,[128463435]=-1.6115,[128463744]=28.8987,[128512518]=8.92935,[128512569]=11.5543,[128513715]=51.4795,[128517120]=50.4513,[128517121]=34.8349,[128517123]=17.5135,[128517171]=21.4174,[128517177]=17.9697,[128517183]=-12.32,[128517504]=-7.49964,[128517506]=23.6884,[128517508]=46.344,[128517528]=48.335,[128517555]=12.5921,[128517558]=1.03985,[128517561]=-24.7316,[128517578]=38.9254,[128517579]=1.57325,[128517888]=39.9219,[128517889]=47.8513,[128517890]=13.7103,[128517891]=6.05666,[128517892]=40.6344,[128517893]=24.3773,[128517912]=16.2679,[128517945]=35.925,[128517963]=58.1485,[128518272]=17.5539,[128518274]=7.73137,[128518275]=33.8522,[128518276]=14.0367,[128518328]=27.286,[128518335]=12.1038,[128518656]=33.8219,[128518657]=32.3328,[128518658]=-3.42286,[128518661]=10.2486,[128518680]=-41.3327,[128518681]=-5.51708,[128518707]=6.43836,[128518711]=-46.3389,[128518713]=4.05308,[128518730]=23.6544,[128518731]=22.1236,[128518737]=37.4944,[128519040]=86.1247,[128519041]=19.8828,[128519043]=36.3655,[128519045]=12.2506,[128519115]=18.2875,[128540544]=-1.74745,[128544768]=36.5165,[128544816]=35.6961,[128544820]=13.8263,[128545152]=91.5498,[128545158]=65.3657,[128545163]=16.7284,[128545164]=51.2792,[128545165]=8.01132,[128545167]=12.1885,[128545168]=12.084,[128545169]=23.8958,[128545200]=28.7408,[128545201]=-18.4085,[128545202]=17.1761,[128545212]=24.8853,[128545536]=34.8215,[128545542]=10.6566,[128545586]=-14.9887,[128545590]=13.9569,[128545920]=2.35073,[128546304]=43.7466,[128546310]=22.1476,[128546334]=51.462,[128546353]=22.0181,[128546356]=28.3197,[128546358]=43.074,[128546383]=57.4924,[128546718]=103.312,[128546740]=-12.5212,[128546743]=99.4697,[128546769]=41.9025,[128572800]=-14.6605,[128573184]=-1.77779,[128573241]=22.9342,[128573243]=-12.2558,[128574336]=9.70791,[128596302]=24.6437,[128601988]=79.113,[128627712]=28.3446,[128627713]=12.2947,[128627717]=16.9643,[128627718]=-40.2837,[128627719]=8.2421,[128627763]=32.597,[128627766]=-9.34296,[128627767]=-26.5696,[128627768]=-24.5422,[128627769]=-55.8526,[128627792]=45.387,[128628096]=30.9531,[128628099]=92.8629,[128628102]=-44.4215,[128628106]=-21.5227,[128628147]=30.5127,[128628153]=51.081,[128628176]=19.8069,[128628480]=78.374,[128628537]=-25.2969,[128628864]=48.8361,[128628867]=18.3521,[128628870]=-26.5614,[128628888]=48.3384,[128628890]=14.481,[128628915]=-38.228,[128628918]=-25.3072,[128628921]=23.0937,[128628940]=2.06709,[128629248]=66.7923,[128629249]=3.20326,[128629250]=19.3291,[128629251]=64.6726,[128629252]=18.0925,[128629303]=15.0878,[128629305]=7.07979,[128629632]=20.9745,[128629635]=-8.7245,[128629686]=22.7314,[128629689]=21.3148,[128651550]=19.1548,[128651568]=31.6661,[128651574]=23.2216,[128652297]=11.7389,[128655360]=1.84923,[128655408]=12.0684,[128655750]=-24.8061,[128655792]=-24.3997,[128655804]=30.4703,[128656176]=-10.7077,[128656512]=-9.33371,[128656560]=37.8444,[128656896]=8.38457,[128656945]=-16.5819,[128656950]=52.7661,[128657334]=48.7811,[128735667]=28.375,[128738354]=22.4875,[128738688]=26.0338,[128738693]=16.9338,[128739123]=21.0029,[128739456]=-4.58346,[128739457]=14.6135,[128739532]=7.95486,[128739842]=15.1258,[128739891]=26.5564,[128740224]=-35.6655,[128740225]=-9.69737,[128740227]=-9.73857,[128740275]=-26.3876,[128767500]=12.0699,[128767572]=15.5869,[128767932]=20.0931,[128849280]=20.8807,[128850048]=13.9481,[128850052]=13.6369,[128850816]=26.5236,[128960640]=-12.5336,[128960715]=-14.8453,[128987520]=21.6443,[128988676]=7.83861,[128988696]=8.59728,[128988750]=-0.413321,[129070080]=43.2434,[129070464]=30.7187,[129070467]=55.3287,[129070848]=-12.4072,[129070850]=11.5854,[129070905]=-35.5169,[129070923]=13.4052,[129071232]=-12.8769,[129071233]=5.05525,[129071616]=-9.69616,[129071617]=-17.0016,[129072000]=-11.9798,[129072003]=4.49277,[129072006]=-20.703,[129093515]=-1.12287,[129095075]=6.99787,[129097740]=27.8396,[129098124]=2.80152,[129098502]=-4.10948,[129180672]=15.4701,[129180673]=-13.2812,[129180674]=32.8891,[129180677]=17.0514,[129180753]=16.3799,[129181056]=1.47998,[129181057]=-24.6329,[129181058]=27.5587,[129181110]=-28.5788,[129181137]=10.6509,[129181825]=-7.51871,[129181878]=-12.3001,[129181881]=-21.1603,[129181905]=-15.6133,[129182208]=9.66085,[129182211]=-1.04424,[129182214]=-27.4864,[129182238]=27.6386,[129182265]=-3.46357,[129182283]=2.94098,[129182288]=3.17168,[129182289]=1.53,[129182592]=26.9941,[129182596]=11.3792,[129182673]=-26.1311,[129204102]=-1.39061,[129204510]=-0.921982,[129205257]=5.3753,[129205663]=9.07661,[129208326]=-9.45959,[129208716]=2.05812,[129208758]=13.7631,[129209142]=38.1162,[129209147]=-40.5075,[129209860]=-21.994,[129209862]=5.05072,[129209904]=14.7356,[129209913]=10.3075,[129210250]=-3.60518,[129264390]=23.1886,[129291264]=26.9174,[129291270]=25.0705,[129291288]=21.6481,[129291294]=-33.3548,[129291321]=-20.4913,[129291339]=6.05632,[129291345]=29.658,[129291648]=17.5732,[129291654]=-26.7693,[129291655]=-36.0844,[129292091]=-24.9072,[129292416]=27.4874,[129292421]=-15.9564,[129292446]=-33.6227,[129292800]=15.0792,[129292807]=-18.2315,[129292809]=-37.3394,[129292830]=-19.7269,[129293238]=-28.0959,[129319302]=-3.20379,[129319350]=18.2198,[129319374]=-11.1833,[129319686]=-47.1755,[129319710]=14.2816,[129320118]=-4.09358,[129320838]=13.3279,[129320886]=18.4433,[129393792]=28.5671,[129393794]=-3.57611,[129394176]=51.5146,[129394180]=58.8809,[129394181]=75.6283,[129395328]=80.1094,[129395333]=53.3644,[129397248]=11.7471,[129397632]=23.8819,[129397633]=108.693,[129397635]=14.3858,[129398019]=6.82915,[129398400]=56.9905,[129398784]=86.6938,[129398785]=36.5991,[129398786]=28.915,[129398787]=19.7872,[129398788]=38.8796,[129398789]=37.6376,[129398835]=20.0581,[129398859]=24.5841,[129399168]=59.698,[129399171]=5.21651,[129399552]=20.6483,[129399936]=13.0386,[129399938]=18.0915,[129399939]=0.0371049,[129403392]=184.284,[129403394]=63.5844,[129403396]=39.9229,[129403776]=60.0504,[129406464]=-32.0252,[129406488]=-27.1875,[129406848]=-95.7701,[129406850]=-42.6081,[129406853]=-83.2844,[129406872]=-23.9129,[129406899]=-20.5196,[129406923]=-24.0847,[129407232]=-97.4942,[129407616]=-98.1874,[129407618]=8.6106,[129407640]=6.38876,[129407664]=-70.1661,[129407666]=-49.9342,[129407667]=-3.14012,[129407691]=8.04272,[129408000]=-80.0928,[129408002]=-45.2139,[129408003]=22.1327,[129408004]=-82.926,[129408005]=-175.044,[129408024]=10.6604,[129408027]=24.5803,[129408050]=-59.6294,[129408051]=-60.9001,[129408053]=3.0762,[129408074]=-181.165,[129408075]=-64.0272,[129408076]=12.258,[129408384]=-10.6104,[129408386]=15.5677,[129408388]=-17.9086,[129408408]=-28.3866,[129409536]=13.1235,[129409539]=17.0629,[129411072]=24.1967,[129411096]=24.1729,[129411099]=17.1827,[129411147]=17.3214,[129411456]=79.1459,[129411457]=41.1629,[129411460]=29.2969,[129411504]=-46.4165,[129411507]=-6.09044,[129411531]=17.0572,[129411532]=-4.12315,[129411840]=31.296,[129411845]=10.7555,[129411915]=10.258,[129412224]=-16.1108,[129412225]=14.9822,[129412227]=28.0241,[129412229]=1.18915,[129412248]=-54.5486,[129412249]=-3.66809,[129412272]=-6.33948,[129412275]=-20.0465,[129412277]=-0.412029,[129412298]=-5.51135,[129412299]=-28.171,[129412300]=34.8201,[129412608]=-18.8311,[129412609]=-57.9123,[129412610]=8.56659,[129412611]=-23.0365,[129412612]=47.0362,[129412613]=-12.3053,[129412632]=-42.6143,[129412633]=-36.798,[129412635]=-22.0427,[129412656]=-46.1676,[129412657]=14.8403,[129412658]=-88.6284,[129412659]=-43.2844,[129412682]=-79.9376,[129412683]=30.8598,[129412684]=-23.6737,[129412992]=42.0423,[129412993]=11.293,[129412994]=42.2134,[129412995]=21.5898,[129412996]=31.5808,[129412997]=20.0301,[129413016]=22.3141,[129413043]=-7.53599,[129413068]=11.5594,[129413376]=22.8854,[129413379]=7.93653,[129413760]=-8.66536,[129413761]=-13.7582,[129413764]=0.37115,[129413765]=5.93268,[129413784]=13.5669,[129413788]=28.4808,[129413834]=-2.22842,[129413835]=-1.00408,[129414144]=25.24,[129415680]=6.1012,[129415731]=17.511,[129415755]=-4.91222,[129416064]=-17.8766,[129416065]=-17.6739,[129416066]=-5.90374,[129416067]=-19.0817,[129416068]=23.6759,[129416088]=10.2017,[129416089]=0.137259,[129416114]=-4.45371,[129416115]=18.7094,[129416138]=4.47804,[129416139]=-8.22127,[129416140]=-10.0351,[129416448]=40.1302,[129416499]=13.1843,[129416523]=11.9048,[129416832]=-2.88209,[129416834]=2.84816,[129416837]=21.6582,[129416856]=-56.3298,[129416857]=-36.8273,[129416858]=-25.572,[129416883]=-16.12,[129416908]=12.935,[129417216]=-5.91915,[129417217]=-7.46231,[129417218]=3.30178,[129417219]=5.08279,[129417220]=-1.30523,[129417221]=-18.3409,[129417240]=-21.7777,[129417241]=-38.119,[129417242]=8.5875,[129417243]=-2.6474,[129417264]=-9.10386,[129417265]=-16.6816,[129417266]=20.0958,[129417267]=-55.3387,[129417269]=3.17827,[129417290]=-43.5486,[129417291]=1.45113,[129417292]=4.24361,[129417600]=44.8205,[129417601]=6.45428,[129417604]=20.2562,[129417650]=-8.17316,[129417675]=10.817,[129418752]=1.67002,[129434496]=-93.921,[129435648]=-5.85002,[129435649]=-241.185,[129435650]=-20.4134,[129435672]=-7.65545,[129435673]=-8.58541,[129435674]=-41.9512,[129435696]=-180.801,[129435700]=14.0792,[129436032]=-138.973,[129438722]=-12.4087,[129439104]=31.1208,[129439128]=-59.6687,[129439129]=14.0911,[129439152]=-26.6461,[129439872]=-62.2175,[129439874]=-1.82972,[129439921]=1.43626,[129440256]=-76.5284,[129440257]=33.7385,[129440259]=-39.3385,[129440261]=-33.6314,[129440285]=-34.1379,[129440304]=-9.62234,[129440305]=-9.37054,[129440307]=-11.8161,[129440309]=-37.5761,[129440330]=-17.2429,[129440331]=-49.9899,[129440640]=0.739184,[129440641]=34.4535,[129441024]=22.0116,[129441029]=22.0116,[129441096]=13.4022,[129441410]=-5.51868,[129443712]=12.6598,[129443715]=13.1605,[129443784]=16.6094,[129444480]=24.2657,[129444528]=-38.7061,[129444864]=-5.08383,[129444868]=-16.2328,[129444912]=24.8962,[129444937]=-38.9704,[129444940]=4.10118,[129445248]=16.2911,[129445249]=12.5868,[129445296]=21.597,[129454464]=79.4454,[129461763]=-14.7499,[129462912]=-45.715,[129462987]=4.24757,[129463296]=32.3725,[129463320]=-3.666,[129463348]=-5.26985,[129463371]=-13.5489,[129463680]=-20.9114,[129463682]=-55.3981,[129463707]=17.5113,[129463731]=17.798,[129463754]=-47.5719,[129463755]=-16.2636,[129466371]=8.71861,[129466752]=37.4023,[129467136]=23.268,[129467211]=-5.11605,[129467930]=31.6631,[129468288]=13.2301,[129468293]=-8.18287,[129468339]=1.88025,[129469056]=17.2114,[129469440]=2.54101,[129469491]=3.38037,[129472563]=-4.72752,[129472896]=-2.80532,[129472897]=10.0588,[129491328]=33.2061,[129495936]=12.1807,[129504384]=50.8505,[129504386]=13.6124,[129504388]=26.2878,[129504435]=21.3726,[129504768]=116.121,[129504772]=37.6424,[129504843]=100.998,[129505152]=50.409,[129505920]=57.3139,[129507840]=22.1616,[129507842]=35.3885,[129507843]=17.6708,[129508224]=86.2319,[129508992]=122.439,[129508993]=70.1114,[129509016]=48.7259,[129509067]=82.5599,[129509376]=114.138,[129509377]=33.0132,[129509378]=31.208,[129509379]=22.7041,[129509380]=91.5746,[129509381]=17.6527,[129509400]=72.2805,[129509424]=46.8553,[129509427]=97.054,[129509428]=97.3795,[129509451]=64.6704,[129509760]=51.9992,[129510146]=26.7855,[129510528]=42.9381,[129513600]=88.3249,[129513603]=18.7852,[129513605]=44.8898,[129513984]=139.841,[129513987]=9.23752,[129514010]=22.7932,[129514035]=24.2027,[129514059]=60.7082,[129517440]=85.1962,[129517445]=-32.2257,[129518208]=39.8171,[129518210]=-41.9627,[129518211]=6.31829,[129518232]=17.9833,[129518259]=-65.0409,[129518284]=-53.9114,[129518592]=-74.4468,[129518594]=42.5766,[129518595]=-157.891,[129518596]=-47.8373,[129518597]=-133.025,[129518616]=-8.48279,[129518620]=-481.133,[129518640]=6.72471,[129518643]=-35.173,[129518644]=-101.702,[129518667]=35.9165,[129518976]=-39.6409,[129520128]=19.0698,[129520133]=16.4023,[129520152]=16.9205,[129521664]=35.2209,[129521715]=14.0142,[129522048]=92.0745,[129522049]=21.7713,[129522053]=95.406,[129522072]=92.2438,[129522096]=12.3592,[129522099]=14.9225,[129522123]=24.1142,[129522436]=26.088,[129522437]=32.4286,[129522816]=-57.6868,[129522817]=-4.53643,[129522819]=-3.50738,[129522820]=-21.2301,[129522821]=-45.9757,[129522840]=13.914,[129522844]=-78.9628,[129522864]=2.20658,[129522869]=0.957656,[129523200]=76.8479,[129523201]=46.2186,[129523202]=83.1077,[129523203]=26.9647,[129523204]=-23.3781,[129523205]=67.8327,[129523224]=19.2899,[129523225]=96.252,[129523227]=14.4569,[129523228]=-14.0216,[129523248]=22.5112,[129523249]=12.2864,[129523251]=17.6776,[129523252]=-3.27018,[129523253]=19.9032,[129523274]=19.787,[129523275]=2.0408,[129523276]=39.1585,[129523584]=98.1334,[129523586]=8.4185,[129523588]=11.8657,[129523632]=50.8869,[129523635]=-19.0479,[129523659]=11.8857,[129523969]=51.5342,[129523973]=9.06553,[129524019]=-0.126389,[129524352]=160.752,[129524353]=22.5655,[129524354]=3.72509,[129524355]=-2.89771,[129524356]=18.48,[129524376]=-16.3859,[129524377]=28.3742,[129524381]=12.3732,[129524400]=-29.3595,[129524403]=-11.5283,[129524426]=7.02851,[129524736]=24.9464,[129524740]=2.48874,[129524811]=15.4463,[129526272]=21.506,[129526273]=-10.0068,[129526276]=-6.65334,[129526298]=-4.01683,[129526323]=-9.30569,[129526347]=-5.59526,[129526656]=18.8685,[129526657]=-17.058,[129526658]=43.5833,[129526659]=-7.14212,[129526660]=18.309,[129526680]=24.9088,[129526685]=0.604795,[129526707]=-13.372,[129526732]=-8.35386,[129527041]=6.52634,[129527044]=37.5064,[129527045]=17.5575,[129527424]=-13.0525,[129527425]=-20.7961,[129527426]=4.44799,[129527427]=10.0889,[129527428]=10.121,[129527429]=36.7072,[129527448]=-16.0331,[129527449]=33.4927,[129527473]=-7.09106,[129527475]=-26.8661,[129527498]=-29.7741,[129527499]=-15.2611,[129527808]=43.9745,[129527809]=11.5466,[129527810]=57.0265,[129527811]=20.9509,[129527812]=22.6891,[129527813]=41.1225,[129527832]=26.151,[129527835]=15.5277,[129527856]=14.2422,[129527858]=36.749,[129527859]=-14.2445,[129527861]=11.7749,[129527883]=5.43114,[129527884]=-1.04551,[129528192]=52.8519,[129528194]=11.825,[129528195]=7.21897,[129528196]=9.27468,[129528197]=16.8885,[129528241]=12.0694,[129528243]=-1.06645,[129528266]=-9.1437,[129528267]=25.9245,[129528576]=-8.60645,[129529011]=-2.06154,[129529035]=1.05258,[129545904]=12.9405,[129546240]=-230.413,[129546244]=-9.82197,[129546245]=-15.396,[129546288]=21.5407,[129546626]=35.637,[129547392]=28.2788,[129549696]=-13.9387,[129549698]=27.9004,[129549744]=22.3469,[129549749]=21.5086,[129549768]=19.2539,[129550464]=-25.9711,[129550491]=-4.89712,[129550512]=27.2494,[129550516]=-43.4901,[129550848]=10.2153,[129550853]=21.9243,[129550872]=3.84556,[129550896]=6.67918,[129550923]=21.4928,[129554304]=1.42816,[129554352]=14.3445,[129554688]=16.9575,[129555076]=10.0388,[129555096]=17.983,[129555144]=-12.446,[129555456]=2.12457,[129555460]=10.1951,[129555461]=55.1815,[129555480]=10.4515,[129560450]=10.732,[129565131]=74.2493,[129577728]=22.3805,[129578883]=21.6934,[129582336]=10.6927,[129582387]=5.48537,[129583490]=20.5432,[129583491]=2.41003,[129583492]=8.459,[129583493]=14.0859,[129583539]=12.7964,[129614976]=34.4473,[129614978]=15.4397,[129614980]=22.325,[129615362]=13.8392,[129615363]=55.9162,[129615364]=38.1324,[129615365]=4.91966,[129615744]=-1.96813,[129616128]=-7.20759,[129616130]=-7.53058,[129616133]=-4.45023,[129618432]=20.8839,[129618436]=16.2256,[129618816]=77.4195,[129618819]=43.762,[129618820]=13.1944,[129619200]=13.3664,[129619584]=119.224,[129619587]=70.7162,[129619588]=39.8883,[129619589]=27.6791,[129619968]=146.418,[129619969]=55.3141,[129619970]=54.6218,[129619971]=71.8446,[129619972]=95.6196,[129619973]=69.6751,[129620352]=43.1821,[129620353]=47.0102,[129620355]=86.6353,[129620357]=37.6478,[129620736]=12.7073,[129620739]=2.40374,[129621120]=70.7556,[129621125]=39.9975,[129621504]=10.7042,[129623425]=69.3691,[129624192]=103.206,[129624194]=8.19132,[129624576]=194.771,[129624577]=97.0933,[129624579]=30.0743,[129624581]=36.0862,[129624960]=87.3788,[129628032]=78.6195,[129628800]=-30.4109,[129628802]=55.5112,[129629184]=52.4486,[129629188]=-205.868,[129629189]=-196.275,[129629208]=33.6155,[129632256]=46.4259,[129632640]=-8.20204,[129632641]=98.9529,[129632642]=57.2963,[129632643]=-37.3106,[129632645]=39.8247,[129633409]=-8.09802,[129633410]=13.9314,[129633412]=30.9504,[129633432]=-16.4356,[129633433]=-27.0132,[129633437]=-6.03205,[129633459]=-21.7444,[129633792]=65.4262,[129633793]=26.6407,[129633794]=36.0127,[129633795]=-20.0717,[129633796]=-6.87739,[129633797]=16.8156,[129633816]=-9.04042,[129633820]=22.3893,[129634176]=37.1032,[129634177]=23.91,[129634178]=35.816,[129634560]=154.504,[129634562]=20.8455,[129634564]=31.9543,[129634565]=4.28731,[129634584]=15.6827,[129634944]=65.0325,[129634948]=7.33824,[129634968]=-6.5789,[129634995]=0.491097,[129636864]=-12.1328,[129636865]=14.7099,[129636888]=15.5451,[129637248]=63.5346,[129637250]=-23.651,[129637251]=10.932,[129637253]=13.1034,[129638016]=-4.09557,[129638017]=-47.2133,[129638019]=-18.302,[129638020]=14.0645,[129638021]=-9.81902,[129638040]=-11.2375,[129638067]=-23.6623,[129638400]=52.7063,[129638401]=24.1957,[129638402]=-19.2646,[129638403]=26.251,[129638404]=26.3932,[129638405]=39.5063,[129638424]=2.45512,[129638427]=-24.0259,[129638451]=-3.29177,[129638475]=13.7359,[129638784]=38.387,[129638785]=-16.0626,[129638789]=13.8038,[129638808]=2.52747,[129659905]=16.4391,[129661445]=35.6447,[129661464]=-51.0721,[129664512]=-22.4564,[129665664]=7.70843,[129666072]=13.9715,[129692928]=10.9258,[129694080]=11.2468,[129694085]=16.1166,[129724416]=76.429,[129725955]=71.0271,[129726336]=33.7009,[129729408]=48.9768,[129729792]=44.6014,[129729796]=24.9136,[129730176]=79.8194,[129730178]=20.9936,[129730179]=27.9022,[129730180]=36.5441,[129730560]=79.5106,[129730561]=113.38,[129730564]=31.8512,[129730565]=155.605,[129730945]=46.855,[129731328]=19.6695,[129733632]=52.7099,[129733656]=35.8576,[129735168]=161.376,[129735169]=48.409,[129735171]=30.675,[129735172]=25.48,[129738240]=-176.557,[129738624]=31.9205,[129738675]=-53.0859,[129738699]=-132.553,[129739008]=-99.5364,[129739011]=-31.7645,[129739083]=-39.9516,[129739392]=-12.8945,[129739394]=-39.7434,[129739395]=-4.09423,[129739397]=-122.855,[129739443]=50.2133,[129739467]=-81.7288,[129739776]=39.441,[129739778]=-91.842,[129739779]=-47.6746,[129739780]=-61.3954,[129739781]=-3.95079,[129739800]=-50.6126,[129739803]=-40.4899,[129739824]=-39.0264,[129739827]=-47.0562,[129739828]=-0.292545,[129739850]=15.7119,[129739851]=-91.169,[129740160]=-39.3665,[129740162]=-2.98878,[129740163]=14.2265,[129740165]=-11.1766,[129740184]=-25.616,[129740235]=-53.0927,[129741363]=10.2676,[129742848]=-42.9045,[129742899]=8.23764,[129743232]=36.4131,[129743235]=-5.85017,[129743237]=-40.7533,[129743256]=-44.5145,[129743281]=37.9551,[129743285]=-54.5618,[129743307]=-5.13676,[129743308]=-11.4434,[129743616]=1.36322,[129743617]=25.8235,[129743620]=5.78018,[129743667]=13.8056,[129744000]=-7.86836,[129744001]=49.8279,[129744002]=4.66034,[129744004]=-14.9994,[129744024]=-17.5631,[129744025]=10.7505,[129744050]=17.1596,[129744052]=-36.4994,[129744075]=33.3414,[129744384]=-7.06421,[129744385]=-20.5147,[129744386]=-3.7563,[129744387]=-17.8772,[129744388]=0.864601,[129744389]=-4.39356,[129744408]=-13.6336,[129744409]=118.371,[129744412]=-11.196,[129744432]=-45.7976,[129744433]=-75.7922,[129744434]=-17.2191,[129744435]=-30.7069,[129744436]=30.0217,[129744458]=-28.6976,[129744459]=-81.8933,[129744460]=-15.5994,[129744768]=41.1572,[129744769]=13.681,[129744771]=-2.05586,[129744772]=-18.384,[129744773]=20.3165,[129744792]=0.10194,[129744818]=45.0822,[129744842]=-6.47873,[129744843]=-50.9924,[129745152]=-12.9778,[129745153]=11.4458,[129745156]=8.54903,[129745227]=-7.39977,[129745536]=-46.3078,[129745538]=4.44351,[129745539]=1.71211,[129745540]=-1.97114,[129745920]=56.0223,[129745923]=17.3594,[129745924]=5.21383,[129747456]=-12.2258,[129747460]=12.2624,[129747507]=-16.0848,[129747840]=-2.06425,[129747841]=-57.1878,[129747845]=20.5229,[129747864]=-8.7624,[129747891]=-15.0372,[129747914]=-10.5146,[129747915]=-17.5962,[129747916]=-38.6156,[129748224]=24.1821,[129748608]=-21.5085,[129748610]=-3.83904,[129748612]=-40.0372,[129748613]=7.75202,[129748632]=-21.3497,[129748633]=7.22698,[129748659]=14.402,[129748682]=-0.295281,[129748683]=-27.1131,[129748992]=-31.3868,[129748993]=18.8964,[129748994]=-41.9292,[129748995]=-1.25612,[129748996]=-23.3075,[129748997]=6.34097,[129749016]=9.90504,[129749040]=1.26506,[129749042]=3.11488,[129749045]=15.1924,[129749066]=-22.3642,[129749067]=-11.8473,[129749068]=12.3569,[129749376]=31.0327,[129749377]=-4.21285,[129749378]=12.6269,[129749379]=5.57196,[129749381]=-23.4822,[129749764]=1.4571,[129750144]=2.15232,[129750145]=10.6163,[129750146]=0.699798,[129750195]=0.355036,[129766320]=-125.015,[129766344]=-6.01803,[129767040]=42.1007,[129767065]=12.5978,[129767088]=37.5563,[129767424]=22.8491,[129767450]=-26.944,[129767453]=-0.298973,[129767472]=44.1232,[129767473]=-7.39971,[129767476]=18.2393,[129767880]=20.7625,[129770496]=22.7052,[129770880]=-24.6537,[129770881]=66.0649,[129771648]=-102.318,[129771649]=13.8741,[129771672]=-51.121,[129771674]=16.0949,[129771676]=11.6206,[129771696]=-1.98823,[129771697]=6.32258,[129772032]=47.0327,[129772035]=-14.7915,[129772036]=15.3931,[129772056]=-5.70224,[129772057]=-4.49973,[129772058]=-107.547,[129772059]=-1.26176,[129772080]=13.4839,[129772104]=17.4305,[129772416]=53.2969,[129772421]=19.9603,[129772488]=-42.479,[129772800]=15.8887,[129772804]=17.4302,[129772848]=19.8801,[129773184]=35.4428,[129773568]=39.6938,[129775920]=-0.689158,[129776256]=-5.91711,[129776304]=-9.71354,[129776640]=-55.1879,[129776641]=37.8972,[129776664]=28.0679,[129776667]=-7.3677,[129776688]=17.1252,[129776712]=5.87778,[129777096]=3.41352,[129779712]=55.2111,[129798912]=11.8387,[129798936]=-3.97177,[129799680]=18.2914,[129799731]=-8.84669,[129800064]=37.5744,[129800067]=23.0712,[129800117]=20.776,[129800139]=41.3658,[129800448]=3.71602,[129801216]=-1.24694,[129801219]=4.68878,[129803136]=-12.3003,[129803520]=12.3971,[129803595]=-0.59868,[129804672]=34.9054,[129804676]=19.9587,[129804677]=2.7167,[129826560]=16.9294,[129826608]=2.14175,[129835008]=55.3547,[129835032]=60.7852,[129836160]=49.8383,[129836162]=21.2333,[129836210]=2.17574,[129836544]=89.3838,[129836547]=2.74174,[129836548]=22.9773,[129836549]=64.0646,[129836594]=21.6211,[129836595]=23.3234,[129836619]=18.1215,[129836928]=16.7144,[129840000]=54.6101,[129840002]=31.7535,[129840051]=8.3296,[129840408]=32.3869,[129840768]=52.882,[129840770]=8.62435,[129840771]=45.7307,[129840773]=46.0947,[129841152]=135.487,[129841153]=58.6794,[129841156]=29.1069,[129841176]=120.001,[129841203]=135.769,[129841204]=34.6583,[129841227]=75.9821,[129841536]=60.7682,[129841920]=19.8632,[129842306]=58.7434,[129842307]=18.9608,[129844224]=7.51214,[129844608]=25.6578,[129845376]=29.4519,[129845760]=153.973,[129845761]=36.4208,[129845765]=62.4233,[129845835]=40.0495,[129846144]=70.5749,[129848832]=78.6431,[129848856]=32.5449,[129849216]=-45.4477,[129849267]=-27.2697,[129849984]=15.0858,[129849987]=-3.32979,[129849989]=38.5504,[129850008]=-6.04267,[129850035]=21.9167,[129850368]=33.0007,[129850370]=62.1951,[129850371]=35.203,[129850373]=-12.2251,[129850392]=-84.9447,[129850396]=-64.6093,[129850416]=-6.5138,[129850419]=-24.3342,[129850442]=-20.9163,[129850443]=-72.525,[129850752]=0.742747,[129850803]=66.9705,[129853491]=6.72705,[129853824]=33.3403,[129853825]=3.49224,[129853848]=-13.2841,[129853850]=-4.76938,[129853875]=18.2995,[129854208]=17.1175,[129854209]=22.0377,[129854212]=-22.2753,[129854213]=-16.793,[129854232]=25.6239,[129854593]=38.4501,[129854616]=-12.9779,[129854643]=-15.2323,[129854666]=-6.73016,[129854668]=-1.83856,[129854976]=44.4201,[129854977]=25.0701,[129854978]=-4.44665,[129854979]=31.5998,[129854980]=-5.60033,[129854981]=53.1044,[129855000]=64.1137,[129855005]=32.3801,[129855024]=66.9787,[129855025]=15.2656,[129855027]=-26.9623,[129855029]=38.5275,[129855050]=43.1872,[129855051]=1.57909,[129855052]=-9.85795,[129855360]=73.5733,[129855363]=-2.9882,[129855365]=8.52788,[129855384]=1.21606,[129855385]=29.9673,[129855411]=19.9489,[129855434]=10.6882,[129855435]=-25.4743,[129855744]=24.1701,[129856132]=43.064,[129856179]=6.21763,[129856180]=-2.32601,[129856203]=56.6205,[129856512]=95.8673,[129856587]=-17.4848,[129858048]=6.915,[129858072]=-8.7884,[129858099]=-41.9995,[129858123]=-45.3824,[129858432]=-15.98,[129858433]=0.359177,[129858435]=-26.1282,[129858456]=19.9567,[129858480]=18.3002,[129858483]=-8.17643,[129858507]=-5.88347,[129858816]=30.2157,[129858818]=17.8401,[129858819]=3.67385,[129858844]=9.48113,[129858867]=4.06071,[129859200]=-40.6115,[129859201]=24.7942,[129859202]=8.57785,[129859203]=1.28553,[129859204]=-29.8822,[129859224]=-24.0092,[129859225]=-0.670053,[129859226]=-37.6187,[129859248]=-3.59081,[129859249]=14.2237,[129859250]=-2.17887,[129859251]=-7.26544,[129859253]=-12.7507,[129859275]=-48.2848,[129859276]=5.55722,[129859584]=17.4405,[129859585]=12.0487,[129859586]=15.5895,[129859587]=15.4435,[129859608]=40.6614,[129859612]=-1.37893,[129859632]=-8.06763,[129859633]=12.1197,[129859634]=43.2344,[129859635]=-5.31115,[129859637]=15.3812,[129859658]=11.1157,[129859659]=-9.3924,[129859660]=11.5306,[129859968]=44.8866,[129859992]=-37.4177,[129860019]=-2.12787,[129861120]=26.5332,[129861171]=10.62,[129877680]=21.5191,[129878019]=25.1306,[129878020]=-45.6359,[129878021]=39.1504,[129879600]=10.0458,[129881160]=17.8818,[129881472]=-6.38998,[129881477]=-11.8102,[129881520]=13.1394,[129882240]=-4.24072,[129882243]=12.4727,[129882288]=-5.09732,[129882290]=36.7,[129882624]=40.8299,[129882672]=37.5004,[129882696]=90.562,[129883008]=19.5285,[129883032]=-2.7117,[129886080]=0.463397,[129886848]=-20.6698,[129886849]=-11.1948,[129886872]=-10.2714,[129886874]=-12.84,[129886920]=-4.39007,[129887232]=-66.4687,[129887233]=43.5469,[129887280]=38.0091,[129887304]=26.1749,[129887305]=19.8066,[129887309]=18.6356,[129896834]=43.2064,[129897984]=24.3743,[129909579]=17.8832,[129910656]=9.83845,[129910704]=14.9675,[129914112]=14.6189,[129914163]=12.1088,[129914187]=10.8946,[129915264]=-1.71695,[129915267]=24.328,[129915315]=9.20464,[129915339]=21.1774,[129916416]=13.6971,[129945984]=111.509,[129946752]=71.485,[129946754]=49.5803,[129946757]=26.4733,[129947136]=47.5011,[129947138]=73.0958,[129947140]=21.0179,[129947141]=3.981,[129947520]=47.1694,[129947523]=24.9941,[129947524]=19.0812,[129950592]=132.176,[129950976]=40.048,[129950977]=29.201,[129951360]=68.8042,[129951361]=32.2082,[129951362]=22.1194,[129951363]=22.662,[129951364]=16.239,[129951365]=37.4156,[129951384]=50.7036,[129951434]=30.3671,[129951435]=23.6923,[129951744]=73.2378,[129951745]=88.4076,[129951746]=43.0256,[129951747]=63.304,[129951748]=64.3838,[129951749]=17.2214,[129951819]=29.8636,[129952128]=87.3868,[129952131]=8.89364,[129952133]=9.31011,[129952512]=72.6771,[129952517]=15.2795,[129952896]=103.392,[129953282]=24.6484,[129955200]=73.7157,[129955968]=39.087,[129956352]=156.588,[129960576]=36.803,[129960579]=21.0072,[129960580]=-63.366,[129960960]=-35.7,[129960962]=-46.9123,[129960963]=18.5965,[129960964]=-13.5799,[129964416]=59.5456,[129964421]=7.07864,[129964800]=26.8266,[129965184]=-16.9933,[129965185]=52.3986,[129965188]=-45.3913,[129965208]=-4.67352,[129965209]=-13.2313,[129965210]=-8.94731,[129965568]=42.9305,[129965569]=29.0643,[129965570]=82.2757,[129965571]=9.11656,[129965573]=-50.3439,[129965952]=18.9188,[129966336]=-14.2921,[129966337]=22.4946,[129966339]=8.70744,[129966341]=3.63749,[129966720]=22.0448,[129966770]=40.7771,[129966771]=132.173,[129966773]=18.8841,[129967104]=29.2042,[129968640]=-43.7653,[129968641]=-21.2463,[129969024]=27.369,[129969029]=0.112611,[129969792]=-13.6473,[129969793]=2.43487,[129969794]=-32.8714,[129969843]=-33.0792,[129970176]=54.5447,[129970178]=25.7567,[129970179]=24.9152,[129970180]=19.9968,[129970181]=-18.3113,[129970226]=3.38256,[129970252]=29.2639,[129970560]=-4.99428,[129970634]=3.081,[129988224]=40.1321,[129992880]=23.3109,[129992904]=-17.5601,[129993984]=28.0503,[129996288]=-27.3405,[129997440]=-0.787108,[129997824]=25.8195,[129997829]=16.1762,[129997896]=9.41009,[130007424]=18.1734,[130057344]=9.57269,[130057728]=6.48316,[130058880]=45.473,[130061184]=25.3118,[130061952]=22.1139,[130062336]=89.8403,[130062337]=16.3141,[130062339]=36.7604,[130062341]=17.9992,[130062720]=16.2303,[130063104]=0.121655,[130063488]=10.1342,[130063492]=15.9019,[130063872]=13.9254,[130065408]=2.992,[130070400]=-18.8021,[130070451]=0.533942,[130071169]=-657.123,[130071193]=-55.5962,[130071216]=-41.5491,[130071219]=6.66437,[130071220]=-15.2949,[130071243]=-766.687,[130071552]=-23.9149,[130071553]=49.3953,[130071556]=-97.4846,[130071557]=-44.4687,[130071577]=-6.02477,[130071603]=-72.1198,[130071936]=-102.002,[130071937]=22.5389,[130074624]=9.98738,[130074653]=6.75111,[130074699]=22.3519,[130075008]=30.0229,[130075035]=10.5041,[130075059]=-6.333,[130075060]=-34.766,[130075083]=-24.9571,[130075392]=36.8188,[130075467]=8.18762,[130075776]=-22.1276,[130075777]=-11.6174,[130075778]=15.2929,[130075779]=29.0307,[130075800]=-41.9208,[130075827]=-49.9707,[130075828]=21.467,[130075850]=-48.1345,[130075851]=-99.349,[130076160]=-1.58203,[130076161]=-3.7082,[130076163]=29.883,[130076164]=1.32886,[130076165]=0.119045,[130076189]=18.5195,[130076211]=-17.1643,[130076234]=21.4876,[130076544]=31.1938,[130076545]=17.2759,[130076546]=3.46686,[130076595]=23.4119,[130076928]=-1.26404,[130077312]=6.91248,[130077313]=-4.77267,[130079232]=34.5533,[130079280]=5.02984,[130079283]=-6.63489,[130079616]=23.3333,[130079617]=-30.0957,[130079640]=9.65465,[130079641]=0.0536436,[130079691]=12.2944,[130080000]=-24.0468,[130080001]=3.19979,[130080051]=15.255,[130080384]=-7.3476,[130080385]=-3.84708,[130080386]=-36.1779,[130080387]=14.5327,[130080388]=15.7988,[130080389]=24.2178,[130080408]=-70.3532,[130080432]=1.22681,[130080435]=-13.4083,[130080459]=-12.115,[130080768]=2.26388,[130080769]=7.08057,[130080770]=-4.05393,[130080771]=28.8807,[130080773]=-0.769434,[130080792]=-23.2113,[130080793]=-16.1825,[130080816]=5.37613,[130080817]=2.76131,[130080819]=-20.4162,[130080843]=6.88872,[130081152]=4.4698,[130081153]=13.1403,[130081156]=42.1698,[130081227]=5.32512,[130098816]=-28.7581,[130098817]=-93.3808,[130098818]=-79.4825,[130098864]=9.71716,[130099200]=-38.0715,[130099224]=14.0781,[130099251]=-23.6924,[130099272]=11.1026,[130100740]=21.981,[130102320]=-26.2059,[130103043]=12.3365,[130103427]=-52.2688,[130103472]=0.85224,[130103477]=-132.296,[130103808]=-7.96991,[130103809]=22.5775,[130103810]=-25.601,[130103856]=-17.8023,[130104192]=-13.6643,[130108032]=6.00601,[130108080]=-52.9075,[130108416]=-24.7112,[130108440]=-3.23941,[130113408]=9.70977,[130116864]=18.6688,[130127232]=-62.1886,[130127233]=13.5831,[130131077]=17.2761,[130131842]=-121.29,[130135680]=19.4687,[130136064]=7.00214,[130167936]=39.9592,[130168320]=24.4161,[130169472]=38.6165,[130171776]=69.5998,[130172544]=104.904,[130172547]=63.2242,[130172928]=108.434,[130172931]=14.9763,[130173312]=15.0631,[130176386]=57.0881,[130177152]=68.588,[130177536]=35.9649,[130180992]=4.31724,[130181760]=-323.674,[130181761]=-30.6074,[130181763]=-132.166,[130181788]=-55.8675,[130181811]=-365.075,[130181835]=-136.114,[130182144]=-68.3087,[130182145]=-2.75543,[130182146]=41.6175,[130182147]=3.0658,[130182148]=-14.7685,[130182149]=-2.13197,[130182171]=-31.4161,[130182196]=6.60558,[130182528]=5.91944,[130185216]=-14.964,[130185217]=-8.35401,[130185218]=1.53957,[130185267]=-31.4257,[130185600]=29.3265,[130185624]=20.499,[130185651]=16.9438,[130185675]=20.7115,[130185984]=33.4104,[130186368]=-38.6251,[130186369]=18.7739,[130186370]=-84.4794,[130186371]=-1.50553,[130186373]=12.1494,[130186392]=10.7116,[130186416]=8.31433,[130186419]=-91.1014,[130186443]=-11.4301,[130186752]=43.5008,[130186753]=30.2029,[130186755]=6.73212,[130186756]=10.7593,[130186778]=56.5891,[130186779]=-4.44183,[130186800]=1.00062,[130186803]=-6.98587,[130186826]=-5.72841,[130186827]=-33.2183,[130187138]=22.6133,[130187139]=4.1593,[130187520]=26.274,[130187524]=-39.9058,[130187569]=-2.77018,[130187904]=2.30399,[130189824]=3.95332,[130189848]=-56.041,[130189899]=-0.793213,[130190208]=26.7222,[130190210]=15.6263,[130190213]=3.50542,[130190283]=-36.6528,[130190593]=7.624,[130190595]=5.83649,[130190976]=-9.95343,[130190977]=4.64136,[130190978]=-55.6572,[130190980]=-39.73,[130190981]=-10.3571,[130191027]=-31.4488,[130191050]=8.67257,[130191051]=-7.11772,[130191360]=-24.2527,[130191361]=7.42944,[130191362]=-1.05876,[130191363]=3.82701,[130191364]=11.4652,[130191384]=-1.90647,[130191385]=12.0268,[130191386]=-33.7711,[130191388]=-16.078,[130191413]=-16.8446,[130191434]=-6.40022,[130191435]=-21.6438,[130191744]=42.5314,[130191746]=-6.23362,[130191747]=16.0963,[130191748]=1.69486,[130191749]=18.8138,[130209408]=4.66307,[130209411]=3.56064,[130209456]=-38.1707,[130209792]=-0.914677,[130209794]=18.1235,[130209816]=-0.806676,[130212864]=-19.7831,[130214016]=-37.9637,[130214017]=-17.2037,[130214018]=-1.57344,[130214043]=-21.5345,[130214064]=7.93309,[130214400]=17.636,[130214448]=-9.17599,[130214813]=8.63235,[130214832]=-34.6685,[130217856]=-0.520532,[130218626]=20.9596,[130218648]=-41.9086,[130218672]=-44.4632,[130219008]=2.9009,[130227456]=5.88925,[130242436]=16.96,[130245888]=12.4249,[130247041]=8.19654,[130278528]=71.7418,[130278530]=49.7021,[130278912]=37.5188,[130279299]=15.0924,[130281984]=29.4918,[130281988]=6.52939,[130282368]=57.4108,[130282752]=57.1457,[130283136]=94.129,[130283139]=59.8759,[130283141]=29.9852,[130283520]=119.563,[130283904]=89.2888,[130287744]=67.7703,[130287746]=22.3765,[130288128]=62.2511,[130288512]=23.8882,[130288514]=30.6894,[130291971]=-19.4978,[130292352]=-2.49583,[130292353]=-3.32603,[130292376]=-41.8351,[130292428]=-76.739,[130295808]=-14.592,[130296192]=10.2809,[130296960]=-55.8585,[130296961]=27.3812,[130296963]=-34.7751,[130296984]=-68.2984,[130297011]=0.79072,[130297035]=-19.6496,[130297344]=-23.8844,[130297345]=5.18359,[130297346]=-31.2412,[130297348]=-11.1292,[130297368]=-3.09289,[130297369]=-31.561,[130297370]=-75.2583,[130297418]=-2.66095,[130297419]=-54.9912,[130298112]=14.7916,[130300416]=27.376,[130300418]=20.3796,[130300419]=11.3794,[130300421]=20.1028,[130300800]=12.0907,[130300801]=21.9268,[130301184]=9.79412,[130301568]=10.5147,[130301569]=-44.1788,[130301573]=-11.3013,[130301619]=3.46347,[130301642]=-33.6901,[130301643]=-68.886,[130301644]=-33.0427,[130301952]=-9.47598,[130301953]=-3.38005,[130301954]=-26.7051,[130301955]=4.16503,[130301956]=19.5571,[130301976]=-25.0807,[130302027]=0.291451,[130302336]=22.6607,[130323456]=-51.1357,[130323841]=28.9856,[130324608]=31.8125,[130324632]=-55.413,[130324992]=5.07565,[130325066]=-76.7328,[130329240]=-39.8178,[130356480]=5.92746,[130356484]=-10.6795,[130357634]=17.9968,[130389195]=18.6498,[130389504]=21.9589,[130389506]=-7.02623,[130389508]=12.0691,[130392960]=56.2732,[130393728]=10.3513,[130394112]=99.3322,[130394496]=95.6586,[130394881]=9.18931,[130398336]=38.3222,[130398720]=7.42238,[130398725]=54.8203,[130399104]=43.1621,[130401792]=-265.342,[130402180]=-402.933,[130402181]=-42.2289,[130402560]=-313.368,[130402944]=-29.4761,[130402945]=-30.4597,[130402972]=-84.5292,[130402993]=-4.27741,[130402995]=-41.7048,[130403018]=-15.4898,[130403019]=-21.8657,[130403328]=-87.9239,[130403329]=-16.7143,[130403330]=-10.9385,[130403332]=-45.5264,[130403376]=7.53995,[130403380]=-34.229,[130403381]=-22.6221,[130403402]=-37.3753,[130403403]=-74.9203,[130403712]=-121.373,[130403713]=-45.5332,[130403717]=-2.03583,[130403763]=-24.8721,[130403786]=-2.8641,[130403788]=-21.2017,[130406400]=5.9847,[130406401]=-1.44279,[130406424]=-39.3051,[130406448]=9.03977,[130406451]=-16.2001,[130406475]=-72.4651,[130406476]=11.1851,[130406784]=-25.0327,[130406785]=33.2172,[130407168]=10.6774,[130407169]=-18.8921,[130407173]=3.28723,[130407553]=-47.7731,[130407556]=8.83313,[130407576]=-18.0739,[130407577]=6.34301,[130407601]=-2.21629,[130407626]=-28.2917,[130407627]=-31.3974,[130407628]=-0.583401,[130407936]=-26.6068,[130407937]=-10.22,[130407938]=-20.6116,[130407940]=-19.6009,[130407960]=26.3871,[130407963]=-36.4748,[130407984]=-23.4787,[130407987]=-20.398,[130408010]=-2.94014,[130408011]=-13.1345,[130408012]=-5.63679,[130408320]=-5.94386,[130408321]=26.5288,[130408707]=10.653,[130409472]=13.5991,[130409474]=17.5255,[130411008]=3.15556,[130411011]=12.3041,[130411032]=-44.232,[130411443]=6.58724,[130411776]=-21.7107,[130411777]=14.506,[130411779]=4.03805,[130412160]=-12.6882,[130412161]=-2.53963,[130412184]=-19.586,[130412208]=-31.4267,[130412213]=6.20668,[130412235]=4.78832,[130412544]=-4.52321,[130412545]=-13.1752,[130412549]=-45.4131,[130412568]=-3.00706,[130412569]=-28.717,[130412570]=2.54933,[130412594]=-44.3432,[130412595]=22.4089,[130412596]=13.1174,[130412619]=-23.9774,[130412928]=35.4958,[130412979]=-21.3184,[130413312]=0.711292,[130413696]=0.618689,[130429443]=-556.381,[130429488]=-109.141,[130429512]=14.3483,[130430595]=-70.3195,[130430597]=-92.2486,[130430640]=-93.6139,[130430664]=-20.9613,[130430665]=-7.19052,[130430976]=-83.0855,[130431000]=-89.4451,[130431024]=-1.39367,[130431360]=-21.961,[130434121]=-1.39425,[130434432]=-14.054,[130434480]=-18.5703,[130434481]=-34.4112,[130434482]=-14.1062,[130435200]=-133.255,[130435201]=-2.54394,[130435202]=-18.5303,[130435203]=-125.894,[130435224]=-26.0176,[130435225]=56.6744,[130435272]=-24.7227,[130435273]=-13.9831,[130435584]=23.4406,[130435656]=2.29035,[130435659]=8.86687,[130435968]=29.5468,[130436016]=15.2759,[130436424]=12.4151,[130438656]=-51.3054,[130439424]=-0.637466,[130439809]=-66.83,[130440192]=-4.37075,[130440216]=32.765,[130440264]=7.39366,[130440576]=27.2006,[130458240]=-38.742,[130459008]=-8.27796,[130459010]=-22.3155,[130463234]=26.6677,[130463283]=11.4607,[130463616]=16.1705,[130463619]=7.07401,[130463620]=14.0664,[130467072]=8.98586,[130468224]=-0.845382,[130468225]=9.11335,[130468228]=-7.33093,[130485912]=-60.5532,[130490136]=-1.387,[130495944]=16.6944,[130499713]=7.4274,[130500096]=33.539,[130500099]=12.9775,[130500480]=43.7205,[130503552]=62.0673,[130503936]=47.8751,[130504320]=13.6455,[130504323]=51.7618,[130504325]=27.9678,[130504705]=111.027,[130505090]=33.0603,[130505092]=45.7875,[130505472]=19.1762,[130508160]=15.0207,[130508928]=52.7514,[130508929]=32.372,[130509312]=79.2309,[130509696]=31.1718,[130512384]=-82.0104,[130513536]=-45.5135,[130513539]=-1.6479,[130513561]=-20.3604,[130513587]=-7.94758,[130513920]=-7.4102,[130513924]=-70.8058,[130513968]=23.1457,[130513971]=22.047,[130514304]=-16.0284,[130514307]=-60.5648,[130514309]=-30.1875,[130516992]=-28.9124,[130517016]=-19.801,[130517021]=10.9097,[130517040]=-38.0658,[130517043]=-5.69936,[130517376]=-20.8212,[130517377]=-11.1774,[130517400]=23.5255,[130517451]=-14.6485,[130518144]=-16.3509,[130518145]=-58.5368,[130518146]=5.29834,[130518147]=-47.5091,[130518168]=-1.5212,[130518194]=-82.4187,[130518197]=-41.0015,[130518219]=-91.1741,[130518528]=-25.7974,[130518529]=-38.7734,[130518530]=-67.3565,[130518531]=-31.6823,[130518532]=-8.12835,[130518552]=-51.8406,[130518553]=-21.1334,[130518579]=31.0235,[130518581]=-102.205,[130519296]=35.4595,[130519298]=62.9723,[130519347]=8.22916,[130519680]=-14.3849,[130519731]=6.02502,[130521600]=-15.7785,[130521675]=-20.6344,[130521987]=-2.79268,[130522059]=-15.5811,[130522370]=5.1271,[130522752]=-18.069,[130522753]=-10.434,[130522755]=-48.718,[130522778]=-35.7549,[130522780]=-53.6302,[130522800]=-0.873962,[130522801]=-0.522622,[130522802]=2.52977,[130522803]=-29.7509,[130522826]=4.91311,[130522827]=-29.9534,[130523136]=-7.27096,[130523138]=-35.2668,[130523160]=-8.00852,[130523188]=5.25103,[130523211]=-12.1298,[130524288]=0.133704,[130541184]=-91.2968,[130541232]=-100.704,[130541568]=-53.2471,[130541592]=17.3914,[130541619]=-6.41539,[130541643]=-69.336,[130544688]=9.83483,[130545024]=-8.44221,[130545408]=19.7238,[130545456]=15.5395,[130545792]=-51.4678,[130545796]=-68.4889,[130545816]=-30.1496,[130546176]=-1.31956,[130546177]=-15.9004,[130546178]=-35.1199,[130546179]=30.6406,[130546200]=-20.7052,[130546560]=21.2404,[130546944]=-17.1901,[130549248]=-51.6233,[130549320]=-32.1348,[130550400]=-8.45591,[130550784]=-48.7936,[130550785]=-8.28247,[130550787]=-17.0405,[130550808]=-49.0298,[130550837]=5.87583,[130560384]=51.9307,[130564992]=45.1109,[130610304]=24.8699,[130610309]=4.33231,[130610688]=22.3821,[130610691]=28.4048,[130611072]=48.3965,[130611076]=22.5379,[130611077]=4.61429,[130614912]=26.5684,[130614913]=21.1291,[130614915]=35.4504,[130614916]=77.0395,[130614917]=15.7214,[130615296]=26.0197,[130615298]=25.1853,[130615300]=64.6832,[130615680]=70.8418,[130616064]=19.172,[130616068]=14.8832,[130618368]=13.3172,[130618752]=39.7732,[130620288]=57.8524,[130624128]=-53.879,[130624130]=17.1206,[130624512]=-60.1287,[130628376]=24.9762,[130628736]=-44.6755,[130628737]=-22.7873,[130628811]=-29.7068,[130629120]=-18.601,[130629121]=51.0145,[130629124]=-3.58609,[130629144]=-40.2084,[130629145]=-24.004,[130629888]=-41.5442,[130629939]=-33.3995,[130632192]=-24.1908,[130632216]=-64.5862,[130632576]=-18.4714,[130633344]=-21.8271,[130633345]=-79.1947,[130633347]=-39.3348,[130633348]=-27.4035,[130633368]=-27.076,[130633395]=-35.9802,[130633728]=15.9014,[130633776]=23.5876,[130633779]=-30.5762,[130634112]=1.19239,[130635264]=8.21648,[130652187]=31.7818,[130656384]=-41.8069,[130656432]=-23.3294,[130656768]=-21.0856,[130657536]=-18.9422,[130657539]=-25.1397,[130660992]=-13.0882,[130660993]=-16.0589,[130661376]=-22.5506,[130661377]=4.94545,[130734725]=8.64145,[130734771]=-706.824,[130734772]=4.55686,[130735104]=15.2361,[130735179]=8.72244,[130735491]=11.8554,[130735512]=4.86156,[130738176]=17.467,[130738200]=-19.2599,[130738612]=6.63989,[130739403]=-16.0296,[130739715]=22.1729,[130740480]=0.231865,[130740864]=0.375266,[130742833]=-14.6972,[130743168]=-12.1325,[130743170]=8.14326,[130743936]=-12.2916,[130743941]=12.7622,[130744010]=-2.99943,[130744011]=-10.2779,[130744012]=16.7209,[130744344]=-1.73784,[130744394]=-32.4311,[130744704]=16.0853,[130762392]=-15.5487,[130766976]=16.1659,[130767360]=-15.8187,[130770816]=1.06651,[130771584]=4.72788,[130771587]=1.56,[130772357]=2.10468,[130795396]=-43.4093,[130818432]=16.4206,[130834944]=15.1501,[130845312]=11.1558,[130848768]=-11.2334,[130848843]=-14.5305,[130849920]=6.7052,[130849995]=-32.6911,[130850304]=-2.00369,[130850688]=-21.2579,[130850689]=15.7754,[130851073]=-0.0540663,[130851096]=-0.120039,[130853760]=8.11133,[130853811]=-26.2689,[130854528]=3.23293,[130854530]=-54.8142,[130854533]=2.76425,[130854576]=-20.2706,[130854579]=-34.5842,[130854603]=0.868783,[130854604]=-17.2266,[130854916]=12.8586,[130855296]=1.54441,[130876466]=-68.078,[130877952]=-57.6942,[130881024]=-34.9045,[130881050]=6.29235,[130947072]=72.0745,[130956312]=4.19457,[130960921]=-117.168,[130964352]=6.29055,[130965120]=5.11403,[130965504]=10.408,[130965506]=3.38221,[130965888]=9.61858,[131052672]=9.83136,[131053440]=-4.69289,[131056512]=42.4316,[131056514]=13.8219,[131056896]=14.0338,[131057664]=20.2303,[131057665]=-2.03095,[131057667]=9.86386,[131057740]=10.5796,[131058048]=20.2649,[131062272]=6.7984,[131066570]=-6.36877,[131066571]=-38.016,[131066572]=-6.33147,[131067314]=-70.0771,[131067339]=-12.1467,[131069952]=5.8249,[131069955]=1.54767,[131070027]=-14.079,[131071104]=7.07147,[131071128]=18.7465,[131071488]=9.81033,[131071563]=-28.0477,[131071872]=3.7709,[131071896]=3.77049,[131074635]=-43.7938,[131075019]=6.86888,[131075328]=5.10314,[131075712]=6.73623,[131075716]=11.0586,[131075763]=-9.18292,[131075787]=-28.3804,[131076096]=9.72304,[131076149]=-23.0012,[131076170]=-29.2203,[131076480]=12.7224,[131076484]=22.5944,[131094144]=-50.5321,[131094528]=-8.44432,[131094532]=-47.7859,[131094576]=-67.2131,[131094917]=-52.6595,[131099189]=4.65607,[131102208]=-68.6417,[131103435]=-12.1328,[131104128]=-16.0751,[131131779]=10.2857,[131163265]=11.3244,[131166720]=3.28779,[131167105]=11.9379,[131168256]=38.4862,[131177163]=-125.397,[131180595]=-22.6512,[131180619]=-28.544,[131181696]=7.74372,[131181697]=2.87302,[131181723]=-37.2752,[131186328]=-26.9795,[131186355]=-45.1163,[131186379]=-53.9376,[131209392]=6.00793,[131213952]=-17.3376,[131273856]=4.64807,[131278466]=9.40227,[131278848]=24.9816,[131292672]=-56.6369,[131296896]=-40.5907,[131319940]=-55.5586,[131383680]=-50.8409,[131383682]=-10.1352,[131384448]=3.95024,[131384453]=23.729,[131384832]=-34.3122,[131388288]=24.8438,[131389441]=2.70265,[131389442]=4.74641,[131394048]=-0.333813,[131397120]=-33.9574,[131397123]=-1.47835,[131397125]=-15.4095,[131397126]=-252.902,[131397129]=-21.3886,[131397168]=-1.96833,[131397171]=-112.068,[131397174]=-100.239,[131397177]=-332.11,[131397195]=11.2384,[131397504]=-71.6079,[131397506]=-1.59117,[131397507]=1.87911,[131397508]=-59.237,[131397509]=0.557906,[131397510]=-220.102,[131397513]=-19.071,[131397514]=-23.8315,[131397528]=3.39346,[131397552]=1.0907,[131397555]=-93.6576,[131397558]=-93.54,[131397560]=-68.9805,[131397561]=-167.524,[131397562]=-156.29,[131397563]=-37.2098,[131397888]=0.246535,[131397894]=9.17966,[131397899]=-49.8096,[131397939]=5.21445,[131397940]=3.89298,[131397942]=-121.506,[131397945]=-12.8974,[131397946]=-106.979,[131397951]=-16.0684,[131397953]=-90.2483,[131398272]=-735.92,[131398274]=-171.604,[131398275]=-99.6142,[131398276]=-469.194,[131398277]=-101.359,[131398278]=-162.426,[131398280]=-202.496,[131398281]=-271.908,[131398282]=-158.629,[131398283]=-27.339,[131398296]=-7.21128,[131398298]=-1.89724,[131398301]=3.6727,[131398302]=-153.217,[131398320]=-58.4019,[131398322]=-18.8939,[131398323]=-2.51553,[131398324]=-1.51381,[131398325]=-477.026,[131398326]=-257.05,[131398328]=-191.787,[131398329]=-97.3279,[131398330]=-253.391,[131398331]=-100.807,[131398335]=-14.0705,[131398347]=-125.129,[131398656]=-218.676,[131398658]=-63.2549,[131398659]=-290.318,[131398660]=-36.9548,[131398661]=-34.1109,[131398662]=-425.168,[131398664]=-140.374,[131398665]=-155.571,[131398666]=-112.248,[131398667]=-174.841,[131398680]=1.76182,[131398682]=-6.47355,[131398683]=-14.0754,[131398684]=-96.2395,[131398685]=-1.7237,[131398704]=-221.285,[131398706]=-75.6974,[131398707]=-454.138,[131398708]=-59.1094,[131398709]=-23.877,[131398710]=-328.815,[131398712]=-349.687,[131398713]=-365.978,[131398714]=-250.125,[131398715]=-555.502,[131398716]=-1.47709,[131398719]=-102.203,[131398720]=3.05827,[131398730]=-1.43224,[131398731]=-3.91052,[131398732]=-5.75827,[131398737]=-61.2204,[131399040]=-30.9214,[131399042]=-27.9907,[131399043]=-43.1215,[131399044]=-42.9435,[131399045]=-111.143,[131399046]=-143.081,[131399048]=-450.694,[131399049]=-128.661,[131399050]=-227.543,[131399051]=-214.553,[131399064]=-1.67961,[131399066]=-8.14191,[131399067]=-3.80584,[131399088]=-8.34645,[131399090]=-11.3713,[131399091]=-83.8954,[131399092]=-46.6382,[131399093]=-52.7495,[131399094]=-179.496,[131399096]=-574.317,[131399097]=-171.671,[131399098]=-94.2599,[131399099]=-296.757,[131399424]=-8.28936,[131399428]=-111.334,[131399481]=-4.85221,[131399808]=-166.094,[131399810]=-0.0318048,[131399811]=-44.0333,[131399859]=-219.406,[131399860]=3.2049,[131399864]=-36.7768,[131400192]=-10.9737,[131400194]=-15.6582,[131400198]=-6.39272,[131400200]=-13.7332,[131400240]=3.99136,[131400242]=-148.397,[131401728]=-21.2699,[131401734]=-10.6783,[131401785]=-57.0201,[131402113]=-43.0588,[131402114]=-8.8067,[131402117]=-3.6799,[131402118]=-6.37187,[131402122]=-6.91915,[131402160]=-34.3026,[131402161]=-46.4,[131402163]=-22.6743,[131402164]=-61.7424,[131402166]=-40.7776,[131402167]=-7.67511,[131402169]=-74.3596,[131402496]=-3.68256,[131402497]=-42.3679,[131402553]=-9.03598,[131402880]=-23.5872,[131402881]=-3.65373,[131402882]=1.0814,[131402886]=-9.44953,[131402887]=-6.58822,[131402888]=-42.2239,[131402889]=-2.80635,[131402904]=-44.6929,[131402928]=-0.320939,[131402929]=0.15796,[131402931]=-75.5238,[131402934]=-28.6862,[131402935]=-25.1952,[131402936]=-22.6751,[131402937]=-50.8194,[131402938]=-5.43433,[131402939]=0.298549,[131402955]=-0.389223,[131403264]=-68.8858,[131403265]=-53.3532,[131403266]=-7.29374,[131403267]=-22.0585,[131403268]=-40.3523,[131403269]=-63.2434,[131403270]=-63.1653,[131403271]=-90.9539,[131403272]=-27.0466,[131403273]=-58.8261,[131403274]=-13.9604,[131403275]=-20.1496,[131403294]=-1.1354,[131403295]=-6.96569,[131403312]=-3.81794,[131403313]=2.03096,[131403314]=-0.223957,[131403315]=-87.5951,[131403316]=-74.8809,[131403318]=-96.8233,[131403319]=-34.1852,[131403320]=-53.6888,[131403321]=-78.3434,[131403322]=-58.6134,[131403323]=-66.1938,[131403324]=-37.3734,[131403327]=-11.0251,[131403648]=-35.1198,[131403649]=-12.0959,[131403650]=-21.6716,[131403651]=-0.209372,[131403652]=-8.80714,[131403653]=-1.5342,[131403654]=-22.6237,[131403655]=-5.82965,[131403656]=-26.6466,[131403657]=-40.4553,[131403672]=-84.9011,[131403696]=0.458462,[131403699]=-4.62323,[131403702]=3.2589,[131403703]=0.7927,[131403704]=3.27169,[131403705]=-37.3012,[131403706]=-12.044,[131403711]=-0.146627,[131404032]=-21.1194,[131404041]=-21.9697,[131404086]=-30.0402,[131404416]=5.2264,[131404418]=-58.6945,[131404467]=2.8787,[131404470]=-6.43996,[131404471]=-14.6007,[131404473]=-30.5263,[131404474]=-30.1031,[131404479]=-18.8134,[131404806]=-12.4608,[131407488]=-26.4657,[131407494]=-10.052,[131407495]=-12.2232,[131407498]=-5.62775,[131407499]=-2.33731,[131407545]=-23.161,[131407547]=-9.40407,[131407563]=-0.48482,[131407872]=-2.10746,[131407873]=-15.1172,[131407874]=-1.24726,[131407876]=-27.3426,[131407877]=-1.41325,[131407878]=-22.4232,[131407880]=-14.2943,[131407881]=1.67469,[131407882]=-3.09193,[131407883]=-4.91321,[131407923]=-24.8719,[131407926]=-20.1544,[131407927]=-6.2916,[131407928]=-46.0386,[131407929]=-48.9962,[131407930]=-19.8813,[131408256]=2.08105,[131408262]=-4.58548,[131408263]=-9.89458,[131408264]=-19.0779,[131408305]=-19.183,[131408313]=-9.2752,[131408645]=-2.89068,[131409028]=-36.1589,[131409029]=-19.633,[131409408]=-27.2101,[131409459]=-14.7866,[131409460]=-11.1503,[131424769]=8.49606,[131424773]=3.33644,[131424792]=10.1362,[131425152]=-3.11358,[131425153]=-2.68634,[131425156]=-37.9996,[131425200]=-661.794,[131425201]=11.8717,[131425536]=-1.74885,[131425584]=14.2247,[131425920]=-8.64768,[131425921]=9.87881,[131425925]=-3.03594,[131425968]=-59.6787,[131426304]=-56.7214,[131426305]=-281.853,[131426306]=-143.154,[131426307]=-20.3516,[131426308]=-46.7002,[131426309]=-26.5168,[131426329]=-6.63205,[131426352]=-95.7877,[131426353]=-69.8364,[131426354]=-581.447,[131426356]=-82.5695,[131426688]=-118.186,[131426689]=-443.276,[131426690]=-178.013,[131426691]=-48.4099,[131426693]=-5.56506,[131426713]=12.981,[131426736]=-90.3713,[131426737]=-80.3487,[131426738]=-204.839,[131426739]=4.84468,[131427072]=1.72657,[131427456]=6.87489,[131427841]=-556.363,[131429424]=-21.0868,[131429760]=-16.2694,[131430528]=-79.7934,[131430529]=1.52047,[131430553]=-33.2774,[131430912]=-84.4528,[131430913]=-115.357,[131430914]=-19.8946,[131430915]=-54.1909,[131430916]=2.73922,[131430960]=-36.7759,[131430961]=-20.5296,[131430964]=-48.9079,[131430965]=-16.4476,[131431296]=-23.0595,[131431344]=-34.717,[131431346]=-123.408,[131431347]=-46.2994,[131432448]=4.65622,[131435186]=-40.2161,[131435188]=-28.2754,[131435520]=7.99672,[131435568]=-40.6053,[131435952]=-26.2831,[131493888]=-7.63385,[131494272]=-73.7033,[131494274]=51.3633,[131494277]=40.0791,[131494296]=-67.5989,[131494347]=-1.12347,[131494656]=10.4931,[131495040]=22.2422,[131495424]=36.9267,[131495426]=1.29562,[131495427]=10.7302,[131495428]=-32.5433,[131495429]=9.19695,[131495475]=16.4677,[131495499]=13.827,[131495813]=9.67918,[131495832]=5.14865,[131499264]=32.2053,[131500056]=-0.201697,[131500416]=10.9825,[131504691]=-0.370729,[131507712]=-7.88616,[131507714]=-20.3967,[131507715]=-87.9292,[131507760]=-8.35349,[131507763]=-556.371,[131507768]=-54.9353,[131508096]=-142.172,[131508098]=-45.1285,[131508099]=-43.8191,[131508100]=-235.39,[131508101]=-50.3867,[131508144]=-85.989,[131508147]=-313.615,[131508480]=-0.895429,[131508483]=-34.6202,[131508484]=-604.946,[131508485]=-8.48934,[131508531]=-87.8179,[131508864]=-53.4671,[131508866]=-115.717,[131508867]=-360.611,[131508868]=-109.407,[131508869]=-74.5195,[131508888]=-15.7823,[131508915]=-113.837,[131508918]=-392.326,[131508920]=-204.623,[131508921]=-22.5389,[131508922]=-39.5028,[131508923]=-247.394,[131508927]=-0.46134,[131508939]=-112.917,[131509248]=-242.724,[131509250]=-266.551,[131509251]=-74.2605,[131509252]=-152.702,[131509253]=-70.2449,[131509272]=-264.829,[131509274]=-18.5521,[131509296]=-105.841,[131509298]=-389.541,[131509299]=-109.688,[131509300]=-20.1179,[131509301]=-45.983,[131509302]=-121.25,[131509304]=-263.252,[131509305]=-109.584,[131509306]=-30.0711,[131509307]=-77.7759,[131509308]=-147.807,[131509310]=-15.7659,[131509311]=-188.753,[131509312]=-23.9333,[131509313]=-4.34991,[131509322]=-28.6834,[131509323]=-99.941,[131509329]=-56.6984,[131509335]=-19.1907,[131509632]=-42.4208,[131509634]=-127.597,[131509635]=-42.4141,[131509636]=-34.126,[131509637]=-100.105,[131509656]=-47.4237,[131509680]=-26.0425,[131509682]=-389.578,[131509683]=-169.559,[131509686]=-152.043,[131509688]=-253.7,[131509689]=-109.855,[131509690]=-49.0414,[131509691]=-59.459,[131510016]=-14.166,[131510091]=1.26693,[131510400]=-180.582,[131510402]=-18.8537,[131510426]=5.83673,[131510448]=7.47747,[131510451]=-56.6823,[131510465]=-30.9988,[131510475]=5.10084,[131510787]=-3.35743,[131510808]=4.06973,[131512320]=-11.4586,[131512704]=-1.41553,[131512705]=-2.21259,[131512706]=-0.180119,[131512731]=-38.9991,[131512752]=-1.62282,[131512754]=-55.1814,[131512755]=-38.8623,[131512761]=7.67857,[131512779]=-74.2553,[131513088]=-17.947,[131513089]=5.0269,[131513472]=-8.41704,[131513473]=-7.08979,[131513474]=-23.63,[131513475]=-4.00167,[131513476]=-49.9232,[131513477]=2.80951,[131513496]=2.00435,[131513523]=-29.0348,[131513526]=-4.06737,[131513529]=-29.5325,[131513534]=-0.621689,[131513553]=-7.42553,[131513856]=-6.98599,[131513857]=-22.7365,[131513858]=-20.6162,[131513859]=-42.8187,[131513860]=-18.3777,[131513861]=-25.5607,[131513880]=-8.31654,[131513881]=-35.9614,[131513904]=3.82583,[131513907]=-40.4989,[131513911]=10.6086,[131513913]=6.86646,[131513919]=-1.99759,[131513937]=-4.10225,[131513943]=-87.4088,[131514240]=-10.2968,[131514241]=-31.1444,[131514242]=-5.89961,[131514243]=-12.7239,[131514244]=-29.609,[131514245]=-12.2181,[131514288]=-4.721,[131514291]=-49.3857,[131514294]=-8.46814,[131514296]=-32.6722,[131514297]=-65.1467,[131514299]=-12.7067,[131514300]=-19.1806,[131514303]=-2.06816,[131514314]=-20.8656,[131514315]=-17.5867,[131514321]=0.976397,[131514681]=-9.39853,[131515008]=-10.3677,[131515009]=-20.559,[131515010]=-8.33034,[131515013]=-3.70916,[131515392]=-13.4303,[131515393]=-6.45673,[131515472]=-36.0678,[131518080]=-5.82542,[131518104]=-7.68978,[131518128]=-8.18424,[131518131]=-0.339521,[131518137]=-7.35617,[131518155]=-1.57636,[131518464]=-5.30421,[131518465]=-25.3691,[131518466]=1.2197,[131518467]=-0.407325,[131518469]=4.31519,[131518488]=-0.283557,[131518491]=-6.19642,[131518512]=-27.2728,[131518513]=-45.2019,[131518515]=-45.2904,[131518527]=-0.196002,[131518848]=-0.649341,[131518850]=-1.90718,[131518905]=-12.8936,[131519232]=-2.22457,[131519236]=-5.26177,[131519680]=-1.72478,[131535408]=12.3254,[131535744]=-155.268,[131535792]=-133.194,[131535816]=-2.25665,[131536152]=13.0872,[131536176]=-164.832,[131536177]=-14.2194,[131536512]=-3.32898,[131536517]=-6.68724,[131536896]=-103.124,[131536897]=-0.808551,[131536898]=-102.548,[131536901]=-88.1747,[131536920]=-14.4558,[131536944]=-27.9207,[131536945]=-84.6642,[131536946]=-2.16552,[131537280]=3.81447,[131537285]=6.37821,[131537304]=-8.36936,[131537328]=-18.5144,[131537329]=-46.0387,[131537330]=-10.1898,[131537352]=13.1951,[131538480]=-219.658,[131539993]=-28.0749,[131540016]=-0.260119,[131540400]=-15.8707,[131540760]=0.25239,[131541120]=0.909791,[131541168]=-48.0505,[131541504]=2.21472,[131541528]=-0.267751,[131541531]=-60.65,[131541552]=-27.7673,[131541553]=-28.6164,[131541581]=-2.5559,[131541888]=-38.5332,[131541936]=-34.731,[131541939]=-106.771,[131542704]=6.09533,[131543088]=-29.737,[131546160]=-7.56128,[131546544]=-18.7435,[131549952]=18.3367,[131551108]=24.9887,[131563827]=-0.999756,[131564931]=-15.3388,[131565002]=-32.7987,[131568384]=-0.375725,[131568459]=-0.431841,[131569536]=-3.32579,[131569537]=-1.62795,[131569538]=-10.3188,[131569589]=-3.66198,[131570688]=-10.1326,[131570689]=-4.90024,[131570692]=-6.30604,[131570763]=-2.76584,[131574144]=-0.588185,[131574145]=-3.66057,[131604480]=14.233,[131604864]=-47.0448,[131604867]=46.5021,[131605248]=37.9151,[131605250]=17.166,[131605252]=13.802,[131606016]=41.4771,[131606018]=7.26159,[131606019]=26.2222,[131606020]=29.4311,[131606021]=30.0016,[131606400]=80.1947,[131606404]=18.9267,[131609472]=14.7203,[131610240]=14.0874,[131610624]=38.437,[131610625]=1.89229,[131610626]=-5.9174,[131610627]=16.2796,[131610629]=12.0114,[131611008]=21.3797,[131615619]=-0.28533,[131618304]=-45.514,[131618306]=-85.2058,[131618307]=-417.583,[131618308]=-22.9809,[131618309]=-210.737,[131618331]=-7.17699,[131618367]=-10.9642,[131618379]=-53.2965,[131618688]=-114.615,[131618690]=-230.671,[131618691]=-107.336,[131618692]=-148.126,[131618693]=-94.7764,[131618712]=-72.8331,[131618714]=-8.40426,[131618715]=-34.787,[131618717]=-59.904,[131618736]=-204.463,[131618738]=-7.4186,[131618739]=-280.383,[131618740]=-7.52474,[131618745]=-41.2481,[131618762]=-91.4123,[131618763]=-59.5259,[131618764]=-474.612,[131619072]=-443.275,[131619074]=-15.2517,[131619075]=-29.7081,[131619076]=-22.1532,[131619077]=-28.2552,[131619120]=-17.6607,[131619122]=-275.727,[131619123]=-54.194,[131619124]=-23.236,[131619456]=-338.387,[131619458]=-606.993,[131619459]=-284.829,[131619460]=-225.261,[131619461]=-354.128,[131619480]=-842.769,[131619482]=-526.156,[131619483]=-77.0507,[131619484]=-15.8582,[131619504]=-87.3739,[131619506]=-18.7023,[131619507]=-216.218,[131619508]=-85.4931,[131619509]=-40.1584,[131619513]=-36.2963,[131619515]=-184.047,[131619516]=0.0181501,[131619518]=-387.415,[131619519]=-43.0994,[131619530]=-36.9414,[131619531]=-93.8246,[131619532]=-10.3502,[131619543]=-417.541,[131619840]=-275.559,[131619842]=-183.783,[131619843]=-177.131,[131619844]=-206.466,[131619845]=-298.764,[131619864]=-43.3681,[131619866]=-21.3738,[131619867]=-10.6501,[131619868]=-12.4807,[131619869]=-142.698,[131619888]=-156.741,[131619890]=-194.162,[131619891]=-146.996,[131619892]=-595.687,[131619893]=-99.5534,[131619894]=-10.4218,[131619897]=-47.5028,[131619898]=7.03468,[131619900]=-9.85935,[131619902]=-73.1951,[131619903]=-105.104,[131619904]=-0.963836,[131619905]=-2.43571,[131619914]=-94.4591,[131619915]=-571.33,[131619916]=-77.8036,[131619927]=-6.78464,[131620224]=-212.182,[131620226]=-607.35,[131620227]=-189.041,[131620228]=-169.16,[131620229]=-221.643,[131620248]=-13.3546,[131620250]=-161.693,[131620253]=-30.9118,[131620272]=-7.70395,[131620274]=-115.363,[131620275]=-86.569,[131620276]=-105.367,[131620277]=-38.392,[131620281]=-14.3538,[131620289]=-1.77022,[131620298]=-44.6751,[131620299]=-228.553,[131620300]=-78.6105,[131620608]=-9.67895,[131620659]=-556.376,[131620992]=-477.141,[131620994]=-34.9048,[131620995]=-6.7596,[131620996]=-3.55489,[131620997]=-19.006,[131621016]=-4.19599,[131621040]=-74.8705,[131621042]=-389.557,[131621043]=-24.2257,[131621067]=-330.993,[131621376]=-161.117,[131621378]=-385.929,[131621380]=-25.8282,[131621381]=-7.36178,[131622912]=-84.6962,[131622913]=-75.543,[131622914]=-6.67653,[131622915]=-26.9768,[131622916]=-3.98601,[131622917]=-1.89979,[131622936]=-50.8893,[131622963]=-74.6618,[131623296]=-28.157,[131623297]=-27.9249,[131623298]=-34.8083,[131623299]=-12.6503,[131623300]=-7.59044,[131623301]=-47.2224,[131623320]=-21.8066,[131623323]=-109.642,[131623344]=-53.907,[131623345]=-40.2635,[131623346]=-2.09269,[131623347]=-1.48667,[131623348]=-1.50583,[131623349]=-36.8629,[131623372]=-0.221067,[131623680]=-2.30291,[131623681]=-44.7039,[131623682]=-16.074,[131623683]=-49.0075,[131623684]=-7.11177,[131623685]=-3.35062,[131623692]=-8.05776,[131623705]=-0.432918,[131623728]=-0.855239,[131623729]=-1.41134,[131623731]=-30.183,[131623732]=-20.8681,[131624064]=-55.4636,[131624065]=-52.7397,[131624066]=-61.7604,[131624067]=-22.6882,[131624068]=-91.1847,[131624069]=-27.1963,[131624088]=-4.245,[131624089]=-4.87871,[131624090]=-27.83,[131624091]=-2.47065,[131624092]=-63.9185,[131624093]=-16.4805,[131624112]=-161.65,[131624113]=-10.1098,[131624115]=-1.14597,[131624116]=-13.7349,[131624117]=-63.4949,[131624121]=-9.26711,[131624138]=-5.78779,[131624139]=-43.4763,[131624448]=-41.7107,[131624449]=-101.521,[131624450]=-37.3306,[131624451]=-46.3816,[131624452]=-73.8576,[131624453]=-51.8309,[131624472]=-109.343,[131624473]=-32.454,[131624476]=-41.2837,[131624477]=-15.0399,[131624496]=-76.982,[131624497]=-89.2713,[131624498]=-90.3208,[131624499]=-57.1866,[131624500]=-101.219,[131624501]=-106.145,[131624505]=1.79692,[131624522]=-4.96675,[131624523]=-18.8474,[131624524]=-45.4019,[131624832]=-64.8471,[131624833]=-49.8238,[131624834]=-49.9006,[131624835]=-42.6331,[131624836]=-38.1795,[131624837]=-32.6658,[131624856]=-62.0824,[131624880]=-44.9264,[131624881]=-38.7281,[131624882]=0.650827,[131624883]=-7.31292,[131624884]=-4.92711,[131624888]=-19.5702,[131624906]=-6.03846,[131624908]=-9.59088,[131625217]=-1.6192,[131625218]=-2.11904,[131625600]=-76.1455,[131625601]=-60.7672,[131625602]=-26.4597,[131625603]=-9.94194,[131625605]=-4.69101,[131625985]=-16.5794,[131625986]=-68.9073,[131625987]=-8.24159,[131628672]=-50.3327,[131628673]=-2.23144,[131628674]=-15.8462,[131629056]=-26.7807,[131629057]=-12.3882,[131629058]=-25.6596,[131629059]=-54.6895,[131629061]=-16.4931,[131629104]=-27.2477,[131629105]=-25.1918,[131629106]=-0.703351,[131629107]=-12.768,[131629440]=-29.9007,[131629441]=-15.2552,[131629442]=-22.0637,[131629443]=-32.428,[131629444]=-0.538048,[131629445]=-40.63,[131629488]=-2.03567,[131629491]=-1.15795,[131629516]=-4.08772,[131630235]=-20.4956,[131630592]=-15.4577,[131645952]=15.5971,[131646336]=-0.92623,[131646340]=-8.72109,[131646341]=4.7583,[131646388]=-107.093,[131646389]=15.3185,[131646720]=-8.14775,[131646721]=11.0675,[131646725]=-22.2684,[131646795]=-219.609,[131647104]=-30.725,[131647106]=-4.27633,[131647107]=-13.8918,[131647109]=-5.0468,[131647152]=-13.568,[131647157]=-55.7487,[131647488]=-24.8185,[131647489]=-45.8567,[131647490]=-17.5553,[131647491]=-64.7936,[131647492]=-54.0707,[131647493]=-36.9496,[131647512]=-117.411,[131647536]=-53.4391,[131647540]=-45.4577,[131647872]=-3.37405,[131647873]=-8.19117,[131647874]=-17.0704,[131647875]=5.02958,[131647877]=-38.1718,[131647920]=-61.2849,[131648640]=12.7531,[131650944]=-4.31187,[131650948]=-10.2061,[131651328]=-2.51043,[131651712]=3.09079,[131651714]=2.91861,[131651760]=1.62312,[131652096]=-27.3879,[131652099]=-13.5042,[131652144]=-35.8014,[131652145]=-21.8149,[131652146]=-6.59044,[131652147]=-60.1635,[131652480]=-12.9395,[131652506]=-30.1825,[131656704]=-11.1087,[131656752]=-59.0856,[131656755]=-25.2607,[131661698]=39.2869,[131666304]=-1.03855,[131674419]=-3.80345,[131675139]=-49.7441,[131675520]=-56.5656,[131675522]=-10.1617,[131675523]=-9.11569,[131678976]=-15.9822,[131678977]=-9.73899,[131678979]=-12.0474,[131678980]=-6.7581,[131679025]=-11.7325,[131679027]=-0.972777,[131679028]=-15.262,[131679744]=-35.2661,[131679745]=-9.095,[131679746]=-9.82288,[131679747]=-24.1989,[131680128]=-1.51526,[131680129]=-11,[131680130]=-1.85398,[131680131]=-8.98266,[131680152]=-4.76819,[131680176]=-72.2135,[131680179]=-51.4646,[131680181]=-15.4384,[131715456]=80.2861,[131715508]=33.276,[131716224]=10.6356,[131716608]=16.8942,[131728896]=-70.7827,[131728902]=-134.753,[131728906]=-19.7713,[131728920]=6.83627,[131728946]=-3.75856,[131728947]=-30.0928,[131728950]=-30.4516,[131728953]=-55.0381,[131728954]=-28.1117,[131728955]=-129.873,[131729280]=-28.8733,[131729283]=-58.5235,[131729284]=0.457131,[131729285]=5.71403,[131729286]=-48.155,[131729289]=-99.2083,[131729290]=-45.8046,[131729304]=0.138812,[131729330]=10.3488,[131729331]=-12.1667,[131729334]=-108.719,[131729336]=-33.4773,[131729337]=-114.862,[131729338]=-96.4346,[131729339]=-107.568,[131729355]=3.59329,[131729664]=6.62468,[131729666]=-5.16586,[131729667]=-8.32112,[131729688]=5.99308,[131729714]=0.915609,[131729715]=-53.0371,[131729721]=-38.7195,[131729724]=-21.6145,[131730048]=-61.0678,[131730050]=-25.5597,[131730051]=-33.9993,[131730052]=-92.8383,[131730053]=-25.0051,[131730054]=-425.399,[131730056]=-114.877,[131730057]=-78.5492,[131730058]=-52.3927,[131730059]=-122.942,[131730072]=-42.2917,[131730074]=-1.82359,[131730096]=-1.80706,[131730098]=-32.9006,[131730099]=-106.34,[131730100]=-2.86844,[131730101]=-536.349,[131730102]=-225.203,[131730104]=-122.12,[131730105]=-438.545,[131730106]=-185.063,[131730107]=-171.517,[131730108]=-0.63272,[131730123]=6.20619,[131730432]=-74.8473,[131730434]=-158.149,[131730435]=-111.625,[131730436]=-49.7525,[131730437]=-184.872,[131730438]=-206.509,[131730440]=-446.242,[131730441]=-250.003,[131730442]=-159.915,[131730443]=-177.442,[131730456]=-2.62529,[131730458]=-26.1846,[131730459]=-69.2614,[131730460]=-0.507871,[131730462]=-18.9539,[131730480]=-71.0364,[131730482]=-64.7909,[131730483]=-345.29,[131730484]=-76.866,[131730485]=-273.318,[131730486]=-213.97,[131730488]=-356.352,[131730489]=-218.39,[131730490]=-322.964,[131730491]=-225.593,[131730495]=-92.2193,[131730506]=2.82388,[131730508]=-1.47625,[131730816]=-172.303,[131730818]=-218.287,[131730819]=-111.108,[131730820]=-17.3031,[131730821]=-9.46827,[131730822]=-123.725,[131730824]=-95.4467,[131730825]=-43.7413,[131730826]=-77.979,[131730827]=-142.58,[131730864]=-582.347,[131730867]=-54.0705,[131730868]=-57.7746,[131730869]=-1.62681,[131730870]=-127.194,[131730872]=-107.521,[131730873]=-65.2067,[131730874]=-28.3844,[131730875]=-71.2849,[131730891]=-21.1707,[131731200]=-28.9134,[131731205]=-4.79332,[131731251]=-49.9779,[131731254]=-3.69634,[131731256]=-12.5029,[131731257]=-91.2778,[131731275]=2.19953,[131731584]=-30.2039,[131731586]=-24.7853,[131731587]=1.65144,[131731634]=-3.99091,[131731635]=-289.133,[131731640]=-30.1625,[131731641]=-64.9267,[131731642]=-9.41039,[131731647]=-1.04804,[131731968]=-14.4355,[131731970]=-547.983,[131732019]=-80.4174,[131732043]=-18.7086,[131733510]=-26.6627,[131733512]=-21.0409,[131733555]=-30.1137,[131733561]=-14.1864,[131733585]=-28.8724,[131733888]=-0.653136,[131733889]=-23.5565,[131733890]=1.98859,[131733891]=-15.6017,[131733892]=-1.71338,[131733893]=-30.2348,[131733942]=-10.3667,[131733943]=-7.18374,[131733945]=-38.6559,[131733946]=-24.0927,[131734272]=-0.312028,[131734274]=-1.07055,[131734275]=-1.15244,[131734278]=-15.0963,[131734656]=-1.18664,[131734659]=-29.2692,[131734660]=2.22556,[131734662]=-48.4302,[131734663]=-12.4152,[131734664]=-28.369,[131734665]=-50.0473,[131734666]=-17.4148,[131734667]=-16.1777,[131734706]=0.21707,[131734707]=-66.3363,[131734710]=-27.2806,[131734711]=-53.8945,[131734712]=-12.1245,[131734713]=-27.2964,[131734714]=-13.6518,[131734731]=-49.1153,[131735040]=2.35558,[131735041]=-38.1563,[131735043]=-22.8607,[131735044]=-34.1946,[131735045]=2.49236,[131735046]=-65.0392,[131735047]=-55.4582,[131735048]=-62.3369,[131735049]=-34.8911,[131735051]=-6.8101,[131735064]=1.20975,[131735065]=-36.7804,[131735088]=0.000842859,[131735090]=-2.57021,[131735091]=-13.5503,[131735093]=1.15228,[131735094]=-71.5952,[131735095]=-40.2034,[131735096]=-55.8448,[131735097]=-37.7644,[131735098]=-64.3791,[131735099]=-36.7901,[131735424]=-7.81576,[131735425]=-24.2768,[131735426]=-13.3397,[131735427]=-10.1455,[131735428]=0.840541,[131735430]=-72.6845,[131735431]=-21.7117,[131735432]=-7.46603,[131735433]=-31.9006,[131735434]=-27.5988,[131735473]=-2.32359,[131735475]=-13.9969,[131735478]=-4.58529,[131735481]=-67.3152,[131735863]=-25.7619,[131735888]=-32.7388,[131736192]=-6.7343,[131736195]=-1.45758,[131736248]=4.52509,[131736249]=-23.6125,[131739294]=-7.43724,[131739321]=-10.3787,[131739345]=-21.3602,[131739648]=-0.588756,[131739649]=-11.8917,[131739654]=-40.9521,[131739655]=-18.1886,[131739681]=-4.30207,[131739702]=-13.1461,[131739703]=-17.245,[131739705]=-43.5439,[131739706]=-0.339836,[131739707]=-13.7267,[131740037]=-0.228351,[131740038]=-22.7797,[131756544]=10.1307,[131756547]=-61.4704,[131756548]=6.51817,[131756592]=-70.0721,[131756616]=-333.547,[131756928]=-11.8547,[131756929]=-179.489,[131756931]=-49.5531,[131756932]=-556.365,[131756976]=-475.069,[131757000]=-87.5265,[131757312]=-84.094,[131757696]=-55.216,[131757697]=-42.0018,[131757698]=-151.737,[131757699]=-28.8254,[131757700]=-4.78253,[131757701]=-75.2015,[131757720]=-0.314387,[131757724]=-6.17248,[131757744]=-69.6443,[131757745]=-51.5867,[131757768]=-134.194,[131757770]=-278.602,[131758080]=-110.899,[131758081]=-79.3773,[131758082]=-203.281,[131758083]=-21.7891,[131758084]=-22.4809,[131758085]=-291.721,[131758104]=-185.168,[131758105]=-16.8512,[131758108]=-4.42265,[131758128]=-321.479,[131758131]=-18.4625,[131758464]=-4.622,[131758465]=-8.15234,[131758466]=-10.1273,[131758468]=-2.65496,[131758488]=-7.53762,[131758512]=-165.209,[131758513]=-138.815,[131759232]=-41.4998,[131759233]=5.08294,[131759256]=-103.381,[131759304]=-31.7588,[131759305]=-77.9897,[131761224]=-36.9982,[131761968]=-65.4851,[131762304]=-23.9292,[131762305]=0.794221,[131762353]=-64.6899,[131762354]=-33.6457,[131762688]=-22.1499,[131762690]=-33.7196,[131762691]=-16.0947,[131762692]=-21.5863,[131762736]=-36.8991,[131762737]=-19.9904,[131763072]=-12.0512,[131763073]=6.25885,[131763075]=-17.3834,[131763121]=-7.60082,[131763122]=-90.0222,[131763456]=-1.90364,[131767344]=-38.2055,[131786112]=-10.3616,[131786115]=-21.519,[131789568]=-0.354498,[131789569]=-0.858896,[131790720]=-2.78913,[131790721]=-10.1021,[131790724]=-3.87015,[131795332]=-0.961069,[131825664]=-3.18915,[131826048]=58.6263,[131826052]=48.7378,[131826072]=-6.23835,[131826099]=-0.872212,[131826483]=-4.76021,[131826818]=3.21951,[131827200]=61.8553,[131827203]=1.28426,[131827250]=28.598,[131827251]=27.8292,[131827584]=14.4149,[131831808]=14.0926,[131831809]=6.9895,[131831810]=25.1974,[131832192]=64.4047,[131839488]=-31.8026,[131839512]=-2.16826,[131839539]=0.997463,[131839872]=-29.5058,[131839875]=-37.0819,[131839876]=18.7846,[131839877]=-7.09461,[131839896]=2.74364,[131839923]=-30.8874,[131839926]=-67.3285,[131839929]=-77.1259,[131839946]=-58.4947,[131839947]=-7.65364,[131840256]=-37.3736,[131840259]=-19.7058,[131840304]=-204.755,[131840307]=-82.8163,[131840308]=2.0621,[131840640]=-13.7376,[131840642]=-342.184,[131840643]=-16.2126,[131840644]=-71.2739,[131840645]=-20.541,[131840664]=-20.5633,[131840691]=-112.933,[131840696]=-57.8151,[131840697]=-54.6317,[131840698]=-24.8025,[131840699]=-15.8655,[131841024]=-58.9465,[131841026]=-64.589,[131841027]=-101.801,[131841028]=-51.4872,[131841029]=-56.2012,[131841048]=-8.00159,[131841050]=-1.38378,[131841052]=0.0188229,[131841072]=-1.58542,[131841074]=-187.777,[131841075]=-94.6371,[131841078]=-59.682,[131841080]=-64.7304,[131841081]=-62.558,[131841082]=-38.7665,[131841083]=-33.7868,[131841087]=-14.5219,[131841098]=-3.82294,[131841104]=14.1893,[131841408]=-167.082,[131841410]=-282.773,[131841411]=-511.898,[131841412]=-18.593,[131841413]=-197.287,[131841432]=4.19262,[131841456]=-87.1062,[131841459]=-330.313,[131841461]=-214.169,[131841462]=-4.64558,[131841465]=-47.8283,[131841466]=-17.5636,[131841467]=-14.8404,[131841468]=-13.8926,[131841470]=-46.6668,[131841472]=-2.99668,[131841483]=-37.6171,[131841495]=-290.907,[131841792]=6.31671,[131841796]=4.08694,[131842176]=-12.5874,[131842178]=3.88526,[131842180]=-28.0538,[131842227]=-3.82182,[131842233]=-73.4351,[131842560]=-9.10878,[131844096]=-7.48059,[131844097]=-25.5923,[131844120]=-9.96923,[131844147]=-81.9717,[131844153]=-51.8165,[131844171]=-4.15022,[131844480]=-1.32386,[131844481]=-0.983402,[131844485]=-27.8331,[131844915]=1.89526,[131845249]=-38.3131,[131845272]=-48.8313,[131845299]=-0.0293207,[131845300]=0.181083,[131845305]=-15.5238,[131845307]=8.10119,[131845323]=-17.7087,[131845632]=-7.3731,[131845633]=-19.5345,[131845634]=-11.7563,[131845635]=-19.7629,[131845636]=-8.72967,[131845637]=-38.9595,[131845656]=-17.0782,[131845683]=-10.207,[131845687]=-4.12457,[131845688]=-16.5889,[131845689]=-14.6558,[131845690]=-8.70658,[131845691]=-17.0598,[131845694]=-42.0418,[131845706]=0.284241,[131846016]=-2.22196,[131846017]=-12.5489,[131846041]=-0.992679,[131846042]=-3.09594,[131846065]=-2.24129,[131846067]=-1.59147,[131846070]=-23.42,[131846073]=-8.29546,[131846079]=-0.169295,[131846786]=0.815121,[131847168]=-2.06554,[131850289]=-3.30738,[131850291]=-34.0616,[131850624]=-4.90928,[131850627]=-0.50633,[131851777]=-8.84139,[131867136]=-62.9814,[131867140]=-81.9277,[131867520]=-37.4615,[131867521]=11.6394,[131867596]=-24.2318,[131868288]=-41.1155,[131868289]=-64.5927,[131868293]=-100.12,[131868340]=-70.7939,[131868672]=7.51757,[131868720]=-0.770772,[131868723]=-33.8369,[131869056]=-12.3038,[131869080]=9.15832,[131869105]=-7.09035,[131869825]=-29.702,[131870208]=-354.428,[131872896]=3.6228,[131873328]=-30.0885,[131873664]=-35.849,[131873665]=-10.1331,[131874842]=-2.49813,[131877528]=-48.7396,[131877888]=-0.479209,[131878344]=-25.6365,[131882880]=23.6442,[131882885]=1.24414,[131896704]=-96.1739,[131896752]=-7.11678,[131896757]=-14.3714,[131900235]=-0.793511,[131901313]=-10.5951,[131901360]=-1.29508,[131901363]=-0.952547,[131901386]=-1.13722,[131902464]=-1.60546,[131902539]=-8.3172,[131905920]=-3.76299,[131936256]=-13.494,[131936640]=52.5307,[131937024]=25.1835,[131937408]=21.9348,[131937411]=-3.06468,[131937792]=11.1196,[131937794]=10.3066,[131937795]=12.7986,[131937796]=9.68177,[131937797]=31.6594,[131937843]=4.60429,[131938179]=12.6341,[131938181]=51.7126,[131938944]=4.34408,[131940864]=-0.07425,[131941248]=14.0057,[131942016]=29.246,[131942017]=5.06287,[131942020]=18.3797,[131942040]=4.89614,[131942400]=7.98277,[131942401]=13.6136,[131942403]=8.48037,[131942404]=35.4158,[131942405]=8.45418,[131942784]=41.7131,[131942788]=7.25665,[131947008]=27.6827,[131950080]=-17.5613,[131950082]=-30.0647,[131950083]=-13.3324,[131950084]=-176.529,[131950085]=-44.6207,[131950131]=0.712736,[131950155]=-4.45537,[131950464]=-284.302,[131950466]=-26.7571,[131950467]=-114.928,[131950468]=-173.247,[131950469]=-71.9905,[131950488]=-501.102,[131950491]=-7.0464,[131950512]=-605.617,[131950515]=-213.183,[131950539]=-122.207,[131950848]=-412.835,[131950850]=-36.6822,[131950851]=-61.395,[131950852]=-90.4948,[131950853]=-134.222,[131950872]=-12.3988,[131950899]=-584.278,[131950901]=-842.733,[131950924]=-15.7469,[131951232]=-122.603,[131951234]=-263.125,[131951235]=-113.513,[131951236]=-452.757,[131951237]=-175.612,[131951256]=-23.1575,[131951258]=-82.0996,[131951259]=-80.6195,[131951260]=-40.0149,[131951280]=-250.748,[131951282]=-81.4073,[131951283]=-832.379,[131951285]=-546.015,[131951286]=-14.1531,[131951289]=-34.7794,[131951306]=-59.1147,[131951307]=-177.72,[131951308]=-50.8864,[131951616]=-379.758,[131951618]=-315.537,[131951619]=-193.159,[131951620]=-281.688,[131951621]=-156.094,[131951640]=-40.262,[131951642]=-207.977,[131951643]=-59.944,[131951644]=-389.539,[131951645]=-306.363,[131951664]=-33.9333,[131951666]=-403.712,[131951667]=-20.1779,[131951668]=-678.163,[131951669]=-37.0588,[131951673]=-11.8413,[131951674]=-89.2275,[131951679]=-13.7026,[131951690]=-348.493,[131951691]=-96.2307,[131951692]=-348.909,[131952000]=-360.349,[131952002]=-162.957,[131952003]=-333.684,[131952004]=-263.954,[131952005]=-153.236,[131952012]=-38.8216,[131952024]=-30.2149,[131952026]=-842.697,[131952027]=-63.7145,[131952028]=-70.294,[131952029]=-80.2165,[131952048]=-33.3751,[131952050]=-102.89,[131952051]=-89.5791,[131952052]=-31.4741,[131952057]=-35.9083,[131952063]=-16.7932,[131952074]=-110.037,[131952075]=-31.8468,[131952076]=-58.215,[131952384]=-25.1264,[131952388]=-124.286,[131952768]=-38.7973,[131952770]=-44.9311,[131952772]=-22.5541,[131952773]=-47.2728,[131953152]=-155.547,[131953156]=-292.347,[131953157]=-9.42786,[131954688]=-65.2509,[131954689]=-6.25497,[131954690]=-8.06354,[131954691]=-7.50122,[131954692]=-5.5583,[131954693]=-10.6651,[131954736]=-33.9306,[131954739]=-99.2506,[131954763]=-50.5431,[131955072]=-26.2968,[131955073]=-49.6282,[131955074]=-28.5534,[131955075]=-5.03073,[131955077]=-63.5732,[131955096]=-3.30958,[131955121]=-1.29127,[131955122]=-96.1176,[131955123]=-8.36958,[131955124]=-3.854,[131955147]=-34.7931,[131955456]=-46.3546,[131955457]=-11.6159,[131955458]=-12.6394,[131955459]=-32.4198,[131955460]=-7.57355,[131955461]=-5.52387,[131955480]=-45.1158,[131955485]=-65.0068,[131955504]=-0.626085,[131955505]=-0.571936,[131955507]=-0.990679,[131955840]=-31.814,[131955841]=-51.0566,[131955842]=-58.7852,[131955843]=-19.2427,[131955844]=-33.3331,[131955845]=-13.0858,[131955864]=-42.4437,[131955888]=-88.3261,[131955891]=-1.91131,[131955892]=-3.13637,[131955894]=7.25562,[131955897]=-6.26694,[131955914]=-5.60927,[131955915]=-93.4405,[131955916]=-16.9772,[131956224]=-49.4996,[131956225]=-48.8405,[131956226]=-80.675,[131956227]=-38.0584,[131956228]=-41.4427,[131956229]=-34.7189,[131956240]=-0.841569,[131956248]=-2.11272,[131956249]=-36.2752,[131956250]=-0.758071,[131956251]=0.0814945,[131956272]=-30.6858,[131956273]=-92.895,[131956275]=-71.5164,[131956276]=-21.0011,[131956277]=-62.7289,[131956281]=-19.2816,[131956287]=-11.0878,[131956298]=-71.8771,[131956299]=-66.0563,[131956300]=-32.7253,[131956608]=-24.4933,[131956609]=-33.304,[131956610]=-24.6205,[131956611]=-34.3968,[131956612]=-35.8883,[131956613]=-59.4112,[131956632]=-68.0523,[131956634]=-6.36614,[131956635]=-76.2785,[131956636]=-10.8931,[131956656]=-6.76115,[131956657]=-0.646278,[131956658]=-22.3921,[131956659]=-2.82131,[131956660]=-12.6779,[131956661]=-64.1809,[131956683]=-1.14274,[131956992]=-0.87983,[131956995]=-1.24416,[131957043]=-0.477117,[131957376]=-29.5674,[131957377]=-0.3306,[131957378]=-13.8912,[131957379]=-14.7813,[131957380]=-0.231237,[131957381]=-0.755101,[131957426]=-17.6333,[131957427]=-3.89149,[131957760]=-7.51936,[131957761]=-28.9002,[131957763]=-13.2598,[131957811]=-0.596904,[131960448]=-30.6104,[131960449]=-18.8379,[131960450]=-10.8599,[131960452]=-2.07738,[131960832]=-37.5044,[131960833]=-10.5361,[131960834]=-58.1364,[131960835]=-27.6972,[131960836]=-27.9434,[131960837]=-82.7188,[131960880]=-8.6805,[131960883]=-18.6252,[131960907]=-40.0465,[131961216]=-55.8757,[131961217]=-2.38394,[131961218]=-2.39198,[131961219]=-4.20895,[131961220]=-9.58599,[131961244]=-17.4849,[131961264]=-12.3791,[131961267]=-35.2333,[131961291]=-2.53661,[131961651]=-10.2294,[131962368]=-11.6776,[131977729]=-2.82386,[131977733]=-4.68572,[131978112]=-28.7082,[131978113]=-10.0009,[131978114]=-184.608,[131978115]=-2.82008,[131978116]=-123.296,[131978117]=0.394796,[131978136]=-177.411,[131978501]=-112.507,[131978880]=-30.3084,[131978881]=-15.816,[131978882]=-12.2256,[131978956]=-52.5422,[131979264]=-102.86,[131979265]=-76.9173,[131979266]=-15.7192,[131979267]=-184.465,[131979268]=-40.7921,[131979269]=-65.7263,[131979312]=-48.8169,[131979313]=-97.0726,[131979314]=-46.7851,[131979648]=-323.969,[131979649]=-15.7908,[131979651]=-1.08699,[131979652]=-28.5681,[131979653]=-154.596,[131979672]=-17.7627,[131979674]=-55.8729,[131979696]=-7.26587,[131980416]=-108.214,[131980417]=-52.6285,[131980418]=6.68938,[131980419]=-56.1654,[131983489]=16.963,[131983512]=-11.9195,[131983513]=4.13729,[131983872]=-9.39811,[131983873]=-9.75854,[131983874]=-9.26583,[131983876]=-5.76745,[131983920]=-27.287,[131984258]=8.43385,[131984259]=5.50713,[131984260]=7.69599,[131984305]=-86.111,[131985024]=1.0453,[131988480]=3.56093,[132006144]=-60.6668,[132006963]=-153.888,[132007296]=-9.5044,[132007298]=-112.349,[132007301]=-5.87212,[132007347]=-19.1871,[132010752]=-5.80408,[132010803]=-36.9009,[132011520]=-3.57824,[132011904]=-37.207,[132011908]=-1.44998,[132011955]=-43.9924,[132011979]=-6.4608,[132016512]=-0.650446,[132047232]=-55.4212,[132048000]=12.4529,[132048004]=8.04926,[132051840]=16.6432,[132060672]=-0.0187619,[132060678]=-12.899,[132060679]=-25.3113,[132060726]=-39.2747,[132060729]=-9.79874,[132060732]=-842.668,[132061060]=1.17987,[132061062]=-141.339,[132061063]=-52.3052,[132061113]=-142.812,[132061119]=0.860524,[132061824]=-502.239,[132061825]=-77.4896,[132061826]=-86.304,[132061828]=-19.3721,[132061829]=-2.6016,[132061830]=-105.912,[132061848]=-34.4319,[132061849]=-43.6064,[132061872]=-46.8667,[132061873]=-340.154,[132061874]=-31.024,[132061875]=-105.7,[132061879]=-49.5782,[132061899]=-1.47903,[132062208]=-243.886,[132062209]=-592.155,[132062210]=-80.6601,[132062211]=-10.2696,[132062213]=-55.8544,[132062214]=-163.164,[132062215]=-61.7969,[132062216]=-556.537,[132062217]=-25.1745,[132062219]=-38.633,[132062232]=-1.93337,[132062256]=-67.2644,[132062257]=-361.342,[132062258]=-61.631,[132062259]=-105.058,[132062260]=-48.9517,[132062261]=-5.65355,[132062262]=-343.638,[132062263]=-64.0923,[132062264]=-256.307,[132062265]=-133.478,[132062266]=-5.9359,[132062267]=-33.9676,[132062269]=-2.06998,[132062270]=-3.86626,[132062271]=-2.42274,[132062592]=-19.9927,[132062593]=-9.23766,[132062594]=-106.684,[132062595]=-11.7855,[132062596]=-19.8237,[132062597]=1.26549,[132062598]=-287.502,[132062599]=-56.9625,[132062600]=-183.629,[132062601]=-170.268,[132062643]=-33.7082,[132062646]=-53.8364,[132062649]=-89.0387,[132062650]=-226.854,[132062651]=-19.7307,[132065286]=-53.8753,[132065337]=-65.049,[132066054]=-66.9783,[132066432]=-17.2304,[132066434]=-59.4913,[132066438]=-21.8605,[132066439]=-17.6221,[132066483]=-90.4625,[132066489]=-16.7598,[132066512]=-18.9809,[132066816]=-50.7006,[132066817]=-1.0243,[132066818]=-0.36994,[132066819]=0.0915566,[132066822]=-23.0711,[132066823]=-30.588,[132066824]=-19.3964,[132066825]=-6.35432,[132066826]=-37.6496,[132066842]=-14.3239,[132066870]=-4.8234,[132066871]=1.75394,[132066873]=-38.2083,[132066875]=-18.0951,[132066879]=-6.75285,[132067206]=-28.7391,[132067207]=-3.66606,[132067208]=-29.3768,[132067209]=-40.321,[132067254]=-15.4328,[132067257]=-48.9363,[132067281]=-2.5943,[132071040]=-0.101071,[132071046]=-2.03976,[132071115]=0.895524,[132071424]=-3.67949,[132071481]=-7.42357,[132071808]=1.24836,[132088325]=-116.53,[132089088]=-33.6283,[132089472]=-167.582,[132089856]=-1.59594,[132089857]=-417.543,[132089858]=-36.5156,[132089880]=-8.73308,[132089904]=-204.774,[132090240]=-3.32969,[132090264]=-65.9705,[132092928]=-126.884,[132094080]=-38.1263,[132094082]=-32.051,[132157440]=31.6124,[132157824]=-64.0223,[132157825]=14.2374,[132158592]=11.4497,[132158979]=1.95052,[132159360]=17.9811,[132171264]=-20.8699,[132171265]=-2.73123,[132171312]=-22.3368,[132171650]=-21.4583,[132171696]=-2.59364,[132171699]=-417.534,[132172032]=-0.852459,[132172033]=0.0180403,[132172035]=-176.554,[132172080]=-69.7119,[132172081]=-46.2156,[132172083]=-15.1085,[132172084]=-63.8156,[132172095]=0.685345,[132172416]=-30.1614,[132172417]=-26.0609,[132172418]=-23.1993,[132172419]=-43.162,[132172420]=-22.7194,[132172464]=-8.32563,[132172467]=-66.1842,[132172469]=-18.2013,[132172473]=-132.59,[132172478]=0.378954,[132172800]=-40.2424,[132172801]=-99.79,[132172802]=-53.0014,[132172803]=-142.537,[132172804]=-364.744,[132172805]=-80.1035,[132172848]=-59.632,[132172849]=-72.6658,[132172850]=-51.9653,[132172851]=-71.0928,[132172852]=-29.015,[132172853]=-95.8108,[132172855]=-127.811,[132172857]=-99.5643,[132172860]=-3.61911,[132172861]=-1.73736,[132172863]=-4.53578,[132173184]=-25.2171,[132173185]=-69.2495,[132173186]=-166.337,[132173187]=-255.805,[132173188]=-18.6818,[132173189]=-54.4925,[132173190]=-14.8837,[132173232]=-14.5261,[132173233]=-82.5541,[132173234]=-18.7904,[132173235]=-8.92873,[132173236]=-48.3848,[132173237]=-37.8641,[132173258]=-11.0323,[132173259]=-14.6,[132173569]=-56.1851,[132173573]=-83.615,[132174001]=-5.31871,[132174003]=-417.537,[132174005]=-6.9827,[132174336]=-4.36876,[132174337]=-11.8737,[132174389]=-64.8289,[132175872]=-6.20119,[132175877]=-14.8779,[132175920]=-0.410355,[132176256]=-13.1406,[132176257]=-13.5179,[132176304]=-1.86972,[132176305]=-0.981776,[132176307]=-15.4481,[132176640]=-10.597,[132176641]=-15.8705,[132176693]=-1.35712,[132177024]=-14.6033,[132177025]=-14.0502,[132177026]=-1.13339,[132177027]=-60.5488,[132177028]=-15.9807,[132177029]=-2.51557,[132177072]=-12.9901,[132177073]=-29.7241,[132177075]=-2.58664,[132177081]=-11.3202,[132177088]=-37.5,[132177105]=-16.4818,[132177408]=-25.8716,[132177409]=-51.81,[132177410]=-7.90444,[132177411]=-8.40044,[132177412]=-12.5179,[132177413]=-9.86838,[132177414]=-7.64148,[132177438]=-9.48652,[132177456]=-50.4089,[132177457]=-48.9638,[132177458]=-15.8936,[132177459]=-33.8619,[132177460]=-29.2111,[132177461]=-62.2507,[132177464]=-3.41862,[132177465]=-7.14714,[132177471]=-62.7247,[132177792]=-4.51266,[132177793]=-26.2019,[132177794]=-4.36524,[132177795]=-2.52704,[132177796]=-1.00253,[132177840]=-22.1629,[132177843]=-33.1577,[132177846]=-20.0169,[132177849]=-5.85391,[132178948]=-3.78661,[132181632]=-7.53615,[132181633]=-2.66275,[132181683]=-1.28513,[132182067]=-1.41143,[132182402]=-0.467642,[132182451]=-40.614,[132199320]=-44.7129,[132200449]=-417.631,[132200832]=-277.282,[132204288]=-61.9365,[132205057]=-40.6064,[132205060]=-11.9201,[132205440]=-106.186,[132227328]=-0.759824,[132228480]=-16.109,[132231936]=-8.05208,[132231937]=-2.81674,[132234240]=-2.8704,[132268032]=36.3076,[132269184]=17.8488,[132269568]=6.38294,[132269571]=1.32111,[132269573]=11.4334,[132273796]=3.67983,[132281856]=-133.759,[132281857]=-157.743,[132281858]=-3.56593,[132281859]=-15.8847,[132281907]=-29.7309,[132281908]=-4.80159,[132282240]=-129.874,[132282241]=-95.5308,[132282242]=-274.784,[132282243]=-14.2836,[132282244]=-421.907,[132282245]=-311.003,[132282264]=-119.826,[132282288]=-250.727,[132282289]=-23.4381,[132282291]=-53.5669,[132282624]=-302.624,[132282625]=-161.972,[132282627]=-68.2084,[132282628]=-2.68176,[132282673]=-69.5983,[132282675]=-113.13,[132283008]=-647.983,[132283009]=-171.258,[132283010]=-189.552,[132283011]=-167.484,[132283012]=-105.499,[132283013]=-119.299,[132283020]=-80.2995,[132283033]=-16.4921,[132283036]=-14.786,[132283037]=-14.6156,[132283057]=-91.1431,[132283058]=-7.86252,[132283059]=-15.8031,[132283060]=-213.382,[132283065]=-73.1471,[132283392]=-189.994,[132283393]=-98.7085,[132283394]=-154.817,[132283395]=-87.1759,[132283396]=-249.527,[132283397]=-342.573,[132283404]=-48.3484,[132283416]=-138.365,[132283418]=-406.444,[132283432]=-7.11014,[132283440]=-109.855,[132283441]=-139.534,[132283442]=-839.303,[132283443]=-158.28,[132283444]=-139.549,[132283445]=-164.237,[132283455]=-4.01138,[132283466]=-91.2426,[132283467]=-109.163,[132283468]=-52.1301,[132283776]=-246.914,[132283777]=-155.396,[132283778]=-260.171,[132283779]=-103.772,[132283780]=-153.278,[132283781]=-153.561,[132283800]=-3.48274,[132283801]=-18.4124,[132283824]=-6.64266,[132283825]=-360.27,[132283827]=-88.9032,[132283839]=-1.53011,[132283850]=-50.4249,[132283851]=-236.317,[132284161]=-0.329962,[132284544]=-494.889,[132284545]=-0.339076,[132284568]=-78.5092,[132284592]=1.7014,[132284593]=-584.163,[132284594]=-391.826,[132284928]=-9.02129,[132284929]=0.603576,[132284979]=-44.3378,[132286464]=-20.3569,[132286465]=-6.42956,[132286466]=-3.36061,[132286467]=-3.93595,[132286468]=-3.07803,[132286469]=-21.4566,[132286513]=-25.5382,[132286517]=-9.42341,[132286848]=-32.3342,[132286849]=-48.7977,[132286850]=-6.37756,[132286851]=-18.2884,[132286852]=-50.9409,[132286853]=-64.6413,[132286896]=-13.6027,[132286897]=-41.9225,[132286898]=-1.97524,[132286899]=-35.9167,[132286900]=-17.8231,[132286901]=-1.19944,[132286923]=-42.4652,[132287232]=-22.7511,[132287233]=-6.81833,[132287234]=-1.93359,[132287235]=-1.68135,[132287283]=-1.25004,[132287616]=-57.4141,[132287617]=-25.8773,[132287618]=-44.0298,[132287619]=-12.4791,[132287620]=-15.2533,[132287621]=-17.8901,[132287640]=-3.25382,[132287645]=-12.0552,[132287664]=-24.1312,[132287666]=-1.22229,[132287667]=-67.4445,[132287690]=-15.2791,[132287691]=-38.1247,[132288000]=-110.071,[132288001]=-55.7336,[132288002]=-100.627,[132288003]=-90.1712,[132288004]=-56.3436,[132288005]=-72.5386,[132288024]=-7.09925,[132288025]=-63.1779,[132288027]=-0.868347,[132288048]=-46.5957,[132288049]=-87.6132,[132288050]=-43.7195,[132288051]=-56.4671,[132288052]=-28.4948,[132288053]=-93.2475,[132288075]=-2.39548,[132288384]=-25.3776,[132288385]=-17.9654,[132288386]=-35.0776,[132288387]=-69.2121,[132288388]=-64.1912,[132288389]=-36.3096,[132288408]=-66.1883,[132288409]=-1.08486,[132288410]=-2.22408,[132288433]=-37.3778,[132288435]=-28.4426,[132288459]=-26.2176,[132288460]=-3.87675,[132288471]=-10.4987,[132289152]=-5.53601,[132289154]=-10.9452,[132289203]=-104.985,[132289536]=-13.544,[132292226]=-6.50065,[132292228]=-0.155308,[132292248]=0.00664731,[132292275]=-30.5528,[132292608]=-17.7872,[132292609]=-1.09798,[132292610]=-0.986993,[132292613]=-3.10203,[132292658]=-5.8685,[132292659]=-13.1664,[132292683]=-3.16146,[132292992]=-7.58617,[132292993]=-35.6641,[132293040]=-1.60687,[132310656]=-18.2321,[132311040]=-556.384,[132311042]=-389.691,[132311043]=-14.6304,[132311088]=-11.0067,[132314496]=-82.3868,[132315264]=-72.1499,[132315649]=-15.8478,[132316032]=-50.7077,[132316033]=-11.3589,[132316036]=-44.6934,[132339072]=-184.908,[132339073]=-5.53523,[132342532]=-0.634801,[132343680]=-5.93001,[132343681]=-15.679,[132343682]=-11.0722,[132343685]=-2.15887,[132344832]=-15.2869,[132344833]=-3.20436,[132344834]=-1.62187,[132344835]=-0.166561,[132344836]=-4.36597,[132379392]=4.42071,[132379776]=9.00042,[132380160]=-6.90623,[132380161]=-12.4012,[132380162]=-4.17587,[132380544]=6.23047,[132384768]=-7.30672,[132392448]=3.40613,[132392450]=-3.08586,[132392452]=9.54948,[132392454]=-168.154,[132392499]=-43.1757,[132392503]=-53.1716,[132392505]=-128.891,[132392832]=-0.779836,[132392843]=-69.6234,[132392856]=-117.064,[132392882]=-12.6988,[132392883]=-54.9642,[132392886]=-50.6381,[132392887]=-39.1143,[132392889]=-242.306,[132392890]=-115.206,[132392907]=5.32861,[132393216]=-51.5744,[132393217]=-3.70804,[132393222]=-43.6306,[132393223]=-48.2865,[132393270]=-22.1595,[132393271]=-28.7187,[132393273]=-51.4438,[132393275]=-38.1149,[132393600]=-404.334,[132393602]=-272.31,[132393603]=-362.714,[132393604]=-24.5559,[132393605]=-0.789572,[132393606]=-315.189,[132393607]=-90.642,[132393608]=-133.594,[132393609]=-23.2532,[132393610]=-10.9927,[132393611]=-301.105,[132393625]=-2.04437,[132393630]=-24.7946,[132393648]=-62.9979,[132393649]=-204.377,[132393651]=-84.7441,[132393652]=-51.2794,[132393654]=-97.9362,[132393655]=-71.9785,[132393656]=-40.5921,[132393657]=-180.435,[132393658]=-197.795,[132393659]=-159.575,[132393984]=-70.5086,[132393985]=-113.565,[132393986]=-9.24369,[132393987]=-20.056,[132393988]=-6.39265,[132393989]=-79.6932,[132393990]=-172.608,[132393991]=-298.311,[132393992]=-362.978,[132393993]=-117.793,[132393994]=-123.297,[132393995]=-76.1275,[132394009]=-11.6728,[132394013]=-98.9961,[132394032]=-23.4396,[132394033]=-61.4212,[132394034]=-0.167548,[132394035]=-43.9945,[132394036]=-131.831,[132394037]=-36.8618,[132394038]=-148.938,[132394039]=-142.112,[132394040]=-459.501,[132394041]=-209.653,[132394042]=-136.126,[132394043]=-118.233,[132394059]=4.34181,[132394368]=-389.079,[132394369]=-11.1183,[132394371]=-121.059,[132394373]=-345.852,[132394374]=-28.2665,[132394375]=-100.618,[132394376]=-360.136,[132394377]=-51.4187,[132394378]=-60.7946,[132394397]=-6.46088,[132394417]=-6.40882,[132394418]=-82.8139,[132394419]=-90.9126,[132394421]=-83.8559,[132394422]=-9.69484,[132394424]=-38.9499,[132394425]=-55.0017,[132394426]=-108.885,[132394443]=-22.0628,[132394752]=-386.032,[132394753]=2.91671,[132394758]=-34.641,[132394809]=-134.89,[132395136]=-110.17,[132395137]=-31.7604,[132395144]=8.20703,[132395187]=-8.26719,[132395190]=-0.885881,[132395193]=-142.243,[132395521]=-44.0036,[132395526]=-0.744163,[132395527]=-7.09002,[132395571]=-19.1555,[132397107]=-40.0288,[132397137]=-68.899,[132397440]=-3.24648,[132397496]=-5.06681,[132397824]=-0.28398,[132397834]=-2.90368,[132397899]=-0.323428,[132398208]=1.42569,[132398210]=0.252623,[132398214]=-6.39443,[132398215]=-24.2752,[132398218]=-56.2634,[132398219]=-13.0349,[132398259]=0.106252,[132398262]=-41.1185,[132398263]=-15.1851,[132398265]=-79.6741,[132398266]=-8.79944,[132398267]=-50.0472,[132398283]=1.86095,[132398592]=-8.03642,[132398593]=-15.2324,[132398594]=-25.0676,[132398597]=1.3129,[132398598]=-39.2888,[132398599]=-41.5527,[132398600]=-16.604,[132398601]=-10.6226,[132398602]=-26.0246,[132398641]=-39.3439,[132398643]=-30.2531,[132398646]=-27.954,[132398648]=-7.04025,[132398649]=-16.6477,[132398650]=-54.1372,[132398976]=-15.3454,[132398978]=0.0971159,[132398982]=-12.5849,[132398983]=-2.62973,[132398984]=-9.61347,[132399007]=-0.661553,[132399024]=0.134965,[132399027]=1.87193,[132399031]=-18.7117,[132399032]=-76.8965,[132399033]=-11.4479,[132399034]=-44.7891,[132399360]=3.27862,[132402822]=-30.6866,[132402823]=-21.2895,[132402871]=-0.356559,[132402875]=-23.1041,[132403206]=-35.6496,[132403211]=-7.54005,[132403257]=-6.24474,[132403588]=1.3983,[132404019]=-43.8575,[132420096]=-322.778,[132420100]=-125.442,[132420552]=-68.4024,[132421248]=-174.277,[132421249]=-137.321,[132421251]=-166.458,[132421272]=-112.363,[132421320]=-68.7142,[132421632]=-301.856,[132421634]=-12.4273,[132421635]=-85.4629,[132421636]=-19.2098,[132421637]=-0.894889,[132421658]=-348.082,[132421680]=-8.47907,[132421681]=-209.719,[132422016]=-632.41,[132422017]=-88.5137,[132422018]=-80.108,[132422019]=-27.1975,[132422784]=-58.5726,[132422808]=3.85511,[132425092]=-0.384404,[132425856]=-22.0272,[132425857]=-5.54477,[132425883]=-7.35092,[132425904]=-106.027,[132426240]=-35.6264,[132426241]=-0.842715,[132426312]=-33.3151,[132426624]=-42.4103,[132430848]=-53.6113,[132430850]=-54.2608,[132449664]=-7.80006,[132449667]=-15.9039,[132450816]=-18.6687,[132453120]=-0.408185,[132453121]=-3.06042,[132454272]=-0.829664,[132454273]=-8.7259,[132454274]=-2.50903,[132454275]=-7.19339,[132454276]=-10.2031,[132455424]=-6.43527,[132489600]=-1.08174,[132490369]=2.44418,[132490371]=-6.46642,[132490752]=17.824,[132490757]=8.67424,[132491136]=4.26914,[132491139]=16.5513,[132491141]=2.83303,[132495746]=23.9868,[132503040]=-5.77755,[132503041]=-295.183,[132503043]=-14.0737,[132503091]=-474.648,[132503114]=-1.99406,[132503115]=-8.77074,[132503424]=-9.43143,[132503425]=-61.2479,[132503427]=0.307935,[132503428]=-31.6337,[132503472]=-41.0599,[132503475]=-93.1786,[132503481]=-57.9892,[132503482]=-12.4095,[132503859]=-12.7341,[132503865]=-13.8865,[132504192]=-63.3746,[132504193]=-210.643,[132504194]=-34.3923,[132504195]=-397.152,[132504196]=-49.2078,[132504197]=-88.5599,[132504198]=-57.1582,[132504218]=-11.1247,[132504240]=-137.339,[132504241]=-8.48862,[132504242]=-1.25134,[132504244]=-80.4908,[132504247]=-17.3715,[132504249]=-49.6908,[132504266]=-242.894,[132504576]=-146.039,[132504577]=-342.406,[132504578]=-421.513,[132504579]=-127.541,[132504580]=-70.6934,[132504581]=-61.5219,[132504582]=-88.7824,[132504600]=-40.3041,[132504601]=-6.46248,[132504602]=-4.73109,[132504624]=-341.715,[132504625]=-48.4167,[132504626]=-64.5123,[132504627]=-765.646,[132504628]=-80.8578,[132504629]=-476.969,[132504630]=-79.673,[132504631]=-61.9522,[132504633]=-38.8153,[132504637]=-294.501,[132504650]=-4.45616,[132504651]=-4.14699,[132504652]=-1.99243,[132504960]=-54.5589,[132504961]=-274.792,[132504962]=-32.4617,[132504964]=-57.371,[132504965]=-18.877,[132504966]=-29.2442,[132504967]=-18.0103,[132504969]=-8.01586,[132504984]=-18.392,[132504985]=-156.608,[132505009]=-14.0304,[132505011]=-16.8485,[132505016]=-69.6436,[132505017]=-159.191,[132505034]=-9.16614,[132505035]=-5.69585,[132505036]=-4.91705,[132505779]=-421.327,[132505785]=-55.4266,[132506112]=-269.984,[132507648]=-0.573986,[132507649]=-0.540465,[132507706]=-2.20793,[132508033]=-23.8049,[132508034]=-7.30323,[132508418]=-28.7753,[132508473]=-3.83096,[132508803]=-2.68311,[132508804]=-14.8101,[132508848]=-62.0913,[132508851]=-122.12,[132508854]=1.30094,[132508857]=-38.4911,[132509184]=-51.744,[132509185]=-11.5628,[132509186]=-17.2616,[132509187]=-18.9077,[132509188]=-49.5376,[132509189]=-7.06714,[132509190]=-8.84894,[132509209]=-7.56963,[132509232]=-35.9022,[132509238]=-48.2307,[132509241]=-19.3471,[132509243]=-14.6099,[132509260]=-32.6252,[132509265]=-13.7147,[132509568]=-19.3943,[132509569]=-11.0275,[132509570]=-15.2851,[132509571]=-1.08021,[132509572]=-1.00928,[132509573]=-4.58848,[132509577]=-2.02878,[132509622]=-54.5969,[132509625]=-14.6368,[132509643]=-9.6793,[132510720]=-2.06698,[132513459]=-21.7483,[132513483]=-13.903,[132513792]=-0.517016,[132513793]=-1.17497,[132513797]=-0.568903,[132513843]=-36.5114,[132514176]=-11.6675,[132531456]=-91.0043,[132531840]=-205.131,[132532224]=-147.702,[132532225]=-238.707,[132532226]=-19.4725,[132532227]=-76.647,[132532228]=-60.5458,[132532248]=-24.5003,[132532272]=-33.2516,[132533376]=-40.4137,[132536472]=-36.3974,[132536832]=-141.149,[132536833]=-89.9432,[132536834]=0.568751,[132546432]=2.90867,[132560256]=-3.13554,[132563712]=-1.36207,[132564866]=-4.86495,[132569472]=-1.10552,[132569477]=-5.31386,[132600192]=-3.64471,[132600193]=5.82248,[132600576]=31.0767,[132600965]=11.9896,[132601344]=36.5353,[132601347]=1.37393,[132601728]=17.9061,[132605568]=-4.25194,[132605569]=4.28254,[132610560]=0.983398,[132613632]=-437.059,[132613633]=-20.2605,[132613634]=-13.6769,[132613636]=-15.3834,[132613637]=-8.65649,[132613656]=-33.9434,[132613658]=-556.437,[132613683]=-124.025,[132613686]=-16.3786,[132614016]=-98.2814,[132614017]=-254.807,[132614019]=-22.9669,[132614020]=-59.0288,[132614021]=-27.0072,[132614040]=-666.083,[132614045]=-7.19694,[132614067]=-759.872,[132614068]=0.486891,[132614079]=0.179933,[132614090]=-95.9324,[132614091]=-119.474,[132614092]=-102.727,[132614400]=-509.403,[132614401]=-53.7546,[132614403]=-5.25448,[132614424]=-158.808,[132614425]=1.35603,[132614448]=-33.8276,[132614451]=-530.84,[132614474]=1.65296,[132614475]=-0.327972,[132614784]=-433.78,[132614785]=-271.049,[132614786]=-339.448,[132614787]=-113.04,[132614788]=-125.475,[132614789]=-290.474,[132614808]=-182.303,[132614832]=-582.354,[132614837]=-18.1383,[132614858]=-23.1114,[132614859]=-202.451,[132615168]=-149.503,[132615169]=-143.542,[132615170]=-104.028,[132615171]=-146.963,[132615172]=-171.639,[132615173]=-101.973,[132615192]=-126.443,[132615194]=-17.054,[132615197]=-23.2522,[132615216]=-508.749,[132615217]=-453.548,[132615218]=-121.321,[132615219]=-847.105,[132615220]=-441.24,[132615221]=-245.294,[132615225]=-10.6091,[132615231]=-17.6682,[132615242]=-16.2158,[132615243]=-331.399,[132615244]=-53.3047,[132615552]=-87.2122,[132615553]=-418.246,[132615554]=-158.734,[132615555]=-184.447,[132615556]=-72.9867,[132615557]=-53.5691,[132615564]=-2.05703,[132615576]=0.613963,[132615600]=-99.8519,[132615601]=-5.11327,[132615602]=-23.1123,[132615603]=-450.719,[132615604]=-85.3563,[132615937]=0.221964,[132616320]=-131.772,[132616323]=-70.0675,[132616371]=-28.7714,[132616704]=-57.4839,[132616708]=-18.3721,[132618240]=-12.4831,[132618241]=-1.57378,[132618243]=-2.29303,[132618244]=-11.592,[132618264]=-6.98396,[132618314]=-6.84657,[132618315]=-51.305,[132618624]=-4.93572,[132618625]=-28.8193,[132618626]=-23.3213,[132618627]=-21.3263,[132618628]=-7.15281,[132618648]=-46.2108,[132618672]=-3.99778,[132618673]=-1.00031,[132618675]=-1.54527,[132619008]=-2.95017,[132619012]=-6.43734,[132619392]=-20.4822,[132619393]=-29.1901,[132619394]=-85.3527,[132619395]=-41.1752,[132619396]=-74.4175,[132619397]=-18.497,[132619405]=0.144942,[132619443]=-47.0139,[132619446]=11.0873,[132619467]=-44.1556,[132619776]=-21.7644,[132619777]=-24.7309,[132619778]=-115.102,[132619779]=-25.43,[132619780]=-21.8706,[132619781]=-23.2481,[132619800]=-1.42052,[132619801]=-38.8158,[132619802]=-71.4101,[132619803]=-0.138341,[132619824]=-54.7905,[132619825]=-24.8952,[132619826]=-37.418,[132619827]=-99.1475,[132619828]=-74.0441,[132619829]=-35.8367,[132619851]=-18.5836,[132619852]=-2.63666,[132620160]=-60.8304,[132620161]=-53.8941,[132620162]=-15.3149,[132620163]=-28.3914,[132620164]=-24.9715,[132620165]=-33.8234,[132620184]=-1.15146,[132620208]=-45.93,[132620209]=-40.8125,[132620210]=-50.7037,[132620211]=-9.73324,[132620212]=-51.7147,[132620235]=-49.1427,[132620928]=-5.06325,[132621003]=-0.962764,[132624000]=-38.4681,[132624001]=-0.186399,[132624002]=-49.8512,[132624003]=-1.83998,[132624384]=-8.11035,[132624385]=-4.45377,[132624386]=-33.2309,[132624388]=-2.6772,[132624768]=-11.3037,[132624773]=-0.40756,[132624819]=-28.7886,[132641280]=-116.654,[132641281]=-28.4767,[132641305]=-167.079,[132641664]=-411.146,[132642432]=-180.107,[132642434]=-48.0506,[132642435]=-109.226,[132642816]=-11.1402,[132642817]=-44.2109,[132642818]=-32.5474,[132642819]=-67.5641,[132642840]=-421.24,[132642864]=-50.7501,[132643201]=-94.7235,[132643202]=-10.3099,[132644352]=-39.5118,[132645888]=-0.406404,[132646656]=-0.474802,[132647424]=-25.5441,[132647425]=-111.742,[132647426]=-45.6985,[132647808]=-1.5419,[132647809]=-12.7142,[132670848]=-7.75634,[132670849]=-13.4057,[132670851]=-17.526,[132724614]=-63.9649,[132724992]=-36.2214,[132725376]=-0.739398,[132725377]=-45.7839,[132725382]=-326.517,[132725414]=3.92252,[132725424]=-7.03438,[132725427]=-106.1,[132725451]=-8.93469,[132725766]=-387.894,[132725767]=-313.456,[132725768]=-7.87221,[132725771]=-417.659,[132725811]=-28.8381,[132725835]=-23.307,[132726144]=-201.626,[132726146]=-11.8689,[132726147]=-33.4286,[132726150]=-42.8213,[132726168]=-7.49591,[132730368]=-18.4077,[132730374]=-24.4838,[132730375]=-5.10282,[132730419]=-13.8911,[132834816]=-100.714,[132834817]=-14.3885,[132834819]=-38.7062,[132834821]=-206.962,[132834867]=-68.7772,[132835200]=-1.77879,[132835206]=-48.1143,[132835248]=-2.91255,[132835249]=-68.8642,[132835251]=-7.43503,[132835252]=-1.9753,[132835584]=-35.0741,[132835635]=-36.8782,[132835968]=-37.2954,[132835969]=-197.811,[132835971]=-102.831,[132835972]=-102.74,[132835973]=-47.2493,[132836016]=-77.9168,[132836018]=-25.5668,[132836019]=-74.4863,[132836020]=-111.819,[132836021]=-61.2474,[132836352]=-74.6209,[132836353]=-80.5924,[132836354]=-50.8493,[132836355]=-36.1092,[132836356]=-32.5869,[132836357]=-282.466,[132836400]=-328.945,[132836401]=-48.0596,[132836402]=-99.9378,[132836403]=-127.575,[132836404]=-121.135,[132836405]=-367.918,[132836427]=-76.3083,[132836736]=-5.89632,[132836737]=-50.2555,[132836738]=-74.2994,[132836739]=-283.283,[132836740]=-48.3211,[132836741]=-136.1,[132836784]=-13.576,[132836785]=-39.3672,[132836787]=-92.8619,[132837171]=-65.9785,[132837173]=-59.0292,[132837504]=-474.637,[132837505]=-5.05462,[132837507]=-37.2834,[132837554]=-25.2741,[132837555]=-36.6361,[132839424]=-2.07639,[132839429]=-0.925864,[132839808]=-49.2662,[132840243]=-17.0501,[132840576]=-52.8108,[132840577]=-27.7311,[132840578]=-17.853,[132840579]=-4.2963,[132840580]=-9.73335,[132840624]=-1.18956,[132840627]=-109.947,[132840960]=-22.5382,[132840961]=-24.8035,[132840963]=-18.0266,[132840964]=-2.74678,[132840965]=-19.3933,[132840966]=-10.0239,[132841008]=-24.9596,[132841009]=-30.9603,[132841011]=-2.03135,[132841035]=-36.1596,[132841344]=-14.227,[132841345]=-2.04546,[132841356]=-0.153403,[132841394]=-1.80658,[132841395]=-45.1983,[132841396]=-51.6801,[132841397]=-85.347,[132845619]=-1.04373,[132846003]=-0.693774,[132846004]=-0.0678731,[132867072]=-168.946,[132945408]=-126.043,[132945409]=-40.4816,[132945413]=-632.388,[132945459]=-56.116,[132945483]=-63.7779,[132945792]=-97.092,[132945793]=-65.1864,[132945794]=-75.4082,[132945795]=-27.4725,[132945796]=-16.789,[132945797]=-43.9629,[132945840]=-109.507,[132945841]=-85.6566,[132945842]=-24.9078,[132945843]=-16.6367,[132945867]=-1.72686,[132946176]=-99.3034,[132946177]=-235.2,[132946179]=-51.2574,[132946180]=-28.4745,[132946181]=-26.1573,[132946227]=-3.25519,[132946560]=-123.576,[132946561]=-84.3605,[132946562]=-316.359,[132946563]=-89.645,[132946564]=-72.6706,[132946565]=-108.435,[132946585]=-204.771,[132946608]=-103.532,[132946609]=-55.1984,[132946610]=-69.7912,[132946611]=-11.9777,[132946613]=-50.1567,[132946623]=-175.617,[132946635]=-178.533,[132946944]=-225.16,[132946945]=-337.976,[132946946]=-644.201,[132946947]=-149.589,[132946948]=-262.248,[132946949]=-140.733,[132946968]=-120.569,[132946969]=-455.8,[132946973]=-26.4825,[132946992]=-309.377,[132946993]=-167.802,[132946994]=-165.344,[132946995]=-347.918,[132946996]=-98.9539,[132946997]=-85.7971,[132947018]=-143.963,[132947019]=-530.89,[132947020]=-27.4434,[132947328]=-121.578,[132947329]=-312.679,[132947330]=-188.318,[132947331]=-124.646,[132947332]=-156.029,[132947333]=-468.481,[132947352]=-3.76738,[132947355]=-90.9168,[132947377]=-8.34354,[132947379]=-55.2627,[132947380]=-65.6701,[132947381]=-41.6642,[132947402]=-556.379,[132947403]=-32.0248,[132947712]=-33.1753,[132947760]=-49.5843,[132947763]=-33.3469,[132948096]=-23.5045,[132948097]=-18.9928,[132948101]=-220.594,[132948145]=-11.0731,[132948146]=-6.71889,[132948149]=0.867831,[132948170]=-14.3223,[132948480]=-235.202,[132948481]=-165.571,[132948484]=-87.8284,[132950016]=-12.9133,[132950017]=-16.2958,[132950018]=-1.75824,[132950019]=-0.903128,[132950020]=-17.7769,[132950021]=-28.197,[132950064]=-1.09774,[132950065]=-24.627,[132950067]=-6.1695,[132950091]=-15.4142,[132950400]=-16.0446,[132950402]=-78.7826,[132950403]=-0.792291,[132950404]=-5.04132,[132950450]=-43.1047,[132950451]=-14.7944,[132950475]=-17.6546,[132950784]=-8.06209,[132950835]=-22.5644,[132951168]=-42.5984,[132951169]=-45.3473,[132951170]=-26.3676,[132951171]=-66.4076,[132951172]=-38.8559,[132951173]=-24.6592,[132951192]=-85.9433,[132951194]=-45.5568,[132951216]=-12.0579,[132951217]=-19.8393,[132951219]=-36.7432,[132951221]=-23.9571,[132951242]=-0.0203393,[132951243]=-84.6053,[132951552]=-34.9787,[132951553]=-115.366,[132951554]=-78.8937,[132951555]=-46.9824,[132951556]=-87.7362,[132951557]=-41.1097,[132951600]=-27.7933,[132951601]=-15.4653,[132951602]=-74.7595,[132951603]=-31.5175,[132951604]=-39.5079,[132951605]=-98.2682,[132951626]=-12.7804,[132951936]=-18.9708,[132951937]=-34.0886,[132951938]=-37.8853,[132951939]=-56.3469,[132951940]=-7.65159,[132951941]=-39.2165,[132951960]=-2.18134,[132951961]=-35.5832,[132951984]=-23.0674,[132951985]=-10.2669,[132951987]=-28.3212,[132951989]=-24.1934,[132952011]=-6.99166,[132952704]=-23.6276,[132955780]=-0.895467,[132955827]=-0.147056,[132956160]=-13.9478,[132956161]=-0.352209,[132956164]=-3.44292,[132956208]=-4.07914,[132956211]=-20.8339,[132956235]=-0.395586,[132956595]=-0.818723,[133043713]=-9.38426,[133043714]=-10.5732,[133043715]=-3.96925,[133047936]=-5.56094,[133056000]=0.661535,[133056006]=-69.2309,[133056007]=-70.7596,[133056384]=2.95375,[133056435]=3.636,[133057152]=-11.1016,[133057153]=-9.9716,[133057154]=-13.6018,[133057156]=-3.86946,[133057157]=-24.1667,[133057158]=-222.261,[133057159]=-190.856,[133057160]=-147.609,[133057161]=-75.3555,[133057162]=-128.298,[133057163]=-52.5683,[133057181]=-17.2514,[133057207]=-68.9105,[133057209]=-237.287,[133057233]=-21.2883,[133057536]=-19.9215,[133057539]=-14.3809,[133057542]=-129.418,[133057543]=-128.389,[133057544]=-93.0162,[133057545]=-267.668,[133057547]=-370.199,[133057560]=-0.641484,[133057590]=-96.8778,[133057591]=-20.6312,[133057593]=-134.563,[133057920]=-4.44289,[133057926]=-172.049,[133057927]=-35.4741,[133057928]=-14.0419,[133057929]=-343.037,[133057930]=-37.5501,[133057995]=-4.7374,[133058304]=-43.8469,[133058763]=-32.9785,[133059078]=-84.5276,[133060992]=-0.355512,[133061376]=-0.367897,[133061760]=-0.630652,[133061762]=-11.2688,[133061765]=2.32642,[133061766]=-42.4581,[133061767]=-26.3019,[133061769]=-0.525624,[133061771]=-0.31245,[133062144]=-1.30638,[133062147]=-5.46334,[133062150]=-67.5992,[133062151]=-11.7443,[133062152]=-33.7159,[133062153]=-21.5419,[133062169]=-1.52434,[133062219]=3.08097,[133062534]=-73.5019,[133062535]=-1.19858,[133062561]=-0.89319,[133066368]=-3.69237,[133066374]=-13.3904,[133066758]=-26.0896,[133066763]=-0.386265,[133066809]=-24.9636,[133084416]=-92.1629,[133084800]=-53.3932,[133084801]=-32.039,[133085184]=-110.943,[133085185]=-248.912,[133085187]=-76.6149,[133085188]=-129.042,[133085572]=-316.143,[133089408]=-9.70446,[133089456]=-29.1967,[133089792]=-95.8806,[133089793]=-34.3176,[133153920]=4.69055,[133166592]=-51.8601,[133166593]=-14.6651,[133166595]=-11.0591,[133166597]=-2.53633,[133166643]=-0.483455,[133166976]=-54.4115,[133166978]=-64.7607,[133166980]=-27.1094,[133166982]=-13.0184,[133167024]=-63.2629,[133167025]=-92.1502,[133167027]=-169.785,[133167028]=-21.2409,[133167052]=-107.298,[133167057]=-16.634,[133167360]=-0.704511,[133167361]=-198.989,[133167363]=-36.593,[133167364]=-12.8965,[133167365]=-16.8975,[133167384]=-24.7737,[133167408]=-37.6389,[133167411]=-50.5281,[133167744]=-58.883,[133167745]=-48.0675,[133167746]=-97.4161,[133167747]=-115.723,[133167748]=-128.536,[133167749]=-93.5135,[133167750]=-12.4615,[133167769]=-12.9458,[133167774]=-76.0442,[133167792]=-177.428,[133167793]=-52.9002,[133167794]=-156.183,[133167795]=-96.7714,[133167801]=-18.6718,[133167818]=-4.72453,[133167819]=-78.0125,[133168128]=-275.656,[133168129]=-64.3541,[133168130]=-90.5085,[133168132]=-215.338,[133168133]=-17.9303,[133168134]=-25.6002,[133168139]=-34.1317,[133168152]=-27.0515,[133168153]=-20.3848,[133168158]=-54.8888,[133168176]=-476.092,[133168177]=-37.0967,[133168178]=-145.541,[133168179]=-204.945,[133168180]=-31.6757,[133168181]=-65.9648,[133168185]=-9.37931,[133168203]=-143.179,[133168512]=-224.934,[133168513]=-51.9013,[133168515]=-114.442,[133168516]=-2.77934,[133168518]=-34.7228,[133168519]=-66.6943,[133168520]=-34.932,[133168522]=-19.0605,[133168536]=-10.1041,[133168560]=-436.925,[133168561]=-133.815,[133168562]=-155.412,[133168563]=-180.36,[133168564]=-140.797,[133168565]=-79.6658,[133168586]=-133.548,[133168945]=-27.8198,[133168947]=-109.702,[133169280]=-283.836,[133169688]=-28.5942,[133171200]=-68.2174,[133171202]=-2.54091,[133171203]=-0.470962,[133171251]=-144.774,[133171584]=-4.95275,[133171585]=-0.526884,[133171586]=-19.8305,[133171587]=-8.18228,[133171588]=-5.50898,[133171635]=-102.686,[133171968]=-6.44044,[133171992]=-61.4279,[133172352]=-15.1883,[133172353]=-19.0102,[133172354]=-1.76392,[133172357]=-42.508,[133172377]=-0.0511527,[133172400]=-15.8382,[133172401]=-13.7563,[133172402]=-64.2619,[133172403]=-28.2793,[133172404]=-14.4606,[133172426]=-17.3826,[133172427]=-55.8479,[133172736]=-65.6107,[133172737]=-45.1965,[133172738]=-64.7238,[133172739]=-45.7014,[133172740]=-25.2811,[133172784]=-8.43188,[133172785]=-9.31241,[133172786]=-28.0765,[133172787]=-28.1898,[133172789]=-15.3513,[133172793]=-25.6248,[133173120]=-26.9821,[133173121]=-6.60303,[133173122]=-0.874597,[133173125]=-12.3968,[133173126]=-8.1341,[133173144]=-20.9637,[133173168]=-3.61613,[133173169]=-32.5191,[133173170]=-37.5445,[133173171]=-28.9556,[133173172]=-0.43969,[133173173]=-0.921338,[133173196]=-1.18895,[133173555]=-16.313,[133176960]=-20.9876,[133177008]=-4.13063,[133177011]=-71.4172,[133177344]=-3.38421,[133177345]=-0.52209,[133177346]=-12.6226,[133177392]=-73.0669,[133177395]=-0.368548,[133177728]=-15.0196,[133177752]=-31.2107,[133177779]=-22.5906,[133194242]=-430.028,[133195396]=-33.9489,[133195824]=-171.909,[133264971]=1.8418,[133265280]=-3.16247,[133277184]=-28.1624,[133277186]=-6.57152,[133277187]=-102.178,[133277188]=-9.07162,[133277189]=-14.2967,[133277233]=-27.5394,[133277235]=-0.642903,[133277236]=-45.0784,[133277568]=-76.0288,[133277569]=-91.6729,[133277570]=-136.078,[133277571]=-91.4481,[133277572]=-798.702,[133277573]=-154.913,[133277592]=-69.683,[133277593]=-27.7979,[133277595]=-12.7362,[133277616]=-61.4344,[133277617]=-67.0304,[133277619]=-52.456,[133277620]=-19.2793,[133277621]=-30.157,[133277643]=-1.74726,[133277952]=-87.0457,[133277953]=-99.5344,[133277955]=-12.9833,[133278003]=-36.5977,[133278026]=-2.09656,[133278336]=-315.778,[133278337]=-106.977,[133278338]=-416.522,[133278339]=-124.059,[133278340]=-206.853,[133278341]=-97.8947,[133278344]=-31.0676,[133278360]=-56.5023,[133278384]=-7.12159,[133278385]=-125.8,[133278386]=-14.2884,[133278387]=-55.2696,[133278388]=-217.03,[133278389]=-18.7023,[133278410]=-114.322,[133278411]=-101.847,[133278412]=-154.379,[133278720]=-432.234,[133278721]=-155.764,[133278722]=-362.613,[133278723]=-181.568,[133278724]=-407.195,[133278725]=-338.216,[133278744]=-68.5498,[133278745]=-98.0394,[133278746]=-61.5413,[133278747]=-172.745,[133278748]=-19.2572,[133278749]=-102.824,[133278768]=-180.319,[133278769]=-315.128,[133278770]=-332.187,[133278771]=-432.017,[133278772]=-193.334,[133278773]=-327.292,[133278794]=-164.892,[133278795]=-116.574,[133278796]=-93.337,[133279104]=-227.029,[133279105]=-337.505,[133279106]=-260.339,[133279107]=-374.427,[133279108]=-111.23,[133279109]=-165.004,[133279130]=-39.9111,[133279132]=-28.8651,[133279152]=-36.2762,[133279153]=-122.785,[133279154]=-281.803,[133279155]=-195.46,[133279156]=-190.199,[133279157]=-181.611,[133279179]=-0.843007,[133279488]=-15.8433,[133279491]=-93.3098,[133279539]=-109.816,[133279872]=-842.713,[133279873]=-102.113,[133279876]=-3.06255,[133279923]=-271.236,[133279947]=0.597542,[133280256]=-198.502,[133280280]=-556.318,[133281792]=-2.37056,[133281793]=-1.98596,[133281794]=-19.5346,[133281797]=-8.42708,[133281867]=-1.89905,[133282176]=-9.86933,[133282177]=-2.06177,[133282178]=-41.7619,[133282179]=-0.572435,[133282180]=-1.79997,[133282224]=-3.67842,[133282227]=-187.609,[133282560]=-6.06938,[133282944]=-73.8572,[133282945]=-52.142,[133282946]=-125.142,[133282947]=-39.9616,[133282948]=-35.7522,[133282949]=-40.905,[133282968]=-2.82224,[133282971]=-58.6889,[133282992]=-76.0544,[133282993]=-53.9398,[133282994]=-27.2814,[133282995]=-39.2357,[133282996]=-3.04043,[133283328]=-70.4841,[133283329]=-46.3629,[133283330]=-60.0129,[133283331]=-53.8686,[133283332]=-32.4526,[133283333]=-33.3814,[133283352]=-223.769,[133283353]=-22.7817,[133283355]=-28.3857,[133283376]=-47.7892,[133283377]=-33.4914,[133283378]=-89.5818,[133283379]=-146.379,[133283380]=-73.1147,[133283381]=-66.4927,[133283402]=-48.4807,[133283403]=-55.4546,[133283404]=-21.2649,[133283712]=-61.6701,[133283713]=-72.7071,[133283714]=-34.1984,[133283715]=-91.5038,[133283716]=-44.2669,[133283717]=-14.9793,[133283736]=-2.64767,[133283760]=-81.8603,[133283761]=-0.271131,[133283763]=-74.4428,[133283765]=-95.9382,[133284480]=-25.3993,[133284482]=-68.5965,[133284483]=-14.6018,[133284531]=-21.4609,[133284864]=-14.3449,[133287552]=-3.42068,[133287553]=-86.9167,[133287603]=-17.0436,[133287627]=-47.3222,[133287936]=-6.54119,[133287937]=-31.8486,[133287938]=-0.652299,[133287939]=-25.2522,[133287960]=-0.330421,[133287987]=-68.627,[133288011]=-29.9759,[133288320]=-45.7352,[133288321]=-63.7567,[133288325]=-5.55484,[133288370]=-33.8197,[133288371]=-0.356,[133305216]=-16.8076,[133305984]=-50.5052,[133309440]=-0.435724,[133311052]=-11.1707,[133485387]=26.5197,[133499523]=-33.7912,[133499955]=-5.81656,[133500339]=-103.946,[133609346]=-3.09295,[133610112]=-54.132,[133610115]=-76.4828,[133610116]=-369.149,[133610136]=-25.4336,[133610496]=-18.4257,[133610498]=5.28666,[133610570]=-362.771,[133638216]=-556.344,[133748736]=5.65488,[133817523]=20.5771,[133818240]=57.3106,[133831680]=-130.895,[133831684]=-57.2997,[133831731]=-154.906,[133835136]=-14.3523,[133927296]=35.9129,[133928448]=45.0707,[133940736]=-259.216,[133941888]=-458.179,[133941890]=7.15093,[133941912]=-335.106,[133942272]=-184.548,[133942276]=9.23908,[133942296]=-119.844,[133942346]=-236.638,[133942708]=-138.431,[133943040]=-113.822,[134385408]=-10.0564,[134412672]=10.7398,[134494080]=-59.796,[134605056]=-2.40016,[134605440]=-82.2824,[134605515]=-748.25,[134606208]=-5.97057};
// AE2: offline, per-role option Q-learning. No game state writes or outcome stream.
local function ar(o,k,f=null){if(o==null)return f;try{local v=o[k];return v==null?f:v;}catch(err){return f;}}
local function an(o,k,f=0){local v=ar(o,k,f);return typeof v=="integer"||typeof v=="float"?v:f;}
local function aa(v){return v<0?-v:v;}
local function amin(a,b){return a<b?a:b;}
local function amax(a,b){return a>b?a:b;}
local function rand01(){AE_SEED=(AE_SEED*1664525+1013904223)&0x7fffffff;return AE_SEED/2147483648.0;}
local function qget(s,a){local key=s*AE_PALETTE.len()+a;return key in AE_Q?AE_Q[key]:0.0;}
local function chapter(ev,native_stage){
    if(typeof ev!="string")return native_stage;
    if(AE_ROLE=="flandre" && ev=="flandre_stage1")return 0; // Hub/prologue, not route chapter1.
    local prefix=AE_ROLE+"_stage";
    if(ev.find(prefix)==0){try{return ev.slice(prefix.len(),prefix.len()+1).tointeger();}catch(err){}}
    return native_stage;
}
local astage=-1,aphase=0,amaxhp=-1,alife=-1,acont=-1;
local function phase_update(st,ct,p,e){
    local mx=an(e,"life_max"),hp=an(e,"life");
    if(st!=astage || ct!=acont){astage=st;aphase=0;amaxhp=-1;alife=-1;acont=ct;}
    if(mx>1 && an(p,"life")>0){
        if(amaxhp>1 && (mx!=amaxhp || (alife<=0 && hp>0)))++aphase;
        amaxhp=mx;alife=hp;
    }
    return aphase;
}
// Read-only projectile/telegraph observation. Private guard buffers belong to the agent.
local threat_level=0,attack_axis=0,threat_score=0.0,threat_last=-1000;
local evade_until=-1,evade_keys=[];
local function observe_threat(n,p,e){
    if(n<threat_last+6)return;
    threat_last=n;
    local x=an(p,"x"),y=an(p,"y"),ex=an(e,"x"),ey=an(e,"y");
    stage7_scan(n,p,e,x,y);
    local world=ar(::getroottable(),"world");
    local left=an(world,"left"),right=an(world,"right",1280);
    if(right<=left){left=0;right=1280;}
    threat_score=stage7_path_risk(n,x,y,an(p,"vx")*0.3,an(p,"vy")*0.3,left,right,ex,ey);
    local motion=ar(e,"motion","");attack_axis=0;
    if(typeof motion=="string"){
        if(motion.find("side")!=null || motion.find("shoot")!=null)attack_axis=1;
        else if(motion.find("upper")!=null || motion.find("up")!=null)attack_axis=2;
        else if(motion.find("rod")!=null || motion.find("down")!=null || motion.find("dive")!=null)attack_axis=3;
    }
    threat_level=threat_score<0.4?0:(threat_score<2.0?1:(threat_score<6.0?2:3));
    if(guard_warning!="" && threat_level<2)threat_level=2;
    if(attack_axis>0 && an(e,"weak_time")<=0 && aa(ex-x)<240 && aa(ey-y)<150 && threat_level<2)threat_level=2;
}
local function reactive_evade(n,p,e,aerial){
    if(n<evade_until && evade_keys.len()>0)return clone evade_keys;
    local x=an(p,"x"),y=an(p,"y"),ex=an(e,"x"),ey=an(e,"y");
    local world=ar(::getroottable(),"world"),left=an(world,"left"),right=an(world,"right",1280);
    local top=an(world,"top"),bottom=an(world,"bottom",352);
    if(right<=left){left=0;right=1280;}
    local paths=[["LEFT",null,-6.0,0.0],["RIGHT",null,6.0,0.0],
      ["LEFT","UP",-4.3,-5.5],["RIGHT","UP",4.3,-5.5],
      ["LEFT","DOWN",-4.3,5.2],["RIGHT","DOWN",4.3,5.2]];
    local best=1e30,pick=paths[0];
    foreach(i,path in paths){
        if(i>=4 && ar(p,"ground")==true)continue;
        local score=stage7_path_risk(n,x,y,path[2],path[3],left,right,ex,ey,an(p,"vx")*0.25,an(p,"vy")*0.25,3);
        if(y+path[3]*18<top+16 || y+path[3]*18>bottom-12)score+=4.0;
        if(x+path[2]*18<left+24 || x+path[2]*18>right-24)score+=4.0;
        if(aerial && i<2)score+=0.4;
        if(!aerial && i>=2)score+=0.2;
        if(attack_axis==1 && aa(y+path[3]*18-ey)<85 && aa(x+path[2]*18-ex)<260)score+=3.0;
        if(attack_axis==2 && y+path[3]*18<ey+50 && aa(x+path[2]*18-ex)<170)score+=3.0;
        if(attack_axis==3 && y+path[3]*18>ey-50 && aa(x+path[2]*18-ex)<170)score+=3.0;
        // With no immediate danger, keep useful spacing instead of fleeing forever.
        if(threat_level==0)score+=aa(aa(ex-(x+path[2]*12))-AE_NEAR)*0.002;
        if(score<best){best=score;pick=path;}
    }
    local keys=[pick[0]];if(pick[1]!=null)keys.append(pick[1]);
    local b1=an(ar(::getroottable(),"_vpad1"),"button1");
    local motion=ar(p,"motion","");
    local grazing=typeof motion=="string" && motion.find("graze")!=null;
    if(an(p,"dash_limit")<2 && (b1<=3 || grazing))keys.append("Z");
    evade_keys=clone keys;evade_until=n+6;
    return keys;
}

local function state_id(st,ph,p,e){
    if(st<1 || st>8 || ph<0 || ph>=16)throw "AE2 observation range exceeded";
    local dx=an(e,"x")-an(p,"x"),dy=an(e,"y")-an(p,"y");
    local s=st*16+ph;
    s=s*3+(aa(dx)<AE_NEAR?0:(aa(dx)<AE_FAR?1:2));
    s=s*2+(dx>=0?1:0);
    s=s*3+(dy< -48?0:(dy>48?2:1));
    s=s*2+(ar(p,"ground")==true?1:0);
    s=s*2+(an(e,"weak_time")>0?1:0);
    s=s*2+(an(e,"baria_life")>0?1:0);
    s=s*3+(an(p,"life")<=AE_CRITICAL?0:(an(p,"life")<=AE_CAUTION?1:2));
    local wm=an(p,"water_charge_max",100);
    local wet=an(p,"water_pre_charge"),power=an(p,"power_charge");
    local resource=power>0?3:(wm>0 && wet>=wm?2:(wet>0?1:0));
    if(AE_ROLE=="yorigami_js")resource=an(ar(p,"shion"),"mode").tointeger()&3;
    s=s*4+resource;
    local energy=an(p,"dash_limit");
    s=s*3+(energy<1?2:(energy<2?1:0));
    s=s*4+((an(e,"com_count").tointeger() & 3));
    return s*16+threat_level*4+attack_axis;
}
local function potential(p){
    // Signed bounded resource potential: gain/spend cycles cannot manufacture reward.
    local wm=amax(1.0,an(p,"water_charge_max",100));
    local wet=amin(1.0,amax(0.0,an(p,"water_pre_charge")/wm));
    local stock=amin(3.0,amax(0.0,an(p,"power_stock")));
    local charge=an(p,"power_charge")>0?1.0:0.0;
    // Flandre's wet gauge is a hazard, not a beneficial spell resource.
    return (AE_ROLE=="flandre"?-wet:wet)*12.0+stock*12.0+charge*12.0;
}
local function legal(a,p,e){
    local expert=AE_PALETTE[a],dx=aa(an(e,"x")-an(p,"x"));
    if((expert==0 || expert==1 || expert==5) && ar(p,"enable_attack")==false)return false;
    if(expert==2 && an(p,"water_reload")>0)return false;
    if(threat_level>=3 && an(e,"weak_time")<=0 && (expert==0 || expert==1 || expert==5))return false;
    if(AE_GUARD && an(p,"life")<=AE_CRITICAL && an(e,"weak_time")<=0 && dx<AE_NEAR && expert==1)return false;
    return true;
}
local function choose(s,p,e){
    local options=[],best=-1,bv=-1e30;
    for(local a=0;a<AE_PALETTE.len();++a){
        if(!legal(a,p,e))continue;
        options.append(a);local v=qget(s,a);
        if(best<0 || v>bv || v==bv && threat_level>=2 && an(e,"weak_time")<=0 && AE_PALETTE[a]==3){best=a;bv=v;}
    }
    if(best<0)throw "AE2 no legal option";
    if(rand01()<AE_EPSILON)best=options[amin(options.len()-1,(rand01()*options.len()).tointeger())];
    return best;
}
local function legal_mask(p,e){
    local mask=0;
    for(local a=0;a<AE_PALETTE.len();++a)if(legal(a,p,e))mask=mask|(1<<a);
    return mask;
}
local pending=false,qs=0,qa=0,since=0,reward=0.0;
local prevn=-1,prevhp=100,prevehp=0,prevmx=0,prevsh=0,prevph=0,prevpot=0.0,prevstage=-1;
local notes=[];
local function decision(n,st,ph,p,e,active){
    local hp=an(p,"life"),eh=an(e,"life"),mx=an(e,"life_max"),sh=an(e,"baria_life");
    local pot=potential(p),s=active?state_id(st,ph,p,e):0;
    if(pending && n>prevn){
        reward-=0.01*(n-prevn);
        if(hp<prevhp)reward-=(prevhp-amax(0,hp))*(hp<=AE_CRITICAL?30.0:15.0);
        if(st==prevstage && ph==prevph && mx==prevmx){
            if(eh<prevehp)reward+=(prevehp-amax(0,eh))*2.0;
            if(sh<prevsh)reward+=amin(3.0,prevsh-sh)*8.0;
            if(eh<=0 && prevehp>0 && hp>0)reward+=150.0+hp;
        }
        if(st==prevstage && ph>prevph && hp>0)reward+=120.0+hp;
        reward+=pot-prevpot;
        if(hp<=0 && prevhp>0)reward-=1800.0;
    }
    // Temporary hitstop/input lock is not an episode termination. Keep credit
    // with the action that led into the lock, then bootstrap once control returns.
    local terminal=hp<=0 || eh<=0 || mx<=1 || st!=AE_TARGET || st!=prevstage || ph!=prevph;
    local long_charge=AE_PALETTE[qa]==2 && AE_ROLE!="flandre" && AE_ROLE!="yorigami_js";
    local duration=long_charge?AE_CHARGE:AE_DURATION;
    // A committed attack temporarily disables enable_attack; that is not a
    // reason to cancel its startup. Interrupt only for an observed lethal threat.
    local attacking=AE_PALETTE[qa]==0 || AE_PALETTE[qa]==1 || AE_PALETTE[qa]==5;
    local interrupted=pending && active && n-since>=8 && threat_level>=3 && an(e,"weak_time")<=0 && attacking;
    if(pending && (terminal || active && (n-since>=duration || interrupted))){
        notes.append("Q2TD "+qs+" "+qa+" "+reward+" "+s+" "+(terminal?1:0)+" "+amax(1,n-since)+" "+(interrupted?2:(terminal?1:0))+" "+(active?legal_mask(p,e):0));
        pending=false;reward=0.0;
    }
    if(active && !pending){qs=s;qa=choose(s,p,e);since=n;pending=true;}
    prevn=n;prevhp=hp;prevehp=eh;prevmx=mx;prevsh=sh;prevph=ph;prevpot=pot;prevstage=st;
    return AE_PALETTE[qa];
}
local function attack_edge(n,p,toward,vertical=false){
    local age=an(ar(::getroottable(),"_vpad1"),"button2",0),t=n-since;
    local motion=ar(p,"motion","");
    local startup=typeof motion=="string" && (motion.find("attack")==0 || motion=="roll_graze") && an(p,"count",100)>=0 && an(p,"count",100)<8;
    // Hold the initial X frames, then release until the native edge counter resets.
    if(!startup && (t%24>=8 || age>=8))return [toward];
    return vertical?[toward,"UP","X"]:[toward,"X"];
}
local c_release=false,old_power=0;
local function option_keys(n,p,e,expert){
    local dx=an(e,"x")-an(p,"x"),dy=an(e,"y")-an(p,"y"),dist=aa(dx);
    local toward=dx>=0?"RIGHT":"LEFT",away=dx>=0?"LEFT":"RIGHT";
    local weak=an(e,"weak_time")>0,shield=an(e,"baria_life")>0;
    local out=[];
    if(expert==2){
        // Flandre's burst and the sisters' partner command use short native C edges.
        if(AE_ROLE=="flandre" || AE_ROLE=="yorigami_js"){
            local age=an(ar(::getroottable(),"_vpad1"),"button3");
            if(dist<AE_FAR && aa(dy)<140 && age<3 && n-since<3)return [toward,"C"];
            return dist>AE_NEAR?[toward]:[away];
        }
        local full=an(p,"water_charge_max",100)>0 && an(p,"water_pre_charge")>=an(p,"water_charge_max",100);
        local power=an(p,"power_charge"),age=an(ar(::getroottable(),"_vpad1"),"button3");
        if(power>0 && old_power<=0 && age>0)c_release=true;
        if(power<=0 && age>=84)c_release=true;
        old_power=power;
        if(c_release){if(age>0)return [];c_release=false;}
        if(n-since>=AE_CHARGE-8)return [];
        if(power>0 && (weak || shield) && dist<AE_FAR)return [toward,"C"];
        if(power<=0 && (full || dist>AE_NEAR))return ["C"];
        return [away];
    }
    if(expert==3){
        return reactive_evade(n,p,e,false);
    }
    if(expert==4){
        return reactive_evade(n,p,e,true);
    }
    if(expert==1){
        if(dist>AE_NEAR+24)return [toward];
        local keys=attack_edge(n,p,toward,dy< -45);
        if(ar(p,"ground")==true && dy> -35 && (AE_ROLE=="kanako" || AE_ROLE=="toutetu") && keys.find("X")!=null)
            keys.append("DOWN");
        return keys;
    }
    if(expert==5){
        if(dist<AE_NEAR && !weak)return [away];
        return attack_edge(n,p,toward,dy< -50);
    }
    // Role-specific default engagement range. No Murasa frame-script fallback in combat.
    if(dist>AE_NEAR+24)return [toward];
    if(!weak && dist<AE_NEAR-35 && an(p,"life")<AE_CAUTION)return [away];
    return attack_edge(n,p,toward,dy< -50);
}
local entry=-1,stop_at=-1,ending_seen=false,ending_frame=0,restored=false,first_callback=-1;
local function flandre_door(n,c,story,p){
    local prologue=ar(story,"event_id")=="flandre_stage1";
    if(ar(p,"enable_input")!=true || prologue && an(story,"scene_id")!=1){
        local pulse=n%101;
        return pulse<62?["C"]:(pulse<69?["X"]:(pulse<78?["Z"]:[]));
    }
    local actor=::_gameobject_get_root(),door=null;
    for(local i=0;i<360 && actor!=null;++i){
        local cls="";try{cls=actor.get_classname();}catch(err){}
        if(typeof cls=="string" && cls.find("warp_door_"+AE_DIFFICULTY)!=null){door=actor;break;}
        local handle=ar(actor,"native_handle");
        actor=handle!=null?::_gameobject_get_nextrecursive(handle):null;
    }
    if(door==null)return n%90<58?["C"]:(n%90<68?["X"]:(n%90<76?["Z"]:[]));
    local child=ar(door,"child"),x=an(p,"x"),y=an(p,"y");
    local px=an(child,"x",an(door,"x")),py=an(child,"y",an(door,"y"))+an(child,"top");
    local dx=px-x;
    if(an(door,"step_count")>0 || ar(p,"ground")==true && aa(dx)<24 && aa(y-py)<11)return [];
    local keys=[];
    if(aa(dx)>10)keys.append(dx>=0?"RIGHT":"LEFT");
    if(y>py-5 && py>0 && aa(dx)<116 && (n%63<44 || ar(p,"ground")==true && aa(dx)>21)){
        keys.append("UP");keys.append("Z");
    }
    return keys;
}
local function checkpoint_restore(n,st,ct,p,e){
    if(restored)return;
    restored=true;
    if(!("frame" in AE_CHECKPOINT))return;
    if(n!=AE_CHECKPOINT.frame || st!=AE_CHECKPOINT.stage || ct!=AE_CHECKPOINT.continues ||
       an(p,"life")!=AE_CHECKPOINT.hp || an(e,"life")!=AE_CHECKPOINT.ehp ||
       an(e,"life_max")!=AE_CHECKPOINT.emax || an(p,"water_pre_charge")!=AE_CHECKPOINT.water ||
       an(p,"dash_limit")!=AE_CHECKPOINT.energy)throw "AE2 checkpoint mismatch";
    astage=st;acont=ct;aphase=AE_CHECKPOINT.phase.tointeger();amaxhp=an(e,"life_max");alife=an(e,"life");
}
local function metric(n,st,ph,p,e,ev,ct){
    notes.append("AE2_METRIC "+st+" "+ph+" "+an(e,"life")+" "+an(e,"life_max")+" "+an(p,"life")+
      " "+an(e,"baria_life")+" "+an(p,"water_pre_charge")+" "+an(p,"water_charge_max",100)+
      " "+an(p,"power_stock")+" "+an(p,"dash_limit")+" "+(ar(p,"enable_input")==true?1:0)+
      " "+ev+" "+ct+" "+an(p,"x")+" "+an(p,"y")+" "+an(e,"x")+" "+an(e,"y")+
      " "+an(e,"com_count")+" "+an(e,"com_val"));
}
// Input-only options. The original game owns motion, cancel windows and water.
local sk_z_release=false,sk_c_release=false,sk_old_power=0,sk_cast_until=-1;
local sk_water_n=-1000,sk_water=0,sk_water_side=0,sk_old_wet=-1,sk_water_gain=-1000;
local function sk_motion(p,word){local m=ar(p,"motion","");return typeof m=="string"&&m.find(word)!=null;}
local function sk_protected(p){return ar(p,"is_graze")==true || an(p,"invincible_time")>0;}
local function sk_can_z(p){
 local session=ar(ar(::getroottable(),"lib"),"session_data"),bonus=an(session,"air_graze");
 local mask=AE_ROLE=="toutetu"?9:1;
 local free=ar(p,"state")==null || an(p,"graze_time")>=1&&(an(p,"enable_cancel").tointeger()&mask)!=0;
 local air=AE_ROLE=="toutetu"?an(p,"dash_limit")<=1+bonus:an(p,"dash_limit")<1+bonus;
 return free&&(ar(p,"ground")==true||air);
}
local function sk_absorbing(p){return ar(p,"water_capture")!=null || sk_motion(p,"absorb") || sk_motion(p,"suction") || sk_motion(p,"water_charge") || sk_motion(p,"graze_stay");}
local function sk_can_c(p){return an(p,"water_reload")<=0 && (ar(p,"state")==null || (an(p,"enable_cancel").tointeger()&4)!=0 || sk_absorbing(p));}
local function sk_attack(n,p,directions){
 local keys=clone directions,age=an(ar(::getroottable(),"_vpad1"),"button2");
 local startup=sk_motion(p,"attack") && an(p,"count",100)<8;
 if(startup || age<=3)keys.append("X");
 return keys;
}
local function sk_approach(n,p,e){
 local dx=an(e,"x")-an(p,"x"),dy=an(e,"y")-an(p,"y"),keys=[];
 if(aa(dx)>30)keys.append(dx>=0?"RIGHT":"LEFT");
 if(dy< -55)keys.append("UP");
 else if(dy>80&&ar(p,"ground")!=true)keys.append("DOWN");
 if(sk_can_z(p))keys.append("Z");
 return keys;
}
local function sk_engage(n,p,e,expert){
 local dx=an(e,"x")-an(p,"x"),dy=an(e,"y")-an(p,"y"),dist=aa(dx);
 local toward=dx>=0?"RIGHT":"LEFT",directions=[];
 // Kanako has no upward B branch in Select_Action. Rise first, then use a
 // pillar/down attack and its follow-up wind; UP+X on the ground is ineffective.
 local vertical_limit=AE_ROLE=="kanako"?55:115;
 if(dist>AE_NEAR+24 || dy< -vertical_limit || dy>125)return sk_approach(n,p,e);
 if(AE_ROLE=="kanako"){
  if(expert==1 || an(p,"pole_shot")<1){directions.append("DOWN");}
  else if(dist>24)directions.append(toward);
 }else if(AE_ROLE=="toutetu"&&expert==1){
  if(dist>24)directions.append(toward);
  directions.append(ar(p,"ground")==true?"UP":"DOWN");
 }else{
  if(dist>20)directions.append(toward);
  if(dy< -40)directions.append("UP");
  else if(dy>45)directions.append("DOWN");
 }
 return sk_attack(n,p,directions);
}
local function sk_observe_water(n,p){
 local wet=an(p,"water_pre_charge");
 if(wet>sk_old_wet && sk_old_wet>=0)sk_water_gain=n;sk_old_wet=wet;
 if(n<sk_water_n+12)return;
 sk_water_n=n;sk_water=0;sk_water_side=0;
 try{
  local x=an(p,"x"),y=an(p,"y");
  local left=::_liquid_hitcount(x-110,y-105,110,160),right=::_liquid_hitcount(x,y-105,110,160);
  sk_water=left+right;sk_water_side=left>right?-1:(right>left?1:0);
 }catch(err){}
}
local sk_old_option_keys=option_keys;
option_keys=function(n,p,e,expert){
 // Flandre is harmed by water and has different flight/burst mechanics. The
 // generic approach regressed her paired trials; retain her validated options.
 if(AE_ROLE=="flandre")return sk_old_option_keys(n,p,e,expert);
 local keys,dx=an(e,"x")-an(p,"x"),dy=an(e,"y")-an(p,"y");
 local toward=dx>=0?"RIGHT":"LEFT",wet=an(p,"water_pre_charge"),full=an(p,"water_charge_max",1000);
 if(expert==0 || expert==1 || expert==5){keys=sk_engage(n,p,e,expert);}
 else if(expert==2 && AE_ROLE!="flandre" && AE_ROLE!="yorigami_js"){
  sk_observe_water(n,p);
  local age=an(ar(::getroottable(),"_vpad1"),"button3"),power=an(p,"power_charge");
  local active_spell=sk_motion(p,"spell") || sk_motion(p,"beam");
  if(AE_ROLE=="toutetu" && power>0 && sk_old_power<=0 && age>0)sk_c_release=true;
  sk_old_power=power;
  if(AE_ROLE=="reimu" && wet>=full && age>0)sk_c_release=true;
  if((AE_ROLE=="murasa" || AE_ROLE=="marisa" || AE_ROLE=="kanako") && wet>=full && age>3 && !active_spell && n>=sk_cast_until)sk_c_release=true;
  if(sk_c_release){
   if(age>0)keys=[];
   else{sk_c_release=false;keys=[toward,"C"];sk_cast_until=n+90;}
  }else if(active_spell || n<sk_cast_until){
   keys=[toward,"C"];
   if(AE_ROLE=="marisa"){if(dy< -35)keys.append("UP");else if(dy>35)keys.append("DOWN");}
  }else if(AE_ROLE=="toutetu" && power>0){
   keys=aa(dx)<320&&aa(dy)<180?[toward,"C"]:sk_approach(n,p,e);
  }else if(sk_can_c(p) && (wet>=full || sk_water>1 || sk_absorbing(p)&&n-sk_water_gain<=24)){
   keys=["C"];
   if(sk_water_side!=0)keys.append(sk_water_side<0?"LEFT":"RIGHT");
  }else{keys=sk_engage(n,p,e,0);}
 }else{keys=sk_old_option_keys(n,p,e,expert);}
 // Keep a requested Z release until the original pad has acknowledged neutral.
 // Do not break an already-running native graze or its startup.
 if(keys!=null && keys.find("Z")!=null && sk_can_z(p) && !sk_protected(p) && !sk_motion(p,"graze")){
  local age=an(ar(::getroottable(),"_vpad1"),"button1");
  if(sk_z_release && age<=0)sk_z_release=false;
  else if(sk_z_release || age>3){sk_z_release=true;keys=clone keys;keys.remove(keys.find("Z"));}
 }
 return keys;
};

function frame(n){
    if(first_callback<0)first_callback=n;
    local root=::getroottable(),c=ar(ar(root,"scene"),"contents"),session=ar(ar(root,"lib"),"session_data");
    local story=ar(c,"story_event"),obj=ar(ar(c,"battle_stage"),"obj"),p=ar(obj,"player"),e=ar(obj,"enemy");
    local ev=ar(story,"event_id","-"),st=chapter(ev,an(session,"stage_number",-1)),ct=an(session,"continue_count");
    local role=ar(story,"player_char"),ours=role==AE_ROLE;
    if(n%600==0)notes.append("AE2_NAV role="+role+" event="+ev+" stage="+st+" native="+an(session,"stage_number",-1)+
        " scene="+an(story,"scene_id",-1)+" enabled="+ar(p,"enable_input")+" enemymax="+an(e,"life_max"));
    checkpoint_restore(n,st,ct,p,e);
    local ph=ours?phase_update(st,ct,p,e):0;
    local battle=ours && an(story,"scene_id")==1 && st==AE_TARGET && an(e,"life_max")>1;
    if(battle && an(e,"life")>0)observe_threat(n,p,e);
    local active=battle && an(p,"life")>0 && an(e,"life")>0 && ar(p,"enable_input")==true;
    if(ours && st>0){
        local diff=ar(session,"difficulty_name","");
        if(diff!=AE_DIFFICULTY && diff.tolower()!=AE_DIFFICULTY)throw "AE2 wrong difficulty";
    }
    if(active && entry<0){
        entry=n;
        notes.append("PRACTICE_ENTRY role="+AE_ROLE+" stage="+st+" difficulty="+AE_DIFFICULTY+" hp="+an(p,"life"));
    }
    if(ours && (st==AE_TARGET || "frame" in AE_CHECKPOINT))metric(n,st,ph,p,e,ev,ct);
    if(battle && n%60==0)notes.append("AE3_THREAT level="+threat_level+" axis="+attack_axis+" risk="+threat_score+" shots="+guard_shots.len());
    local expert=decision(n,st,ph,p,e,active);
    local stop=false;
    if(battle && an(p,"life",1)<=0 && AE_ALLOWED==0){
        notes.append("ZERO_FALL_VIOLATION role="+AE_ROLE+" stage="+st+" frame="+n);stop=true;
    }
    if(ours && entry>=0 && stop_at<0 && (ev==AE_WIN || ev==AE_NEXT)){
        notes.append("PRACTICE_COMPLETE role="+AE_ROLE+" stage="+AE_TARGET+" hp="+an(p,"life"));
        stop_at=((n/60).tointeger()+1)*60;
    }
    if(AE_PRACTICE && entry<0 && n-first_callback>=16000){notes.append("PRACTICE_START_TIMEOUT");stop=true;}
    local keys;
    if(ours && AE_ROLE=="flandre" && (ev=="flandre_stage1" || ev=="flandre_return_base" || ev=="flandre_lose_base"))
        keys=flandre_door(n,c,story,p);
    else if(active)keys=option_keys(n,p,e,expert);
    else if(battle)keys=null;
    else keys=stage7_baseline_frame(n); // Navigation/dialog/tutorial only.
    if(AE_TARGET==AE_LAST_STAGE && !AE_PRACTICE){
        if(ev==AE_ENDING && !ending_seen){ending_seen=true;ending_frame=n;}
        if(ending_seen){
            local title=ar(c,"title"),ts=ar(title,"state"),update=ar(title,"func_update");
            if(ts==1 || ts==2){foreach(name in ["update_demo0","update_demo1","update_menu","update_menu1"]){
                if(ar(title,name)!=null && ar(title,name)==update)stop=true;
            }}
            if(n>ending_frame+780 && ar(ar(c,"ending"),"state")==1)keys=n%120<60?["ESC"]:(n%29<2?["Z"]:null);
            else if(n>ending_frame+650)keys=n%29<2?["Z"]:null;
        }
    }else if(stop_at>=0 && n>=stop_at)stop=true;
    if(notes.len()>0 || stop){
        keys=keys==null?[]:clone keys;
        foreach(note in notes)keys.append("@STAGE7 "+note);
        notes.clear();
        if(stop)keys.append("@TH175REC_STOP");
    }
    return keys;
}
