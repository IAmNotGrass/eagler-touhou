local practice_code=0;
local practice_stage=5,practice_slot=1,practice_native=true;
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
local wait_for=1511;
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
local AE_TARGET=5;
local AE_PRACTICE=false;
local AE_LAST_STAGE=7;
local AE_WIN="kanako_stage5_win";
local AE_NEXT="kanako_stage6";
local AE_ENDING="ending/kanako";
local AE_SEED=2125442;
local AE_EPSILON=0.15;
local AE_ALLOWED=0;
local AE_NEAR=155;
local AE_FAR=300;
local AE_DURATION=30;
local AE_CHARGE=96;
local AE_CAUTION=70;
local AE_CRITICAL=40;
local AE_GUARD=true;
local AE_PALETTE=[0,1,2,3,4,5];
local AE_CHECKPOINT={["stage"]=5.0,["phase"]=3.0,["ehp"]=95.0,["emax"]=126.0,["hp"]=80.0,["shield"]=3.0,["water"]=510.0,["water_max"]=1000.0,["stock"]=0.0,["energy"]=1.0,["enabled"]=1.0,["event"]="kanako_stage5b",["continues"]=0.0,["px"]=516.68,["py"]=351.555,["ex"]=540.895,["ey"]=386.809,["com"]=0.0,["attack"]=0.0,["frame"]=46380};
local AE_EVALUATION=false;
local AE_Q={[159257472]=39.917,[159258240]=8.18916,[159258291]=47.3691,[159258624]=0.941775,[159258626]=29.6922,[159258628]=4.45038,[159258652]=16.06,[159258676]=32.082,[159259008]=47.0566,[159259057]=2.54753,[159259392]=93.4632,[159261696]=41.9899,[159261697]=-4.98317,[159261698]=2.92843,[159261699]=72.2065,[159261700]=72.9835,[159261701]=26.3438,[159261723]=49.932,[159261725]=22.112,[159261745]=24.7372,[159261747]=5.56827,[159262080]=47.9535,[159262081]=62.7207,[159262082]=65.9488,[159262083]=57.3822,[159262084]=58.2214,[159262085]=53.3692,[159262104]=97.4228,[159262108]=18.049,[159262128]=113.653,[159262129]=-18.0513,[159262132]=21.4241,[159262133]=34.929,[159262155]=23.3439,[159262464]=97.6749,[159262465]=32.9546,[159262466]=31.7744,[159262467]=74.4629,[159262468]=55.1405,[159262469]=25.2325,[159262488]=16.9802,[159262514]=4.20056,[159262515]=26.2561,[159262848]=83.1008,[159262849]=78.1306,[159262850]=34.6039,[159262851]=34.366,[159262852]=42.744,[159262853]=6.45463,[159262898]=23.157,[159262899]=41.7213,[159263232]=48.1791,[159263233]=68.7995,[159263234]=17.8446,[159263235]=44.0002,[159263236]=64.3149,[159263237]=73.1553,[159263256]=71.6259,[159263258]=-28.8985,[159263260]=88.1459,[159263281]=72.1136,[159263282]=54.06,[159263283]=9.74108,[159263285]=45.7089,[159263616]=97.6681,[159263617]=8.69151,[159263619]=13.967,[159263620]=80.4418,[159263667]=10.5837,[159264384]=134.075,[159264389]=27.7832,[159264792]=32.8984,[159286272]=26.0954,[159286273]=1.04306,[159286276]=7.77884,[159286277]=34.7841,[159286298]=1.8381,[159286300]=3.84706,[159286320]=1.40337,[159286656]=65.9667,[159286659]=8.79845,[159287040]=63.1681,[159287088]=78.7492,[159287424]=66.7558,[159287428]=50.5888,[159289344]=5.32552,[159289347]=2.87538,[159289728]=17.7382,[159289729]=13.441,[159289731]=27.9365,[159289732]=28.9345,[159289733]=3.42332,[159289752]=12.5147,[159289776]=-11.0727,[159290112]=20.6655,[159290115]=3.36748,[159290137]=36.182,[159290880]=83.0297,[159290881]=10.124,[159290883]=25.4053,[159290885]=11.0291,[159290904]=61.0501,[159290928]=-92.4132,[159290929]=24.4109,[159290952]=-10.1717,[159291264]=86.0771,[159291265]=59.7631,[159291269]=21.7708,[159317376]=101.714,[159317378]=17.6855,[159317760]=75.9226,[159317761]=66.3086,[159317762]=53.3198,[159317763]=8.39191,[159317764]=62.4497,[159317765]=52.2453,[159317811]=10.1189,[159318144]=12.6384,[159318195]=-5.19157,[159318528]=34.7127,[159318579]=7.23025,[159318912]=59.3415,[159318963]=25.7208,[159368448]=175.695,[159368832]=99.3632,[159368881]=21.8731,[159369216]=18.8466,[159369267]=0.947768,[159369291]=20.672,[159369600]=104.859,[159369984]=109.344,[159372288]=129.001,[159372290]=19.3947,[159372291]=74.3415,[159372292]=101.871,[159372293]=63.4096,[159372312]=117.791,[159372313]=2.91702,[159372339]=129.784,[159372363]=7.13217,[159372364]=56.4232,[159372672]=102.159,[159372673]=99.4008,[159372674]=84.2966,[159372675]=67.6557,[159372676]=80.5533,[159372677]=99.5823,[159372696]=88.3169,[159372699]=55.3649,[159372700]=76.1126,[159372720]=118.045,[159372721]=78.5268,[159372723]=97.8436,[159372724]=54.7699,[159372746]=8.74577,[159372747]=48.2275,[159372748]=37.4093,[159373056]=122.11,[159373059]=7.53646,[159373060]=13.4092,[159373061]=10.5875,[159373084]=57.8062,[159373130]=70.7955,[159373440]=43.6956,[159373441]=97.7803,[159373442]=16.6664,[159373443]=20.7505,[159373444]=61.5275,[159373445]=88.6469,[159373465]=19.7929,[159373489]=14.7254,[159373491]=94.6037,[159373492]=8.12659,[159373493]=21.9463,[159373515]=9.62992,[159373824]=119.001,[159373825]=35.9383,[159373826]=19.5162,[159373827]=-3.44889,[159373828]=17.9154,[159373829]=72.179,[159373849]=6.73529,[159373853]=123.164,[159373872]=7.05293,[159373873]=20.2325,[159373875]=68.6753,[159373876]=45.4859,[159373898]=173.468,[159374210]=29.5354,[159374211]=157.319,[159374259]=60.2584,[159374981]=22.9788,[159396864]=5.85242,[159396866]=6.7435,[159396867]=15.1541,[159397251]=46.9821,[159399936]=91.5704,[159399940]=31.6621,[159399984]=63.0874,[159400321]=204.362,[159400323]=39.0382,[159400704]=52.8491,[159401472]=50.0197,[159401473]=10.6527,[159401477]=70.8665,[159401496]=96.2614,[159401520]=152.982,[159401522]=10.766,[159401523]=14.1332,[159401525]=14.2093,[159401856]=65.176,[159401860]=29.6072,[159479424]=20.1592,[159479475]=136.992,[159479860]=21.6362,[159482880]=151.072,[159482881]=93.5579,[159482882]=73.7118,[159482883]=102.067,[159482884]=49.886,[159482885]=86.5323,[159482904]=48.906,[159482905]=173.17,[159482928]=98.4527,[159482929]=173.495,[159482956]=45.5714,[159483264]=127.391,[159483265]=52.8859,[159483268]=39.5121,[159483288]=137.541,[159483292]=22.7497,[159483313]=8.17651,[159483314]=152.363,[159483315]=68.0874,[159483316]=74.0094,[159483317]=58.419,[159483339]=107.252,[159483648]=139.405,[159483651]=37.9045,[159483653]=49.3122,[159484032]=19.5185,[159484033]=186.029,[159484034]=45.2276,[159484035]=70.692,[159484037]=34.3821,[159484056]=145.702,[159484080]=154.82,[159484106]=139.508,[159484416]=113.839,[159484418]=114.673,[159484419]=62.3548,[159484420]=77.5794,[159484421]=14.3171,[159484440]=7.05644,[159484443]=-3.34038,[159484464]=122.475,[159484466]=148.499,[159484491]=67.812,[159484492]=6.65703,[159484800]=93.8011,[159484803]=11.9995,[159485184]=66.6774,[159510960]=54.5314,[159512067]=64.0866,[159589248]=87.2385,[159590067]=2.24986,[159590400]=27.9381,[159590402]=17.1784,[159590424]=45.6171,[159590452]=84.7628,[159590784]=24.7306,[159593472]=29.1017,[159593475]=48.4707,[159593477]=0.79067,[159593856]=73.6969,[159593857]=69.9936,[159593858]=81.4943,[159593859]=41.9091,[159593860]=31.2993,[159593861]=73.4565,[159593880]=67.8376,[159593881]=24.0185,[159593883]=7.97716,[159593904]=74.9184,[159593905]=39.8832,[159593907]=37.9404,[159593909]=24.7037,[159593932]=7.6406,[159594240]=92.1337,[159594242]=13.01,[159594243]=23.8783,[159594244]=16.7888,[159594245]=5.2254,[159594264]=33.4397,[159594624]=72.0072,[159594625]=32.3365,[159594626]=61.7482,[159594627]=83.1526,[159594629]=20.8505,[159594649]=21.9038,[159594675]=89.9142,[159594676]=5.56861,[159594677]=27.3605,[159594700]=25.9879,[159595008]=83.9396,[159595009]=52.8993,[159595010]=81.017,[159595011]=46.1911,[159595012]=66.6591,[159595013]=55.6134,[159595032]=69.1839,[159595036]=5.87313,[159595056]=83.364,[159595057]=31.732,[159595058]=20.0404,[159595060]=118.697,[159595083]=30.5398,[159595392]=110.783,[159595393]=55.032,[159595394]=43.3468,[159595395]=17.7223,[159595396]=32.8673,[159595416]=76.5551,[159595441]=12.9816,[159595442]=92.7838,[159595443]=-3.38991,[159596160]=101.188,[159596161]=36.665,[159596162]=43.6467,[159596184]=55.0662,[159596211]=-12.039,[159596213]=-7.019,[159596595]=-9.17094,[159618048]=4.09886,[159618049]=78.599,[159618432]=28.2349,[159619200]=25.3498,[159621504]=71.4031,[159621505]=-0.100002,[159621506]=-4.95277,[159621507]=3.18573,[159621508]=1.67012,[159621509]=-8.3192,[159621528]=48.7518,[159621888]=0.500681,[159621912]=0.743272,[159622272]=7.10515,[159622277]=4.14396,[159622656]=59.7201,[159622657]=7.21643,[159622658]=40.5744,[159622659]=5.40229,[159622660]=16.4596,[159622661]=32.075,[159622680]=-9.51069,[159622683]=3.18047,[159622704]=-21.5681,[159622707]=-9.25965,[159623040]=35.1142,[159623041]=21.8235,[159623045]=75.6188,[159623064]=10.9221,[159623090]=2.01683,[159623832]=-48.8552,[159623836]=-36.7947,[159645696]=1.62663,[159648771]=40.8842,[159649152]=64.7951,[159649536]=73.8845,[159649537]=51.2819,[159649538]=72.6198,[159649539]=80.2364,[159649540]=75.814,[159649541]=58.3275,[159649560]=9.27302,[159649920]=11.9706,[159649924]=10.5783,[159649925]=25.6644,[159649971]=22.7319,[159650304]=6.92278,[159650688]=48.1729,[159650693]=14.9683,[159650739]=14.653,[159676800]=-13.8429,[159677208]=8.52718,[159677568]=1.5117,[159699891]=55.4986,[159700608]=167.059,[159700992]=63.6785,[159704064]=69.3056,[159704065]=85.1181,[159704066]=6.16742,[159704067]=72.6439,[159704068]=5.28102,[159704069]=18.5143,[159704092]=18.6727,[159704115]=19.6501,[159704116]=7.05682,[159704140]=21.0488,[159704448]=105.936,[159704449]=138.242,[159704450]=8.44267,[159704451]=70.3561,[159704452]=59.8891,[159704453]=74.4134,[159704472]=112.912,[159704474]=58.3039,[159704477]=87.3787,[159704496]=61.0555,[159704497]=55.0572,[159704499]=117.711,[159704500]=31.5381,[159704501]=7.08367,[159704523]=81.0749,[159704832]=22.4971,[159704837]=10.8403,[159705216]=21.8456,[159705217]=101.045,[159705219]=46.7031,[159705220]=-2.67651,[159705221]=24.7469,[159705240]=36.3276,[159705241]=24.9366,[159705264]=20.6103,[159705265]=17.6953,[159705267]=26.2463,[159705269]=128.405,[159705290]=11.7211,[159705291]=12.9442,[159705600]=75.1949,[159705601]=30.3388,[159705602]=108.571,[159705603]=72.981,[159705604]=104.358,[159705605]=97.4377,[159705624]=168.679,[159705625]=94.4828,[159705627]=16.3994,[159705628]=13.7393,[159705648]=125.647,[159705649]=109.84,[159705651]=151.036,[159705676]=151.041,[159705984]=76.6124,[159705986]=0.716043,[159705987]=24.1644,[159706008]=3.14328,[159706035]=26.0633,[159706037]=5.2452,[159706752]=17.7242,[159706776]=21.6998,[159706803]=10.695,[159706827]=-6.4815,[159728304]=53.3093,[159728640]=15.3153,[159731713]=2.22288,[159732096]=198.215,[159732144]=98.6425,[159732504]=7.29021,[159732888]=63.9595,[159732912]=22.0302,[159733248]=87.5512,[159733249]=32.7148,[159733250]=101.455,[159733272]=41.5959,[159733296]=14.3309,[159734452]=14.2955,[159811200]=182.596,[159811584]=2.36804,[159814656]=124.346,[159814657]=121.691,[159814658]=2.01196,[159814660]=78.3762,[159814661]=54.5866,[159814680]=105.293,[159814704]=7.59968,[159814706]=11.1208,[159814707]=154.353,[159814730]=14.7611,[159814731]=128.512,[159814732]=6.54087,[159815040]=96.9041,[159815042]=131.241,[159815064]=46.9604,[159815088]=34.5576,[159815091]=-10.1754,[159815429]=10.2709,[159815808]=68.6311,[159815809]=104.592,[159815810]=109.24,[159815813]=178.108,[159815832]=-8.22523,[159815858]=6.06721,[159815859]=50.0282,[159815860]=-9.74381,[159816192]=167.776,[159816193]=17.6246,[159816194]=53.2557,[159816195]=100.708,[159816196]=20.1205,[159816197]=132.731,[159816243]=84.3461,[159816244]=44.4788,[159816245]=12.0366,[159816266]=196.38,[159816268]=13.4672,[159816576]=15.2547,[159816627]=-2.3486,[159817344]=47.2738,[159817393]=-5.0656,[159843073]=9.57641,[159843456]=167.11,[159843504]=43.2035,[159843507]=-7.07153,[159843840]=11.3002,[159921792]=5.80605,[159922176]=-15.0031,[159922179]=66.0276,[159922180]=48.2819,[159922560]=-0.940729,[159922561]=1.27813,[159925248]=65.5274,[159925249]=32.8417,[159925251]=38.9031,[159925252]=33.6953,[159925253]=21.6052,[159925299]=48.2403,[159925632]=75.6461,[159925633]=81.5658,[159925634]=63.9605,[159925635]=6.64651,[159925636]=61.4347,[159925637]=44.528,[159925656]=-28.9481,[159925680]=24.3575,[159925683]=-1.42953,[159925684]=4.59903,[159926016]=81.5876,[159926018]=8.48616,[159926019]=37.4166,[159926020]=63.2258,[159926021]=5.95719,[159926400]=78.5813,[159926402]=23.7377,[159926403]=27.3604,[159926405]=7.43356,[159926424]=45.2243,[159926448]=-8.32632,[159926451]=47.5067,[159926453]=-7.1734,[159926475]=2.99579,[159926784]=29.8647,[159926785]=-8.95354,[159926786]=33.4505,[159926787]=53.7618,[159926788]=56.9003,[159926789]=21.2357,[159926834]=37.5539,[159927168]=8.72002,[159927170]=63.0749,[159927192]=24.5559,[159927218]=55.9353,[159927936]=29.0581,[159949829]=2.91072,[159950208]=11.5517,[159952896]=13.2094,[159952901]=6.88997,[159953280]=-41.6158,[159953284]=22.8477,[159953664]=45.296,[159954048]=-36.3155,[159954432]=15.6014,[159954456]=54.4518,[159954458]=49.9114,[159954816]=3.93958,[159954817]=15.0085,[159981316]=46.7942,[159981317]=0.0866812,[159981361]=19.4604,[159981696]=25.859,[159982464]=-25.3494,[159982465]=47.4174,[159982469]=17.9427,[160035840]=72.9997,[160035841]=49.5322,[160035842]=71.9242,[160035844]=35.5717,[160035845]=29.5464,[160035888]=-10.6826,[160035891]=-25.91,[160036224]=50.5283,[160036225]=50.0655,[160036226]=-11.8797,[160036227]=43.6033,[160036228]=47.3807,[160036229]=71.0807,[160036248]=60.4442,[160036249]=28.3038,[160036274]=-10.5071,[160036608]=66.1368,[160036612]=41.3959,[160036992]=77.0843,[160036994]=-22.3561,[160036996]=14.5558,[160036997]=27.3238,[160037016]=-18.0117,[160037020]=-6.17808,[160037042]=51.4894,[160037043]=92.1253,[160037376]=67.8529,[160037378]=67.8371,[160037379]=52.1413,[160037380]=79.8363,[160037381]=71.6695,[160037400]=129.131,[160037403]=7.72589,[160037426]=25.3552,[160037760]=20.9652,[160063488]=31.1884,[160063875]=-20.1106,[160064256]=46.7417,[160065025]=97.8501,[160065028]=13.7343,[160065048]=10.0108,[160065408]=11.128,[160146432]=16.2628,[160146435]=61.1761,[160146456]=7.53688,[160146483]=40.4337,[160146816]=58.9238,[160146817]=26.7484,[160146819]=158.5,[160146840]=57.463,[160146867]=12.7206,[160147200]=54.9058,[160147586]=72.6592,[160147587]=48.2857,[160147588]=-0.297326,[160147589]=-7.35362,[160147632]=-5.72595,[160147968]=89.0332,[160147969]=32.9318,[160147970]=91.5648,[160147972]=23.7368,[160147973]=8.12928,[160148016]=-5.99319,[160148043]=16.1883,[160148352]=7.98388,[160174848]=53.4965,[160175616]=90.7303,[160176000]=37.0734,[160253952]=11.6064,[160253957]=6.42338,[160254000]=-12.022,[160257024]=-0.637353,[160257029]=52.85,[160257048]=14.3605,[160257075]=21.0384,[160257408]=69.7441,[160257409]=47.0335,[160257410]=62.6218,[160257411]=46.0084,[160257412]=5.64447,[160257413]=37.7644,[160257792]=69.1699,[160257796]=5.2113,[160257797]=42.5072,[160258176]=75.6458,[160258177]=59.066,[160258179]=30.6945,[160258180]=48.6144,[160258200]=12.3289,[160258226]=-4.86613,[160258228]=34.297,[160258250]=9.3105,[160258251]=5.59057,[160258560]=37.0605,[160258561]=7.07957,[160258562]=-2.90853,[160258563]=79.4757,[160258564]=67.784,[160258584]=-6.02033,[160258611]=83.3308,[160258612]=0.82439,[160258944]=56.6821,[160258945]=6.60628,[160258947]=5.09221,[160258948]=43.7863,[160258949]=11.5547,[160258968]=9.99708,[160258995]=2.81593,[160259717]=-15.8614,[160285056]=62.8483,[160285824]=42.7327,[160285872]=-0.32223,[160286208]=20.2122,[160286210]=11.2149,[160286211]=-9.95999,[160286232]=-0.411968,[160286233]=20.6152,[160286592]=22.8397,[160286597]=27.4263,[160287360]=-27.7456,[160287744]=-20.9559,[160309296]=3.44497,[160313088]=-15.9399,[160313856]=6.31457,[160314240]=7.35272,[160340355]=4.20677,[160364160]=-5.14588,[160364184]=-0.199491,[160364544]=40.7183,[160364571]=-3.89029,[160367616]=42.5414,[160367617]=36.6194,[160367619]=83.3827,[160367621]=20.3311,[160368000]=88.4509,[160368001]=45.7871,[160368003]=64.0119,[160368004]=60.0086,[160368005]=39.5812,[160368051]=41.409,[160368768]=73.5248,[160368771]=16.8317,[160368772]=45.2051,[160368794]=149.046,[160368816]=3.30241,[160368819]=-41.4375,[160368821]=33.6711,[160368843]=18.6357,[160369152]=33.83,[160369154]=-9.27781,[160369155]=61.2989,[160369157]=4.36415,[160369177]=55.3148,[160369536]=46.8326,[160369537]=5.04348,[160369538]=12.5999,[160369587]=7.09162,[160392192]=10.3434,[160392216]=13.573,[160395648]=120.527,[160396032]=5.5426,[160396416]=1.80817,[160396440]=26.0186,[160396800]=38.6369,[160396802]=-21.2016,[160396803]=-1.14228,[160396824]=14.374,[160397208]=30.9654,[160474752]=-0.178932,[160475139]=77.8485,[160475160]=17.033,[160475211]=22.033,[160478208]=81.568,[160478209]=39.3187,[160478211]=19.9,[160478258]=40.4533,[160478594]=23.2012,[160478595]=101.03,[160478979]=16.6983,[160479360]=33.9195,[160479361]=30.0493,[160479365]=16.7466,[160479409]=36.8297,[160479413]=-8.59867,[160479744]=15.7672,[160479746]=6.25756,[160479748]=23.5511,[160479768]=-13.7224,[160479795]=16.2569,[160480128]=8.9863,[160507035]=21.4496,[160585728]=14.298,[160588800]=14.4446,[160589184]=4.74278,[160589187]=16.3193,[160589236]=-4.06595,[160589568]=-5.38,[160589953]=17.753,[160589954]=2.39983,[160590336]=-13.4406,[160590337]=12.6028,[160590340]=-6.81557,[160590722]=-9.0108,[160616832]=-46.3495,[160617984]=-6.44065,[160699392]=90.3658,[160699393]=-12.6458,[160699776]=43.2995,[160699781]=5.22155,[160700544]=33.7462,[160701003]=6.46851,[160728577]=8.87813,[160809984]=31.6477,[160917504]=-9.04957,[160920576]=7.6114,[160920577]=57.8397,[160920581]=5.03462,[160920650]=50.9268,[160920963]=58.3854,[160921728]=20.8724,[160921802]=14.7561,[160921803]=-0.684911,[160922112]=66.0892,[160922136]=31.3277,[160922162]=4.87391,[160922187]=1.1358,[160922496]=43.2936,[160922498]=24.5915,[160949760]=26.2288,[160973235]=4.54678,[160977793]=20.4753,[161027712]=-6.81929,[161028531]=5.98853,[161031168]=7.99148,[161031552]=18.9263,[161032320]=30.9928,[161032371]=9.07167,[161032704]=11.6153,[161032728]=17.5665,[161055744]=7.87504,[161059971]=1.35265,[161060041]=3.61292,[161060356]=1.00448,[161141760]=6.07806,[161142144]=14.7027,[161142197]=8.83994,[161142912]=20.4913,[161249280]=141.319,[161256960]=-1.60665,[161256963]=-0.407551,[161256964]=40.5623,[161257344]=1.90816,[161257347]=-107.775,[161257348]=23.814,[161257371]=-1.95752,[161257392]=47.9239,[161257728]=-1.58613,[161257752]=-3.74053,[161258112]=-3.58113,[161258115]=-7.89493,[161258163]=-60.2935,[161258496]=-39.6697,[161258498]=-597.691,[161258499]=-188.413,[161258500]=-187.202,[161258501]=-54.7618,[161258544]=-102.855,[161258546]=-17.1622,[161258547]=-4.73825,[161258549]=-1.37619,[161258880]=-63.3244,[161258883]=-159.851,[161258884]=-3.71325,[161258928]=-47.5709,[161259264]=47.1526,[161259648]=-52.6151,[161259650]=-35.8529,[161259651]=-26.9303,[161259672]=-18.3994,[161259674]=14.9877,[161260032]=-24.2277,[161261568]=19.619,[161261619]=28.4642,[161261952]=-36.9547,[161261953]=48.3263,[161261954]=11.6339,[161261955]=4.18496,[161261956]=-13.3857,[161261957]=6.6787,[161261976]=31.3809,[161262000]=-4.21455,[161262002]=-2.62951,[161262003]=28.1279,[161262336]=61.0997,[161262337]=-145.119,[161262720]=-50.4116,[161262721]=-53.6242,[161262722]=12.8891,[161262723]=-43.5126,[161262724]=-49.5521,[161262725]=-43.526,[161262746]=24.3791,[161262748]=50.8023,[161262773]=22.3503,[161263104]=-20.4727,[161263105]=-42.2372,[161263106]=-83.406,[161263107]=-16.1323,[161263108]=2.5641,[161263109]=-10.3981,[161263128]=28.0322,[161263129]=-0.784869,[161263130]=15.5235,[161263131]=-26.9663,[161263132]=-27.4972,[161263152]=-1.38126,[161263153]=-33.4713,[161263154]=-17.901,[161263155]=-26.6675,[161263156]=-102.374,[161263157]=-65.0808,[161263179]=-14.6891,[161263180]=-6.77017,[161263488]=-7.32699,[161263489]=-7.57036,[161263490]=40.2324,[161263491]=7.84524,[161263492]=5.14977,[161263493]=-14.5902,[161263514]=49.1533,[161263516]=-31.5166,[161263536]=-76.7353,[161263537]=-0.762406,[161263540]=-1.39821,[161263541]=44.4524,[161263563]=2.05788,[161263923]=-44.4446,[161264256]=-35.4175,[161264257]=-83.6822,[161264258]=40.5761,[161264259]=-84.5852,[161264309]=-94.2086,[161264640]=15.1613,[161264645]=-50.1856,[161266176]=-33.6248,[161266178]=-42.0038,[161266200]=-13.6674,[161266227]=-23.577,[161266560]=-90.7756,[161266561]=-93.3137,[161266562]=-148.997,[161266563]=-98.9168,[161266564]=-75.7942,[161266565]=-128.676,[161266584]=-68.4109,[161266585]=-144.242,[161266587]=-16.117,[161266608]=-23.6445,[161266609]=-34.6631,[161266611]=-32.5525,[161266612]=-48.7387,[161266613]=-41.5125,[161266635]=-19.6244,[161266945]=-84.3903,[161266948]=-7.53154,[161267328]=-40.2742,[161267329]=-71.2611,[161267330]=-67.6127,[161267331]=-85.0654,[161267332]=-68.7109,[161267333]=-62.1951,[161267352]=-6.5926,[161267354]=-6.29811,[161267376]=-18.1047,[161267378]=-103.984,[161267379]=-12.7949,[161267381]=-76.008,[161267402]=-0.258287,[161267712]=-77.2427,[161267713]=-52.352,[161267714]=-95.7826,[161267715]=-87.6565,[161267716]=-74.81,[161267717]=-86.9574,[161267736]=-51.4264,[161267737]=-39.4548,[161267738]=-32.4675,[161267739]=-20.153,[161267760]=-48.143,[161267761]=-86.6281,[161267762]=-123.448,[161267763]=-75.7587,[161267764]=-61.0403,[161267765]=-51.8693,[161268096]=-17.9263,[161268097]=-28.8526,[161268098]=-55.744,[161268099]=-65.1687,[161268100]=-9.97138,[161268101]=-37.4155,[161268146]=28.2606,[161268864]=-100.779,[161268865]=-33.3685,[161268866]=-78.8324,[161268869]=-10.504,[161284656]=-54.1797,[161284684]=-40.6812,[161284992]=-18.422,[161285760]=-73.4074,[161286144]=-333.259,[161286145]=-344.127,[161286147]=-72.308,[161286192]=-284.088,[161286193]=-3.70827,[161286194]=-66.3812,[161286528]=7.44036,[161286576]=-162.212,[161287296]=-18.6755,[161287344]=-231.377,[161287680]=-14.0418,[161287728]=5.09183,[161289264]=21.767,[161289600]=-68.9568,[161289601]=2.71288,[161289648]=-4.74958,[161289985]=-110.204,[161290368]=-2.27659,[161290369]=-58.3407,[161290752]=-142.63,[161290753]=-56.4103,[161290754]=-18.6294,[161290755]=-14.9379,[161290756]=-25.3563,[161290757]=-30.7389,[161290776]=-5.17366,[161290777]=-2.17136,[161290778]=-21.4736,[161290800]=-18.7536,[161290801]=4.79723,[161290804]=-6.15435,[161290805]=-8.63176,[161290826]=3.90038,[161291136]=-92.3595,[161291137]=-6.13626,[161291138]=-6.76073,[161291954]=0.829133,[161292288]=13.8412,[161294256]=-117.696,[161294976]=7.12852,[161295360]=-16.5119,[161295361]=-3.09963,[161295362]=-8.67309,[161295408]=-46.8995,[161295409]=-68.4707,[161295410]=-8.7487,[161295411]=-2.28741,[161295412]=-22.4873,[161295792]=3.91399,[161295795]=-2.69037,[161314176]=-100.047,[161318016]=1.45279,[161318067]=-31.0202,[161318400]=-85.2708,[161318401]=6.28978,[161318403]=28.6475,[161318475]=14.5903,[161318784]=-7.93087,[161318786]=-24.0764,[161318787]=-1.86472,[161318808]=-0.331135,[161321857]=-19.3752,[161323013]=-1.40929,[161323392]=-2.99827,[161323393]=-58.8798,[161323395]=-16.2576,[161324544]=-28.9805,[161341872]=-42.07,[161341898]=3.18848,[161343025]=6.54421,[161346432]=30.2514,[161346434]=-28.272,[161346456]=-36.2309,[161359872]=92.6973,[161359921]=71.2899,[161367936]=-44.9591,[161367987]=70.9415,[161367988]=-8.10781,[161368320]=42.8791,[161368371]=52.4465,[161368704]=-29.6354,[161368707]=40.6922,[161368752]=-95.1866,[161368754]=5.43049,[161369088]=-81.9527,[161369090]=-324.395,[161369091]=-14.4365,[161369093]=64.884,[161369112]=72.4416,[161369136]=119.687,[161369141]=1.29509,[161369162]=-17.4174,[161369163]=-62.2442,[161369472]=-39.0463,[161369474]=-58.2204,[161369475]=24.3713,[161369880]=22.9232,[161369907]=-95.2042,[161370240]=-159.311,[161370242]=48.0967,[161370291]=-65.7624,[161370315]=-42.8191,[161370675]=19.7195,[161372160]=19.3797,[161372184]=45.9648,[161372544]=56.9158,[161372547]=7.44872,[161372571]=53.7528,[161372592]=40.3343,[161372594]=33.7444,[161372595]=16.4326,[161372596]=3.86324,[161372619]=-5.76333,[161372928]=-6.93289,[161372952]=6.70907,[161372979]=101.903,[161373312]=47.9347,[161373313]=33.3015,[161373314]=19.6239,[161373316]=3.07322,[161373336]=32.8815,[161373337]=38.224,[161373340]=-6.45298,[161373360]=3.57161,[161373361]=-32.9262,[161373362]=-15.6532,[161373363]=-17.4223,[161373386]=43.9849,[161373387]=73.6859,[161373696]=46.9129,[161373697]=52.1638,[161373698]=42.0272,[161373699]=59.2033,[161373700]=47.3424,[161373701]=75.1765,[161373720]=16.1095,[161373721]=45.7533,[161373724]=15.0457,[161373744]=76.5703,[161373745]=-10.3816,[161373747]=28.0197,[161373770]=-16.8272,[161373771]=16.1211,[161373772]=40.4475,[161374080]=-3.82762,[161374083]=20.4298,[161374128]=-5.06894,[161374131]=-41.2128,[161374493]=3.25577,[161374848]=36.0475,[161374872]=7.58782,[161374900]=-33.4854,[161376768]=15.2301,[161376772]=-54.9431,[161376817]=12.3897,[161377152]=-33.941,[161377153]=-0.797067,[161377154]=-56.1845,[161377155]=-17.4397,[161377176]=-17.5506,[161377200]=-16.8149,[161377201]=-97.3085,[161377202]=-98.7712,[161377203]=-47.6418,[161377920]=44.4707,[161377921]=-34.8292,[161377922]=-0.270559,[161377923]=52.4551,[161377924]=-37.2339,[161377944]=41.9362,[161377968]=-43.0952,[161377969]=5.45544,[161377970]=-24.0564,[161377971]=-8.34494,[161377994]=-31.3714,[161377995]=4.65009,[161378304]=-67.0391,[161378305]=-34.3518,[161378306]=-40.0989,[161378308]=-47.5811,[161378309]=-48.2412,[161378329]=13.4328,[161378352]=-92.584,[161378353]=-73.8072,[161378354]=-77.1246,[161378355]=-33.9646,[161378356]=-7.97679,[161378357]=-28.5304,[161378378]=32.6986,[161378379]=12.1429,[161378691]=-24.8494,[161378693]=-13.1234,[161378739]=-22.2297,[161379456]=-31.4243,[161379457]=-14.7444,[161379458]=-28.5304,[161379480]=-125.165,[161395584]=77.5991,[161396738]=46.0757,[161396784]=68.075,[161400961]=16.8863,[161401008]=6.25252,[161401348]=43.5269,[161401392]=16.4497,[161401393]=-41.5213,[161401394]=-14.2068,[161402496]=17.5605,[161402544]=-13.2958,[161405568]=4.81166,[161405616]=34.0186,[161405620]=-20.4786,[161405952]=26.8817,[161406000]=-32.575,[161406001]=9.76981,[161470467]=99.2638,[161478528]=119.186,[161478936]=48.8674,[161479296]=-10.9084,[161479298]=62.4419,[161479347]=36.7464,[161479680]=-71.3443,[161479682]=-1.2426,[161479683]=-73.3482,[161479684]=1.48506,[161479707]=52.4465,[161479731]=46.6403,[161480448]=8.85385,[161480499]=11.3562,[161480832]=-130.625,[161481220]=15.3154,[161482752]=100.065,[161482757]=-3.44874,[161482776]=41.5892,[161482800]=3.94666,[161482803]=-17.5832,[161483136]=42.8424,[161483184]=10.6315,[161483520]=-0.512984,[161483571]=68.9036,[161483905]=14.401,[161483906]=-27.8014,[161483907]=39.045,[161483908]=35.6059,[161483909]=26.2031,[161483952]=14.5603,[161483956]=-0.796957,[161483979]=37.1826,[161484288]=44.6082,[161484289]=1.19996,[161484290]=-66.5334,[161484292]=42.4345,[161484293]=-17.6784,[161484315]=-1.64862,[161484339]=54.1368,[161484672]=-27.442,[161484674]=-9.40409,[161484723]=0.0562004,[161485056]=10.4818,[161485440]=93.8193,[161485464]=6.54818,[161487360]=29.988,[161487362]=18.0469,[161487744]=-46.8834,[161487745]=-0.398717,[161487748]=10.4138,[161487795]=-41.5664,[161488512]=7.12391,[161488513]=65.8545,[161488514]=-0.91359,[161488515]=-29.2615,[161488516]=33.9633,[161488562]=25.4651,[161488563]=19.0699,[161488896]=-59.7274,[161488897]=-63.0545,[161488898]=-163.693,[161488900]=-72.8904,[161488901]=-17.3123,[161488920]=-13.8294,[161488947]=-13.0148,[161488948]=6.14564,[161488949]=-0.0588185,[161489280]=21.6501,[161489304]=-9.61897,[161490048]=-38.4143,[161511936]=72.5698,[161516592]=12.7033,[161588739]=-15.3935,[161588740]=-2.94447,[161588787]=-10.7669,[161589120]=-95.9472,[161589123]=6.36958,[161589125]=39.1893,[161589528]=-30.5921,[161589555]=-14.3108,[161589888]=57.0221,[161589890]=-125.281,[161589891]=-81.1024,[161589892]=-73.7402,[161589912]=-18.7793,[161589914]=30.2113,[161589936]=-20.4202,[161589939]=-80.6281,[161589940]=11.6725,[161589941]=-50.1242,[161590272]=-94.6678,[161590274]=-480.653,[161590275]=-97.6206,[161590276]=16.1023,[161590277]=-65.6104,[161590296]=-62.9391,[161590298]=-154.446,[161590299]=17.8731,[161590301]=14.5375,[161590320]=-19.7337,[161590323]=-599.507,[161590658]=-64.6652,[161590659]=22.454,[161590661]=-37.188,[161590680]=-4.73245,[161590682]=-137.096,[161591424]=-888.349,[161591448]=-11.1056,[161591476]=16.5756,[161593345]=11.3946,[161593346]=11.3963,[161593728]=8.62231,[161593729]=14.9111,[161593730]=-10.0808,[161593731]=18.2331,[161593733]=71.0898,[161593776]=-16.0045,[161593781]=-1.52938,[161593803]=-37.7906,[161594112]=-40.3258,[161594113]=1.42219,[161594161]=-67.7997,[161594187]=-16.4983,[161594496]=0.588855,[161594497]=-58.6598,[161594498]=17.6332,[161594499]=-70.8256,[161594500]=-0.844544,[161594501]=-40.5586,[161594520]=-7.96948,[161594521]=-74.4802,[161594544]=-71.9167,[161594545]=-55.5478,[161594546]=-13.2965,[161594547]=-1.57615,[161594570]=-10.8155,[161594571]=-55.0732,[161594880]=17.9533,[161594881]=25.3876,[161594882]=-37.8328,[161594883]=-4.27622,[161594884]=-17.6002,[161594885]=15.0315,[161594904]=25.1384,[161594905]=-11.1514,[161594906]=1.70719,[161594907]=-3.17819,[161594909]=-11.2068,[161594928]=-217.717,[161594929]=-5.73531,[161594930]=-43.3888,[161594931]=3.40858,[161594932]=-65.3449,[161594933]=-2.28852,[161594954]=-9.39086,[161594955]=-126.295,[161594956]=0.268969,[161595264]=-7.24379,[161595265]=25.0798,[161595266]=18.3211,[161595267]=9.93039,[161595268]=-17.7319,[161595269]=-11.399,[161595288]=52.3987,[161595315]=43.1141,[161596032]=89.5083,[161596033]=59.6353,[161596035]=2.19641,[161596083]=-11.4327,[161597952]=-59.4708,[161597955]=-37.5191,[161597956]=-7.3401,[161597957]=-9.61505,[161598001]=-14.1456,[161598003]=-62.9765,[161598336]=-52.4792,[161598337]=-75.7193,[161598338]=-63.0499,[161598339]=-77.0653,[161598340]=-35.1244,[161598341]=-118.915,[161598361]=-22.5819,[161598384]=-125.39,[161598385]=-7.53611,[161598387]=-28.2926,[161598388]=-44.4773,[161598410]=-37.9715,[161598412]=-13.5004,[161598721]=3.92815,[161598744]=-17.8325,[161599104]=-80.1951,[161599105]=-51.0058,[161599106]=-69.4465,[161599107]=-40.0212,[161599108]=-56.4277,[161599109]=-62.4836,[161599152]=-7.9419,[161599488]=-75.1564,[161599489]=-68.8654,[161599490]=-109.762,[161599491]=-58.9237,[161599492]=-73.9773,[161599493]=-102.1,[161599512]=-104.462,[161599513]=-51.516,[161599514]=-31.22,[161599515]=-4.30823,[161599536]=-42.0144,[161599537]=-103.568,[161599538]=-45.0312,[161599539]=-51.4188,[161599540]=-64.3646,[161599541]=-52.3973,[161599564]=-23.8268,[161599872]=-7.51304,[161599873]=-16.5343,[161599874]=-28.2108,[161599875]=-53.9217,[161599876]=-31.947,[161599877]=-20.8407,[161599920]=-19.9604,[161599921]=-2.95087,[161599922]=-34.8882,[161599923]=-19.9872,[161599925]=-18.0685,[161599947]=-5.06201,[161600640]=-45.0737,[161617536]=-48.8002,[161617920]=9.73316,[161617968]=-26.5242,[161617969]=-301.679,[161617970]=-249.249,[161617971]=-16.2312,[161618304]=-12.9225,[161618305]=-4.72907,[161619072]=-17.8459,[161619073]=-1051.69,[161619120]=-23.9615,[161619121]=8.35336,[161619504]=-13.611,[161619505]=5.47992,[161621376]=15.8791,[161621400]=7.91963,[161621424]=5.98036,[161621425]=-21.6548,[161622144]=-33.6104,[161622529]=-2.48153,[161622530]=-42.9398,[161622531]=-63.4234,[161622533]=-6.16686,[161622552]=-42.157,[161622553]=4.19341,[161622556]=4.42973,[161622557]=-3.12045,[161622576]=-14.4907,[161622577]=7.6507,[161622579]=-34.0053,[161622580]=-58.7884,[161622600]=7.33029,[161622916]=-49.5947,[161622960]=-27.305,[161622961]=4.26087,[161625984]=-57.0907,[161625985]=-50.7136,[161626008]=-10.7947,[161626032]=-90.4892,[161626033]=-28.0217,[161626037]=6.11626,[161626368]=-42.4975,[161626800]=-9.89398,[161626804]=0.0702902,[161627136]=-5.00252,[161627138]=-9.90528,[161627139]=-11.2527,[161627160]=-9.03443,[161627161]=-3.59439,[161627184]=-5.89921,[161627185]=-67.9865,[161627186]=-18.8199,[161627187]=-9.76347,[161627188]=-13.9436,[161627208]=-52.7561,[161627520]=-29.5037,[161627521]=13.3128,[161627568]=-16.4177,[161627571]=-21.7752,[161645186]=-6.16006,[161645957]=-4.60069,[161646027]=-16.7337,[161649024]=30.2678,[161649408]=6.44522,[161650176]=-50.7116,[161650560]=45.6086,[161650561]=8.13194,[161650565]=-43.1833,[161651712]=11.0376,[161654019]=-19.0862,[161654020]=-5.83732,[161654021]=-23.4477,[161654040]=-56.6612,[161654091]=-42.592,[161654451]=-45.2917,[161655168]=-51.8593,[161655169]=-46.8804,[161655170]=-47.9653,[161655171]=-36.365,[161655172]=-41.8326,[161655173]=-47.4804,[161655243]=-3.61771,[161673648]=-160.856,[161673649]=-40.0051,[161677056]=-12.6023,[161677488]=5.78875,[161678256]=17.081,[161681664]=-31.3012,[161681712]=-41.5568,[161682480]=-26.4492,[161699712]=-2.78878,[161699716]=-90.6796,[161699717]=14.4881,[161700480]=-70.5609,[161700482]=-129.38,[161700483]=-3.61492,[161700504]=-5.58447,[161700509]=-4.28813,[161700528]=34.2656,[161700866]=-169.469,[161700867]=-26.8935,[161700868]=-54.7048,[161700869]=15.1601,[161700890]=38.7965,[161700891]=-26.7839,[161700892]=6.63233,[161700912]=-98.1989,[161700916]=-133.1,[161700917]=-16.0617,[161700939]=-1.47532,[161701248]=9.31467,[161701632]=-87.7361,[161701634]=60.0045,[161701656]=-116.638,[161702016]=-46.4762,[161702018]=-4.68829,[161702019]=-162.84,[161702040]=-21.8009,[161702067]=-64.6261,[161703936]=-75.5951,[161703937]=-29.0161,[161703939]=-23.3871,[161703988]=-37.4189,[161704320]=3.03397,[161704325]=23.9696,[161704344]=51.4099,[161704368]=14.5588,[161704369]=7.32476,[161704371]=-0.474095,[161704394]=90.2025,[161705088]=-11.6513,[161705089]=47.3903,[161705090]=4.35272,[161705112]=-58.9257,[161705116]=15.7866,[161705136]=-17.5048,[161705137]=109.767,[161705138]=14.5233,[161705139]=-62.8084,[161705162]=-85.6263,[161705164]=20.4969,[161705472]=71.592,[161705473]=82.6799,[161705474]=81.368,[161705475]=-17.867,[161705476]=70.6079,[161705477]=84.822,[161705496]=103.488,[161705497]=23.1633,[161705498]=63.9515,[161705501]=86.7479,[161705520]=80.3452,[161705521]=32.5292,[161705522]=58.8214,[161705523]=-13.1189,[161705524]=69.8887,[161705525]=-73.2985,[161705546]=63.3358,[161705858]=71.9499,[161705860]=3.64422,[161705861]=21.3216,[161705880]=10.1245,[161705907]=49.6723,[161706624]=129.966,[161706648]=15.231,[161708544]=4.34844,[161708545]=-5.58,[161708547]=6.68542,[161708569]=34.2372,[161708592]=27.8989,[161708928]=-38.0162,[161708929]=-39.9995,[161708930]=-39.0728,[161708931]=13.3071,[161708932]=4.62613,[161708977]=42.1888,[161708979]=-53.3856,[161709696]=-29.1703,[161709697]=-40.8147,[161709698]=-17.9194,[161709699]=-56.49,[161709700]=-26.0521,[161709701]=-5.36521,[161709721]=-16.5907,[161709722]=-12.0318,[161709724]=-28.2601,[161709725]=3.34784,[161709744]=-43.1482,[161709745]=-20.558,[161709746]=-28.6959,[161709747]=-18.1344,[161709770]=8.11187,[161709771]=-7.86361,[161710080]=-49.9688,[161710081]=-21.8592,[161710082]=-38.0485,[161710083]=-40.9466,[161710084]=-56.0757,[161710085]=-24.8674,[161710104]=11.9659,[161710105]=-64.6282,[161710106]=12.8916,[161710128]=-24.8283,[161710129]=-17.5696,[161710130]=-37.9133,[161710131]=-2.85695,[161710132]=14.1771,[161710133]=-9.72613,[161710464]=22.1583,[161710468]=2.80726,[161710469]=-11.969,[161710488]=60.0083,[161710514]=-19.9307,[161710515]=-0.765705,[161711283]=-0.634438,[161728536]=-31.1846,[161728561]=14.5932,[161729664]=7.20941,[161732762]=0.0741661,[161733144]=49.5632,[161737348]=8.6869,[161737392]=3.6627,[161737728]=-36.7268,[161737729]=-2.39109,[161737731]=-20.7725,[161737733]=-16.1374,[161737777]=10.1035,[161802240]=89.6872,[161810309]=-18.5147,[161811075]=-29.1729,[161811076]=-73.1976,[161811123]=-28.3136,[161811456]=-13.4502,[161811460]=-3.24671,[161811461]=76.603,[161811504]=86.9328,[161811840]=79.9544,[161812224]=-155.157,[161812272]=-22.5133,[161812275]=-42.0545,[161812300]=17.6622,[161814528]=95.9339,[161814529]=-62.4291,[161814912]=-11.8107,[161814914]=57.0959,[161814915]=-16.308,[161814963]=-24.1085,[161815680]=72.7067,[161815682]=113.921,[161815683]=-7.97093,[161815684]=-12.8051,[161815685]=37.758,[161815704]=46.9841,[161815729]=20.0072,[161815755]=89.839,[161816064]=88.3718,[161816065]=127.503,[161816066]=42.0334,[161816067]=71.8996,[161816068]=-2.79908,[161816069]=60.4238,[161816088]=81.3555,[161816093]=24.9601,[161816112]=76.05,[161816113]=15.307,[161816138]=66.7162,[161816448]=-17.7772,[161816449]=143.373,[161816832]=42.0273,[161817220]=-2.56857,[161819136]=4.56045,[161819160]=-27.1164,[161819520]=75.9253,[161820288]=-34.9195,[161820289]=-14.5132,[161820291]=-77.2237,[161820292]=11.6279,[161820293]=13.0502,[161820336]=71.8022,[161820339]=-35.6771,[161820340]=18.7669,[161820341]=-3.57674,[161820672]=-37.0723,[161820673]=8.91387,[161820674]=-81.142,[161820675]=-7.83543,[161820700]=27.5299,[161820721]=4.48171,[161820723]=-9.89318,[161820747]=-14.012,[161821056]=16.5414,[161837953]=-24.8446,[161848322]=9.72925,[161920536]=-125.763,[161920896]=19.4913,[161920897]=3.46865,[161920920]=30.5987,[161920947]=38.3301,[161921304]=33.4216,[161921331]=15.3536,[161921664]=-384.167,[161921665]=4.01732,[161921715]=-2.7446,[161922048]=-69.4164,[161922049]=-49.4903,[161922050]=-289.897,[161922051]=-569.381,[161922052]=3.62962,[161922072]=-6.57231,[161922432]=-539.951,[161922433]=5.83621,[161922481]=46.3995,[161923200]=-10.7451,[161923251]=-147.69,[161923584]=-14.0263,[161925504]=-12.8643,[161925508]=1.56425,[161925528]=3.11226,[161925579]=33.1176,[161925939]=29.2434,[161926272]=6.24242,[161926273]=-11.2173,[161926275]=-10.3217,[161926276]=-48.2558,[161926277]=-61.0961,[161926296]=8.38538,[161926297]=-14.6702,[161926322]=-17.6513,[161926323]=-59.046,[161926656]=32.3745,[161926657]=-22.1035,[161926658]=-54.5956,[161926659]=-72.9627,[161926660]=-29.6619,[161926661]=35.4401,[161926705]=2.04873,[161926707]=-38.6611,[161927040]=-12.0813,[161927041]=33.386,[161927043]=-49.325,[161927044]=-13.8892,[161927064]=-38.3413,[161927089]=63.9105,[161927115]=-10.8005,[161927425]=-59.0508,[161927499]=-75.6603,[161927808]=-77.0521,[161927809]=-35.7738,[161928193]=-100.654,[161928216]=-133.965,[161929728]=-85.0594,[161930112]=-93.5124,[161930113]=-78.8294,[161930114]=-86.5239,[161930116]=-18.8601,[161930500]=-0.927517,[161930880]=-63.2617,[161930881]=-69.3984,[161930882]=-50.8437,[161930883]=-69.842,[161930884]=-91.7524,[161930885]=-78.3071,[161930905]=-2.45774,[161930929]=-10.3139,[161930931]=-8.08549,[161930956]=-14.4408,[161931264]=-76.2022,[161931265]=-53.8827,[161931266]=-74.4294,[161931267]=-89.8697,[161931268]=-82.457,[161931269]=-82.2318,[161931289]=-7.72061,[161931312]=-14.43,[161931314]=-86.4614,[161931315]=-33.5075,[161931648]=-39.9526,[161931649]=-30.9867,[161931650]=-92.562,[161931651]=-102.629,[161931652]=-49.2583,[161931653]=-30.7957,[161931697]=-55.8262,[161948544]=-78.245,[161948568]=-96.459,[161948930]=-128.519,[161949696]=-188.356,[161949744]=-6.43506,[161950896]=25.3524,[161953921]=-16.3356,[161953968]=-21.6506,[161953969]=-3.86236,[161954304]=6.33508,[161954306]=-174.89,[161954352]=-23.7297,[161954356]=4.77562,[161954738]=-6.90814,[161955456]=-7.13632,[161958533]=-12.4901,[161958576]=-10.7357,[161958577]=-6.52734,[161958578]=-26.204,[161958912]=-99.7639,[161958913]=11.9612,[161958960]=-14.2692,[161958963]=-8.50691,[161978880]=-168.422,[161981571]=-8.30098,[161982336]=-26.4632,[161982339]=23.4716,[161985792]=-89.9239,[161985793]=-82.1101,[161985794]=-82.246,[161985796]=-42.6943,[161985797]=-10.9599,[161985866]=-9.6249,[161985867]=-0.627303,[161986176]=-4.70496,[161986944]=-49.9641,[161986945]=-49.9505,[161986946]=-90.8495,[161986947]=-71.7564,[161986948]=-47.3594,[161986949]=-60.1867,[161987019]=-4.51709,[161988096]=-6.20653,[162009984]=32.25,[162013824]=2.6184,[162014640]=-5.45443,[162031104]=19.8894,[162031105]=15.8357,[162031128]=12.4569,[162032256]=6.21479,[162032258]=105.253,[162032260]=-0.103367,[162032332]=-26.98,[162032640]=-359.1,[162032641]=24.4194,[162032642]=-788.574,[162032643]=35.1125,[162032664]=-332.409,[162032665]=40.0928,[162033024]=50.2361,[162033026]=44.0168,[162033075]=82.3729,[162033483]=-126.591,[162035712]=-17.6024,[162035714]=0.800482,[162036864]=23.2714,[162036865]=7.01157,[162036867]=23.0778,[162036868]=13.5011,[162036869]=7.60058,[162036888]=7.46611,[162036912]=3.13788,[162036914]=3.23735,[162037248]=-109.02,[162037249]=-70.6913,[162037250]=-41.0015,[162037251]=-16.0095,[162037252]=-13.5107,[162037253]=-55.3515,[162037272]=58.5015,[162037296]=0.0179449,[162037299]=-6.46525,[162037301]=-22.4246,[162037323]=15.7667,[162037632]=24.0887,[162037635]=-11.6115,[162037656]=-23.0248,[162038400]=48.2006,[162040704]=-73.806,[162040706]=-49.4851,[162041472]=-65.4102,[162041473]=-78.7632,[162041474]=-120.907,[162041475]=-71.5737,[162041476]=-87.2711,[162041477]=-126.134,[162041520]=6.39087,[162041523]=5.74129,[162041856]=-38.9366,[162041857]=-43.1539,[162041858]=-21.5383,[162041859]=-48.1618,[162041860]=-13.9427,[162041880]=-40.083,[162041907]=-77.6287,[162041931]=0.0880112,[162042243]=-15.5674,[162042264]=-35.1893,[162061440]=41.7583,[162064514]=9.96828,[162064897]=-23.0658,[162064944]=-4.07242,[162069168]=-4.73093,[162069171]=-19.7408,[162069192]=-27.2191,[162069556]=1.02611,[162069888]=12.8898,[162069936]=26.2814,[162142848]=-117.464,[162142850]=-41.7613,[162142852]=-102.561,[162143233]=49.9766,[162143235]=-16.453,[162143616]=41.1936,[162143617]=47.2418,[162146306]=-5.9529,[162146355]=-4.52221,[162147456]=-8.94708,[162147457]=29.3046,[162147458]=-9.3518,[162147507]=-35.3891,[162147842]=25.3602,[162147843]=-12.7845,[162147844]=-13.5091,[162147845]=-17.6794,[162148224]=56.6314,[162148992]=6.90369,[162152064]=13.7268,[162152066]=-66.5209,[162152067]=-6.01842,[162152069]=16.3279,[162152088]=-16.7667,[162152117]=-2.46019,[162152448]=-8.66931,[162152449]=-7.88298,[162152499]=6.93149,[162175488]=-12.4624,[162175489]=-30.6356,[162179712]=1.38038,[162252288]=-143.946,[162252292]=10.1881,[162252672]=-19.034,[162252676]=-17.0497,[162252677]=-10.482,[162253057]=12.7879,[162253440]=-17.7911,[162253441]=-130.102,[162253442]=-124.685,[162253464]=-5.67612,[162253824]=-266.248,[162253825]=-172.547,[162253826]=-120.78,[162253827]=-188.279,[162253828]=-133.184,[162253829]=-40.465,[162253872]=-57.4966,[162253874]=-57.6989,[162253875]=-43.9918,[162254209]=-33.4336,[162254210]=14.9766,[162254259]=12.1257,[162254592]=-275.008,[162254976]=-958.818,[162254977]=-255.65,[162254978]=26.0395,[162256900]=7.98715,[162257280]=-33.9709,[162257283]=-43.1919,[162257355]=16.686,[162257664]=20.7182,[162257665]=5.41198,[162258048]=-45.4679,[162258049]=-24.8713,[162258050]=4.22855,[162258051]=-1.2201,[162258052]=24.9227,[162258097]=-151.404,[162258098]=14.5057,[162258099]=-11.0724,[162258432]=37.5461,[162258433]=10.2054,[162258434]=10.4801,[162258435]=-2.03255,[162258436]=-35.8906,[162258437]=-8.83964,[162258457]=1.98015,[162258458]=-8.1742,[162258480]=-78.2876,[162258481]=-82.7793,[162258483]=-53.3671,[162258485]=11.762,[162258507]=37.5781,[162258816]=-12.2978,[162258817]=-5.39108,[162258819]=21.6419,[162258820]=23.8011,[162258821]=28.2197,[162258840]=65.6543,[162258867]=8.31012,[162258891]=-6.13483,[162259584]=-11.6379,[162259968]=6.52245,[162261504]=-13.1235,[162261555]=-15.9441,[162261888]=-52.7092,[162261889]=-63.6013,[162261912]=-36.5298,[162262272]=-4.82176,[162262273]=-8.17894,[162262323]=-29.3566,[162262656]=-74.5837,[162262657]=-117.221,[162262658]=-30.2533,[162262659]=-15.3307,[162262660]=-13.4284,[162262661]=-36.6132,[162262680]=-16.8161,[162262704]=-3.00516,[162262707]=-23.5391,[162262730]=-8.62015,[162262731]=-12.398,[162263040]=-34.7907,[162263041]=-40.1184,[162263042]=-91.5945,[162263043]=-36.3302,[162263044]=-70.9982,[162263045]=-94.878,[162263064]=2.3128,[162263068]=-35.0777,[162263088]=-18.6859,[162263091]=-23.5599,[162263424]=-5.74136,[162263425]=-48.3278,[162263426]=-8.78048,[162263427]=-7.06218,[162263428]=-21.5256,[162263429]=-14.0168,[162263451]=3.0511,[162263473]=5.87903,[162263475]=0.192868,[162264192]=-6.38079,[162279937]=-59.803,[162280371]=-44.9004,[162281472]=1.36957,[162281475]=-381.631,[162281520]=-49.9121,[162281856]=9.45321,[162281880]=-22.228,[162282240]=-366.228,[162282624]=-488.579,[162282625]=13.1642,[162282629]=10.4156,[162283008]=-31.6407,[162284929]=-30.443,[162284976]=-31.7224,[162284977]=-26.2693,[162284978]=7.65031,[162285312]=-9.53519,[162285696]=-15.0962,[162285720]=-59.3384,[162285744]=-39.2066,[162286080]=-87.4127,[162286081]=30.0536,[162286128]=-5.46122,[162286129]=-92.7238,[162286133]=-2.88975,[162286152]=8.99019,[162286153]=5.66067,[162286464]=-44.6112,[162286465]=-15.4436,[162286512]=-20.5502,[162286513]=9.09104,[162286517]=-4.19862,[162289536]=-71.8613,[162289537]=-33.3338,[162289584]=-94.9513,[162289585]=-29.6154,[162290352]=6.61045,[162290689]=-9.10217,[162290690]=-26.26,[162290736]=-11.2248,[162290737]=-39.4015,[162290738]=-69.1237,[162290739]=-0.532763,[162290740]=-28.9154,[162290741]=3.80985,[162291120]=-13.1474,[162291121]=-6.90898,[162309504]=-3.50762,[162309505]=29.1985,[162312960]=20.0082,[162313347]=40.1025,[162313728]=23.2911,[162314113]=47.7922,[162314115]=8.19732,[162318003]=4.9831,[162318720]=-16.439,[162318721]=-9.83711,[162318722]=-3.5949,[162318723]=-16.5598,[162318795]=24.3315,[162337224]=-42.3534,[162363267]=15.9865,[162364032]=17.9936,[162364107]=25.7168,[162364416]=-11.5387,[162364417]=-33.4446,[162364464]=-58.3586,[162364467]=0.158289,[162364804]=5.38126,[162364824]=-1.70687,[162364826]=-107.347,[162365232]=20.8044,[162365619]=16.3068,[162367539]=3.08236,[162367872]=89.2354,[162368640]=-35.1577,[162368641]=4.78815,[162368644]=-2.96849,[162368645]=-19.2518,[162368664]=-15.212,[162368689]=4.18326,[162368692]=20.3876,[162369024]=-6.20982,[162369025]=32.0762,[162369026]=-0.0112181,[162369027]=48.8361,[162369029]=7.56877,[162369049]=4.77104,[162369072]=86.4237,[162369073]=6.92804,[162369074]=-41.7563,[162369075]=6.31162,[162369099]=28.1241,[162369408]=90.9265,[162369410]=60.2692,[162369413]=40.7912,[162369461]=29.3719,[162369483]=31.7614,[162369794]=14.2827,[162372096]=-31.9247,[162372147]=-6.49027,[162372481]=-59.135,[162372483]=-7.74657,[162372532]=-15.1248,[162373248]=-10.7645,[162373249]=-18.8269,[162373250]=-73.9428,[162373252]=-51.4111,[162373633]=-20.0896,[162373634]=-31.6234,[162373635]=6.51613,[162373636]=-33.4286,[162373637]=2.45569,[162373656]=-20.0772,[162373680]=0.433937,[162373684]=2.45504,[162374016]=-7.17609,[162374017]=-6.33813,[162374021]=-11.2248,[162374043]=-14.0049,[162374065]=-10.1356,[162374066]=2.53423,[162374067]=8.56531,[162374068]=-12.4785,[162374400]=-12.2268,[162392064]=87.7037,[162392112]=-41.4561,[162392500]=15.7607,[162393216]=9.47234,[162396289]=-29.473,[162396673]=35.7372,[162396674]=-19.8138,[162397104]=-15.2488,[162400896]=-4.62469,[162401281]=-62.8173,[162401332]=5.02316,[162401667]=-0.0793511,[162473858]=-62.4836,[162474627]=-106.942,[162475008]=-19.1222,[162475013]=-43.1699,[162475059]=-21.2734,[162475776]=-206.494,[162476165]=12.4331,[162478080]=-12.4012,[162478464]=115.299,[162479233]=23.0473,[162479234]=-91.718,[162479235]=11.7129,[162479283]=-5.39226,[162479616]=-21.8188,[162479617]=-13.4802,[162479620]=-23.5977,[162479621]=36.0713,[162479640]=19.2291,[162482688]=4.58746,[162483840]=-20.8727,[162483842]=-65.7759,[162483891]=34.1817,[162483914]=-26.7168,[162484224]=-25.3183,[162484225]=-48.2505,[162484226]=-44.9584,[162484227]=-9.77646,[162484609]=-25.6052,[162502656]=-55.1455,[162506882]=-4.86901,[162506885]=-3.73277,[162507264]=-6.28579,[162511872]=23.035,[162511876]=3.88993,[162584499]=24.3756,[162584832]=19.3722,[162585600]=1.82156,[162586037]=5.0228,[162586752]=-8.57837,[162589824]=5.65726,[162589848]=24.921,[162590208]=-22.528,[162590209]=-47.39,[162590210]=-14.459,[162590211]=-33.14,[162590212]=-10.1458,[162590213]=-11.403,[162590256]=-8.41387,[162590260]=2.16716,[162590283]=10.2092,[162590592]=-19.843,[162590593]=-28.581,[162590595]=0.237204,[162594433]=-45.4809,[162594434]=-85.0213,[162594435]=-11.3133,[162594507]=-11.0014,[162594817]=-80.4023,[162594818]=-31.8486,[162595200]=-30.2458,[162614400]=32.5542,[162617520]=-21.6974,[162617856]=-18.9377,[162617857]=-26.9658,[162617859]=-25.1337,[162618240]=-14.2887,[162618288]=5.58524,[162622464]=-11.7232,[162645888]=4.41014,[162647041]=-26.9796,[162649344]=-36.5561,[162649346]=-52.4092,[162650496]=-58.3505,[162650497]=-39.6879,[162650498]=-61.4531,[162650499]=-37.7883,[162650500]=-17.4249,[162650501]=-34.9062,[162650572]=-29.8594,[162700416]=-6.25761,[162700419]=-0.58022,[162700800]=33.8478,[162701184]=-50.5526,[162705024]=-8.54417,[162705408]=-36.9768,[162705409]=-55.777,[162705410]=-40.2173,[162705411]=-12.8572,[162728064]=4.17033,[162806784]=17.1658,[162916224]=-25.329,[162917451]=4.125,[162917809]=-80.682,[162921601]=-20.8502,[162921605]=-2.12275,[162921624]=-10.421,[162921651]=7.80251,[162921675]=1.74954,[162921984]=-17.0945,[162921985]=-3.89782,[162921986]=29.7876,[162921987]=-25.183,[162922008]=5.52477,[162922035]=-23.8894,[162922060]=18.974,[162922370]=59.7112,[162922419]=31.3645,[162925824]=-25.8384,[162926209]=-27.7792,[162926210]=-5.08773,[162926284]=0.327742,[162926592]=-11.2035,[162926593]=-1.80887,[162926616]=2.36714,[162926667]=-26.2334,[162926977]=-6.40536,[162926981]=2.53442,[162927027]=-41.1231,[162927744]=-9.91285,[162943920]=-33.7188,[162945027]=-1.05832,[162945076]=-0.849726,[162945408]=-1.33634,[162948528]=-5.50717,[162949249]=-28.848,[162949632]=-2.1958,[162949633]=-56.3413,[162949683]=-7.89855,[162949704]=2.35999,[162950016]=0.976838,[162950017]=-20.2584,[162953088]=-43.9478,[162954240]=1.49946,[162954288]=-74.4041,[162954312]=-38.4317,[162954677]=-13.3754,[162976896]=25.7336,[162976947]=43.2788,[162977669]=-1.904,[162980736]=-26.0378,[163003776]=-7.23388,[163027584]=15.6818,[163027659]=-208.22,[163032192]=-1.95417,[163032193]=38.1662,[163032243]=-33.7285,[163032267]=-19.6994,[163032576]=-54.1667,[163032577]=-32.9036,[163032601]=5.85127,[163036032]=-11.2815,[163036875]=1.2974,[163037188]=-3.87306,[163037235]=-3.99652,[163037572]=0.493454,[163055664]=20.4606,[163064880]=-68.7178,[163064881]=-28.3505,[163142784]=30.0447,[163147394]=-11.0795,[163247616]=-72.3318,[163247618]=-49.8825,[163247619]=2.9566,[163247664]=1.08323,[163247667]=-10.7238,[163248002]=-267.282,[163248004]=47.1217,[163248024]=-150.508,[163248027]=-110.01,[163248048]=-162.094,[163248050]=1.60351,[163248051]=-2.62904,[163248063]=1.49111,[163248384]=-29.2313,[163248387]=15.3182,[163248388]=-17.1557,[163248396]=2.5574,[163248436]=-22.7587,[163248447]=1.1103,[163248768]=-7.89915,[163248770]=28.763,[163248772]=29.1027,[163248773]=34.4881,[163248794]=-29.5832,[163248819]=5.91344,[163248820]=-50.6527,[163248828]=-345.79,[163248831]=8.74211,[163248832]=-0.832253,[163249152]=-7.26297,[163249154]=-25.4812,[163249155]=9.44602,[163249156]=9.07902,[163249157]=37.3924,[163249176]=26.1513,[163249179]=-6.43505,[163249200]=-26.2778,[163249202]=-71.3306,[163249203]=-68.3455,[163249204]=-151.011,[163249205]=-123.668,[163249212]=-12.7018,[163249217]=43.8275,[163249226]=2.96445,[163249227]=5.72054,[163249536]=-42.034,[163249538]=90.0854,[163249540]=3.9542,[163249541]=-14.3317,[163249587]=39.4334,[163249599]=11.1133,[163249920]=44.4254,[163249968]=19.385,[163250306]=54.3685,[163250328]=32.5987,[163250331]=14.3004,[163250352]=-15.3043,[163250354]=-56.8806,[163250367]=12.9485,[163250688]=25.1484,[163250739]=8.07239,[163252229]=25.2501,[163252608]=-3.18733,[163252609]=21.37,[163252613]=1.44692,[163252632]=3.73149,[163252656]=-6.11251,[163252658]=5.84937,[163252659]=-3.07158,[163252992]=12.0257,[163253376]=-0.754284,[163253377]=15.8345,[163253378]=3.78936,[163253379]=24.5361,[163253380]=12.2376,[163253381]=28.8808,[163253400]=2.98635,[163253403]=37.7188,[163253426]=-8.23772,[163253427]=20.3678,[163253429]=4.95814,[163253451]=15.6702,[163253760]=16.5428,[163253761]=28.4047,[163253762]=4.83301,[163253763]=19.2391,[163253764]=49.9543,[163253765]=51.2384,[163253784]=-76.1737,[163253785]=74.4995,[163253808]=15.9757,[163253809]=0.319236,[163253810]=50.9256,[163253811]=13.8612,[163253812]=-44.2368,[163253813]=20.9734,[163253820]=6.75741,[163253822]=28.2283,[163253823]=-13.6741,[163253824]=29.2989,[163253825]=-0.732569,[163253834]=16.4121,[163253835]=20.5617,[163253846]=-97.2649,[163253847]=-0.933117,[163254144]=31.4938,[163254145]=20.7692,[163254146]=18.004,[163254148]=14.3713,[163254168]=10.7651,[163254180]=-18.9048,[163254192]=60.6046,[163254194]=-7.48309,[163254195]=-26.8176,[163254207]=-1.20465,[163254219]=4.23795,[163254528]=57.6579,[163254912]=50.4055,[163254963]=-3.85829,[163254975]=45.1611,[163255296]=71.7224,[163255320]=-7.74466,[163255356]=-52.6745,[163257216]=13.9597,[163257219]=-0.976345,[163257267]=-22.8437,[163257984]=50.0779,[163258035]=30.7348,[163258368]=52.0768,[163258370]=-10.2085,[163258371]=4.02378,[163258372]=10.5387,[163258373]=45.2387,[163258416]=-16.8253,[163258419]=16.4013,[163258753]=25.0537,[163258803]=30.4773,[163275648]=-1.14996,[163275649]=-16.5762,[163275651]=3.4883,[163276032]=10.7853,[163276418]=36.317,[163276420]=70.0835,[163276800]=-58.2738,[163276801]=6.56718,[163276802]=28.5489,[163276804]=-22.7766,[163276805]=4.66865,[163276824]=4.38302,[163276848]=-107.41,[163277186]=25.4693,[163277952]=11.7505,[163279872]=16.3664,[163279874]=21.2498,[163280256]=30.3446,[163280259]=12.7023,[163280260]=10.6237,[163281025]=14.1746,[163281408]=41.4635,[163281409]=29.4171,[163281411]=20.5444,[163281412]=43.0434,[163281413]=14.9188,[163281432]=3.23648,[163281792]=64.1499,[163281797]=10.7396,[163282560]=3.2476,[163282565]=2.45121,[163282948]=7.54507,[163286016]=67.4559,[163303680]=-146.512,[163303682]=3.90829,[163304064]=45.0277,[163304836]=52.8696,[163304856]=20.9752,[163304883]=25.5358,[163307544]=5.71401,[163309057]=50.2727,[163309107]=17.5828,[163309440]=33.9674,[163309490]=13.601,[163309491]=48.0549,[163309824]=-6.17621,[163314050]=11.1166,[163332480]=8.82963,[163337088]=21.7302,[163337112]=27.642,[163358208]=143.853,[163358213]=49.3731,[163358592]=-260.127,[163358594]=139.233,[163358595]=8.85863,[163358596]=7.18654,[163358616]=-63.1247,[163358640]=10.6004,[163358643]=28.1599,[163358645]=37.7594,[163359360]=10.7363,[163359363]=30.2033,[163359364]=32.822,[163359365]=59.5146,[163359386]=7.16083,[163359389]=30.6287,[163359408]=71.4148,[163359410]=-22.0622,[163359411]=-44.9987,[163359420]=28.1458,[163359744]=90.9733,[163359746]=93.9546,[163359747]=-5.49359,[163359748]=-298.239,[163359749]=19.503,[163359768]=65.4402,[163359770]=109.947,[163359795]=24.6389,[163359797]=66.0786,[163359807]=61.6086,[163359818]=23.5714,[163359819]=-56.481,[163360130]=124.883,[163360132]=25.6792,[163360179]=62.2982,[163360191]=1.10366,[163360512]=-77.6779,[163360896]=70.9715,[163360900]=71.8602,[163360947]=23.5284,[163360959]=12.1296,[163361280]=12.3634,[163361331]=49.6626,[163361344]=16.7143,[163362820]=14.3821,[163362891]=-20.3848,[163363200]=35.7106,[163363201]=-7.52722,[163363203]=-23.4177,[163363224]=49.713,[163363249]=-1.38831,[163363250]=15.3128,[163363251]=6.13485,[163363260]=-60.8944,[163363275]=9.49844,[163363968]=2.98384,[163363969]=19.3156,[163363970]=47.611,[163363971]=21.3988,[163363972]=12.0684,[163363973]=46.2427,[163363992]=13.2487,[163363996]=-28.4275,[163363997]=47.5866,[163364016]=57.921,[163364018]=-0.372878,[163364019]=18.5714,[163364020]=14.3673,[163364031]=17.1189,[163364033]=-3.02036,[163364042]=1.96137,[163364044]=63.2206,[163364352]=75.5849,[163364353]=89.6129,[163364354]=86.7937,[163364355]=54.7713,[163364356]=67.9005,[163364357]=37.7713,[163364376]=3.78883,[163364377]=112.779,[163364378]=60.7799,[163364379]=-1.33708,[163364381]=45.246,[163364400]=94.2007,[163364401]=19.2327,[163364402]=30.9632,[163364403]=-5.25966,[163364404]=34.105,[163364405]=78.0869,[163364413]=29.6191,[163364415]=53.942,[163364426]=64.1238,[163364427]=42.8155,[163364428]=85.232,[163364438]=-17.1597,[163364736]=103.374,[163364737]=10.2274,[163364760]=88.1243,[163364761]=9.19887,[163364787]=21.6294,[163365120]=-8.61223,[163365124]=9.81443,[163365144]=70.9749,[163365171]=-3.96384,[163365183]=-38.0126,[163365195]=48.7056,[163365506]=102.02,[163365528]=-70.0971,[163365556]=42.7692,[163365888]=79.3282,[163365890]=19.6672,[163367426]=-1.22708,[163368576]=111.478,[163368581]=6.09665,[163368625]=87.1659,[163368960]=54.5052,[163368961]=20.0576,[163368984]=59.7233,[163369011]=30.9576,[163369013]=44.4371,[163369035]=136.383,[163369349]=66.176,[163385856]=44.0048,[163386240]=-1.39856,[163386241]=8.90291,[163387392]=4.04772,[163387395]=21.9414,[163387776]=43.6309,[163388544]=64.7079,[163388548]=-24.2605,[163390848]=9.94154,[163391616]=78.779,[163392000]=142.899,[163393152]=6.85082,[163396224]=82.76,[163468800]=-629.229,[163468802]=56.786,[163469184]=93.7236,[163469208]=12.3478,[163469235]=-451.809,[163469954]=69.6775,[163469955]=38.1421,[163469976]=45.5517,[163470000]=13.0939,[163470003]=54.7568,[163470027]=20.4671,[163470336]=112.67,[163470338]=42.6928,[163470339]=14.1546,[163470340]=-3.15634,[163470364]=77.7328,[163470386]=15.7747,[163470387]=108.576,[163470396]=27.3703,[163470398]=18.8458,[163470399]=-77.9768,[163470400]=31.5247,[163471104]=-10.5055,[163471106]=6.04824,[163471108]=-52.2925,[163471128]=-80.5368,[163471180]=-106.752,[163471488]=105.59,[163471490]=-43.6421,[163471493]=57.8794,[163471539]=-8.46822,[163471877]=11.7589,[163473408]=-55.862,[163473411]=-60.7295,[163473459]=-10.8318,[163473792]=79.832,[163473843]=-58.5389,[163474560]=85.6634,[163474562]=36.8502,[163474563]=102.169,[163474564]=32.2111,[163474565]=13.9031,[163474584]=30.9628,[163474609]=64.7693,[163474610]=-1.82598,[163474612]=34.8442,[163474613]=3.08869,[163474623]=31.2028,[163474635]=15.1808,[163474944]=93.1782,[163474945]=56.6719,[163474946]=105.797,[163474947]=60.8559,[163474948]=58.1835,[163474949]=50.4831,[163474968]=86.6923,[163474992]=34.2978,[163474997]=107.024,[163475005]=9.16446,[163475007]=14.7538,[163475333]=23.7012,[163475391]=9.09582,[163475712]=27.7562,[163475763]=37.3301,[163476096]=28.3287,[163476098]=6.1735,[163476159]=9.47814,[163479168]=139.565,[163479170]=73.7273,[163479172]=49.275,[163479216]=13.6274,[163479219]=-14.3008,[163479556]=48.9859,[163497984]=27.0032,[163503744]=5.28972,[163506816]=157.121,[163579394]=-7.64778,[163579395]=13.3493,[163579416]=6.46703,[163579440]=-164.053,[163579443]=-69.1722,[163579467]=1.40355,[163579776]=-51.4427,[163579778]=7.82152,[163579779]=-18.1098,[163579780]=-138.195,[163579781]=-10.2894,[163579800]=-22.0398,[163579824]=-21.2998,[163579827]=-55.7919,[163579829]=5.11785,[163579839]=-115.068,[163579850]=22.672,[163579851]=-2.69137,[163580160]=24.0421,[163580162]=6.33618,[163580544]=-121.161,[163580546]=17.2689,[163580547]=-24.2077,[163580548]=37.6106,[163580592]=-85.3326,[163580595]=-23.2379,[163580596]=-7.61248,[163580597]=9.93752,[163580604]=-25.6497,[163580619]=57.083,[163580928]=-26.3588,[163580930]=-123.619,[163580931]=0.213468,[163580932]=-21.9212,[163580933]=8.43087,[163580952]=-39.7157,[163580954]=-75.6726,[163580955]=7.59438,[163580957]=-64.1506,[163580976]=23.79,[163580978]=-89.9056,[163580979]=-124.486,[163580980]=-56.0935,[163580981]=-29.4598,[163580990]=9.56716,[163580993]=-10.8929,[163581003]=11.1666,[163581312]=-141.051,[163581315]=-32.1641,[163581316]=3.88717,[163581317]=65.3642,[163581336]=60.693,[163581360]=56.5357,[163581387]=33.2731,[163581699]=-38.454,[163582082]=71.249,[163582132]=-28.9906,[163582143]=14.5713,[163582488]=1.21023,[163584000]=47.6291,[163584048]=15.4674,[163584051]=-19.1293,[163584052]=1.87231,[163584384]=-2.50766,[163584385]=28.2867,[163584387]=8.22912,[163584388]=-24.2143,[163584413]=23.0092,[163584432]=-35.9904,[163584434]=7.72059,[163584435]=-64.9698,[163584437]=-8.18763,[163584447]=3.19987,[163584459]=27.0749,[163584768]=22.2426,[163585152]=3.80553,[163585153]=55.2832,[163585154]=21.0823,[163585155]=30.342,[163585156]=-26.6337,[163585157]=-2.80146,[163585176]=33.9506,[163585202]=2.88033,[163585203]=17.0308,[163585212]=14.1325,[163585213]=-14.5813,[163585215]=-68.5133,[163585217]=-7.67126,[163585227]=31.2193,[163585536]=-13.3454,[163585537]=34.8834,[163585538]=8.54391,[163585539]=29.8338,[163585540]=-2.77988,[163585541]=8.69843,[163585560]=8.59686,[163585565]=3.90872,[163585572]=-3.71055,[163585573]=-10.185,[163585584]=-3.16499,[163585585]=-3.29328,[163585586]=-48.8526,[163585587]=-0.158907,[163585588]=-60.8264,[163585589]=-0.0646611,[163585596]=-23.8366,[163585597]=23.5768,[163585598]=-4.85785,[163585599]=-83.7627,[163585601]=-6.77856,[163585611]=0.151732,[163585623]=17.6766,[163585920]=69.7622,[163585922]=28.7998,[163585923]=9.67971,[163585924]=37.5154,[163585932]=11.4927,[163585944]=4.96253,[163585970]=60.2721,[163585983]=-44.2931,[163586304]=35.0796,[163586355]=39.4452,[163586688]=11.0952,[163586739]=27.5623,[163586751]=0.363978,[163587073]=52.0159,[163589760]=13.3845,[163589763]=1.87352,[163589764]=-9.4417,[163589811]=25.3931,[163590144]=48.0357,[163590146]=-24.2282,[163590148]=28.503,[163590149]=38.7342,[163590173]=95.7016,[163590192]=28.0379,[163590195]=53.7058,[163590204]=7.89867,[163590529]=87.1947,[163607424]=-15.8127,[163607425]=-29.2138,[163607427]=6.70653,[163607448]=54.225,[163608194]=-9.38658,[163608576]=-30.148,[163608577]=48.3388,[163608578]=-22.596,[163608580]=-19.3869,[163608581]=-88.8722,[163608600]=16.61,[163608624]=13.0045,[163608960]=61.7237,[163608984]=3.47972,[163609012]=5.2634,[163609728]=-8.82657,[163609729]=-12.3989,[163609730]=9.2315,[163609731]=-16.3412,[163610112]=-3.36947,[163612032]=15.3973,[163612800]=17.276,[163612802]=6.22985,[163613184]=41.9472,[163613186]=13.4342,[163613187]=18.332,[163613189]=10.9525,[163613568]=4.5529,[163613952]=-0.0866369,[163614336]=8.67203,[163614341]=5.28415,[163617792]=52.048,[163635456]=-15.6583,[163635458]=10.2198,[163635840]=12.3797,[163636608]=40.4108,[163636613]=-61.2689,[163636659]=15.8476,[163636992]=51.8958,[163637763]=-5.7367,[163640064]=5.98331,[163641216]=55.3399,[163641221]=20.7998,[163645824]=12.5969,[163664256]=3.35065,[163665024]=-5.55641,[163668864]=9.0604,[163689984]=31.5971,[163690035]=-389.554,[163690368]=69.1095,[163690370]=-73.4381,[163690373]=11.7452,[163690419]=77.6152,[163690431]=-164.844,[163691136]=-87.837,[163691138]=51.1828,[163691139]=7.1052,[163691160]=55.211,[163691163]=-7.10502,[163691164]=15.67,[163691184]=-1.25675,[163691186]=-11.3387,[163691187]=-11.0661,[163691188]=8.447,[163691199]=-8.77909,[163691210]=37.2638,[163691520]=57.8968,[163691522]=-64.3712,[163691523]=39.401,[163691525]=15.5042,[163691546]=44.1968,[163691568]=37.3109,[163691570]=49.9598,[163691583]=5.54965,[163691904]=127.707,[163692312]=-51.0666,[163692672]=-1.54759,[163692674]=-112.883,[163692677]=-25.0307,[163692698]=-1.98841,[163692723]=6.82827,[163692735]=5.05776,[163693056]=10.1268,[163694593]=-58.4824,[163694976]=109.59,[163694980]=-21.1217,[163695024]=30.181,[163695039]=15.0848,[163695051]=57.1884,[163695360]=33.5724,[163695410]=24.1788,[163695411]=61.9468,[163695744]=48.2324,[163695745]=69.7438,[163695746]=28.7757,[163695747]=-39.0363,[163695748]=36.2105,[163695749]=30.6444,[163695768]=59.5872,[163695793]=65.5799,[163695794]=28.1647,[163695795]=18.3989,[163695797]=-20.5622,[163695807]=6.04674,[163695818]=61.8053,[163696128]=50.223,[163696129]=72.1955,[163696130]=30.9814,[163696131]=74.508,[163696132]=79.1607,[163696133]=70.6052,[163696152]=113.602,[163696155]=54.2069,[163696156]=-8.81964,[163696176]=25.542,[163696179]=39.0385,[163696180]=54.1056,[163696181]=85.947,[163696191]=18.8929,[163696203]=87.4507,[163696512]=58.6847,[163696514]=56.0495,[163696517]=9.93109,[163696539]=58.1474,[163696565]=11.1857,[163696575]=14.8856,[163696586]=9.12195,[163696896]=19.1445,[163696947]=-21.6606,[163697280]=17.1677,[163697304]=86.6342,[163697331]=16.7568,[163697355]=47.6559,[163697664]=13.1358,[163700352]=170.874,[163700400]=95.2564,[163700427]=157.109,[163700736]=86.5791,[163700760]=71.8308,[163700765]=4.77086,[163700784]=90.5533,[163701120]=-12.449,[163701146]=-26.9205,[163701173]=-17.5146,[163717632]=43.4694,[163718016]=-35.8008,[163718017]=14.0359,[163718784]=52.6993,[163719168]=121.445,[163723392]=26.0585,[163723779]=68.6815,[163723781]=7.05848,[163724544]=26.8917,[163728384]=205.824,[163728386]=27.9913,[163800576]=-866.512,[163800578]=108.385,[163800960]=138.424,[163801728]=25.8668,[163801730]=66.8799,[163801731]=29.3548,[163801733]=50.112,[163801752]=45.449,[163801776]=-19.9583,[163801779]=35.4383,[163801780]=24.7453,[163801791]=-126.864,[163801793]=10.7407,[163801815]=10.6277,[163802112]=112.28,[163802114]=56.5257,[163802115]=85.9773,[163802116]=34.1216,[163802140]=73.5934,[163802160]=7.64721,[163802162]=81.6748,[163802163]=29.9739,[163802165]=25.0983,[163802175]=-44.4874,[163802176]=-8.80547,[163802496]=114.684,[163802499]=30.6388,[163802904]=-11.2472,[163803264]=38.1792,[163805184]=-70.0473,[163805568]=108.089,[163805619]=12.2202,[163806336]=71.613,[163806337]=67.7614,[163806338]=79.6239,[163806339]=-15.8031,[163806341]=27.6512,[163806363]=28.412,[163806388]=10.0325,[163806389]=83.688,[163806398]=31.0702,[163806399]=32.9312,[163806720]=50.0077,[163806721]=79.0193,[163806722]=9.34811,[163806723]=61.1123,[163806724]=11.1978,[163806725]=59.3012,[163806744]=-14.9249,[163806771]=31.3142,[163806783]=-13.2557,[163807104]=95.3142,[163807107]=13.149,[163807155]=25.8693,[163807488]=21.2962,[163807923]=17.645,[163810944]=149.897,[163810947]=7.4522,[163810994]=6.32714,[163810997]=21.5482,[163811328]=114.126,[163811712]=3.8908,[163829762]=40.4124,[163834372]=87.0705,[163835520]=23.4873,[163911168]=-4.6274,[163911219]=9.17201,[163911231]=-16.4087,[163911552]=-125.766,[163911553]=-237.001,[163911554]=13.915,[163911555]=-11.47,[163911576]=0.941378,[163911600]=1.26063,[163911615]=0.819242,[163911937]=66.0939,[163911940]=-198.731,[163911987]=11.8666,[163912320]=-103.382,[163912321]=-12.5011,[163912322]=-101.303,[163912323]=1.20873,[163912325]=-17.9863,[163912368]=-14.4073,[163912371]=-47.1735,[163912704]=-43.2805,[163912705]=42.8394,[163912706]=-13.8926,[163912707]=-38.3294,[163912708]=2.6188,[163912709]=32.8748,[163912728]=7.02297,[163912753]=-38.6569,[163912755]=29.5655,[163912756]=2.50307,[163912757]=-21.8831,[163912764]=-14.4432,[163912765]=7.29613,[163912767]=-244.934,[163912778]=-65.0324,[163912779]=-14.9844,[163913088]=-37.9536,[163913092]=21.6452,[163913093]=61.5114,[163913136]=5.16948,[163913139]=40.9453,[163913148]=-1.18924,[163913150]=6.48153,[163913523]=1.9875,[163913857]=27.0134,[163913860]=-22.8349,[163913907]=25.8297,[163914291]=23.5417,[163916160]=9.0307,[163916164]=1.76625,[163916928]=34.0451,[163916929]=34.6435,[163916930]=35.2209,[163916931]=20.435,[163916932]=24.3131,[163916933]=5.44812,[163916952]=13.4125,[163916979]=24.1101,[163916991]=18.0177,[163917312]=23.373,[163917313]=4.73342,[163917314]=-20.6367,[163917315]=7.42623,[163917316]=33.6681,[163917317]=12.111,[163917336]=-37.4703,[163917341]=-57.4571,[163917363]=44.0394,[163917372]=-24.0517,[163917375]=-54.1917,[163917386]=-1.59437,[163917387]=-74.5307,[163917696]=50.0063,[163917697]=42.9664,[163917699]=27.0005,[163917700]=9.85981,[163917744]=3.32305,[163917749]=3.15194,[163917759]=2.82681,[163918464]=49.2355,[163920384]=-8.45084,[163920435]=-13.6611,[163921203]=-18.1329,[163921536]=50.6497,[163921920]=38.1981,[163921923]=27.869,[163921925]=8.41011,[163921969]=8.25935,[163939200]=-2.19356,[163939972]=3.80921,[163940352]=-30.5893,[163940353]=-7.87042,[163940354]=47.1819,[163940356]=7.01186,[163940760]=3.70044,[163941120]=-42.7794,[163943808]=11.6624,[163944576]=11.9051,[163944580]=2.98606,[163944960]=-8.31886,[163944962]=11.4471,[163944963]=15.1715,[163944964]=4.68882,[163944965]=-17.3396,[163945344]=30.6913,[163946112]=-1.96456,[163967307]=15.4498,[163967667]=3.39018,[163968000]=-27.0733,[163968384]=55.9979,[163968389]=11.6122,[163968445]=38.6106,[163968447]=48.2697,[163971507]=1.83845,[163971840]=20.7114,[163972224]=3.93883,[163972611]=2.70632,[163972992]=30.0627,[163972993]=5.53463,[163972995]=41.049,[163972996]=53.7463,[163973043]=2.66939,[163973067]=31.0718,[163974144]=11.4873,[163976448]=0.298178,[163977600]=32.7707,[163977601]=6.30707,[163994880]=0.80806,[163994904]=1.09576,[164000644]=7.70311,[164001408]=-1.09142,[164021760]=11.7646,[164021784]=11.4569,[164021835]=59.8294,[164022912]=-292.424,[164022914]=19.4626,[164022917]=-25.6765,[164022936]=-4.64857,[164022941]=-20.3036,[164022962]=31.5326,[164022965]=23.153,[164022975]=23.9727,[164023296]=-66.315,[164023297]=-43.5198,[164023298]=42.649,[164023301]=-54.1795,[164023320]=-58.4124,[164023323]=-59.7756,[164023324]=31.3632,[164023345]=-12.4951,[164023347]=-2.89706,[164023359]=14.563,[164023370]=-8.3607,[164023371]=1.56894,[164023680]=55.0088,[164023685]=3.35157,[164023709]=9.21762,[164024064]=10.4104,[164024112]=0.620974,[164024448]=14.4259,[164024449]=5.85029,[164024472]=2.84836,[164024499]=14.9272,[164024861]=30.2897,[164026396]=4.338,[164026752]=-3.44153,[164026753]=1.3618,[164026755]=53.2093,[164026779]=3.28619,[164027521]=48.9915,[164027523]=5.90077,[164027524]=28.7671,[164027544]=11.4035,[164027571]=53.5673,[164027583]=12.2404,[164027904]=15.9253,[164027905]=10.8071,[164027906]=-27.7365,[164027907]=27.4501,[164027908]=47.7468,[164027909]=42.5353,[164027928]=40.4943,[164027952]=86.2098,[164027953]=30.999,[164027955]=23.7252,[164027956]=16.7057,[164027957]=-4.30847,[164027979]=51.0974,[164028288]=27.4438,[164028292]=12.1686,[164028315]=3.52616,[164028696]=21.5765,[164029058]=-0.775977,[164029059]=7.22539,[164030981]=-1.60988,[164032128]=83.4463,[164032130]=76.7393,[164032512]=37.5776,[164032515]=17.9656,[164032516]=1.98251,[164032517]=58.4317,[164032536]=98.6211,[164049792]=-1.86681,[164049793]=3.97103,[164049797]=3.01067,[164050565]=5.02257,[164050947]=19.9409,[164051715]=-32.1991,[164054404]=9.77848,[164055168]=7.52089,[164055555]=66.9842,[164055936]=15.4361,[164056320]=14.3125,[164056704]=-0.84816,[164132736]=-137.613,[164132737]=11.1589,[164132787]=13.0863,[164133504]=-26.586,[164133506]=85.2442,[164133529]=39.4783,[164133556]=24.1417,[164133567]=45.8614,[164133580]=37.0786,[164133888]=48.1969,[164133890]=16.3365,[164133893]=-0.991452,[164133939]=13.6207,[164133940]=40.7425,[164134272]=29.379,[164134273]=10.0035,[164134656]=-103.343,[164134659]=-137.549,[164135040]=7.64557,[164135092]=4.61443,[164136960]=-99.1326,[164136961]=-42.9535,[164137011]=-120.243,[164137344]=-0.145942,[164138112]=42.9281,[164138113]=-16.1513,[164138115]=30.8434,[164138116]=-42.5348,[164138136]=-10.2694,[164138137]=5.19725,[164138163]=2.06919,[164138165]=-0.0274292,[164138172]=10.4873,[164138173]=6.56058,[164138175]=-29.8451,[164138186]=-12.7267,[164138187]=-18.3169,[164138496]=26.9403,[164138497]=39.0746,[164138498]=35.3355,[164138499]=26.0828,[164138520]=-105.848,[164138521]=4.63404,[164138544]=18.9119,[164138547]=1.78806,[164138561]=10.8421,[164138880]=9.93769,[164139648]=19.2855,[164142720]=99.1203,[164142721]=97.9035,[164143106]=-7.93696,[164143108]=164.095,[164143155]=123.342,[164160384]=-1.56949,[164161536]=45.8498,[164161925]=10.266,[164166144]=52.7325,[164166145]=12.4061,[164166528]=12.4511,[164167296]=8.70675,[164167300]=11.1803,[164242944]=0.24147,[164242968]=-37.9876,[164242992]=-14.286,[164242997]=-218.571,[164243019]=-18.0906,[164243328]=-308.183,[164243329]=-6.88912,[164243330]=4.2626,[164243352]=-45.4074,[164243357]=2.51238,[164243376]=5.94865,[164243377]=20.7498,[164243381]=1.89234,[164243712]=-33.9754,[164243713]=-79.5865,[164244096]=-2.40251,[164244097]=-4.4433,[164244099]=10.9058,[164244100]=18.0817,[164244101]=-30.9885,[164244121]=6.66133,[164244144]=-1.44135,[164244147]=-180.181,[164244171]=74.6474,[164244480]=-38.6023,[164244481]=-10.4735,[164244482]=-8.80817,[164244483]=33.3018,[164244484]=-12.1499,[164244485]=-1.39184,[164244504]=-29.6621,[164244505]=-4.32239,[164244528]=4.84087,[164244530]=-43.485,[164244531]=-18.865,[164244533]=-15.3193,[164244540]=9.61134,[164244543]=-17.0696,[164244555]=-10.3164,[164244865]=94.2774,[164244866]=12.1411,[164244868]=15.3414,[164244913]=-20.5007,[164244915]=19.9262,[164244939]=4.14486,[164245248]=5.56116,[164245311]=11.7061,[164245632]=6.88969,[164245633]=19.7614,[164245683]=5.74687,[164247552]=15.9511,[164247556]=23.0305,[164247936]=-3.92551,[164247937]=51.0453,[164247939]=17.2869,[164247960]=16.0708,[164247985]=-42.7539,[164247987]=-0.916606,[164248321]=8.4854,[164248704]=37.3177,[164248705]=12.7352,[164248707]=10.1919,[164248729]=8.48233,[164248752]=23.2908,[164248754]=7.98294,[164248755]=49.5201,[164248764]=14.1264,[164248767]=-7.36218,[164248779]=26.4212,[164249088]=24.4326,[164249089]=-6.78684,[164249090]=6.15882,[164249091]=22.2028,[164249092]=32.1505,[164249093]=-5.44428,[164249100]=-58.8488,[164249112]=32.1021,[164249114]=-57.52,[164249136]=-14.4983,[164249138]=-29.4906,[164249139]=-2.08874,[164249140]=26.7036,[164249148]=33.3448,[164249151]=-17.4075,[164249163]=14.6467,[164249472]=-67.6709,[164249475]=47.8179,[164249497]=6.45696,[164249520]=41.0278,[164249907]=-2.58753,[164249919]=4.14055,[164250240]=-16.6563,[164250292]=17.5437,[164250624]=10.2022,[164250652]=-2.38781,[164253312]=19.3889,[164253363]=28.6182,[164253697]=51.9321,[164253699]=-5.24302,[164253700]=18.6612,[164253747]=18.397,[164253759]=22.9524,[164254080]=64.1142,[164270976]=-68.2814,[164271745]=-20.3885,[164272128]=7.99834,[164272129]=32.8463,[164272130]=-2.40336,[164272133]=17.7476,[164272512]=1.90945,[164272513]=2.54256,[164273280]=-9.44102,[164276356]=-22.9964,[164276736]=2.7437,[164276741]=25.9999,[164277504]=-0.0764836,[164299776]=22.7174,[164300160]=10.0002,[164300165]=7.01025,[164300235]=14.5991,[164303616]=13.9015,[164304768]=16.4494,[164304770]=-32.6662,[164304771]=63.3692,[164304773]=-0.777054,[164304819]=5.38862,[164309376]=54.0516,[164353536]=-205.797,[164353537]=-291.231,[164353584]=-1546.64,[164353920]=-13.5485,[164353921]=63.0826,[164353971]=-65.0221,[164354688]=31.7311,[164354690]=-42.7993,[164354691]=22.8377,[164354737]=-52.1415,[164354738]=15.2322,[164354739]=-100.953,[164354763]=4.52827,[164355072]=-0.73335,[164355073]=-22.3207,[164355075]=-1.09351,[164355076]=23.1253,[164355124]=12.7661,[164355132]=7.09571,[164355135]=-21.9867,[164355456]=-3.9336,[164355844]=8.30566,[164355891]=3.68209,[164355915]=-26.4662,[164356224]=-17.4143,[164356229]=-7.53979,[164356613]=8.48944,[164358144]=-49.2659,[164358145]=-1.67608,[164358146]=7.60424,[164358147]=16.5813,[164358528]=43.4325,[164358529]=-30.843,[164358531]=15.754,[164358576]=14.9668,[164358579]=-13.4998,[164358912]=18.8982,[164359296]=25.5077,[164359297]=27.6994,[164359298]=25.9016,[164359299]=-7.01656,[164359300]=29.3465,[164359301]=7.23947,[164359320]=17.948,[164359344]=-14.5687,[164359345]=-2.82212,[164359347]=-8.91094,[164359359]=-9.81331,[164359371]=-39.1615,[164359372]=8.32174,[164359680]=7.83535,[164359681]=-0.860889,[164359682]=28.6869,[164359683]=49.483,[164359684]=40.7918,[164359685]=36.1515,[164359704]=14.18,[164359705]=30.599,[164359708]=-40.6808,[164359728]=54.3397,[164359730]=28.2575,[164359732]=1.95828,[164359733]=14.3399,[164359742]=50.2719,[164359743]=-94.3433,[164360064]=-91.9454,[164360065]=48.4086,[164360066]=18.5597,[164360068]=13.0637,[164360115]=-41.0148,[164360117]=19.2637,[164360127]=-122.248,[164360139]=12.6605,[164360448]=0.661878,[164363908]=8.41423,[164363909]=22.3148,[164363928]=31.9397,[164363952]=50.5287,[164363954]=-41.5258,[164363957]=7.46416,[164364288]=22.9931,[164364289]=36.0985,[164364292]=-14.3279,[164381568]=-27.7444,[164382336]=13.6665,[164382720]=23.7939,[164382725]=3.39913,[164386944]=31.5276,[164386948]=-14.0229,[164387328]=-21.8992,[164387331]=-4.85197,[164387332]=52.2446,[164387333]=9.0264,[164387712]=-30.5143,[164464128]=-1160.46,[164464512]=7.80129,[164464563]=-86.4991,[164465280]=36.4348,[164465281]=10.4718,[164465282]=-57.7548,[164465331]=16.9595,[164465367]=-62.3399,[164465667]=76.2049,[164465724]=5.42994,[164466432]=-16.062,[164466456]=-14.951,[164466818]=16.2637,[164468737]=-135.766,[164468787]=14.4447,[164469120]=41.6089,[164469183]=27.2767,[164469889]=35.9772,[164469890]=45.5879,[164469891]=30.6124,[164469892]=53.0235,[164469893]=-45.0544,[164469902]=-26.8653,[164469912]=77.5941,[164469938]=-0.953879,[164469939]=51.6152,[164469953]=10.6617,[164470272]=18.7903,[164470273]=-23.2506,[164470276]=20.12,[164470277]=-1.30437,[164470296]=28.3165,[164470321]=48.6727,[164470322]=-57.4068,[164470656]=58.8336,[164470658]=10.569,[164471040]=2.30291,[164474496]=41.3941,[164474546]=8.98707,[164474547]=11.92,[164474882]=12.4659,[164474883]=50.0496,[164493312]=17.494,[164497536]=90.6091,[164497920]=89.5578,[164498304]=19.3196,[164574721]=-23.395,[164575105]=-111.096,[164575107]=-23.2242,[164575167]=4.84077,[164575488]=0.588192,[164575872]=-5.76134,[164575873]=7.16648,[164575923]=3.49653,[164575947]=5.22575,[164576256]=-78.8918,[164576257]=9.04336,[164576258]=-250.527,[164576259]=-0.115524,[164576261]=12.1246,[164576305]=-13.8072,[164576307]=-8.12953,[164576640]=-404.852,[164576643]=13.3197,[164576714]=9.64096,[164577024]=3.20899,[164577408]=-532.642,[164577409]=24.581,[164577459]=1.42149,[164577792]=2.56479,[164577843]=1.90406,[164579712]=7.49766,[164580481]=-1.88708,[164580483]=8.6368,[164580504]=-99.1485,[164580530]=8.75834,[164580531]=2.56797,[164580555]=-130.313,[164580864]=-13.281,[164580865]=40.7438,[164580866]=-43.2068,[164580868]=-12.0274,[164580869]=-4.75753,[164580876]=2.38115,[164580888]=11.0189,[164580939]=3.07826,[164581248]=8.75547,[164581299]=17.9902,[164581632]=-21.6023,[164581683]=-28.7519,[164585163]=4.85186,[164585472]=7.61861,[164585856]=6.33938,[164603520]=18.2343,[164608132]=5.22624,[164608202]=13.8518,[164608512]=-13.5898,[164630789]=-13.7329,[164631936]=4.73423,[164631941]=1.52043,[164635392]=5.07763,[164635776]=14.8269,[164636544]=36.5446,[164636545]=13.7585,[164636547]=25.2799,[164636568]=85.0039,[164636595]=14.3696,[164636619]=5.3571,[164636620]=2.70696,[164641152]=10.3018,[164641154]=26.4338,[164658051]=5.21391,[164685312]=48.5199,[164685336]=0.599008,[164685373]=14.7826,[164685387]=0.336706,[164686085]=0.42017,[164686527]=-7.62224,[164686848]=-179.532,[164686853]=1.14116,[164686872]=6.04654,[164686899]=-321.468,[164688000]=1.54616,[164689923]=4.54983,[164691073]=26.2015,[164691074]=14.8382,[164691456]=-7.21034,[164691457]=36.4994,[164691480]=-54.1088,[164691507]=18.6599,[164691532]=10.4942,[164695680]=16.8649,[164696064]=49.2051,[164713344]=6.82217,[164714112]=22.8815,[164714500]=14.4881,[164718341]=5.93122,[164718720]=9.61156,[164797057]=5.23562,[164797080]=-4.16769,[164797440]=-31.6019,[164797469]=-6.28083,[164800512]=-34.446,[164801664]=15.8104,[164801713]=18.5008,[164802048]=29.8593,[164802072]=-60.2417,[164802124]=5.88472,[164906880]=10.3799,[164907649]=17.0591,[164907696]=-14.4944,[164908032]=7.21283,[164908033]=-84.1164,[164908036]=34.0022,[164908081]=8.13268,[164908083]=-16.1348,[164908800]=27.5391,[164909186]=13.6743,[164909211]=11.8966,[164909568]=15.219,[164911179]=23.608,[164911488]=15.8049,[164911539]=-3.916,[164911923]=30.3357,[164912256]=10.0373,[164912257]=-3.75458,[164912260]=41.4801,[164912261]=7.86114,[164912282]=7.67562,[164912319]=28.2085,[164912642]=33.6048,[164912644]=27.2177,[164912645]=12.8189,[164912688]=-125.887,[164912691]=28.9249,[164912703]=11.2993,[164913026]=34.3326,[164913036]=4.41675,[164913792]=14.3517,[164914176]=0.591556,[164916876]=23.1715,[164917248]=35.0915,[164917632]=4.61824,[164934216]=2.3642,[164934528]=3.11349,[164934530]=4.11214,[164940288]=26.7169,[164940672]=-1.78247,[164963712]=6.69197,[164963763]=-17.8736,[164964480]=-13.1457,[164968321]=27.4926,[164968322]=-18.826,[164968344]=0.231251,[164968371]=1.97585,[164972930]=5.10599,[165017088]=-7.04614,[165017136]=0.0333157,[165017139]=-5.50778,[165017163]=0.0754241,[165018240]=-862.935,[165018241]=-29.2171,[165018242]=-66.8527,[165018291]=-27.8301,[165018625]=5.10436,[165018672]=14.6455,[165018676]=-724.452,[165019034]=20.21,[165019776]=-9.94289,[165021696]=-33.8794,[165021697]=52.9331,[165022084]=38.9387,[165022848]=7.64146,[165022851]=-9.24012,[165022898]=19.8922,[165022901]=9.49643,[165022912]=16.5045,[165022922]=21.2376,[165023232]=-150.194,[165023236]=54.2691,[165023244]=26.7374,[165023256]=-14.9392,[165023280]=26.4768,[165023616]=17.9229,[165023621]=24.7894,[165023679]=21.027,[165024384]=3.29009,[165046272]=6.57276,[165050880]=6.04307,[165127680]=-120.471,[165128832]=3.78118,[165128833]=4.95841,[165128883]=-52.7502,[165132351]=34.732,[165133441]=-8.24119,[165133442]=13.4365,[165133824]=-11.3101,[165225984]=195.274,[165225988]=61.3951,[165225989]=102.396,[165226035]=111.248,[165226368]=109.646,[165238272]=-100.464,[165238274]=-78.3099,[165238275]=-60.5386,[165238276]=-34.1497,[165238277]=-142.911,[165238346]=-27.871,[165238347]=-158.099,[165238656]=-149.96,[165238658]=-739.488,[165238659]=-147.399,[165238660]=-150.296,[165238661]=-260.79,[165238680]=-54.2281,[165238704]=-12.4311,[165238707]=-17.3267,[165239040]=-11.2758,[165239042]=-337.655,[165239043]=-118.215,[165239088]=-110.123,[165239424]=-372.965,[165239426]=-419.146,[165239427]=-349.458,[165239428]=-436.335,[165239429]=-479.178,[165239448]=-63.4314,[165239450]=-162.348,[165239451]=-86.4,[165239452]=-11.5111,[165239453]=-224.557,[165239472]=-73.0594,[165239474]=-104.315,[165239475]=-32.8298,[165239476]=-84.7661,[165239484]=-89.2295,[165239488]=-58.1455,[165239499]=-62.8383,[165239808]=-348.026,[165239810]=-348.752,[165239811]=-422.373,[165239812]=-428.016,[165239813]=-374.106,[165239832]=-263.752,[165239834]=-257.946,[165239835]=-434.245,[165239836]=-209.525,[165239837]=-299.7,[165239856]=-182.927,[165239858]=-140.778,[165239859]=-176.093,[165239860]=-301.835,[165239861]=-123.389,[165239868]=-444.078,[165239870]=-824.593,[165239871]=-124.265,[165239872]=-68.6489,[165239873]=-816.275,[165239882]=-557.825,[165239883]=-467.913,[165239884]=-417.962,[165239896]=-204.754,[165240192]=-407.126,[165240194]=-347.439,[165240195]=-210.544,[165240196]=-355.928,[165240197]=-158.563,[165240209]=-153.659,[165240216]=-389.546,[165240218]=-179.805,[165240221]=-132.97,[165240243]=-85.7667,[165240254]=-40.0593,[165240256]=-695.825,[165240576]=-10.6068,[165240578]=-234.581,[165240663]=31.2395,[165240960]=-124.569,[165240963]=-34.7696,[165241011]=-154.83,[165241012]=-88.0889,[165243264]=-81.3157,[165243265]=-34.7052,[165243266]=-41.2586,[165243653]=-85.4166,[165244032]=-86.8317,[165244033]=-89.3762,[165244034]=-181.623,[165244035]=-16.1907,[165244036]=-10.2065,[165244037]=-165.573,[165244057]=-92.0094,[165244080]=-128.56,[165244081]=-8.36653,[165244082]=-29.8541,[165244083]=-18.9492,[165244095]=-55.9472,[165244416]=-164.693,[165244417]=-58.1342,[165244418]=-181.091,[165244419]=-107.474,[165244420]=-99.9462,[165244421]=-56.888,[165244440]=-38.2091,[165244441]=-86.9828,[165244443]=-14.2974,[165244464]=-33.1151,[165244465]=-105.79,[165244466]=-73.1815,[165244467]=-47.0121,[165244468]=-83.9725,[165244476]=-134.913,[165244479]=-83.6923,[165244490]=-242.581,[165244491]=-180.08,[165244492]=-151.503,[165244801]=-23.847,[165244802]=-220.945,[165244803]=-162.671,[165244804]=-52.8842,[165244805]=-83.6193,[165244812]=-101.329,[165244875]=-23.8318,[165245247]=-56.0135,[165245568]=-28.4972,[165245631]=-42.1288,[165245952]=-31.7109,[165248640]=15.681,[165248691]=8.05435,[165249025]=-7.24132,[165249408]=-37.2807,[165249410]=16.427,[165265932]=-51.2368,[165266304]=-168.335,[165266307]=-9.8937,[165266330]=-97.4805,[165266352]=-371.123,[165266355]=-16.5152,[165266376]=-54.7938,[165266391]=-38.5448,[165266712]=-41.1684,[165267072]=-531.412,[165267073]=-109.971,[165267074]=-217.312,[165267075]=-230.441,[165267076]=-94.874,[165267077]=-178.488,[165267120]=-502.363,[165267124]=-569.51,[165267132]=-20.9425,[165267144]=-89.6174,[165267159]=-313.328,[165267456]=-268.999,[165267457]=-251.279,[165267458]=-503.271,[165267459]=-214.346,[165267460]=-499.581,[165267461]=-347.625,[165267468]=-801.364,[165267469]=-435.42,[165267470]=-707.059,[165267471]=-116.133,[165267480]=-63.776,[165267481]=-85.2411,[165267482]=-146.679,[165267484]=-159.664,[165267485]=-457.814,[165267504]=-292.884,[165267505]=-415.207,[165267506]=-264.873,[165267507]=-417.882,[165267508]=-510.527,[165267509]=-283.232,[165267516]=-110.444,[165267517]=-333.894,[165267518]=-519.459,[165267519]=-18.9091,[165267520]=-235.175,[165267528]=-308.84,[165267529]=-142.275,[165267532]=-15.8666,[165267533]=-39.1528,[165267540]=-201.768,[165267840]=-80.8124,[165267841]=-566.927,[165267842]=-20.6437,[165267843]=-16.9447,[165267844]=-426.903,[165267845]=-603.364,[165267852]=-195.806,[165267853]=-63.8793,[165267857]=-176.535,[165267864]=-56.8515,[165267889]=-128.374,[165267901]=-417.488,[165267912]=12.2994,[165268608]=29.5643,[165268610]=47.6809,[165268656]=37.5704,[165268992]=-194.099,[165269064]=-76.9967,[165270960]=-86.9753,[165271680]=-26.7467,[165272064]=-172.478,[165272065]=-205.448,[165272067]=-214.031,[165272068]=-75.0394,[165272069]=-178.74,[165272076]=-108.027,[165272088]=-150.062,[165272090]=-37.6094,[165272113]=-57.0934,[165272148]=-49.8066,[165272472]=-5.8477,[165293572]=-291.242,[165294336]=-17.5998,[165294338]=-4.04168,[165294339]=-7.15592,[165294722]=-36.5322,[165295167]=-17.825,[165295488]=-104.489,[165295490]=-629.429,[165295491]=-148.027,[165295492]=-76.7002,[165295493]=-51.3642,[165295514]=-19.1592,[165295516]=-66.3341,[165299712]=-19.3696,[165300096]=3.91576,[165304704]=-5.79676,[165322753]=-59.9914,[165323136]=-201.449,[165323137]=-39.2584,[165323138]=-120.272,[165323148]=-417.563,[165323160]=-68.4331,[165323172]=-313.384,[165323176]=-146.733,[165323184]=-776.099,[165323186]=-12.1302,[165323952]=5.19244,[165336576]=195.314,[165336580]=58.933,[165336581]=55.5619,[165336600]=27.3274,[165336603]=35.4203,[165336650]=58.9692,[165338163]=79.5028,[165348864]=-21.4729,[165348867]=-36.8693,[165348915]=-5.42485,[165349248]=-64.989,[165349250]=-6.55466,[165349251]=-80.0156,[165349252]=-273.883,[165349253]=-67.1748,[165349272]=-91.3324,[165349275]=-59.9256,[165349276]=-102.319,[165349296]=-4.17568,[165349299]=-285.113,[165349311]=-387.348,[165349322]=-454.746,[165349324]=-5.3107,[165349335]=-290.689,[165349632]=-7.09953,[165349634]=-70.1002,[165349683]=0.20814,[165350016]=-277.266,[165350018]=-627.717,[165350019]=-272.265,[165350020]=-203.58,[165350021]=-791.492,[165350040]=-21.8648,[165350042]=-42.4401,[165350044]=-12.5492,[165350064]=-48.6781,[165350066]=-205.924,[165350067]=-233.093,[165350068]=-31.5851,[165350069]=-63.6632,[165350078]=-456.188,[165350079]=-204.777,[165350090]=-34.6662,[165350091]=66.1558,[165350092]=-208.659,[165350400]=-716.848,[165350402]=-661.217,[165350403]=-274.695,[165350404]=-419.935,[165350405]=-340.533,[165350424]=-91.1403,[165350426]=-86.8523,[165350427]=-20.8875,[165350428]=-290.129,[165350429]=28.8942,[165350448]=-154.326,[165350450]=-199.186,[165350451]=-239.923,[165350452]=-318.006,[165350453]=-180.339,[165350460]=-300.543,[165350462]=-632.687,[165350465]=-109.562,[165350474]=-295.962,[165350475]=-232.76,[165350476]=-406.156,[165350486]=-1213.53,[165350488]=22.1806,[165350784]=-226.246,[165350786]=-130.119,[165350787]=-105.191,[165350788]=-382.4,[165350789]=-56.5275,[165350808]=-88.2244,[165350810]=-187.963,[165350811]=-389.544,[165350835]=-71.7897,[165350844]=46.5587,[165350847]=-325.786,[165350848]=-272.334,[165351168]=-28.08,[165351170]=-42.6815,[165351231]=2.22448,[165351552]=-11.9906,[165351554]=-15.8748,[165353856]=0.955534,[165353857]=-62.4693,[165353859]=-18.0365,[165353861]=1.48816,[165353880]=-0.149875,[165353904]=5.65392,[165353905]=7.28843,[165353909]=-55.4974,[165353930]=-72.0137,[165354624]=-30.1336,[165354625]=-122.213,[165354626]=-64.9308,[165354627]=-73.5849,[165354628]=-95.9226,[165354629]=-47.81,[165354649]=-54.6098,[165354650]=-183.375,[165354651]=2.05738,[165354672]=-34.9029,[165354674]=-3.64982,[165354675]=-74.501,[165354698]=-47.4419,[165355008]=-52.7688,[165355009]=-144.666,[165355010]=-58.5711,[165355011]=-22.9043,[165355012]=-27.6315,[165355013]=-59.6284,[165355032]=-24.0261,[165355033]=-15.0468,[165355034]=-19.9044,[165355035]=-62.6836,[165355037]=-204.672,[165355056]=-2.46492,[165355057]=-26.8042,[165355058]=-8.41648,[165355059]=-91.9068,[165355060]=-4.50619,[165355068]=-95.3339,[165355071]=-155.346,[165355082]=-40.8074,[165355083]=-147.876,[165355394]=7.85143,[165355416]=11.0811,[165355443]=-17.768,[165355467]=-6.87148,[165359283]=15.5376,[165359616]=33.3237,[165359620]=6.93441,[165359640]=-1.96971,[165359667]=0.372098,[165359692]=-9.50155,[165376536]=-12.4926,[165376585]=-9.47441,[165376900]=-108.184,[165376980]=-225.656,[165377280]=-14.989,[165377664]=-74.4543,[165377667]=-128.956,[165377678]=-86.0394,[165378048]=-654.946,[165378052]=-36.9285,[165378053]=-82.5602,[165378060]=8.05106,[165378061]=-625.813,[165378062]=-556.429,[165378072]=-73.4773,[165378073]=-597.176,[165378096]=54.4058,[165378097]=0.0552108,[165378108]=-225.303,[165378109]=26.53,[165378120]=-89.6117,[165378122]=-187.328,[165378123]=-67.5252,[165378124]=-27.2429,[165378432]=-25.073,[165378433]=-114.268,[165378444]=-22.0048,[165378449]=-46.735,[165379656]=39.7648,[165382656]=-78.368,[165382680]=-15.2424,[165382682]=-135.63,[165382717]=-66.2463,[165447168]=169.271,[165459460]=-11.5106,[165459507]=-0.326305,[165459840]=-138.708,[165459842]=-0.999874,[165459843]=-93.2355,[165459844]=-16.1407,[165459864]=-65.0937,[165460224]=-49.5112,[165460608]=-654.941,[165460610]=-270.784,[165460611]=-105.551,[165460612]=-217.935,[165460613]=-200.271,[165460634]=-83.5181,[165460636]=-134.842,[165460656]=-60.8514,[165460659]=-553.202,[165460683]=-33.0102,[165460695]=-204.759,[165460992]=-470.65,[165460994]=-249.006,[165460995]=-183.269,[165460996]=-107.406,[165460997]=-127.502,[165461018]=34.0826,[165461043]=-87.5707,[165461052]=-153.157,[165461066]=-18.3345,[165461067]=-52.5199,[165461079]=-290.167,[165461376]=-42.0679,[165461378]=-2.81355,[165461379]=-68.2557,[165461380]=-25.5476,[165461436]=37.5053,[165461439]=-143.683,[165461451]=-73.838,[165461760]=-227.697,[165461811]=-32.1041,[165462231]=1.67011,[165462532]=-16.9283,[165464448]=-0.305356,[165464449]=-7.41126,[165464450]=-5.51293,[165464452]=-2.68557,[165465216]=-61.499,[165465217]=-61.1134,[165465218]=-159.959,[165465219]=-13.946,[165465220]=-54.7194,[165465221]=-59.6561,[165465600]=-65.1346,[165465601]=-155.002,[165465602]=-167.649,[165465603]=-139.868,[165465604]=-91.0676,[165465605]=-74.8188,[165465624]=-90.2159,[165465652]=-52.4244,[165465984]=15.5055,[165466815]=-7.15727,[165469824]=50.6327,[165470208]=-9.29991,[165470213]=5.12394,[165488268]=-64.586,[165493296]=-128.177,[165557760]=194.672,[165557765]=35.6995,[165558912]=31.0732,[165559296]=59.0056,[165570048]=-183.62,[165570050]=-141.262,[165570051]=-231.908,[165570052]=-68.0745,[165570053]=-85.1873,[165570113]=-68.1523,[165570123]=-217.063,[165570432]=-124.362,[165570434]=-95.6603,[165570435]=-512.669,[165570436]=-108.653,[165570437]=-98.1693,[165570444]=-90.6968,[165570459]=-123.831,[165570480]=-170.659,[165570482]=-9.24597,[165570483]=-183.042,[165570506]=-283.88,[165570816]=-36.7717,[165570818]=-24.6684,[165570821]=-288.294,[165571200]=-372.085,[165571202]=-747.834,[165571203]=-284.252,[165571204]=-286.748,[165571205]=-271.038,[165571224]=-238.422,[165571226]=-129.148,[165571227]=-21.8628,[165571228]=-76.2861,[165571229]=-39.217,[165571251]=-276.442,[165571260]=-931.912,[165571262]=-423.75,[165571263]=-175.398,[165571274]=-164.487,[165571287]=-123.903,[165571584]=-393.282,[165571586]=-727.282,[165571587]=-436.802,[165571588]=-427.358,[165571589]=-318.413,[165571596]=-83.0748,[165571598]=-96.9815,[165571599]=-54.7749,[165571608]=-1092.91,[165571610]=-309.818,[165571611]=-277.379,[165571612]=-408.595,[165571613]=-177.191,[165571632]=-589.725,[165571634]=-790.449,[165571635]=-257.879,[165571636]=-205.778,[165571637]=-762.003,[165571644]=-143.994,[165571646]=-751.818,[165571647]=-264.582,[165571648]=-32.7064,[165571649]=-115.409,[165571658]=-1033.58,[165571659]=-503.476,[165571660]=-568.001,[165571671]=-115.322,[165571968]=-424.474,[165571970]=-519.485,[165571971]=-491.123,[165571972]=-393.026,[165571973]=-341.433,[165571992]=-181.63,[165571994]=-35.1915,[165572016]=-685.925,[165572018]=-52.2622,[165572019]=-322.462,[165572031]=-100.623,[165572032]=-72.6388,[165572042]=-148.772,[165572043]=-480.159,[165572415]=24.5076,[165572736]=-12.4615,[165572739]=-117.219,[165572799]=19.195,[165573120]=-17.5582,[165574657]=-36.3952,[165574683]=-15.866,[165575040]=-116.295,[165575041]=-22.008,[165575042]=-4.99108,[165575043]=-42.9508,[165575044]=-21.0917,[165575045]=-5.37685,[165575064]=-158.583,[165575088]=-9.15611,[165575091]=-12.0424,[165575116]=-27.4458,[165575808]=-49.2839,[165575809]=-26.9316,[165575810]=-110.478,[165575811]=-44.4059,[165575812]=-107.527,[165575813]=-43.6271,[165575856]=-5.60152,[165575859]=-59.8458,[165575871]=-92.6855,[165576192]=-84.9237,[165576193]=-121.35,[165576194]=-195.708,[165576195]=-90.6435,[165576196]=-99.4438,[165576197]=-116.375,[165576216]=-106.485,[165576218]=-133.476,[165576219]=-60.3786,[165576220]=-128.623,[165576240]=-29.0937,[165576241]=-61.5353,[165576242]=-10.4561,[165576243]=-58.4797,[165576254]=-40.8515,[165576266]=-100.431,[165576268]=-74.5234,[165576576]=-149.454,[165576577]=-84.2458,[165576578]=-34.1551,[165576579]=-81.0705,[165576600]=-8.3593,[165576625]=-39.4479,[165577344]=-25.2177,[165580416]=-20.4306,[165580417]=-87.0987,[165580420]=-15.3427,[165580467]=10.1962,[165580800]=-55.925,[165580801]=-70.7304,[165580802]=-124.681,[165580803]=-84.7775,[165580804]=-29.6452,[165580805]=2.47022,[165580825]=-45.465,[165580848]=13.7492,[165580851]=-61.6197,[165598080]=-169.713,[165598081]=13.1792,[165598082]=-239.531,[165598084]=-352.751,[165598152]=-30.945,[165598464]=-17.3269,[165598467]=-13.0801,[165598512]=-23.2742,[165598516]=21.9323,[165598848]=-458.652,[165598849]=-94.8661,[165598850]=-485.782,[165598852]=-93.9993,[165598853]=-24.87,[165598861]=-27.8725,[165598872]=-14.0052,[165598876]=-18.3378,[165598899]=-45.2058,[165599232]=-385.473,[165599233]=-457.885,[165599234]=-434.99,[165599235]=-411.346,[165599236]=-234.524,[165599237]=-506.7,[165599245]=-339.031,[165599246]=-150.833,[165599249]=-47.761,[165599256]=-508.641,[165599257]=-39.5782,[165599258]=-169.891,[165599260]=-201.945,[165599261]=-41.8678,[165599280]=-369.463,[165599281]=-219.14,[165599282]=-431.772,[165599283]=-605.92,[165599284]=-847.476,[165599285]=-142.947,[165599292]=-373.169,[165599293]=-32.3255,[165599294]=-37.1087,[165599304]=-34.2804,[165599305]=-172.162,[165599306]=-174.719,[165599307]=-56.6711,[165599308]=-52.0378,[165599309]=-28.4081,[165599320]=-52.4242,[165599616]=-125.556,[165599617]=-329.869,[165599618]=-325.539,[165599619]=-208.142,[165599620]=-152.967,[165599621]=-205.881,[165599628]=-84.0263,[165599631]=-18.3375,[165599644]=-313.307,[165599664]=-39.1181,[165599665]=-25.5614,[165599666]=-965.676,[165599667]=-139.879,[165599676]=-151.77,[165599688]=-109.471,[165599690]=-88.8413,[165600384]=-64.2531,[165600433]=8.89723,[165602688]=-211.171,[165602689]=-49.104,[165602715]=-65.3385,[165603456]=-85.1875,[165603840]=-100.998,[165603841]=-190.947,[165603842]=-69.455,[165603843]=-111.896,[165603844]=-149.749,[165603845]=-136.358,[165603864]=-106.525,[165603888]=-113.32,[165603889]=-11.4923,[165603891]=-188.389,[165603900]=-163.046,[165603912]=-155.135,[165604224]=-111.518,[165604225]=-9.37833,[165604226]=-106.57,[165604228]=-24.7656,[165604248]=-107.025,[165604299]=-111.617,[165625344]=-104.981,[165625395]=1.12738,[165626112]=-44.9712,[165626114]=-50.1931,[165626115]=-76.1119,[165626136]=-48.9546,[165626880]=-93.4922,[165626933]=-47.9478,[165627264]=-48.0683,[165627266]=-287.16,[165627267]=-55.071,[165627268]=-23.227,[165627269]=-213.092,[165627276]=8.18708,[165627278]=-46.4556,[165630720]=5.20829,[165630725]=2.84728,[165631104]=-34.359,[165631489]=-10.6948,[165631872]=-82.7893,[165631873]=-10.4998,[165631874]=-32.5617,[165631875]=-5.11548,[165654148]=-412.801,[165654913]=-36.4471,[165659136]=-42.5943,[165667968]=144.654,[165668356]=63.77,[165668357]=193.735,[165668376]=46.4477,[165668380]=59.5192,[165668736]=94.0329,[165669504]=40.3298,[165669888]=64.593,[165680640]=-175.395,[165680642]=-91.2344,[165680643]=-119.291,[165680644]=-33.5281,[165680688]=-124.35,[165680690]=-16.5747,[165680691]=-105.779,[165681024]=-275.205,[165681027]=-434.385,[165681028]=-326.561,[165681029]=-19.9194,[165681099]=-22.8958,[165681408]=-33.3348,[165681432]=-35.1143,[165681792]=-68.0185,[165681794]=-278.196,[165681795]=-101.282,[165681796]=-231.733,[165681797]=-94.1999,[165681816]=-119.055,[165681819]=-108.254,[165681840]=-12.9211,[165681843]=-119.617,[165681844]=-9.15676,[165681852]=107.608,[165681866]=-15.3163,[165681867]=-178.411,[165681868]=-132.705,[165682176]=-203.644,[165682178]=-356.468,[165682179]=-123.452,[165682180]=-146.434,[165682181]=-134.615,[165682202]=-160.271,[165682203]=-261.338,[165682205]=-354.998,[165682224]=-171.375,[165682226]=-828.356,[165682227]=-47.1527,[165682228]=-38.2254,[165682236]=-74.1901,[165682238]=-161.16,[165682239]=-375.817,[165682240]=-169.173,[165682241]=-127.277,[165682250]=-567.843,[165682251]=-343.952,[165682252]=-404.592,[165682264]=-238.493,[165682560]=-176.286,[165682562]=-30.4319,[165682563]=-375.583,[165682564]=-16.6527,[165682565]=-481.293,[165682584]=-80.4274,[165682586]=-5.12114,[165682587]=-67.6251,[165682608]=-152.239,[165682611]=-72.6504,[165682620]=-335.313,[165682624]=-164.386,[165682634]=-14.2456,[165682635]=-79.5185,[165682636]=-339.267,[165682968]=-21.2068,[165682995]=-13.3121,[165683328]=-23.2173,[165683330]=-7.81332,[165683352]=-20.5339,[165683376]=-116.482,[165683379]=-35.6603,[165683402]=-26.0757,[165683775]=2.95005,[165685248]=5.56251,[165685253]=-68.3694,[165685632]=0.978309,[165685680]=4.79462,[165685683]=-12.376,[165686400]=-21.4752,[165686401]=-32.745,[165686402]=-135.682,[165686403]=-3.60495,[165686404]=-45.493,[165686448]=11.2763,[165686474]=-15.3611,[165686784]=-70.1872,[165686785]=-36.2054,[165686786]=-65.2129,[165686787]=-40.9822,[165686788]=-75.5933,[165686789]=-34.0312,[165686808]=-31.9349,[165686809]=-22.2523,[165686811]=-8.06544,[165686832]=-33.412,[165686833]=-12.1147,[165686835]=-18.7809,[165686836]=-14.3878,[165686859]=-71.8216,[165686860]=-173.76,[165687169]=66.3248,[165687170]=-159.028,[165687171]=11.3861,[165687192]=-12.3753,[165687243]=-7.49345,[165687552]=-18.6717,[165687576]=-64.5976,[165687627]=-23.8942,[165687941]=-40.7669,[165687987]=-62.0653,[165691008]=14.1108,[165691392]=44.8369,[165691393]=20.5439,[165691394]=7.41111,[165691416]=-3.4423,[165691466]=-4.36716,[165691467]=-64.7285,[165691776]=0.588345,[165709440]=-17.4935,[165709456]=8.40751,[165709513]=-54.3658,[165709824]=-198.203,[165709825]=-25.438,[165709827]=-417.541,[165709828]=-280.194,[165709829]=-168.753,[165709836]=-24.3338,[165709848]=-40.5495,[165709872]=46.2373,[165709873]=-37.7261,[165709875]=-218.187,[165709884]=-74.6797,[165709896]=-342.158,[165709897]=-209.492,[165709898]=-71.9328,[165709899]=-72.3968,[165709900]=-172.812,[165710208]=-21.5951,[165710220]=-248.999,[165710256]=1.47413,[165710258]=-12.6715,[165710281]=-9.52168,[165710976]=3.89966,[165714053]=-13.2772,[165714456]=13.2229,[165714840]=-7.75466,[165778560]=167.259,[165778565]=16.7651,[165778944]=197.594,[165778947]=38.1857,[165778949]=111.553,[165780096]=56.113,[165791232]=-35.0467,[165791616]=-515.053,[165791618]=34.9736,[165791667]=-89.6475,[165792000]=-24.0361,[165792384]=-124.418,[165792386]=-383.335,[165792387]=-333.171,[165792388]=-330.794,[165792389]=-159.386,[165792408]=-59.2968,[165792410]=-106.674,[165792432]=-41.637,[165792435]=-299.692,[165792437]=-54.1633,[165792459]=-32.936,[165792768]=-153.849,[165792770]=-467.405,[165792771]=-177.5,[165792772]=-121.13,[165792773]=-176.319,[165792792]=-53.1377,[165792794]=-106.541,[165792818]=-162.218,[165792819]=-44.3625,[165792820]=-21.8337,[165792821]=-11.6619,[165792831]=-18.402,[165792842]=-9.84146,[165792843]=-394.362,[165793152]=-8.74387,[165793157]=-11.519,[165793203]=-706.827,[165793214]=-452.144,[165793536]=-186.906,[165793538]=-148.547,[165793587]=-10.1262,[165793995]=1.24656,[165794379]=-28.327,[165796992]=-50.8255,[165796993]=-66.1157,[165796994]=-153.047,[165796995]=-39.0135,[165796996]=-111.356,[165796997]=-47.3224,[165797017]=-64.5072,[165797042]=-3.97641,[165797044]=22.933,[165797376]=-43.9232,[165797377]=-50.9299,[165797378]=-49.287,[165797381]=-21.471,[165797401]=-92.4253,[165797427]=-38.1908,[165797760]=80.3854,[165798207]=-9.40443,[165798530]=-58.4638,[165801600]=-32.3591,[165801984]=65.0178,[165801989]=17.751,[165820032]=21.1264,[165820416]=-41.178,[165824640]=-36.8119,[165825024]=26.1016,[165889152]=29.482,[165889536]=35.9524,[165901825]=-53.2267,[165901826]=-29.3771,[165902208]=-53.6798,[165902209]=-48.9973,[165902283]=-38.1376,[165902592]=-25.6266,[165902593]=-205.427,[165902594]=-2.91115,[165902595]=-5.83563,[165902976]=-397.022,[165902977]=-594.66,[165902978]=-279.093,[165902979]=-274.845,[165902980]=-213.254,[165902981]=-401.063,[165903024]=-275.836,[165903025]=-92.0419,[165903039]=-175.283,[165903051]=-354.802,[165903360]=-379.597,[165903361]=-310.695,[165903362]=-367.375,[165903363]=-360.26,[165903364]=-251.371,[165903365]=-268.18,[165903387]=-107.693,[165903408]=-372.419,[165903409]=-294.914,[165903410]=-484.612,[165903412]=-445.301,[165903413]=-103.877,[165903420]=-19.0143,[165903422]=-59.0157,[165903423]=-67.8715,[165903424]=-448.794,[165903434]=-57.5749,[165903435]=-168.28,[165903436]=-101.729,[165903744]=-224.546,[165903745]=-12.9582,[165903746]=-979.89,[165903747]=-78.0488,[165903748]=-159.245,[165903749]=-29.1508,[165903768]=-560.017,[165903769]=-62.6113,[165903773]=-310.679,[165903792]=-388.9,[165903793]=-32.4728,[165903795]=-97.2683,[165903806]=-453.985,[165903818]=-42.4333,[165903819]=-78.616,[165904512]=-249.11,[165904513]=-92.1767,[165904514]=-22.427,[165904517]=-87.4068,[165906816]=-107.091,[165906817]=-2.27621,[165906818]=0.582548,[165907584]=-36.0435,[165907585]=-138.593,[165907587]=-23.12,[165907588]=-77.8489,[165907589]=-25.8892,[165907608]=-54.8144,[165907633]=-2.24229,[165907635]=-2.20702,[165907658]=-73.7362,[165907659]=-7.00546,[165907660]=-9.66329,[165907968]=-139.048,[165907969]=-119.727,[165907970]=-51.5491,[165907971]=-52.4564,[165907972]=-131.487,[165907973]=-59.5429,[165907992]=-104.258,[165907993]=-79.8628,[165907995]=-52.6864,[165908016]=-56.9974,[165908017]=-33.8599,[165908018]=-26.9672,[165908029]=-76.1296,[165908042]=-168.691,[165908352]=-119.779,[165908353]=-82.3916,[165908355]=-12.7748,[165908356]=-14.3247,[165908400]=-9.90895,[165908799]=-74.5186,[165909567]=-99.1816,[165912576]=-3.20942,[165912577]=3.93705,[165912578]=-2.49415,[165912580]=-12.2621,[165929856]=-220.098,[165929905]=-71.3399,[165930624]=-46.6406,[165930648]=-180.18,[165930696]=-148.684,[165931008]=-140.988,[165931009]=-282.006,[165931010]=-62.7766,[165931011]=-160.223,[165931013]=-256.507,[165931020]=-141.127,[165931021]=-61.2695,[165931032]=-76.7216,[165931033]=-40.8464,[165931036]=-7.42608,[165931056]=-78.0917,[165931057]=-49.0209,[165931058]=18.7847,[165931060]=-302.993,[165931068]=-303.801,[165931393]=-648.122,[165931394]=-9.85828,[165931396]=-26.6904,[165931440]=-104.678,[165932208]=3.97711,[165932544]=4.55826,[165935618]=-119.234,[165936012]=-57.2222,[165936024]=-22.7032,[165958272]=-224.429,[165958273]=-70.0945,[165959040]=-50.905,[165959041]=-139.563,[165959043]=-76.6145,[165959064]=-2.62868,[165959088]=-39.1568,[165959091]=-96.7205,[165962501]=-1.72109,[165963648]=-4.66068,[165963649]=-54.115,[165963650]=-25.8168,[165963652]=-21.8745,[165967488]=7.08177,[165968256]=3.06619,[165968257]=-13.8643,[165986688]=-3.46444,[165986739]=33.1382,[165986765]=-33.2301,[166000128]=72.2769,[166012416]=-88.3136,[166012800]=-71.1532,[166012803]=-22.0978,[166012805]=-38.5754,[166012851]=-18.6088,[166013568]=-70.2171,[166013569]=-288.224,[166013570]=-331.037,[166013571]=-793.914,[166013572]=-129.938,[166013573]=-426.588,[166013592]=-309.585,[166013616]=17.036,[166013619]=-22.594,[166013952]=-414.694,[166013953]=-233.812,[166013954]=-252.453,[166013955]=-250.009,[166013956]=-269.3,[166013957]=-198.819,[166013976]=-81.1974,[166013977]=-965.29,[166013978]=-707.08,[166013979]=-40.2933,[166014000]=-142.866,[166014001]=-72.7926,[166014003]=-38.3017,[166014004]=-103.635,[166014005]=-65.0748,[166014013]=0.0148523,[166014026]=-35.4183,[166014027]=-70.0161,[166014336]=-518.423,[166014339]=-187.19,[166014340]=-210.79,[166014363]=-117.399,[166014387]=-553.724,[166014399]=-23.7176,[166015105]=-9.07621,[166017024]=-26.9165,[166017408]=-77.383,[166017409]=5.39342,[166017410]=1.23118,[166018176]=-58.2607,[166018177]=-115.151,[166018178]=-37.609,[166018181]=-28.2743,[166018200]=-9.2053,[166018201]=-86.8111,[166018227]=-8.86472,[166018560]=-114.568,[166018561]=-87.202,[166018562]=-47.5598,[166018563]=-58.55,[166018564]=-29.0813,[166018565]=-82.9435,[166018585]=-99.092,[166018608]=-9.71358,[166018623]=-10.6647,[166018944]=19.8898,[166022784]=14.1008,[166023168]=13.0994,[166023170]=-1.91286,[166023219]=7.56511,[166041264]=26.7959,[166041600]=-577.612,[166041601]=-6.73398,[166041602]=-769.971,[166041603]=-75.604,[166041612]=-137.69,[166041615]=-151.438,[166041648]=25.3082,[166041986]=42.1621,[166041996]=-706.895,[166045824]=-29.3398,[166045825]=-4.41687,[166046208]=2.72101,[166123008]=1.71863,[166123059]=3.03841,[166123392]=-68.3477,[166123443]=-4.32402,[166124160]=-87.3747,[166124161]=-781.975,[166124162]=-246.901,[166124164]=-32.5743,[166124165]=-11.0669,[166124189]=-35.9076,[166124208]=-50.2454,[166124209]=-9.48112,[166124235]=-22.7021,[166124544]=-109.758,[166124545]=-99.2169,[166124546]=-96.9482,[166124547]=-39.6424,[166124549]=-9.34763,[166124568]=-412.146,[166124569]=-39.7938,[166124592]=-91.3689,[166124595]=-407.938,[166124607]=-169.326,[166124619]=-51.994,[166124928]=-232.775,[166125003]=-156.282,[166128005]=-10.2523,[166128048]=10.4667,[166128768]=-44.6744,[166128769]=-59.6676,[166128770]=-76.6182,[166128771]=-6.28348,[166129153]=-27.3532,[166129155]=-13.0773,[166129176]=-76.8173,[166129586]=14.3443,[166133760]=15.0866,[166151858]=-389.618,[166152192]=-34.1579,[166152240]=-36.121,[166152241]=-17.2641,[166152252]=-68.581,[166233600]=-35.3398,[166233601]=-9.00828,[166233602]=-1.99052,[166233649]=-113.429,[166233984]=-98.1514,[166233985]=-116.521,[166233986]=-231.11,[166234008]=-27.1665,[166234049]=52.2971,[166234368]=-139.062,[166234372]=-59.3082,[166234393]=-411.504,[166234752]=-345.677,[166234753]=-499.85,[166234754]=-730.595,[166234755]=-285.481,[166234756]=-141.184,[166234757]=-375.465,[166234776]=-56.0502,[166234779]=-55.7561,[166234800]=-378.752,[166234804]=-31.2354,[166234817]=-270.399,[166234827]=1.1015,[166235136]=-257.061,[166235137]=-354.109,[166235138]=-445.162,[166235139]=-491.438,[166235140]=-271.226,[166235141]=-196.09,[166235148]=-42.7538,[166235160]=-176.205,[166235161]=-184.223,[166235162]=-31.5146,[166235163]=-27.4262,[166235165]=-98.9474,[166235184]=-151.114,[166235185]=-131.795,[166235186]=-204.795,[166235187]=-154.558,[166235188]=-81.336,[166235189]=-115.725,[166235196]=-241.101,[166235198]=-3.53981,[166235199]=-531.675,[166235210]=-153.896,[166235211]=-51.8765,[166235212]=-199.493,[166235520]=-116.564,[166235521]=-495.352,[166235522]=-180.805,[166235523]=-251.885,[166235524]=-109.979,[166235525]=-196.882,[166235532]=6.15915,[166235544]=-58.899,[166235595]=-298.494,[166235596]=-76.7813,[166236288]=11.7014,[166236339]=15.0047,[166238208]=-38.2393,[166238209]=-20.9691,[166238210]=-3.93954,[166238212]=-0.36818,[166238257]=-15.91,[166238259]=-16.3598,[166238260]=-50.6679,[166238592]=-41.47,[166238593]=-15.8992,[166238595]=-90.036,[166238596]=-7.76642,[166238597]=-20.9755,[166238617]=-0.211081,[166239000]=-89.5715,[166239051]=-48.3226,[166239360]=-41.9184,[166239361]=-25.0351,[166239362]=-75.4981,[166239363]=-11.9843,[166239364]=-18.5831,[166239411]=-5.27734,[166239744]=-33.1987,[166239745]=-124.022,[166239746]=-71.7822,[166239747]=-69.9422,[166239748]=-80.5575,[166239749]=-6.35917,[166239792]=-14.2349,[166239793]=-63.8674,[166239794]=-32.5635,[166239795]=-74.4705,[166239796]=-3.91608,[166240128]=-25.7257,[166240129]=-64.7478,[166240130]=-3.50488,[166240179]=-62.9953,[166240896]=-4.09769,[166243968]=-35.7025,[166244353]=-3.13287,[166244354]=-16.7791,[166244355]=-4.6972,[166244356]=-7.69311,[166262401]=-22.9968,[166262403]=-149.159,[166262424]=-965.327,[166262448]=-42.3532,[166262449]=-23.3867,[166262451]=-53.7517,[166262452]=-145.109,[166262784]=-279.437,[166262785]=-213.454,[166262786]=-251.102,[166262787]=-73.6461,[166262788]=-478.624,[166262789]=-96.7917,[166262796]=-54.6205,[166262797]=-11.5468,[166262813]=-105.664,[166262824]=-511.614,[166262832]=-145.896,[166262833]=-53.1991,[166262835]=-18.6268,[166262836]=-20.0182,[166262845]=-96.2616,[166262848]=-112.367,[166262856]=-56.1337,[166263169]=-51.9892,[166263180]=-72.3646,[166263192]=-235.249,[166263217]=-193.214,[166263220]=-230.135,[166263221]=-82.2548,[166263231]=-150.449,[166263936]=9.09868,[166267393]=-32.7624,[166267394]=-233.411,[166267396]=-32.8723,[166267440]=-8.32911,[166267442]=-77.268,[166267776]=-43.6767,[166267778]=-25.1677,[166271664]=-84.858,[166272024]=-112.782,[166289666]=-167.748,[166289667]=-458.232,[166289715]=-20.4127,[166290048]=-39.508,[166290053]=-35.5836,[166290816]=-93.4236,[166290817]=-52.4551,[166290818]=-47.6251,[166290819]=-258.843,[166290820]=-111.958,[166290821]=-62.8293,[166290841]=-39.6851,[166291968]=7.57322,[166294272]=0.647448,[166295424]=-8.49547,[166295426]=7.69214,[166295428]=-13.2161,[166296576]=-3.15404,[166300032]=25.2162,[166318467]=-39.4588,[166318469]=-71.5328,[166323072]=-65.7143,[166324272]=-16.391,[166331904]=148.916,[166331905]=26.2295,[166332288]=14.8198,[166332292]=11.2969,[166344192]=-123.17,[166344197]=-12.4438,[166344216]=-44.5794,[166344243]=-58.7357,[166344576]=-259.899,[166344577]=-168.64,[166344578]=-594.434,[166344579]=-79.4236,[166344638]=66.3264,[166344960]=-308.896,[166344961]=-136.656,[166344962]=-12.0126,[166345035]=-10.0794,[166345344]=-292.565,[166345345]=-116.749,[166345346]=-98.8931,[166345347]=-131.219,[166345348]=-97.678,[166345349]=-38.4651,[166345369]=-161.398,[166345392]=-137.101,[166345395]=-20.4056,[166345407]=5.84734,[166345419]=-81.8792,[166345728]=-277.458,[166345729]=-253.364,[166345730]=-482.699,[166345731]=-142.308,[166345732]=-179.852,[166345733]=-372.189,[166345777]=-24.3526,[166345779]=-67.0938,[166345780]=-16.0725,[166345788]=-75.3037,[166345791]=-580.267,[166346112]=-113.071,[166346113]=-25.7044,[166346114]=-13.8716,[166346115]=-51.2627,[166346117]=-292.8,[166346136]=-115.236,[166346163]=-27.09,[166346175]=17.4824,[166346880]=7.92678,[166348804]=-0.447881,[166349184]=-5.37968,[166349187]=-28.7872,[166349188]=-17.2072,[166349189]=-3.16653,[166349235]=-4.18127,[166349952]=-8.06272,[166349953]=-12.174,[166349954]=-60.6073,[166349955]=-89.9802,[166349956]=-15.3578,[166349957]=-18.8609,[166349978]=-9.89204,[166350001]=-27.9745,[166350003]=-6.53624,[166350336]=1.112,[166350339]=14.9159,[166350341]=-42.493,[166350386]=-76.2875,[166350722]=13.4417,[166350772]=14.4722,[166354944]=-61.3874,[166354945]=-90.297,[166354947]=-88.2404,[166354948]=-6.67458,[166354949]=-70.9318,[166372226]=35.5349,[166372272]=27.9386,[166372992]=-583.591,[166372994]=-212.682,[166373016]=-180.971,[166373040]=-662.677,[166373041]=-33.9479,[166373064]=-80.3969,[166373376]=-141.409,[166373377]=-20.7935,[166373378]=-155.255,[166373380]=-313.342,[166373381]=-6.77611,[166373388]=12.7593,[166373400]=-11.4761,[166373401]=-81.87,[166373424]=-46.3791,[166373425]=-254.541,[166373438]=-39.4132,[166373441]=-37.943,[166373760]=22.5463,[166373761]=-71.133,[166373784]=15.24,[166377984]=-52.7876,[166379136]=-28.801,[166379208]=-21.7108,[166442496]=85.2799,[166442500]=31.1366,[166454789]=-105.113,[166454808]=-142.984,[166454837]=-44.126,[166455168]=-517.693,[166455169]=-59.6485,[166455936]=-81.6463,[166455937]=1.43218,[166455939]=-19.0553,[166455940]=-301.33,[166455941]=-183.449,[166455984]=-21.4712,[166455987]=-272.785,[166455996]=-46.9491,[166456321]=-163.955,[166456323]=-72.2339,[166456347]=-12.1057,[166456368]=-24.6214,[166456380]=-91.3019,[166456381]=-121.579,[166456383]=-8.56168,[166456704]=24.6076,[166457472]=14.4133,[166459443]=-5.5337,[166460544]=-88.4787,[166460545]=-26.5974,[166460546]=-2.11891,[166460547]=-64.4616,[166460548]=-25.8168,[166460549]=-3.97748,[166460570]=-22.2905,[166460593]=-77.503,[166460928]=11.1803,[166460929]=-19.8264,[166460930]=13.8737,[166460955]=-0.412628,[166461759]=-12.3994,[166465152]=-78.2534,[166483656]=-157.574,[166483968]=-128.82,[166565760]=-16.4208,[166566144]=-16.636,[166566528]=-66.8357,[166566529]=-74.8204,[166566530]=-76.5587,[166566531]=-48.4651,[166566532]=-34.649,[166566552]=-30.7231,[166566912]=-243.214,[166566913]=-41.7329,[166566914]=-111.874,[166566916]=-182.314,[166566917]=-322.618,[166566939]=-40.8727,[166567296]=-117.982,[166567347]=-34.6258,[166569986]=-41.2017,[166570059]=-0.997381,[166571137]=-17.2427,[166571138]=-6.58373,[166571141]=-6.67105,[166571211]=-54.7428,[166571520]=-180.727,[166571522]=-57.4304,[166571571]=-1.73117,[166571904]=-75.1729,[166576128]=-3.68269,[166593024]=-106.131,[166594177]=-417.494,[166594188]=1.61918,[166594200]=-21.1198,[166594224]=-556.318,[166594560]=-64.1385,[166594561]=-37.3417,[166594572]=-60.8233,[166594944]=-144.02,[166594992]=-105.909,[166598832]=-18.6296,[166599192]=-24.6944,[166621440]=-4.51999,[166621442]=-9.32595,[166621515]=-0.321173,[166621824]=-16.4743,[166622592]=-161.587,[166622593]=-38.6667,[166622594]=-40.6915,[166622595]=-34.9923,[166622596]=-13.689,[166622597]=-42.8325,[166622667]=-16.4192,[166623747]=-6.8895,[166626048]=-0.464689,[166626049]=-0.656161,[166627200]=-3.22151,[166627201]=-20.3134,[166627202]=1.69807,[166627204]=-1.73574,[166627275]=2.46182,[166627276]=-3.67419,[166649472]=0.357689,[166676352]=-12.5379,[166677120]=-45.6924,[166677121]=-19.5447,[166677124]=-30.1826,[166677194]=-30.9816,[166677504]=-52.7011,[166677505]=-43.6365,[166677506]=-155.481,[166677528]=-64.5727,[166677555]=-11.8203,[166677579]=-32.4791,[166680962]=-1.52454,[166681345]=-1.22336,[166681728]=-52.5939,[166681731]=-1.45737,[166681733]=-47.5533,[166681803]=-5.01935,[166681815]=-14.079,[166682112]=-1.66845,[166682113]=-91.5497,[166682114]=-0.704122,[166682163]=-96.8098,[166686720]=6.44046,[166705188]=1.40418,[166705541]=2.5881,[166787712]=0.219746,[166787787]=-12.4166,[166897540]=-1.52277,[166897920]=-144.035,[166898304]=-24.0598,[166898305]=-100.82,[166898306]=-44.1107,[166898307]=-103.019,[166898308]=-46.9019,[166898309]=-7.48846,[166898328]=-48.4694,[166898333]=-27.8569,[166898352]=-13.2878,[166898355]=-127.827,[166898357]=-318.638,[166898380]=-17.2383,[166898688]=-222.954,[166898689]=-270.25,[166898690]=-145.453,[166898691]=-116.801,[166898692]=-123.089,[166898693]=-152.185,[166898701]=-2.68523,[166898739]=-9.99928,[166899072]=-70.036,[166899073]=-33.3109,[166899074]=-22.9358,[166899096]=-169.787,[166901760]=-38.1548,[166901763]=-9.73845,[166901784]=-0.32219,[166901835]=-50.8297,[166902528]=-67.3449,[166902529]=-0.294831,[166902912]=-48.2707,[166902914]=-77.6101,[166902916]=-35.6039,[166902936]=-25.5129,[166902963]=-32.3233,[166903296]=-33.4777,[166903297]=-83.3379,[166903298]=-49.9915,[166903299]=-13.0946,[166903300]=-4.57954,[166903347]=-13.5136,[166903372]=-6.06362,[166903680]=-3.07309,[166907904]=-24.8047,[166925952]=-312.472,[166925953]=-60.3739,[166925993]=-21.4122,[166926336]=-81.0114,[166926337]=-164.063,[166926338]=-73.7239,[166926340]=-737.589,[166926349]=-28.4985,[166926384]=-36.8752,[166926388]=-20.4194,[166926720]=-83.1146,[166926721]=-15.3503,[166926768]=18.8969,[166927560]=6.76885,[166953216]=-1.17181,[166953600]=-29.7336,[166953984]=-633.765,[166954368]=-50.5667,[166954370]=-24.6996,[166954371]=-14.7891,[166955522]=-8.89521,[166955523]=-3.13762,[166957056]=-21.6693,[166957898]=2.35598,[166958643]=-3.51107,[166958976]=-4.33744,[166958977]=-4.73828,[166958978]=1.73585,[166958980]=14.3098,[166963584]=13.4377,[167008896]=-68.3197,[167008897]=-119.086,[167009280]=-33.9589,[167009281]=-475.645,[167009343]=17.5405,[167009667]=-74.2711,[167009713]=-11.176,[167010432]=-4.0758,[167012736]=-0.258522,[167013120]=-12.9401,[167013504]=-21.7901,[167013505]=-1.61184,[167013963]=5.97237,[167014272]=-47.3459,[167036544]=-26.6055,[167036929]=-548.45,[167036981]=-556.318,[167038080]=5.14244,[167119488]=-13.7686,[167122944]=-7.33617,[167147173]=-16.0951,[167228932]=22.1363,[167228979]=-403.539,[167228991]=-296.935,[167229312]=-75.9701,[167229314]=-87.1239,[167229315]=-382.827,[167229340]=-23.4245,[167229360]=-381.514,[167229362]=-100.894,[167229364]=-449.852,[167229387]=-71.3763,[167229744]=-395.611,[167230080]=-67.3106,[167230082]=-260.595,[167230083]=-39.3735,[167230084]=-111.186,[167230085]=-131.345,[167230104]=-58.3295,[167230128]=-258.124,[167230130]=-37.3792,[167230131]=-1037.14,[167230133]=-419.533,[167230144]=-49.6922,[167230464]=-292.828,[167230466]=-347.945,[167230467]=-518.813,[167230468]=-354.821,[167230469]=-298.016,[167230488]=-447.812,[167230490]=-501.814,[167230492]=-613.765,[167230493]=-471.835,[167230512]=-359.533,[167230514]=-610.226,[167230515]=-552.619,[167230516]=-489.052,[167230517]=-334.725,[167230528]=-584.663,[167230538]=-201.248,[167230539]=-247.401,[167230850]=-353.313,[167230872]=-337.905,[167230874]=-318.974,[167230896]=-222.651,[167230898]=-546.29,[167230899]=-720.408,[167230900]=-422.943,[167230901]=-287.763,[167231283]=-153.676,[167231616]=-42.7188,[167231619]=-96.0853,[167231666]=-81.1754,[167231668]=-389.581,[167231669]=-61.3536,[167232024]=-292.808,[167233920]=-3.75528,[167234688]=-19.9122,[167234712]=-34.0278,[167234736]=6.54595,[167234751]=-23.286,[167235072]=-7.00492,[167235073]=-136.991,[167235076]=-32.1571,[167235098]=-128.965,[167235120]=-157.784,[167235121]=-33.6887,[167235123]=-19.7544,[167235146]=-21.7079,[167235456]=-23.9014,[167235504]=-65.0055,[167235531]=-51.6453,[167235840]=-88.1727,[167236224]=19.7748,[167239347]=-75.0973,[167239680]=-22.0242,[167239681]=-24.3789,[167239684]=-22.9549,[167239704]=-35.4577,[167239705]=-93.4335,[167239731]=-44.8274,[167240115]=-98.4107,[167258137]=-42.4421,[167258160]=-96.6684,[167258161]=-39.6527,[167258162]=-478.495,[167258880]=-441.558,[167262744]=-7.8366,[167262768]=-101.082,[167286144]=-60.0148,[167286146]=-587.441,[167290752]=5.9071,[167339904]=38.5194,[167339952]=-271.001,[167339956]=-527.134,[167339978]=-702.415,[167339992]=-219.53,[167340672]=-160.247,[167340674]=-167.334,[167340698]=-0.703651,[167340700]=-162.005,[167340720]=-375.931,[167340722]=-506.529,[167340723]=-299.815,[167340724]=-163.767,[167340735]=-456.693,[167340747]=-433.699,[167341056]=-142.981,[167341058]=-106.576,[167341059]=-282.379,[167341060]=-103.11,[167341061]=-291.323,[167341080]=-60.7277,[167341082]=-72.9805,[167341084]=-923.896,[167341085]=-178.923,[167341104]=-219.055,[167341106]=-488.264,[167341107]=-261.551,[167341108]=-524.51,[167341109]=-237.805,[167341116]=-842.689,[167341118]=-185.715,[167341120]=-113.519,[167341121]=-90.8596,[167341130]=-266.036,[167341131]=-386.849,[167341132]=-199.448,[167342211]=-48.7863,[167342212]=-36.6344,[167345280]=-47.3204,[167345328]=-18.8455,[167345331]=-23.7459,[167345354]=-81.608,[167345664]=32.8288,[167345712]=34.6115,[167345715]=25.5403,[167345739]=7.67456,[167345740]=-12.9838,[167349939]=-103.794,[167350323]=3.0813,[167350347]=-16.4942,[167450496]=-19.1784,[167451264]=-95.0526,[167451267]=-251.965,[167451269]=-397.734,[167451288]=-202.322,[167451290]=-33.9439,[167451312]=-663.88,[167451314]=-49.4133,[167451315]=-965.287,[167451338]=-256.607,[167451339]=-880.702,[167451648]=-100.78,[167451650]=-603.089,[167451652]=-529.507,[167451672]=-31.359,[167451696]=-176.065,[167451698]=-220.874,[167451699]=-616.941,[167451722]=-219.265,[167451723]=-79.2809,[167451724]=-177.578,[167455872]=31.9932,[167455873]=7.35699,[167455896]=-96.0901,[167455920]=7.18874,[167455923]=-7.07894,[167455946]=36.7994,[167456256]=48.1347,[167456280]=25.8665,[167457075]=-75.7787,[167460864]=-9.65972,[167478984]=-8.32233,[167560704]=-75.2599,[167560709]=-56.5482,[167560728]=-41.2679,[167560754]=-706.851,[167560756]=-228.019,[167560757]=-0.634656,[167560780]=-530.478,[167561088]=-33.4368,[167561090]=-567.791,[167561092]=-76.8737,[167561093]=-137.732,[167561112]=-52.4356,[167561114]=-21.8461,[167561136]=-658.25,[167561138]=-155.497,[167561139]=-2.57067,[167561141]=-519.539,[167561163]=-0.575817,[167561475]=-0.426102,[167561523]=-66.5829,[167561856]=-324.608,[167561858]=-426.209,[167561859]=-246.164,[167561860]=-342.385,[167561861]=-185.976,[167561883]=-222.036,[167561885]=-55.1342,[167561904]=-463.514,[167561906]=-635.306,[167561907]=-182.966,[167561908]=-466.59,[167561909]=-328.972,[167562240]=-369.388,[167562242]=-303.953,[167562243]=-290.648,[167562244]=-581.061,[167562245]=-268.377,[167562254]=-43.6177,[167562264]=-431.197,[167562266]=-161.315,[167562267]=-417.556,[167562268]=-147.444,[167562269]=-224.043,[167562288]=-648.274,[167562290]=-529.683,[167562291]=-686.007,[167562292]=-604.36,[167562293]=-452.265,[167562302]=-121.45,[167562303]=-602.622,[167562305]=-447.661,[167562314]=-826.448,[167562315]=-633.056,[167562327]=-174.421,[167562626]=-223.52,[167562627]=-457.676,[167562628]=-372.381,[167562629]=-98.6452,[167562641]=-61.5971,[167562651]=-716.084,[167562653]=-404.805,[167562672]=-880.501,[167562674]=-889.405,[167562676]=-406.803,[167562677]=-882.998,[167563394]=-56.7998,[167563466]=-98.0325,[167563467]=-39.3048,[167566464]=-10.5983,[167566465]=-67.8312,[167566512]=-37.0684,[167566513]=-27.5191,[167566515]=-21.3076,[167566848]=-5.7951,[167566849]=-34.2973,[167566853]=6.01617,[167566872]=-12.1787,[167566874]=-160.299,[167566896]=-12.0044,[167566897]=-165.461,[167566898]=-57.9375,[167566899]=-77.077,[167566922]=-153.346,[167566923]=-19.3733,[167567232]=4.87606,[167567233]=0.117439,[167567256]=-82.8288,[167567283]=-50.5008,[167568000]=24.8585,[167571072]=-16.696,[167571123]=-50.189,[167571456]=-16.8675,[167571457]=-46.3778,[167571480]=-15.2164,[167571482]=-24.8,[167571504]=-54.7425,[167571505]=-84.8889,[167571506]=-20.8847,[167571507]=-36.764,[167571509]=-47.1937,[167571519]=-45.1372,[167571531]=-66.6576,[167571840]=-39.5071,[167588760]=-0.461978,[167589552]=-78.428,[167589891]=-116.012,[167589912]=-244.258,[167589913]=-185.555,[167589915]=-30.9901,[167589916]=-63.0256,[167589937]=-527.815,[167589939]=-75.3036,[167589940]=-31.303,[167590272]=-64.0735,[167590299]=-149.926,[167594544]=-49.4056,[167599152]=1.91843,[167616772]=-147.906,[167616819]=-556.379,[167617920]=-184.307,[167617922]=-197.81,[167617923]=-383.187,[167617924]=-540.692,[167617925]=-307.781,[167617968]=-305.616,[167619123]=-204.776,[167626752]=-17.8045,[167644080]=-0.509792,[167671296]=-356.685,[167671359]=-706.834,[167671371]=-255.008,[167671732]=-174.451,[167671740]=-118.488,[167671755]=-179.47,[167671756]=-9.60794,[167672448]=-50.8819,[167672450]=-402.75,[167672451]=3.25219,[167672452]=-118.335,[167672453]=-25.1247,[167672472]=-161.728,[167672474]=-89.1594,[167672476]=-122.667,[167672496]=-407.777,[167672498]=-184.159,[167672499]=-339.106,[167672500]=-177.757,[167672501]=-117.418,[167672508]=-148.663,[167672511]=-293.763,[167672522]=-36.1199,[167672523]=-1018.11,[167672524]=-425.2,[167672832]=-304.228,[167672834]=-12.8651,[167672836]=-27.0609,[167672837]=-132.639,[167672858]=11.4132,[167672861]=-1.58253,[167672880]=-802.393,[167672882]=-536.265,[167672883]=-394.187,[167672884]=-244.764,[167672885]=-347.492,[167672892]=-94.337,[167672906]=-71.1957,[167672907]=-186.207,[167672908]=-63.8989,[167677056]=-7.2057,[167677061]=-19.475,[167677080]=-3.6249,[167677104]=-0.416428,[167677107]=-108.764,[167677119]=7.99101,[167677131]=-14.956,[167677440]=-24.8674,[167677441]=6.2861,[167677464]=19.066,[167677465]=-46.9179,[167677488]=-20.0676,[167677489]=-30.7263,[167677491]=-39.8877,[167677515]=-22.3755,[167677516]=9.77761,[167681688]=-27.9144,[167681715]=-50.2921,[167681739]=-37.1382,[167682048]=-20.9922,[167682099]=-77.5117,[167698992]=-94.9937,[167700120]=-35.6586,[167700529]=1.68186,[167700552]=-28.907,[167700553]=-112.593,[167781892]=73.3005,[167781941]=-195.45,[167781963]=-307.081,[167783040]=-317.401,[167783042]=-41.8998,[167783043]=-478.697,[167783045]=-130.748,[167783064]=-221.025,[167783066]=-31.4533,[167783067]=-153.659,[167783069]=-245.297,[167783088]=-724.886,[167783090]=-1133.35,[167783091]=-509.066,[167783092]=-119.621,[167783093]=-94.8075,[167783115]=-410.267,[167783116]=-122.996,[167783448]=-57.5597,[167783450]=-128.183,[167783453]=-3.42683,[167783474]=-576.407,[167783475]=-362.294,[167783477]=-25.6095,[167783499]=-44.1376,[167784576]=47.9414,[167787648]=14.8564,[167787699]=-52.5725,[167788032]=-9.70503,[167788033]=-74.5111,[167788056]=41.9998,[167792256]=-17.1393,[167792307]=-63.3229,[167892497]=-176.554,[167892868]=-217.331,[167893632]=-60.4477,[167893633]=-162.114,[167893634]=-852.729,[167893635]=-72.4318,[167893680]=-578.126,[167893681]=-61.3684,[167893682]=-166.189,[167893683]=-983.786,[167893685]=-158.103,[167894016]=-253.484,[167894017]=-166.592,[167894018]=-204.046,[167894019]=-268.557,[167894020]=-148.535,[167894021]=-240.796,[167894040]=-405.837,[167894064]=-298.567,[167894065]=-292.358,[167894079]=-169.371,[167894400]=-120.358,[167894401]=-84.4983,[167894402]=-96.4809,[167894403]=-104.401,[167894404]=-92.0982,[167894460]=-225.659,[167895168]=-50.216,[167895169]=-86.5671,[167895219]=-115.335,[167898240]=-20.6525,[167898264]=-58.0522,[167898291]=14.0556,[167898624]=-52.4943,[167898672]=-27.373,[167903232]=-20.6554,[167903307]=-57.3349,[167903616]=-39.7373,[167948544]=-13.9239,[167949696]=-113.98,[167949697]=-49.8773,[167949698]=-90.7426,[167949699]=-38.8277,[167949700]=-87.5039,[167950848]=-27.5167,[167954304]=-45.6656,[168003459]=-18.4229,[168004224]=-18.1295,[168004226]=-163.102,[168004227]=-251.946,[168004272]=-390.294,[168004274]=-219.785,[168004275]=-349.12,[168004299]=-75.5395,[168004608]=-298.55,[168004609]=-176.88,[168004611]=-18.2317,[168004612]=-13.2933,[168004633]=-389.572,[168004659]=-452.839,[168005376]=-64.982,[168009219]=-43.1767,[168114817]=-12.1315,[168115251]=-162.833,[168224256]=-59.1331,[168224257]=-0.739932,[168224280]=-9.78555,[168224331]=-1.31647,[168224641]=-92.8263,[168224643]=-72.5926,[168224645]=-0.880242,[168224664]=-12.936,[168224691]=-118.341,[168224703]=-2.09133,[168225072]=-3.32019,[168225408]=-144.057,[168225409]=-736.652,[168225410]=-312.728,[168225411]=-100.547,[168225412]=-503.356,[168225456]=-222.41,[168225457]=-105.499,[168225458]=-344.987,[168225482]=-536.509,[168225483]=-1160.75,[168225792]=-297.739,[168225793]=-477.797,[168225794]=-336.249,[168225795]=-168.227,[168225796]=-291.781,[168225797]=-116.827,[168225840]=-301.745,[168225843]=-399.307,[168225845]=-494.43,[168225866]=-71.8419,[168226176]=-157.638,[168226177]=-429.747,[168226179]=-456.161,[168226180]=-172.43,[168226181]=-127.774,[168226200]=-384.398,[168226201]=-7.23101,[168226202]=-707.083,[168226224]=-1021.71,[168226225]=-265.997,[168226227]=-160.484,[168226229]=-550.176,[168226251]=-53.2801,[168230016]=40.2026,[168230400]=14.2352,[168230448]=8.56188,[168230451]=-36.0423,[168230784]=-9.43898,[168234675]=-47.1257,[168235010]=-57.589,[168235059]=-16.3105,[168235455]=-15.2081,[168253131]=-172.014,[168253897]=-46.6414,[168280384]=-1.64863,[168281139]=-20.9761,[168281472]=-125.47,[168281474]=-229.034,[168281475]=-35.0063,[168281477]=-28.9996,[168281496]=-196.035,[168286080]=-18.3459,[168334848]=2.90438,[168334849]=6.14518,[168336027]=-83.1669,[168336048]=-590.404,[168336049]=-204.754,[168336051]=-15.1256,[168336052]=-243.241,[168336384]=-226.46,[168336385]=-162.096,[168336386]=-388.602,[168336387]=-1.21267,[168336389]=-62.956,[168336843]=-341.082,[168340656]=-152.725,[168340992]=-9.98087,[168341016]=-9.17862,[168341040]=-1.85399,[168345267]=-47.8461,[168446977]=-231.276,[168557568]=-38.0661,[168557569]=-157.773,[168557619]=-83.0793,[168558720]=-35.3134,[168613248]=-38.8138,[168613249]=-92.2921,[168613250]=-151.75,[168613251]=-22.3351,[168613252]=-58.1359,[168613253]=-81.7163,[168613323]=-40.421,[168613324]=-61.4798,[168614475]=-13.8156,[168617856]=-0.758082,[168667851]=-125.683,[168668160]=-20.9631,[168668161]=-22.1999,[168668162]=-81.8039,[168668209]=-62.3914,[168889035]=-38.8914,[168889344]=-287.569,[168945024]=-32.6949};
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
