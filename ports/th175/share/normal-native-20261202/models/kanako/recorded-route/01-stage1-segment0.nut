local practice_code=0;
local practice_stage=1,practice_slot=1,practice_native=true;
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
local wait_for=1483;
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
local AE_TARGET=1;
local AE_PRACTICE=false;
local AE_LAST_STAGE=7;
local AE_WIN="kanako_stage1_win";
local AE_NEXT="kanako_stage2";
local AE_ENDING="ending/kanako";
local AE_SEED=2042580;
local AE_EPSILON=0.25;
local AE_ALLOWED=0;
local AE_NEAR=155;
local AE_FAR=300;
local AE_DURATION=30;
local AE_CHARGE=96;
local AE_CAUTION=70;
local AE_CRITICAL=40;
local AE_GUARD=true;
local AE_PALETTE=[0,1,2,3,4,5];
local AE_CHECKPOINT={};
local AE_EVALUATION=false;
local AE_Q={[31850980]=-0.0268491,[31851168]=-69.9499,[31851360]=-66.2075,[31851411]=-0.0493953,[31851456]=0.162851,[31851648]=-2.45933,[31851650]=-9.37293,[31851651]=-1.87452,[31851936]=-191.371,[31851986]=-12.8584,[31852035]=-14.4042,[31852083]=-3.87208,[31852128]=-155.078,[31852203]=-14.8051,[31852224]=-7.38201,[31852322]=-36.5013,[31852416]=-11.6469,[31852418]=-69.7217,[31852419]=-122.659,[31852420]=-112.124,[31852464]=-85.462,[31852468]=-9.394,[31852491]=-64.7178,[31852492]=-10.9281,[31852512]=-19.5826,[31852514]=-475.123,[31852515]=-394.219,[31852541]=-58.0713,[31852563]=-39.2842,[31852564]=-41.3562,[31852565]=0.533698,[31852586]=-117.881,[31852608]=0.925689,[31852612]=-67.7016,[31852613]=-14.3812,[31852636]=-4.87751,[31852682]=-75.2817,[31852706]=-48.5981,[31852707]=-102.274,[31852708]=-23.2821,[31852755]=-36.5088,[31852757]=-57.0766,[31856139]=-20.9423,[31856213]=-8.12067,[31856259]=-62.1302,[31856280]=-16.8422,[31856352]=-24.6778,[31856545]=-82.6449,[31856642]=-105.19,[31856645]=-9.07701,[31856737]=-57.2987,[31856738]=-95.681,[31856787]=-18.6365,[31856832]=-109.707,[31856833]=-11.9065,[31856836]=-43.8159,[31856979]=-11.607,[31856980]=-3.82101,[31857024]=-8.52807,[31857025]=-83.4215,[31857026]=-109.18,[31857027]=-15.5018,[31857028]=-55.4235,[31857029]=-90.6041,[31857072]=-0.678242,[31857073]=-59.675,[31857075]=-74.1067,[31857099]=13.2395,[31857120]=-18.3501,[31857121]=-7.12162,[31857123]=-0.866987,[31857124]=-28.8531,[31857217]=-33.7742,[31857218]=-197.72,[31857219]=-36.8668,[31857220]=-62.8275,[31857221]=-29.2348,[31857267]=-38.8028,[31857291]=-24.885,[31857316]=-51.6824,[31857317]=-11.4165,[31857336]=-37.0048,[31857364]=-0.489767,[31857386]=-11.3416,[31861227]=-7.25545,[31861299]=-3.92092,[31861344]=-1.72114,[31861536]=-20.4778,[31861537]=-11.1691,[31861538]=-82.8586,[31861539]=-29.0392,[31861587]=-14.9498,[31861632]=-30.3657,[31861633]=2.3304,[31861636]=-5.97748,[31861656]=-12.4459,[31861680]=-45.3541,[31861729]=3.61477,[31861781]=4.51379,[31861803]=-0.150651,[31861824]=-0.16573,[31861827]=-2.80114,[31861828]=-1.14972,[31861877]=-0.323504,[31861898]=-8.27201,[31861899]=-54.6654,[31878965]=-8.70089,[31879008]=0.518688,[31879680]=-2.70512,[31879681]=-199.501,[31879776]=-215.971,[31879872]=-103.396,[31879922]=-20.0764,[31880064]=-5.34946,[31880065]=-7.87684,[31880066]=-78.5512,[31880088]=-25.7796,[31880112]=-9.25139,[31880136]=-34.3568,[31880160]=-36.1373,[31880209]=-76.2047,[31880211]=-150.812,[31880256]=-4.26562,[31880284]=-4.02887,[31880352]=-34.0591,[31880376]=-470.565,[31881048]=-37.1836,[31881144]=-28.387,[31883760]=-32.1793,[31884288]=-2.4877,[31884672]=-33.2481,[31884674]=-0.971506,[31884696]=-31.6884,[31884721]=-42.0729,[31884769]=0.602957,[31884797]=-14.1934,[31884817]=-52.8937,[31884864]=-14.9203,[31884866]=0.369715,[31884888]=0.0914192,[31884936]=-1.83734,[31885010]=-23.9528,[31889064]=-3.72183,[31889114]=-41.523,[31889376]=-1.22325,[31889473]=-18.4045,[31906560]=-367.995,[31906562]=-66.5739,[31906584]=-47.8263,[31906656]=-2.5957,[31906680]=0.251367,[31906685]=-67.9244,[31906752]=-487.086,[31906754]=-313.216,[31906755]=-20.2699,[31906803]=-162.293,[31906848]=-497.721,[31906851]=-37.1821,[31907616]=-93.3122,[31907712]=-380.303,[31907714]=-259.03,[31907715]=-222.521,[31907716]=-449.385,[31907717]=-420.327,[31907762]=-7.87029,[31907763]=-143.73,[31907786]=-153.365,[31907787]=-950.096,[31907788]=-28.9935,[31907808]=-325.085,[31907810]=-546.984,[31907811]=-206.651,[31907812]=-268.449,[31907813]=-270.179,[31907837]=-18.7394,[31907856]=-284.298,[31907858]=-379.678,[31907882]=-204.76,[31907883]=-28.7603,[31907884]=-45.9323,[31907904]=-283.452,[31907906]=-460.372,[31907907]=-681.917,[31907908]=-245.495,[31907909]=-224.62,[31907955]=-124.203,[31907980]=-69.6559,[31908000]=-214.551,[31908002]=-257.131,[31908004]=-212.498,[31908051]=-8.75401,[31908074]=-95.816,[31908075]=-170.053,[31908076]=-60.3385,[31908866]=-346.868,[31909152]=-7.747,[31909154]=-5.60481,[31911219]=-16.1585,[31911221]=-72.637,[31911243]=-22.8146,[31911360]=-79.6634,[31911363]=-44.8663,[31911457]=-53.8162,[31911459]=-24.367,[31912321]=-18.5051,[31912322]=-7.92504,[31912323]=-156.671,[31912324]=-80.132,[31912325]=-0.849247,[31912370]=-33.8675,[31912371]=-113.927,[31912394]=-73.6343,[31912395]=-49.5294,[31912416]=-69.9761,[31912417]=-84.1232,[31912418]=0.286953,[31912419]=-124.794,[31912420]=-85.7509,[31912421]=-102.73,[31912442]=-15.8525,[31912490]=-7.5591,[31912512]=-36.6149,[31912513]=-125.044,[31912514]=-104.66,[31912515]=-9.22374,[31912516]=-33.8008,[31912517]=-72.876,[31912608]=-114.74,[31912609]=-95.3578,[31912610]=-184.667,[31912611]=-81.5618,[31912612]=-59.5026,[31912613]=-100.775,[31912659]=-4.32514,[31912682]=-105.741,[31912683]=-70.0614,[31912684]=-10.0174,[31915776]=-5.68516,[31915778]=-7.53803,[31915779]=-43.9094,[31915781]=-2.53992,[31915851]=-56.77,[31916066]=-26.1151,[31916736]=-62.8096,[31916928]=-60.4035,[31916929]=-21.8124,[31916933]=-7.57446,[31916952]=-25.2421,[31917002]=-15.5903,[31917003]=0.592654,[31917024]=-37.2095,[31917025]=-55.2429,[31917026]=-31.167,[31917027]=-36.4567,[31917048]=-0.947075,[31917075]=-1.09671,[31917098]=-127.411,[31917100]=0.316421,[31917120]=-26.6163,[31917121]=4.13411,[31917122]=-48.0445,[31917123]=-16.224,[31917124]=-11.5949,[31917125]=-11.9477,[31917194]=-44.6157,[31917195]=-19.2319,[31917216]=-8.42573,[31917219]=-36.7553,[31917267]=-8.83387,[31917290]=-1.35408,[31917291]=-0.457805,[31934280]=-127.028,[31934309]=-41.0841,[31934352]=-568.058,[31934354]=-120.278,[31934376]=-15.7355,[31934380]=0.367176,[31934501]=-19.939,[31934569]=-26.4137,[31935360]=-98.8948,[31935361]=-99.9004,[31935384]=-259.488,[31935385]=-3.70474,[31935410]=-29.7952,[31935432]=-126.905,[31935434]=-98.8414,[31935457]=-116.729,[31935458]=-67.8498,[31935459]=-31.6397,[31935504]=-37.4456,[31935528]=-528.918,[31935529]=-148.07,[31935552]=-417.765,[31935553]=-60.4207,[31935554]=-103.166,[31935555]=-110.496,[31935556]=-101.883,[31935579]=-7.45754,[31935601]=-21.7824,[31935624]=-55.2756,[31935626]=-90.6135,[31935627]=-5.60724,[31935649]=-217.601,[31935650]=-119.001,[31935651]=-70.9261,[31935652]=-7.69192,[31935673]=-135.441,[31935677]=-26.9255,[31935696]=-15.9818,[31935698]=-840.458,[31935721]=-319.136,[31935722]=-13.7415,[31935723]=-25.8832,[31935725]=-89.9715,[31936512]=-193.785,[31936584]=-258.03,[31936609]=-224.331,[31936681]=-57.7281,[31936709]=-49.4512,[31938888]=-96.648,[31938890]=-48.4305,[31939013]=-70.6997,[31939032]=-7.56313,[31939080]=-13.8473,[31939968]=-0.148146,[31939969]=-16.1878,[31939970]=-14.9751,[31940041]=-70.6134,[31940064]=-21.4971,[31940065]=-67.3198,[31940114]=-152.24,[31940116]=-24.3675,[31940136]=-16.4477,[31940137]=-3.48104,[31940139]=-21.1585,[31940140]=-15.8651,[31940141]=-9.34265,[31940160]=-11.7486,[31940161]=-28.6832,[31940163]=-17.2958,[31940164]=-42.4104,[31940165]=-47.6995,[31940188]=-17.6914,[31940208]=-9.52663,[31940232]=-46.2768,[31940236]=-7.52589,[31940256]=-4.71261,[31940258]=-0.798903,[31940280]=-40.4888,[31940304]=-146.054,[31940328]=-12.0249,[31940332]=-29.7675,[31943714]=-10.5294,[31943715]=-2.35248,[31944580]=-11.7821,[31944624]=-102.705,[31944648]=-15.3832,[31944672]=-19.1162,[31944674]=-59.1344,[31944675]=-1.59133,[31944677]=-4.90227,[31944723]=-30.1792,[31944769]=4.38769,[31944772]=-40.1964,[31944773]=-8.96675,[31944795]=-1.45993,[31944840]=-2.40515,[31944864]=-1.14277,[31944865]=-0.369972,[31961760]=-172.183,[31962099]=-172.93,[31962195]=-49.3948,[31962240]=-842.701,[31962360]=-68.8528,[31962410]=-83.9747,[31962435]=-64.3438,[31962528]=-169.348,[31962531]=-50.7354,[31962552]=-11.9221,[31962556]=-8.38961,[31962627]=-7.06191,[31962699]=-45.9025,[31962700]=-34.793,[31962720]=-129.253,[31962723]=-230.001,[31962724]=-83.1041,[31962748]=-22.7187,[31962773]=-12.6456,[31962795]=-51.7408,[31962816]=-83.6983,[31962818]=-37.5361,[31962867]=-90.322,[31962914]=-236.709,[31962915]=-22.6207,[31962987]=-14.1934,[31963008]=-204.774,[31963011]=-112.732,[31963012]=-82.9592,[31963013]=-128.984,[31963058]=-106.781,[31963083]=-8.92972,[31963084]=-47.1167,[31963104]=-0.287231,[31963106]=-98.7196,[31963107]=-115.544,[31963108]=-83.416,[31963109]=-135.502,[31963128]=-365.78,[31963178]=-8.64023,[31963179]=-405.12,[31963180]=-8.53689,[31963200]=-130.371,[31963202]=-188.375,[31963203]=-157.834,[31963204]=-115.903,[31963205]=-101.871,[31963226]=-709.04,[31963248]=-92.0858,[31963274]=-33.4616,[31963296]=-333.023,[31963298]=-28.2721,[31963300]=-40.3126,[31963301]=-38.1801,[31963344]=-100.44,[31963371]=-191.857,[31966443]=-92.965,[31966464]=-11.6948,[31966515]=0.3228,[31966539]=-3.32155,[31966872]=-10.974,[31966923]=-3.22355,[31967187]=-2.91604,[31967211]=-16.6904,[31967232]=-17.198,[31967233]=-44.2808,[31967235]=-8.9599,[31967237]=-22.1266,[31967256]=-19.4578,[31967282]=-8.53044,[31967307]=-7.96077,[31967328]=-5.14008,[31967333]=-25.5635,[31967429]=-16.7207,[31967451]=-9.58589,[31967520]=-11.4802,[31967545]=-7.82311,[31967595]=-12.7718,[31967616]=-64.8648,[31967617]=-20.5544,[31967664]=-32.4491,[31967666]=-0.0853523,[31967669]=-1.35283,[31967690]=-41.22,[31967691]=-4.53955,[31967712]=0.0617845,[31967713]=-28.9157,[31967714]=-0.266961,[31967715]=-12.4319,[31967716]=-2.3349,[31967717]=-44.788,[31967737]=-34.4551,[31967761]=-28.8695,[31967762]=-47.8995,[31967763]=-8.31304,[31967786]=-36.8436,[31967788]=-11.4741,[31967808]=1.20675,[31967811]=-35.3015,[31967832]=-21.3954,[31967834]=-5.49707,[31967882]=-45.5979,[31967883]=-38.6063,[31967884]=-32.1531,[31967904]=-5.38111,[31967906]=-84.7241,[31967928]=-37.8176,[31967978]=-3.67623,[31967980]=-6.52144,[31970688]=-12.1143,[31970739]=-1.46349,[31970740]=-39.3243,[31970763]=-22.5804,[31971073]=-75.501,[31971123]=-6.1385,[31971147]=-4.9212,[31971148]=-59.3666,[31971362]=-5.14776,[31971699]=-17.3434,[31971792]=-45.3139,[31971795]=-16.0899,[31971840]=-22.4029,[31971842]=-70.7648,[31971866]=-13.0814,[31971891]=-3.99772,[31971893]=-1.67106,[31971936]=-3.6094,[31971938]=-41.6237,[31972128]=-13.8193,[31972131]=-4.4181,[31972152]=-16.1561,[31972203]=-25.3113,[31972276]=0.736867,[31972299]=-1.28308,[31972320]=-42.0909,[31972321]=5.79725,[31972322]=-25.6282,[31972323]=-2.00787,[31972324]=-2.73744,[31972344]=-0.137895,[31972371]=4.44191,[31972395]=-1.35575,[31972396]=-10.3275,[31972416]=0.687096,[31972420]=-12.3579,[31972421]=-13.5632,[31972513]=-0.547397,[31972588]=5.04673,[31989360]=-28.9697,[31989480]=-175.354,[31989484]=-127.682,[31989744]=-276.348,[31989816]=-66.4249,[31989888]=-177.315,[31989892]=-151.85,[31989914]=-75.7218,[31989936]=-23.0955,[31990152]=-45.991,[31990251]=-89.1998,[31990272]=-45.0997,[31990274]=-13.6955,[31990345]=-86.5229,[31990397]=-50.9713,[31990421]=-29.5301,[31990536]=-85.8897,[31990608]=-22.1711,[31990609]=-150.892,[31990610]=-272.317,[31990611]=-29.4913,[31990633]=-108.638,[31990656]=-13.0057,[31990658]=-17.2276,[31990704]=-6.29302,[31990752]=-9.13546,[31990757]=-116.992,[31990801]=-41.9275,[31990824]=-83.6183,[31990848]=-79.5498,[31990850]=-261.663,[31990896]=-205.339,[31990944]=-25.9164,[31990947]=-10.2126,[31990948]=-28.7735,[31990968]=-29.3492,[31991016]=-114.459,[31991928]=-76.6973,[31993680]=-66.4029,[31993992]=-8.29018,[31994088]=-7.47518,[31994933]=-154.338,[31995053]=-28.5364,[31995072]=-6.90645,[31995192]=-3.23107,[31995217]=-40.25,[31995218]=-4.43677,[31995312]=-2.96011,[31995362]=-8.8072,[31995433]=-28.624,[31995456]=-13.2603,[31995460]=-53.7019,[31995480]=-2.41045,[31995552]=-8.49346,[31995554]=-5.72543,[31995556]=-5.43108,[31995600]=-3.54574,[31995625]=-101.573,[31995629]=-0.49231,[31999058]=-10.7941,[31999080]=-68.4088,[31999082]=-20.2464,[31999297]=2.0561,[31999396]=-11.7793,[31999560]=0.715715,[31999632]=-16.5544,[31999709]=-2.99479,[31999752]=-7.49036,[31999877]=-19.977,[31999944]=-0.406963,[31999992]=-40.0615,[32000016]=0.452285,[32000040]=-2.51573,[32000136]=3.98969,[32000208]=-38.2456,[32018304]=-110.216,[32018306]=-58.0433,[32018357]=-67.928,[32018378]=2.2477,[32018379]=-141.902,[32018400]=-42.0325,[32018475]=1.05526,[32018476]=-17.1257,[32018499]=-182.847,[32018570]=9.7463,[32018571]=-201.988,[32018592]=-15.8505,[32018597]=-50.5726,[32018666]=-20.5673,[32018667]=-62.2222,[32019648]=-123.895,[32022912]=-7.19874,[32022913]=0.33952,[32022936]=-0.349571,[32022987]=-3.43065,[32022988]=-0.43331,[32023008]=-35.3986,[32023083]=2.10335,[32023104]=-83.4721,[32023200]=-13.0341,[32023201]=-9.38068,[32023274]=-27.932,[32023275]=-5.99019,[32023276]=-9.27943,[32027620]=-31.3513,[32027643]=0.6456,[32027713]=0.625813,[32027787]=-16.5718,[32046001]=3.32972,[32046024]=-11.3329,[32046050]=-268.082,[32046051]=-64.9603,[32046096]=-842.733,[32046120]=-14.94,[32046241]=-26.7491,[32046313]=-25.292,[32047296]=-43.7089,[32047297]=15.9773,[32050562]=-16.5186,[32050656]=0.0357701,[32050660]=1.45522,[32050704]=-8.07226,[32050732]=-13.7231,[32050752]=-30.101,[32050753]=0.458388,[32050754]=-30.5333,[32050757]=-26.8991,[32050800]=-2.10703,[32055264]=1.8363,[32055265]=-21.2362,[32073122]=-116.532,[32073312]=-5.96835,[32073408]=-162.167,[32073504]=-842.693,[32073507]=-30.0422,[32073508]=-87.5156,[32073509]=-204.775,[32073602]=-53.4269,[32073603]=-204.404,[32073604]=1.41879,[32073624]=-37.7156,[32073651]=-40.2609,[32073675]=-48.3285,[32073696]=-24.8236,[32073698]=-149.085,[32073699]=-4.5074,[32073797]=-243.588,[32073890]=-123.712,[32073891]=-413.618,[32073892]=-45.556,[32077632]=-76.2441,[32077728]=-12.8961,[32077920]=-178.727,[32077921]=-32.2905,[32077922]=-26.9657,[32078208]=-211.225,[32078209]=-16.6235,[32078304]=-25.0502,[32078305]=1.5783,[32078307]=-20.3123,[32078402]=-8.26737,[32082048]=-32.4898,[32082867]=-9.93555,[32082936]=-45.2597,[32083008]=4.84876,[32083009]=-16.5418,[32100480]=-114.015,[32100481]=-23.2769,[32100483]=-30.8623,[32100653]=-29.2651,[32100772]=-105.592,[32100792]=-140.57,[32100864]=-64.3175,[32100865]=1.89429,[32100867]=-85.6271,[32100938]=-8.94339,[32100960]=-1.61662,[32101008]=-30.9565,[32101011]=-2.1156,[32101032]=-143.726,[32101155]=-38.188,[32101248]=-919.099,[32101249]=-104.663,[32101253]=-83.1289,[32101272]=-145.999,[32101273]=-18.6127,[32101344]=-48.8611,[32101348]=-1.24223,[32101397]=-36.7817,[32101441]=-155.998,[32101536]=-33.1117,[32101584]=-24.9237,[32104224]=-49.9436,[32105208]=-101.51,[32105232]=1.08287,[32105333]=-8.00173,[32105664]=-22.888,[32105688]=-60.4068,[32105712]=-80.4025,[32105761]=-7.1994,[32105808]=-35.6887,[32106024]=-7.25565,[32106051]=-17.2527,[32106216]=-17.431,[32109912]=-66.3137,[32109940]=-9.29002,[32110037]=-69.1481,[32110320]=-39.9553,[32110344]=-0.186037,[32110728]=-47.3756,[32183232]=-115.464,[32183236]=-417.541,[32183256]=-29.1548,[32183333]=-142.543,[32183712]=-3.37619,[32183813]=-77.1444,[32183906]=-143.753,[32184002]=-51.652,[32184003]=-9.73262,[32184096]=-115.327,[32184100]=-151.902,[32184192]=-184.289,[32184194]=-5.70475,[32184197]=-43.932,[32184243]=-25.858,[32184266]=-206.223,[32184288]=-482.625,[32184290]=-364.949,[32184292]=-92.8145,[32184293]=-272.288,[32184384]=-474.637,[32184386]=-275.398,[32184387]=-3.87911,[32184389]=-219.142,[32184459]=-8.00469,[32184480]=-133.708,[32184483]=-65.1251,[32184484]=-190.829,[32184504]=-33.4948,[32184528]=-50.8872,[32184530]=-6.94524,[32184531]=-44.535,[32185056]=-64.9745,[32185632]=-85.1517,[32185634]=-114.794,[32187461]=-15.6739,[32187840]=-110.674,[32187844]=-1.77211,[32188035]=-22.8127,[32188320]=-11.1366,[32188416]=-45.158,[32188513]=-80.0281,[32188587]=-51.5548,[32188608]=-49.3974,[32188611]=-12.0586,[32188704]=-54.9906,[32188801]=-58.3669,[32188802]=-0.451548,[32188804]=-58.2516,[32188875]=-5.00116,[32188896]=-108.125,[32188897]=-56.0554,[32188898]=-23.5979,[32188900]=-85.6824,[32188901]=-9.65017,[32188947]=-1.28117,[32188971]=-9.22836,[32188992]=-5.4563,[32188993]=0.108184,[32189045]=-1.15167,[32189088]=-3.70533,[32189089]=-6.6564,[32189090]=-24.9784,[32189092]=-5.54262,[32189137]=-82.5607,[32189140]=-1.63942,[32189162]=-243.14,[32191489]=-38.7232,[32191873]=-22.7155,[32192160]=4.15283,[32192640]=-11.5713,[32192928]=-37.2167,[32192933]=-19.8187,[32193025]=-0.542614,[32193029]=-0.0887315,[32193216]=1.23578,[32193220]=-19.1849,[32193312]=-26.4358,[32193313]=-76.5221,[32193314]=-45.3094,[32193315]=-12.1008,[32193316]=-31.2164,[32193408]=-52.8514,[32193409]=-60.6752,[32193410]=-14.6833,[32193411]=-6.57229,[32193412]=-28.3577,[32193484]=-21.6033,[32193504]=-29.0576,[32193505]=-5.90015,[32193508]=-0.293879,[32193552]=-13.8302,[32193600]=-33.7869,[32193601]=-14.4979,[32193602]=-68.5544,[32193603]=-11.523,[32193604]=-0.306333,[32193675]=-25.4712,[32193676]=-2.24609,[32193696]=-78.1503,[32193697]=-7.66053,[32193698]=-96.778,[32193700]=-8.92439,[32193701]=-14.8602,[32193720]=-4.57187,[32193723]=-21.063,[32193745]=-6.43619,[32193747]=-3.56311,[32193748]=-11.9475,[32210787]=-131.747,[32210882]=-38.9953,[32211552]=-5.06404,[32211648]=-18.1999,[32211840]=-8.826,[32211844]=-8.71471,[32211889]=-653.43,[32211962]=-19.5714,[32212032]=-31.9908,[32212033]=-15.0405,[32212034]=-12.0779,[32212056]=-19.9397,[32212104]=-5.58244,[32213280]=-0.393541,[32216067]=-20.1453,[32216088]=-7.71987,[32216232]=-45.1839,[32216304]=-8.94305,[32216353]=-11.7811,[32216448]=-30.4378,[32216449]=-36.8365,[32216520]=-9.61688,[32216544]=-3.32503,[32216545]=-10.0508,[32216548]=-4.54584,[32216549]=-31.6335,[32216592]=-39.8709,[32216664]=-2.23249,[32216688]=-0.115479,[32216712]=-6.67409,[32216736]=-21.2164,[32216739]=0.91467,[32217747]=-3.89109,[32219568]=0.345885,[32219808]=-1.84457,[32220960]=-107.748,[32221296]=-2.61456,[32221344]=-3.40606,[32221347]=-28.1136,[32221392]=-1.79671,[32221394]=-9.34852,[32238336]=-556.334,[32238432]=-631.726,[32238434]=-116.036,[32238435]=-2.93971,[32238528]=-14.2631,[32239488]=-106.542,[32239490]=-21.0706,[32239491]=-354.079,[32239492]=-265.172,[32239493]=-326.617,[32239539]=-625.768,[32239563]=-6.79823,[32239584]=-424.392,[32239586]=-10.5105,[32239587]=-265.545,[32239588]=-5.24038,[32239659]=-520.09,[32239660]=-72.8296,[32239680]=-128.747,[32239682]=-248.843,[32239684]=-130.775,[32239685]=-338.71,[32239708]=-7.35691,[32239728]=-19.7524,[32239731]=-239.274,[32239776]=-64.9399,[32239779]=-132.511,[32239781]=-181.773,[32239852]=-100.298,[32240644]=-0.272751,[32240736]=-86.5572,[32240740]=-115.322,[32240832]=-136.862,[32240836]=-124.634,[32240930]=-37.7274,[32243041]=-143.626,[32243136]=-98.1803,[32243187]=-1.3589,[32243232]=-5.75422,[32244096]=-99.0566,[32244097]=-76.2398,[32244098]=-77.1455,[32244099]=-53.2304,[32244100]=-56.596,[32244101]=-118.069,[32244170]=-103.959,[32244171]=-112.9,[32244172]=0.139382,[32244192]=-109.458,[32244193]=-115.852,[32244194]=-173.704,[32244195]=-50.8155,[32244196]=-82.2949,[32244197]=-9.85254,[32244216]=-37.7754,[32244240]=-7.68775,[32244245]=-0.43218,[32244267]=-22.288,[32244268]=-3.94705,[32244288]=-130.215,[32244289]=-160.935,[32244290]=-37.701,[32244291]=-113.104,[32244292]=-120.137,[32244293]=-59.9844,[32244312]=-62.5109,[32244336]=-7.67556,[32244339]=-2.99558,[32244340]=-0.757005,[32244364]=-65.6901,[32244384]=-134.665,[32244385]=-204.13,[32244386]=-83.948,[32244387]=-0.0676151,[32244388]=-53.4071,[32244389]=-84.5566,[32244458]=-31.6603,[32245344]=-5.66673,[32245346]=-9.97476,[32245536]=-17.8569,[32247553]=-5.72089,[32247554]=-25.1293,[32247555]=-30.3552,[32247556]=-39.5466,[32247723]=-7.41366,[32247842]=-36.0336,[32248419]=-29.8139,[32248705]=-103.42,[32248706]=-16.548,[32248708]=-40.6063,[32248709]=-69.9341,[32248728]=3.57032,[32248732]=0.826313,[32248779]=-43.5532,[32248800]=-61.6315,[32248801]=-40.2763,[32248802]=-99.2607,[32248803]=-2.55152,[32248804]=-7.77673,[32248805]=-85.4492,[32248851]=5.88512,[32248874]=-37.1565,[32248876]=-16.3306,[32248896]=-44.5849,[32248897]=-44.0639,[32248899]=-61.0416,[32248900]=-38.1776,[32248920]=-4.79294,[32248947]=-51.5947,[32248948]=-10.6136,[32248949]=6.61704,[32248970]=-74.9964,[32248971]=-3.43416,[32248992]=-76.1267,[32248993]=-120.745,[32248994]=-161.23,[32248995]=-68.5589,[32248996]=-70.3598,[32248997]=-23.0811,[32249016]=-8.62003,[32249043]=-11.9971,[32249068]=-37.0999,[32265987]=-138.838,[32266056]=-40.3533,[32266080]=-35.4048,[32266084]=-58.5055,[32266085]=-153.782,[32266152]=-98.9313,[32266176]=-29.3792,[32267137]=-28.7513,[32267141]=-21.5017,[32267160]=-188.391,[32267208]=-296.184,[32267209]=-16.2068,[32267233]=-35.5648,[32267235]=-0.726172,[32267236]=0.310485,[32267237]=-496.853,[32267256]=-204.76,[32267281]=-56.2767,[32267304]=-500.279,[32267305]=-26.7627,[32267306]=-555.367,[32267307]=-0.220976,[32267328]=-122.026,[32267333]=-6.02531,[32267400]=-18.7839,[32267401]=-9.09152,[32267403]=-14.6414,[32267404]=-153.42,[32267424]=-24.2622,[32267425]=-43.0024,[32267427]=-255.849,[32267429]=-20.2259,[32267474]=-13.9751,[32267498]=-39.1029,[32267500]=-6.24449,[32268603]=-63.9702,[32270860]=-9.974,[32271744]=-19.7653,[32271745]=-58.0187,[32271746]=-46.3344,[32271747]=-45.8623,[32271816]=-1.52305,[32271817]=-63.3516,[32271818]=-14.9403,[32271819]=-0.431183,[32271820]=-67.317,[32271840]=-95.8127,[32271842]=-22.2581,[32271844]=-38.9713,[32271865]=-136.441,[32271888]=-162.798,[32271889]=-52.3653,[32271893]=-3.49029,[32271912]=-7.62079,[32271913]=-114.264,[32271914]=-97.7842,[32271936]=-22.8737,[32271937]=-16.0337,[32271938]=-238.588,[32271985]=-96.1261,[32271986]=-12.5695,[32272012]=-2.76738,[32272032]=-0.0984067,[32272035]=-183.345,[32272036]=-62.6799,[32272058]=-114.146,[32272104]=-2.53515,[32272997]=-13.2152,[32273064]=-17.5738,[32273091]=-5.64987,[32273112]=-4.26844,[32275203]=-1.42086,[32275368]=-5.83819,[32275490]=-41.545,[32275491]=1.63052,[32276352]=-48.7823,[32276353]=-61.4526,[32276354]=-0.453193,[32276376]=-1.12338,[32276424]=-11.9504,[32276426]=-49.3457,[32276448]=-6.53403,[32276452]=2.15686,[32276472]=-17.7052,[32276520]=-4.46122,[32276522]=-25.2826,[32276523]=-4.06623,[32276525]=-17.1491,[32276544]=-4.76613,[32276545]=-9.80263,[32276547]=-11.0367,[32276592]=-17.0678,[32276594]=-67.2008,[32276616]=-65.3175,[32276617]=-2.34477,[32276618]=-15.2112,[32276641]=-3.27616,[32276642]=-53.5771,[32276645]=-14.3072,[32276665]=-129.82,[32276667]=-21.2145,[32276690]=-15.3829,[32276712]=-139.844,[32276713]=-61.6579,[32276714]=-12.3373,[32276715]=-14.5665,[32276716]=-4.35279,[32276717]=-3.55307,[32293346]=-83.1571,[32293540]=-12.5912,[32293685]=-12.9557,[32293707]=-23.256,[32293733]=-235.184,[32293824]=-21.9046,[32293922]=-131.326,[32294016]=-24.1003,[32294112]=-19.7684,[32294141]=-14.2768,[32294187]=-842.757,[32294355]=-5.93542,[32294402]=-274.157,[32294403]=-4.74292,[32294426]=-22.2626,[32294475]=-57.9741,[32294499]=-57.6881,[32294500]=-672.311,[32294571]=-2.1726,[32294597]=-225.022,[32294667]=-80.8427,[32294692]=-132.342,[32294714]=-24.1905,[32294736]=-205.48,[32294762]=-176.693,[32294763]=-120.888,[32294786]=-185.277,[32294882]=-682.877,[32294884]=-388.332,[32294885]=-107.118,[32294909]=-0.0669919,[32294930]=-0.050409,[32294976]=-12.8654,[32294978]=-204.435,[32294979]=-97.4124,[32294981]=-30.0074,[32295024]=-79.3509,[32295050]=-154.245,[32295051]=-27.3989,[32295072]=-12.1276,[32295074]=-29.9634,[32295077]=-91.162,[32295096]=-15.5461,[32295147]=-101.199,[32296130]=-166.002,[32296224]=-0.32453,[32296229]=-153.659,[32298048]=-31.1765,[32298051]=-11.7896,[32298432]=-15.3055,[32298507]=-20.2928,[32298628]=-10.5495,[32298720]=-5.92594,[32298892]=-14.1935,[32299008]=-14.0521,[32299009]=-27.8689,[32299010]=-17.3062,[32299061]=-6.62899,[32299104]=-12.2603,[32299154]=-24.502,[32299155]=-4.52581,[32299301]=-5.78835,[32299347]=-3.78735,[32299392]=-27.1023,[32299394]=-105.318,[32299467]=-14.6288,[32299490]=-9.02108,[32299512]=-2.44819,[32299584]=-48.9498,[32299587]=-26.3434,[32299608]=-6.28262,[32299681]=-18.9178,[32299684]=-46.1837,[32299685]=-19.9211,[32299704]=-239.623,[32299706]=-16.2173,[32299755]=-34.7172,[32302464]=-16.1309,[32302466]=-1.99993,[32302492]=-15.3893,[32302849]=-73.6906,[32302850]=-81.5669,[32302851]=-8.55636,[32302944]=-9.84173,[32302949]=-13.8575,[32303283]=0.305362,[32303524]=-12.8367,[32303596]=-9.75199,[32303617]=-17.1549,[32303618]=-58.0903,[32303668]=-0.212099,[32303691]=0.204151,[32303712]=-25.1115,[32303713]=-20.5774,[32303808]=-11.2893,[32303810]=-5.2456,[32303812]=-10.6684,[32303883]=-1.8399,[32303904]=-0.317603,[32303905]=-13.0078,[32303907]=-0.369288,[32303955]=-11.2965,[32304001]=-4.85317,[32304004]=-4.9668,[32304005]=-2.81025,[32304076]=-16.1362,[32304096]=1.84545,[32304098]=-9.84093,[32304172]=-59.1156,[32304192]=-3.02296,[32304193]=-16.3715,[32304194]=-19.5432,[32304288]=-8.2606,[32304289]=-0.490193,[32304290]=-46.3762,[32304291]=-6.29154,[32304292]=-29.4747,[32304363]=-8.01958,[32304364]=-9.83946,[32321379]=-62.5145,[32321645]=-4.31999,[32321664]=-6.51926,[32321832]=-153.644,[32321928]=-7.87157,[32322120]=-6.31448,[32322146]=-9.85381,[32322171]=-115.402,[32322192]=-0.130721,[32322193]=-79.6499,[32322197]=-7.51385,[32322216]=-37.6347,[32322312]=-86.4432,[32322408]=-4.20771,[32322457]=-842.713,[32322531]=-6.7045,[32322624]=-204.763,[32322648]=-157.166,[32322672]=-19.8358,[32322696]=-2.83189,[32322721]=-1.1532,[32322747]=-1.44728,[32322769]=-60.4942,[32322792]=-7.5896,[32322793]=-8.28349,[32323296]=-148.354,[32323344]=-231.812,[32323776]=-556.365,[32325864]=-123.741,[32326250]=-0.295074,[32326705]=-14.17,[32326708]=-4.41809,[32326828]=-5.49323,[32326921]=-22.7678,[32326944]=-34.8268,[32326970]=-33.1661,[32327040]=-9.00272,[32327044]=-5.28312,[32327045]=-0.535685,[32327089]=-26.7768,[32327115]=-155.05,[32327136]=-11.7784,[32327137]=2.38375,[32327188]=-2.10689,[32327236]=-5.71705,[32327328]=-9.74695,[32327330]=-21.974,[32327333]=-15.8467,[32327401]=-30.3652,[32330184]=-9.25962,[32330185]=0.857342,[32330189]=-0.896107,[32330208]=-0.843659,[32330212]=-13.6592,[32330280]=-117.869,[32330400]=-7.07153,[32330832]=1.18202,[32330856]=-38.2472,[32330880]=-0.243696,[32331072]=-3.36294,[32331076]=-2.29173,[32331192]=-5.17181,[32331315]=0.595965,[32331362]=-2.51949,[32331648]=-1.45823,[32331653]=-0.406096,[32331672]=1.1192,[32331744]=1.03206,[32331747]=-3.75812,[32331797]=-10.1718,[32331841]=6.81611,[32331912]=-73.1044,[32331914]=-14.1066,[32331936]=-6.04717,[32331939]=0.317447,[32331941]=-4.47582,[32331989]=-5.11648,[32332008]=-3.3831,[32332009]=-5.59203,[32350155]=-9.85926,[32350250]=-20.536,[32350274]=-30.5259,[32350277]=-241.203,[32350346]=-7.83886,[32350368]=49.7365,[32354688]=-67.0717,[32354736]=-12.8225,[32354784]=-4.14014,[32354835]=6.14468,[32354859]=2.25998,[32354884]=-13.339,[32354904]=-4.10925,[32354931]=-0.220098,[32354954]=-9.74999,[32354955]=-4.79342,[32354978]=-16.6052,[32354981]=2.6419,[32355051]=-12.2476,[32359300]=-0.696515,[32359371]=-1.97995,[32359392]=-13.1073,[32359394]=-0.246611,[32359416]=0.42136,[32359488]=-7.01649,[32359493]=-10.4654,[32359515]=0.0378302,[32376867]=-5.59711,[32377728]=-37.1883,[32377757]=-49.4575,[32377800]=-8.58276,[32377922]=-38.4445,[32377993]=-28.925,[32378016]=7.41212,[32378040]=-556.331,[32378091]=24.4005,[32382432]=-19.1143,[32382433]=3.96175,[32382530]=-81.6344,[32382602]=-2.79835,[32382624]=3.57388,[32382625]=-5.61113,[32382648]=-2.28645,[32386947]=-3.01955,[32387040]=2.36324,[32387112]=-14.3561,[32387136]=-10.695,[32387137]=8.61214,[32387209]=5.74273,[32387235]=0.13382,[32404128]=-9.56777,[32404802]=-107.639,[32404994]=-83.4453,[32405088]=-7.91547,[32405184]=-417.516,[32405284]=-0.012363,[32409483]=-164.625,[32409603]=-6.93528,[32409772]=-3.47526,[32409792]=-31.8108,[32409888]=-70.7014,[32410251]=-80.9762,[32410274]=-5.22154,[32411040]=-12.8426,[32412672]=-26.7674,[32413829]=-52.0033,[32414112]=-25.6371,[32414304]=-68.4742,[32414307]=-5.7494,[32414402]=-11.9531,[32414496]=-25.4823,[32414499]=-14.6437,[32414592]=-17.3287,[32414690]=-7.50713,[32432164]=-7.29923,[32432424]=-2.78063,[32432736]=-556.347,[32433002]=-0.517849,[32433120]=-8.82964,[32433221]=-0.712371,[32434536]=-204.753,[32437037]=-13.8267,[32437272]=-10.8812,[32437440]=-89.0112,[32437536]=-53.8627,[32437634]=-5.84329,[32437827]=-9.56793,[32437921]=-4.26445,[32437922]=-0.665391,[32437968]=-0.578726,[32437992]=-3.27916,[32441476]=-0.285808,[32441664]=-2.60274,[32441784]=-64.1903,[32441859]=-17.9692,[32442049]=0.396342,[32442051]=-5.28125,[32442052]=-2.03235,[32442096]=-14.3513,[32442099]=-0.0862054,[32442169]=-5.912,[32442216]=-4.46512,[32442241]=-0.341933,[32442336]=-10.5629,[32442435]=-34.573,[32442484]=-3.98993,[32442528]=-42.2761,[32442533]=0.21337,[32514816]=-28.3369,[32515008]=-231.824,[32515009]=-51.1876,[32515200]=-119.312,[32515201]=-16.3681,[32515251]=-213.602,[32515300]=-55.2347,[32515539]=-53.333,[32515584]=-90.8333,[32515585]=-115.162,[32515587]=-46.5934,[32515588]=-33.5383,[32515632]=-48.697,[32515635]=-160.45,[32515659]=-120.569,[32515660]=-32.326,[32515776]=-178.072,[32515779]=-120.696,[32515780]=-67.0904,[32515825]=-1.84963,[32515872]=-75.0918,[32515876]=-11.2289,[32515968]=-282.161,[32515969]=-174.952,[32515970]=-239.597,[32515971]=-240.998,[32515973]=-372.213,[32515992]=-47.8526,[32515993]=-89.3103,[32516017]=-51.208,[32516018]=-14.7579,[32516019]=-89.8432,[32516020]=-30.3063,[32516064]=-221.464,[32516065]=-243.764,[32516066]=-201.274,[32516067]=-2.21663,[32516068]=-219.254,[32516093]=-36.928,[32516139]=-35.6077,[32516160]=-487.221,[32516161]=-93.8895,[32516162]=-348.758,[32516163]=-137.204,[32516164]=-15.8408,[32516165]=-49.4738,[32516184]=-33.554,[32516188]=-15.0929,[32516211]=-22.505,[32516212]=-35.8643,[32516256]=-141.01,[32516258]=-246.148,[32516259]=-105.347,[32516261]=-230.182,[32516304]=-8.93679,[32517411]=-27.9789,[32519712]=-53.1675,[32519859]=-5.63498,[32520001]=-156.606,[32520193]=-10.0784,[32520216]=-2.25116,[32520288]=-51.2532,[32520289]=-13.0918,[32520384]=1.79507,[32520388]=-58.5047,[32520389]=-14.6836,[32520481]=-9.55616,[32520577]=-51.8943,[32520578]=-81.5107,[32520579]=-31.3358,[32520580]=-9.17122,[32520581]=-66.5797,[32520627]=-35.8052,[32520673]=-23.058,[32520674]=-63.263,[32520675]=-3.88593,[32520676]=-44.9124,[32520696]=-30.4589,[32520700]=-71.9114,[32520747]=-16.089,[32520771]=-7.00868,[32520793]=0.0313379,[32520817]=-32.4798,[32520842]=-29.8396,[32520864]=-109.859,[32520865]=-6.66534,[32520866]=-64.556,[32520868]=-28.7158,[32523266]=-32.107,[32523601]=-14.8412,[32524801]=-0.259482,[32524896]=-3.81425,[32524900]=-7.70586,[32524992]=-87.325,[32524993]=-5.25364,[32525116]=-48.0384,[32525184]=-51.7142,[32525185]=-11.5715,[32525280]=-62.0082,[32525281]=-3.05624,[32525282]=-33.9515,[32525355]=-3.85779,[32525376]=-9.8345,[32525377]=-14.3091,[32525378]=-7.75212,[32525381]=-59.2133,[32525427]=-24.697,[32525451]=-2.14649,[32525472]=-12.4595,[32525473]=-45.8291,[32525475]=-38.7541,[32525476]=-54.9817,[32525522]=-11.4248,[32525523]=-11.6676,[32525546]=-34.1752,[32542467]=-24.7189,[32543232]=-149.768,[32543282]=-1.28605,[32543284]=-133.162,[32543424]=-30.6671,[32543477]=-29.955,[32543617]=-490.573,[32543618]=-43.5553,[32543620]=-10.4147,[32543621]=-224.9,[32543641]=-36.8904,[32543712]=-177.383,[32543716]=-38.2739,[32543784]=-842.697,[32543808]=-11.1512,[32543810]=-65.0584,[32543811]=-49.2146,[32543859]=-73.5092,[32543904]=-12.0206,[32543905]=-146.243,[32543908]=-269.15,[32543928]=-361.582,[32543952]=-26.1945,[32543953]=-842.733,[32543954]=-13.7302,[32543976]=-54.8701,[32545059]=-21.3787,[32547120]=-1.38085,[32547840]=-29.6996,[32548131]=-13.2587,[32548228]=-0.340698,[32548273]=-146.248,[32548320]=-71.0698,[32548321]=-49.7682,[32548322]=-9.09375,[32548324]=-48.1107,[32548325]=-12.6551,[32548392]=-41.5475,[32548419]=-6.53155,[32548421]=-22.798,[32548440]=-47.4193,[32548465]=-17.5869,[32548513]=-19.683,[32548516]=-8.64302,[32548540]=-10.0686,[32548560]=-27.9102,[32552688]=-31.2348,[32552760]=-41.0176,[32552832]=-25.545,[32552834]=-14.1774,[32552928]=-92.2924,[32552929]=-3.75772,[32552977]=-77.0176,[32553024]=-71.8612,[32553026]=-2.55544,[32553027]=-1.99686,[32553072]=-41.314,[32553098]=-1.49227,[32553099]=-23.5155,[32553120]=-5.11822,[32553124]=-1.60192,[32570112]=-15.0809,[32570116]=-152.093,[32570210]=-3.42049,[32570211]=-27.8598,[32570329]=-30.8553,[32571264]=-221.251,[32571265]=-411.383,[32571266]=-294.63,[32571268]=-640.21,[32571269]=-278.011,[32571288]=-282.12,[32571315]=-12.5251,[32571339]=-86.9583,[32571360]=-67.5235,[32571361]=-136.915,[32571362]=-104.475,[32571363]=-771.65,[32571364]=-321.73,[32571365]=-128.338,[32571435]=-61.6251,[32571456]=-242.48,[32571457]=-373.243,[32571458]=-282.908,[32571459]=-266.089,[32571460]=-350.103,[32571461]=-496.811,[32571481]=-242.774,[32571552]=-76.4025,[32571553]=-203.073,[32571554]=-235.862,[32571556]=-355.783,[32571557]=-289.859,[32571576]=-32.7808,[32571579]=-40.8019,[32572512]=-172.827,[32572609]=-164.883,[32575873]=-1.94582,[32575874]=-48.3798,[32575875]=-62.3488,[32575923]=-21.3709,[32575947]=-12.9103,[32575968]=-7.04842,[32575971]=-61.9914,[32575973]=0.190057,[32575997]=-11.9331,[32576042]=-33.5029,[32576044]=-0.772069,[32576064]=-70.5615,[32576065]=-16.7674,[32576066]=-67.7318,[32576067]=-73.0534,[32576069]=-72.3988,[32576088]=-39.2021,[32576090]=-47.243,[32576115]=-0.874254,[32576138]=-95.5163,[32576140]=-39.9835,[32576160]=-98.468,[32576161]=-29.2033,[32576162]=-48.7872,[32576163]=-139.481,[32576165]=-90.9222,[32576184]=-44.9601,[32576185]=-3.98029,[32576235]=-5.10855,[32579621]=-19.674,[32580480]=-1.17353,[32580481]=-29.7521,[32580504]=-25.1523,[32580532]=-18.8771,[32580576]=-11.1173,[32580577]=-8.86955,[32580578]=-6.42768,[32580580]=-33.0435,[32580650]=-98.6522,[32580652]=-12.691,[32580672]=-45.3666,[32580673]=-78.6181,[32580675]=-55.8225,[32580676]=-13.7497,[32580677]=-9.06651,[32580696]=-63.8638,[32580697]=-14.6302,[32580768]=-77.5492,[32580769]=-1.86447,[32580770]=-49.0896,[32580771]=-1.01951,[32580772]=-55.6759,[32597760]=-32.9057,[32597762]=-43.8167,[32598913]=-291.728,[32598914]=-8.41746,[32598915]=-585.855,[32598916]=-46.4987,[32598988]=-153.673,[32599008]=-204.77,[32599009]=-88.5535,[32599012]=-416.353,[32599032]=-47.2902,[32599056]=-5.58341,[32599105]=-98.1428,[32599106]=-54.7404,[32599107]=-596.147,[32599108]=-556.585,[32599109]=-279.005,[32599128]=-19.2569,[32599200]=-186.095,[32599201]=-544.833,[32599202]=-202.531,[32599203]=-61.0173,[32599204]=-147.532,[32599205]=-157.795,[32599250]=-3.15969,[32599252]=-417.537,[32599272]=-204.771,[32602440]=-1.67992,[32602538]=-0.946737,[32603521]=-54.0841,[32603522]=-57.2988,[32603523]=-0.778027,[32603568]=-44.5525,[32603593]=-6.31314,[32603616]=-137.624,[32603617]=-11.995,[32603619]=-23.5737,[32603620]=-14.0443,[32603621]=-80.2969,[32603640]=-87.159,[32603690]=-2.42609,[32603691]=-2.94493,[32603712]=-28.7979,[32603713]=-10.9828,[32603714]=-77.0874,[32603715]=-13.6036,[32603716]=-16.0165,[32603736]=-16.8835,[32603808]=-36.2138,[32603809]=-25.5623,[32603810]=-12.962,[32603811]=-55.0821,[32603832]=-4.14269,[32603881]=-6.37924,[32603883]=-5.91524,[32608128]=-77.2419,[32608131]=-11.6013,[32608226]=-4.60073,[32608324]=0.779137,[32608325]=4.67607,[32608392]=-75.952,[32608419]=-11.3357,[32608421]=-0.306846,[32608443]=-13.7157,[32608464]=-0.977815,[32625025]=-131.65,[32625411]=-133.197,[32625432]=-141.761,[32625504]=-37.0917,[32625505]=-19.6336,[32625600]=-26.9762,[32625793]=-33.8294,[32625889]=-103.535,[32626080]=-40.0459,[32626133]=-32.0582,[32626177]=-63.1558,[32626178]=-69.1138,[32626204]=-417.514,[32626251]=-417.532,[32626272]=-32.1967,[32626275]=-194.1,[32626276]=-50.1461,[32626277]=-25.5468,[32626296]=-0.466218,[32626297]=-3.88827,[32626346]=-0.582656,[32626370]=-76.0951,[32626397]=-54.6636,[32626443]=-10.2644,[32626464]=-66.5116,[32626467]=-64.524,[32626468]=-82.6038,[32626488]=-130.324,[32626560]=-124.843,[32626561]=-7.05213,[32626563]=-65.7842,[32626565]=-441.146,[32626584]=-40.3524,[32626611]=-17.4528,[32626635]=-39.4873,[32626656]=-645.072,[32626657]=-36.4643,[32626659]=-187.957,[32626660]=-246.059,[32626661]=-310.551,[32626681]=-13.2467,[32626708]=-58.5704,[32626732]=-139.749,[32626752]=-20.6921,[32626753]=-309.299,[32626755]=-10.0751,[32626756]=-166.857,[32626757]=-618.988,[32626776]=-15.3849,[32626827]=-20.1596,[32626848]=-204.777,[32626849]=-166.15,[32626850]=-154.714,[32626851]=-34.2851,[32626852]=-132.749,[32626853]=-144.686,[32627904]=-129.202,[32629536]=-17.1803,[32629636]=-28.3277,[32629924]=-13.011,[32630019]=-71.9473,[32630307]=-6.24951,[32630497]=-32.7294,[32630592]=-8.05354,[32630593]=-1.16094,[32630785]=-21.337,[32630786]=-9.59685,[32630787]=-13.5345,[32630788]=-80.4473,[32630880]=-16.5298,[32630883]=-1.41249,[32630884]=-15.4733,[32630905]=-61.2225,[32630909]=-54.1316,[32630977]=-66.2227,[32630980]=-48.1921,[32630981]=-28.5922,[32631000]=-58.4369,[32631027]=-0.647765,[32631074]=-56.3458,[32631077]=-6.34529,[32631123]=-19.6518,[32631168]=-176.539,[32631169]=-32.2724,[32631170]=-88.3296,[32631171]=-29.7613,[32631172]=-77.1775,[32631173]=-47.2003,[32631242]=-2.54591,[32631244]=-4.60804,[32631265]=-141.701,[32631267]=-88.6921,[32631268]=-105.351,[32631312]=-29.4005,[32631315]=-29.8,[32631362]=-88.1451,[32631363]=-16.8339,[32631365]=-66.918,[32631389]=-36.3303,[32631411]=1.05296,[32631434]=-3.16811,[32631435]=-9.97607,[32631456]=-20.1332,[32631459]=-82.5729,[32631461]=-88.9283,[32631507]=-68.8787,[32631531]=-8.91752,[32634290]=-2.24636,[32635108]=-10.2312,[32635200]=-6.629,[32635202]=-0.308,[32635203]=-7.27119,[32635296]=-18.7475,[32635297]=-9.56394,[32635392]=-3.7475,[32635393]=-7.86069,[32635489]=-13.6583,[32635635]=-2.8218,[32635680]=-3.34422,[32635681]=-73.1413,[32635683]=-2.32651,[32635780]=-15.3559,[32635873]=-63.4881,[32635875]=0.51775,[32635968]=-15.9366,[32635969]=-50.4171,[32635971]=-51.5869,[32635973]=-2.89896,[32636020]=-28.29,[32636043]=-16.867,[32636067]=-1.0267,[32636068]=-2.53848,[32652864]=-38.4495,[32653344]=-49.96,[32653445]=-153.661,[32653464]=-44.6795,[32653465]=-204.756,[32653488]=-12.3607,[32653536]=-38.8977,[32653634]=-87.0446,[32653824]=-58.2693,[32653825]=-5.14319,[32653848]=-147.295,[32653849]=-556.344,[32653873]=-100.034,[32653896]=-16.8147,[32653968]=-79.3599,[32653969]=-88.8243,[32654017]=-216.82,[32654018]=-97.8651,[32654019]=-65.4314,[32654042]=-45.6553,[32654089]=-36.9808,[32654112]=-13.572,[32654113]=-0.756059,[32654116]=-203.508,[32654117]=-289.476,[32654160]=-232.383,[32654208]=-159.33,[32654209]=-24.3415,[32654210]=-775.964,[32654211]=-142.114,[32654212]=-235.591,[32654213]=-22.2782,[32654233]=-40.972,[32654236]=-17.2341,[32654258]=-116.38,[32654260]=-411.438,[32654284]=-112.453,[32654304]=-164.472,[32654305]=-634.58,[32654306]=-155.282,[32654307]=-15.2518,[32654309]=-91.6712,[32654328]=-43.9724,[32654333]=-158.944,[32654352]=-170.459,[32654353]=-16.1523,[32654376]=-101.174,[32654400]=-269.422,[32654402]=-181.197,[32654404]=-203.257,[32654405]=-11.7458,[32654424]=-6.75208,[32654448]=-23.7431,[32654449]=-197.933,[32654453]=-37.5896,[32654473]=-145.083,[32654477]=-59.8079,[32654497]=-4.05032,[32654498]=-136.43,[32654499]=-158.369,[32654500]=-159.841,[32654520]=-32.3183,[32654522]=-101.646,[32654569]=-19.0974,[32655552]=12.1817,[32657857]=-24.265,[32658075]=-3.23748,[32658434]=-14.9456,[32658480]=-2.20459,[32658505]=-11.877,[32658528]=-81.6513,[32658529]=-25.5258,[32658533]=-29.6291,[32658576]=-1.4668,[32658625]=-50.7452,[32658626]=-12.7859,[32658629]=-17.6293,[32658648]=-11.5186,[32658674]=-8.58566,[32658725]=-2.89622,[32658745]=-141.9,[32658768]=-48.3002,[32658769]=-23.3632,[32658771]=-9.8561,[32658816]=-98.5301,[32658817]=-51.4416,[32658818]=-31.5678,[32658819]=-9.88853,[32658841]=-42.9177,[32658912]=-31.2533,[32658913]=-18.6788,[32658915]=-20.8262,[32658916]=-22.2604,[32658917]=-22.6722,[32658939]=-29.7978,[32658961]=-145.995,[32659008]=-116.293,[32659009]=1.09978,[32659011]=-5.21127,[32659013]=-134.948,[32659032]=-130.361,[32659056]=-71.827,[32659060]=-44.7606,[32659083]=-11.3135,[32659104]=-76.1908,[32659105]=-140.596,[32659106]=-17.1223,[32659107]=-5.07848,[32659109]=-1.79578,[32659129]=-2.30734,[32659133]=-40.2795,[32659152]=-72.0718,[32659154]=-64.691,[32662227]=-8.49434,[32662848]=-85.6154,[32663041]=-107.656,[32663112]=-70.6773,[32663136]=-15.7548,[32663160]=-12.5414,[32663333]=-44.254,[32663424]=-13.5968,[32663426]=-88.2282,[32663427]=-8.42013,[32663449]=-16.8753,[32663472]=-150.242,[32663473]=-9.4741,[32663522]=-44.0293,[32663594]=-27.8855,[32663616]=-39.5602,[32663640]=-52.6187,[32663641]=-14.502,[32663645]=-58.3741,[32663664]=2.42452,[32663714]=-2.02908,[32663715]=-18.1739,[32663741]=2.00836,[32681856]=-36.4983,[32681931]=-30.9417,[32681953]=-12.8696,[32681955]=-3.41123,[32681956]=-3.06281,[32682003]=-0.961315,[32682148]=-2.40725,[32683200]=-93.1417,[32686515]=-15.8513,[32686656]=-8.6475,[32686752]=-12.4906,[32686753]=-4.61974,[32691192]=-20.9749,[32691264]=6.71352,[32691268]=-3.27842,[32709506]=-29.8667,[32709507]=-62.4934,[32709528]=-35.7125,[32709552]=-137.404,[32709576]=-22.5298,[32709605]=-1.51805,[32709672]=-106.429,[32709792]=-5.35916,[32709793]=-1.88568,[32709794]=-19.9782,[32709795]=-309.553,[32709868]=-76.4877,[32710896]=-213.735,[32710920]=-160.55,[32714212]=-12.641,[32714304]=-24.4311,[32714400]=-10.7837,[32714448]=-68.9828,[32718528]=-0.142026,[32718912]=-25.7341,[32736672]=-116.425,[32736770]=-63.8196,[32736772]=-11.9846,[32736773]=-325.599,[32736960]=-842.677,[32737056]=-77.659,[32737058]=-549.477,[32737152]=-41.1992,[32737248]=-160.637,[32737250]=-60.5167,[32737344]=-324.54,[32737445]=-3.1024,[32739915]=-37.5939,[32740992]=-4.25727,[32741377]=-54.7426,[32741472]=-10.4254,[32741473]=-35.9896,[32741569]=-34.3738,[32741665]=-131.369,[32741856]=-18.8674,[32741857]=1.17697,[32742050]=-51.9018,[32745888]=-42.9698,[32745989]=-10.3706,[32746058]=-26.8741,[32746081]=-54.3874,[32746085]=-5.81108,[32746272]=-25.9679,[32746274]=-5.49642,[32746560]=-4.33039,[32763480]=-142.236,[32764032]=-625.875,[32764033]=-88.8264,[32764320]=-67.0075,[32764416]=2.51624,[32764417]=-194.879,[32764418]=-547.883,[32764419]=-474.63,[32764420]=-333.811,[32764512]=-22.1862,[32764610]=-68.5913,[32764632]=-14.4862,[32764658]=-116.518,[32764704]=-60.6098,[32764706]=-163.298,[32764707]=-87.4758,[32764732]=-79.3478,[32764752]=-73.0442,[32764800]=-92.483,[32764801]=-43.2447,[32764802]=-34.5832,[32764824]=-136.955,[32764825]=-34.001,[32764852]=-356.475,[32764872]=-63.4298,[32764898]=-91.7234,[32764920]=-556.355,[32764944]=-33.6598,[32764948]=-176.812,[32764971]=-5.83821,[32764992]=-91.0955,[32764993]=-135.199,[32764994]=-40.3342,[32764995]=-77.7421,[32765069]=-32.7644,[32765089]=-101.78,[32765092]=-412.402,[32765112]=-135.489,[32768834]=-11.0681,[32769024]=-64.5849,[32769025]=-40.9932,[32769026]=-1.02509,[32769096]=-15.2533,[32769121]=-97.2878,[32769221]=-13.2568,[32769315]=-26.8982,[32769504]=-9.5642,[32769532]=-73.1171,[32769600]=-16.4628,[32769697]=-98.2526,[32769744]=-16.2194,[32773444]=-13.0925,[32773776]=-72.3256,[32773800]=-16.0142,[32773824]=-30.0586,[32773827]=-39.139,[32773872]=-19.2324,[32773896]=-132.47,[32774112]=-58.0232,[32774208]=-45.0524,[32846403]=-313.368,[32846593]=-712.979,[32846688]=-175.483,[32846689]=-34.265,[32846693]=-6.84486,[32846784]=-86.7143,[32846787]=-60.7904,[32846884]=-19.9482,[32846979]=-21.9222,[32847123]=-272.54,[32847243]=-3.64046,[32847364]=-48.5389,[32847552]=-23.4792,[32847576]=-49.1974,[32847744]=-16.5851,[32847747]=-184.339,[32847748]=-166.717,[32847749]=-254.12,[32847768]=-1.64902,[32847769]=-86.1742,[32847795]=-26.4416,[32847819]=-2.08707,[32847840]=-34.3476,[32847841]=-337.659,[32847842]=-22.3979,[32847843]=-94.5025,[32847845]=-105.978,[32847936]=-413.757,[32847938]=29.5584,[32847940]=-59.842,[32847960]=-107.079,[32847987]=-86.7084,[32848032]=-69.8711,[32848033]=-34.2298,[32848034]=-445.267,[32848036]=-454.33,[32848517]=-132.55,[32848896]=-20.4922,[32848992]=-0.13798,[32848996]=-48.7807,[32849163]=-174.053,[32851392]=-2.32284,[32851584]=-17.146,[32851586]=-10.1553,[32851973]=-10.1361,[32852088]=-63.9485,[32852235]=-12.6699,[32852259]=-36.5327,[32852261]=-0.734889,[32852352]=-26.8737,[32852353]=-77.997,[32852355]=-9.38266,[32852428]=-1.80798,[32852449]=-82.1786,[32852451]=-61.9367,[32852452]=-50.1544,[32852472]=-29.5583,[32852544]=-4.49999,[32852545]=-235.89,[32852547]=-5.83059,[32852548]=-33.2131,[32852568]=-134.409,[32852641]=-61.9313,[32852643]=-68.2079,[32852644]=-105.198,[32855520]=-6.56488,[32855714]=-19.374,[32855904]=-0.544974,[32856000]=-16.2439,[32856002]=-93.4657,[32856004]=-98.8655,[32856005]=-7.98158,[32856099]=-1.46277,[32856384]=-25.4631,[32856483]=-21.3382,[32856576]=-0.27398,[32856580]=-1.56119,[32856843]=-18.3494,[32856864]=-2.19988,[32856865]=-60.6708,[32856868]=-11.0846,[32856888]=-41.4663,[32856960]=-7.53229,[32856961]=-3.70899,[32856962]=-32.6715,[32856963]=-1.11593,[32856964]=0.396608,[32856965]=-70.259,[32856984]=-65.2411,[32856986]=-6.87338,[32857011]=-0.351352,[32857060]=-50.067,[32857061]=-36.1332,[32857105]=-80.0076,[32857153]=-13.1038,[32857156]=-1.03802,[32857248]=-59.504,[32857249]=-10.3258,[32857250]=-0.769982,[32857251]=-39.0617,[32857252]=-23.1652,[32857272]=-9.37958,[32857273]=-22.3242,[32857274]=-23.4735,[32857299]=-35.3306,[32874336]=-9.83885,[32874436]=-235.204,[32874480]=-8.08097,[32874528]=-949.996,[32875008]=-30.7038,[32875106]=-29.9814,[32875393]=-11.6571,[32875397]=-154.365,[32875416]=-128.276,[32875490]=-29.4445,[32875513]=-177.655,[32875585]=-200.951,[32875587]=-174.968,[32875608]=-90.5376,[32875609]=-33.9791,[32875611]=-13.685,[32875680]=-35.7752,[32875683]=-29.9037,[32875706]=-1.70085,[32875728]=-60.7261,[32875732]=-4.78974,[32878853]=-24.7189,[32878873]=-18.5762,[32879328]=-16.7801,[32879521]=-0.103086,[32879544]=-16.0324,[32879572]=-0.106597,[32880002]=-93.6663,[32880003]=-15.1948,[32880027]=-13.9673,[32880048]=-138.935,[32880049]=0.084512,[32880096]=-9.4314,[32880101]=-4.34339,[32880148]=-3.10987,[32880192]=-37.7425,[32880193]=-3.0699,[32880194]=-23.221,[32880220]=-4.44518,[32880288]=-22.505,[32880312]=-7.21352,[32883552]=-31.4515,[32883601]=-14.983,[32883603]=-0.438153,[32883625]=-54.1163,[32883772]=-10.7633,[32883817]=-18.0633,[32884133]=-0.395726,[32884320]=0.0731854,[32884513]=-9.43564,[32884560]=-83.8379,[32884610]=-5.52227,[32884611]=-3.72295,[32884612]=-0.234822,[32884704]=-14.8748,[32884709]=-11.3919,[32884800]=-14.2557,[32884803]=-31.2669,[32884805]=-3.01913,[32884824]=-0.216628,[32884825]=-16.616,[32884849]=-19.1695,[32884896]=-28.1119,[32884897]=-9.08106,[32884898]=-10.4334,[32884925]=-5.72142,[32884944]=-18.9471,[32884945]=-15.1346,[32884970]=-22.2135,[32901893]=-4.83308,[32901984]=-13.007,[32901985]=-61.0517,[32901987]=-19.5011,[32902080]=-146.309,[32902081]=-10.7311,[32903040]=-226.467,[32903041]=-14.2668,[32903042]=-348.332,[32903043]=-2.42003,[32903045]=-118.077,[32903115]=-181.283,[32903136]=-160.673,[32903139]=-277.763,[32903140]=-211.801,[32903141]=-7.68652,[32903160]=-10.4053,[32903187]=-236.667,[32903210]=-15.124,[32903211]=-13.5199,[32903212]=-7.01216,[32903232]=-1.32289,[32903233]=-407.399,[32903234]=-565.646,[32903235]=-805.191,[32903236]=-390.96,[32903237]=-721.134,[32903328]=-106.183,[32903330]=-61.6743,[32903331]=-287.629,[32903332]=-80.9276,[32903333]=-9.88625,[32903352]=-35.5904,[32903379]=-36.6513,[32904192]=-36.1527,[32904216]=-842.717,[32904288]=-922.893,[32904289]=-0.420627,[32904384]=-15.5406,[32904389]=-40.9396,[32904480]=-313.359,[32904532]=-417.53,[32906496]=-32.9056,[32907648]=-93.4822,[32907649]=-25.4581,[32907650]=-118.722,[32907651]=-51.3444,[32907724]=-46.4833,[32907744]=-48.8955,[32907745]=-9.80591,[32907747]=-109.088,[32907748]=-17.2252,[32907819]=-12.464,[32907840]=-17.2201,[32907842]=-138.873,[32907843]=-65.1152,[32907844]=-126.952,[32907889]=-122.271,[32907936]=-61.8174,[32907937]=-12.5825,[32907938]=-54.1979,[32908010]=-1.94052,[32908011]=-31.4302,[32908896]=-7.51348,[32911107]=-73.7021,[32911108]=-15.1573,[32911201]=-38.5043,[32911202]=-80.0455,[32911204]=-19.9779,[32911205]=-1.89113,[32911274]=-0.222148,[32911275]=-8.50514,[32911296]=-59.5181,[32911297]=-49.5627,[32911298]=-33.9035,[32911299]=-51.0282,[32911300]=-71.252,[32911301]=-54.4644,[32911394]=-18.8715,[32911776]=-26.3079,[32912160]=-15.6239,[32912256]=-65.1086,[32912257]=-12.7842,[32912258]=-86.3204,[32912260]=-3.05114,[32912261]=-2.48741,[32912353]=-53.3947,[32912354]=-4.86394,[32912357]=-33.4514,[32912377]=-84.8619,[32912403]=-65.7807,[32912427]=0.1932,[32912428]=-7.38246,[32912448]=-43.1341,[32912449]=-6.75246,[32912452]=-22.3008,[32912523]=-32.1187,[32912544]=-74.527,[32912545]=-89.9545,[32912546]=-75.7836,[32912547]=-42.749,[32912548]=-40.9005,[32912549]=-82.6846,[32912595]=-8.592,[32912618]=-9.80055,[32912619]=-0.447273,[32929536]=-75.8793,[32929539]=-80.4588,[32929636]=-139.617,[32929680]=-7.46172,[32929707]=-14.7523,[32929709]=-131.568,[32929728]=-59.2539,[32929800]=-35.3425,[32929824]=-1265.89,[32929827]=-11.2815,[32930688]=-10.2054,[32930689]=-190.493,[32930692]=-145.589,[32930693]=-117.478,[32930761]=-100.83,[32930784]=-76.471,[32930785]=-237.166,[32930786]=-13.7443,[32930787]=-278.185,[32930789]=-437.496,[32930856]=-27.0998,[32930881]=-182.738,[32930882]=-47.6189,[32930883]=-267.661,[32930953]=-105.047,[32930978]=-309.91,[32930979]=-54.0674,[32930980]=-21.635,[32930981]=-74.7586,[32931024]=-80.8281,[32931051]=-86.1277,[32931843]=-0.182876,[32931939]=-36.6302,[32932032]=-30.7469,[32932128]=-48.0774,[32932133]=-355.907,[32935296]=-10.6581,[32935298]=-50.8881,[32935299]=-43.8065,[32935301]=-94.0103,[32935344]=-184.927,[32935392]=-114.018,[32935393]=-46.6013,[32935416]=-26.1963,[32935421]=-29.6194,[32935465]=-61.3185,[32935488]=-83.29,[32935489]=-56.7921,[32935491]=-57.1944,[32935493]=-49.4968,[32935512]=-70.481,[32935513]=-39.7707,[32935536]=-4.41104,[32935562]=-32.5332,[32935585]=-1.49386,[32935586]=-85.5885,[32935587]=-50.8567,[32935588]=-123.171,[32935608]=-24.5393,[32935656]=-55.5036,[32938752]=-5.08455,[32938753]=-37.5717,[32938757]=-5.7357,[32938848]=-48.4537,[32938851]=-49.7455,[32938852]=-17.0728,[32938853]=-0.350854,[32939042]=-5.45106,[32939045]=-4.2104,[32939976]=-40.0793,[32940000]=-37.8464,[32940001]=-0.697398,[32940005]=-1.15518,[32940072]=-5.81269,[32940096]=-7.58344,[32940098]=-32.8677,[32940101]=-3.69648,[32940144]=-36.0665,[32940168]=-25.3076,[32940192]=-27.452,[32940197]=-7.58635,[32940264]=-0.399663,[32940265]=-98.529,[32956684]=-42.0286,[32957184]=-107.073,[32957235]=56.1499,[32957280]=-25.83,[32957376]=-74.2803,[32957472]=-14.9967,[32957477]=-96.2488,[32957572]=-18.1121,[32957665]=-16.528,[32957739]=-3.58931,[32957760]=-2.85928,[32957856]=-1.95191,[32957861]=0.141837,[32957953]=-347.343,[32957957]=-3.19794,[32958048]=-11.4129,[32958049]=-45.6214,[32958050]=-133.529,[32958051]=-27.5472,[32958099]=-36.6081,[32958145]=-51.6089,[32958241]=-147.776,[32958242]=-51.1432,[32958243]=-45.6557,[32958244]=-47.2178,[32958336]=-46.5005,[32958337]=-15.8906,[32958338]=-667.882,[32958339]=-3.18637,[32958360]=-29.9599,[32958434]=-54.0584,[32958435]=-243.398,[32958436]=-46.6197,[32958437]=-389.854,[32958456]=-5.52442,[32958507]=-32.0684,[32958528]=5.31744,[32958531]=-128.323,[32958532]=-46.81,[32958578]=12.3039,[32958579]=-16.7709,[32958624]=-65.2199,[32958625]=-59.1983,[32958629]=-130.505,[32958648]=-22.2213,[32958675]=-55.8073,[32958699]=-29.0375,[32959105]=-0.233899,[32959201]=-200.77,[32961602]=-41.4452,[32961987]=-3.05683,[32962368]=-22.1224,[32962369]=-19.6848,[32962584]=-98.9202,[32962635]=-12.3092,[32962657]=-17.0809,[32962752]=-0.92316,[32962755]=-0.721912,[32962852]=-118.346,[32962899]=-9.75561,[32962944]=-14.9266,[32962946]=-9.42241,[32962947]=-33.0539,[32962949]=-78.3056,[32962971]=-27.2969,[32962973]=-102.031,[32963040]=-67.0647,[32963041]=-10.2021,[32963042]=-77.2461,[32963043]=-10.7115,[32963064]=-103.711,[32963091]=-12.3832,[32963136]=-150.999,[32963137]=-41.416,[32963138]=-64.1019,[32963139]=-4.09656,[32963140]=-74.7485,[32963233]=-19.8941,[32963235]=-58.2325,[32963237]=-43.0085,[32963283]=-35.5949,[32964288]=-9.94481,[32966017]=-25.4781,[32966112]=-15.2053,[32966114]=-66.6306,[32966115]=-4.17272,[32966116]=-32.0742,[32966209]=-79.2086,[32966305]=-11.4372,[32966400]=-48.2775,[32966401]=-8.15536,[32966402]=-11.1682,[32966453]=-2.6735,[32966499]=-21.228,[32966592]=-97.5002,[32966593]=-32.2518,[32966594]=-72.54,[32966595]=-81.6175,[32966596]=-112.159,[32966597]=-48.7141,[32966784]=0.0516386,[32966788]=-8.71139,[32966789]=0.105847,[32966976]=-47.4354,[32967072]=-31.2739,[32967073]=-19.3563,[32967168]=-30.5337,[32967171]=-24.4571,[32967264]=0.426217,[32967265]=-51.4977,[32967269]=-13.5119,[32967290]=-1.34447,[32967315]=-35.671,[32967364]=-6.06547,[32967456]=-54.1072,[32967457]=-19.2401,[32967458]=-8.89765,[32967459]=-0.829063,[32967552]=-99.2834,[32967554]=-0.889312,[32967557]=-13.6319,[32967577]=-13.5217,[32967627]=-35.8324,[32967650]=-76.4637,[32967651]=-6.49412,[32967696]=-128.941,[32967699]=-1.00741,[32967744]=-96.0268,[32967745]=-94.2228,[32967746]=-70.173,[32967747]=-4.22158,[32967748]=-5.5605,[32967749]=-13.7084,[32967797]=-17.1752,[32967819]=-3.25555,[32967840]=-55.3101,[32967841]=-14.5578,[32967842]=-15.3523,[32967843]=-46.5625,[32967845]=-12.8355,[32967864]=-8.82916,[32967865]=-15.8834,[32967866]=-1.22116,[32967868]=-7.29571,[32984544]=-556.381,[32984837]=-8.2362,[32984928]=-252.831,[32985242]=-68.4821,[32985552]=-33.5263,[32985600]=-108.418,[32985652]=-232.471,[32985720]=-61.7278,[32985744]=-82.1631,[32985746]=-77.5519,[32985816]=-556.363,[32985817]=-41.6398,[32985888]=-33.7755,[32985890]=-9.15182,[32985940]=-474.65,[32985984]=-104.495,[32985987]=-219.288,[32985988]=-83.3762,[32986008]=-556.376,[32986012]=-7.3238,[32986032]=-101.191,[32986080]=-33.1958,[32986082]=-55.0871,[32986085]=-500.803,[32986128]=-9.63975,[32986129]=-36.5121,[32986130]=-51.5898,[32986177]=16.141,[32986178]=-80.4559,[32986180]=-199.998,[32986181]=-381.632,[32986272]=-395.671,[32986275]=-40.1182,[32986276]=-33.3427,[32986323]=-6.94624,[32987140]=-0.204748,[32989947]=-11.0448,[32990208]=-19.5771,[32990306]=-31.7287,[32990352]=-4.03883,[32990380]=-4.3257,[32990400]=-101.615,[32990401]=-3.73865,[32990448]=-26.356,[32990498]=-25.4862,[32990520]=-8.46106,[32990549]=-13.7107,[32990592]=-3.72754,[32990593]=-102.828,[32990596]=-12.2164,[32990641]=-143.666,[32990642]=-3.92367,[32990665]=-34.1538,[32990688]=-0.300016,[32990690]=-60.4826,[32990691]=-3.32512,[32990712]=-76.836,[32990736]=-27.9484,[32990737]=-49.5375,[32990738]=-20.9931,[32990784]=-103.001,[32990785]=-45.5474,[32990786]=-4.05355,[32990787]=-30.869,[32990788]=-7.93241,[32990834]=-129.728,[32990880]=-83.7699,[32990881]=-211.896,[32990884]=-18.8108,[32990905]=-55.585,[32990928]=-159.861,[32990929]=-51.9822,[32990930]=-18.3615,[32990952]=-55.851,[32990953]=2.76448,[32991936]=-7.491,[32992036]=-9.66527,[32993664]=-17.4363,[32993688]=-39.5476,[32993716]=-4.81369,[32993761]=-97.8273,[32993808]=-110.65,[32993811]=-12.6854,[32993977]=-14.2391,[32994024]=-5.89394,[32994048]=-31.459,[32994050]=-91.7283,[32994072]=-41.8217,[32994144]=-78.1066,[32994147]=-3.3092,[32994148]=-25.4216,[32994288]=-2.86491,[32994337]=-10.7566,[32994629]=-2.89391,[32994744]=-14.7342,[32994817]=-30.1516,[32994820]=-27.865,[32994912]=-3.2009,[32994939]=0.832691,[32994960]=-39.1674,[32995010]=-0.0759085,[32995060]=-9.55053,[32995083]=-4.58027,[32995104]=-1.98258,[32995200]=-0.551857,[32995201]=-2.34509,[32995203]=-48.5021,[32995204]=-51.1014,[32995248]=-14.959,[32995251]=-0.197278,[32995296]=-63.3916,[32995298]=-50.4475,[32995300]=-20.221,[32995393]=-91.4111,[32995421]=-120.787,[32995441]=-14.6705,[32995488]=-0.379346,[32995489]=-0.640232,[32995513]=-110.994,[32995514]=-18.4702,[32995536]=-139.709,[32995540]=-1.56704,[32995560]=-37.6554,[33013728]=-9.82514,[33013848]=-6.23507,[33013875]=-29.2276,[33018240]=-55.9289,[33018339]=-22.7259,[33018432]=-29.0933,[33018437]=-21.9086,[33022848]=-1.66952,[33022851]=-2.18611,[33022944]=-1.66207,[33023019]=-2.15614,[33041475]=-121.372,[33041568]=31.3322,[33045888]=-81.7657,[33045984]=-26.547,[33046009]=-68.5503,[33046085]=-127.902,[33050592]=-13.449,[33050593]=6.42622,[33050640]=-44.9035,[33050664]=-6.78093,[33050688]=0.556805,[33067200]=-36.7168,[33067685]=-26.5473,[33068256]=-204.612,[33068448]=-2.56246,[33068593]=-10.5016,[33068619]=-13.6191,[33068736]=-22.1108,[33068737]=-62.2811,[33069029]=-1.29302,[33069121]=-159.208,[33069125]=9.37392,[33072864]=-161.779,[33072964]=-10.4037,[33073056]=-33.7327,[33073345]=-126.137,[33073347]=-8.31638,[33073442]=-26.1691,[33073537]=-11.3482,[33073632]=-30.2494,[33073731]=-29.4442,[33073824]=-40.2499,[33076800]=-64.9424,[33077091]=-19.545,[33077760]=-81.0377,[33077763]=-39.1393,[33077856]=-25.0303,[33077952]=-10.7973,[33078048]=-17.496,[33078144]=-3.91846,[33078240]=-96.9273,[33078339]=-7.37189,[33078341]=-1.73043,[33095592]=-87.1864,[33095909]=-39.9914,[33096001]=-58.8092,[33096096]=-1174.9,[33096101]=-104.707,[33096193]=-38.6928,[33096197]=-0.670368,[33096288]=-204.779,[33096290]=-48.5181,[33096337]=-29.1618,[33096507]=-12.3568,[33096674]=-263.313,[33096770]=-95.8983,[33096792]=-10.1149,[33096793]=-29.8138,[33096816]=-87.1413,[33096865]=-22.4248,[33096866]=-362.799,[33096936]=-1.3218,[33100995]=-39.0819,[33100997]=-12.7129,[33101089]=-24.9646,[33101136]=-46.1642,[33101186]=-26.4814,[33101304]=-49.631,[33101328]=-3.32319,[33101450]=-0.0216336,[33105217]=-6.99971,[33105504]=-26.844,[33105557]=-1.91967,[33105601]=-81.3472,[33105605]=-14.7189,[33105624]=-18.0909,[33105792]=-111.752,[33105793]=-31.2741,[33105890]=-74.0785,[33105912]=-16.2351,[33105936]=-62.8033,[33105938]=-17.9468,[33105984]=-7.90663,[33106080]=-2.70271,[33106128]=-125.381,[33178944]=-31.9015,[33179040]=-52.4115,[33179137]=-77.5222,[33179138]=-198.404,[33179160]=-58.2865,[33179232]=-66.6279,[33179306]=-94.5874,[33179403]=-17.8496,[33179404]=-36.6335,[33179426]=-41.2082,[33179429]=-57.2443,[33179472]=-110.471,[33179498]=-37.0826,[33179499]=-358.595,[33179520]=-320.191,[33179571]=-68.5398,[33179616]=-394.422,[33179617]=-0.750541,[33179618]=-136.566,[33179640]=-96.9686,[33179667]=-23.2125,[33179712]=-26.7623,[33179713]=-53.3356,[33179736]=-435.44,[33179737]=-1265.89,[33179739]=-37.9093,[33179786]=-553.645,[33179808]=-535.14,[33179809]=-162.639,[33179810]=-74.4256,[33179857]=-6.73467,[33179859]=-20.9278,[33179883]=-401.706,[33183361]=-14.3547,[33183748]=-6.59671,[33183840]=-8.12499,[33183841]=-20.5165,[33183845]=-8.63351,[33183937]=-4.12112,[33184032]=-11.7246,[33184033]=-42.8493,[33184034]=-5.52395,[33184058]=-1.55321,[33184128]=-78.2264,[33184129]=-15.2289,[33184130]=-11.7495,[33184154]=-2.41951,[33184179]=-31.1655,[33184180]=-3.71529,[33184203]=-5.45128,[33184224]=-16.9308,[33184225]=-34.4098,[33184226]=-85.7103,[33184227]=-22.4045,[33184275]=-1.72714,[33184320]=-0.886634,[33184321]=-0.744728,[33184322]=-3.83904,[33184345]=-99.0812,[33184349]=-8.31954,[33184395]=-3.21252,[33184416]=-8.26984,[33184417]=-37.3477,[33184420]=-12.2124,[33184421]=-6.65915,[33184444]=-0.925614,[33184467]=-17.6414,[33187872]=-48.2813,[33188256]=-13.3369,[33188257]=-12.0851,[33188280]=-48.8834,[33188354]=-20.36,[33188403]=-14.8656,[33188427]=-0.281632,[33188449]=-4.73169,[33188451]=-4.98111,[33188544]=-30.8557,[33188620]=-6.72264,[33188737]=-6.34283,[33188739]=-25.053,[33188741]=-0.336367,[33188787]=-9.0275,[33188811]=-10.8054,[33188832]=-6.67033,[33188928]=-8.92076,[33189024]=-45.7785,[33189025]=-17.3896,[33189027]=-36.1644,[33189029]=-46.2163,[33206400]=-59.3871,[33206496]=-42.357,[33206976]=-39.8841,[33207072]=-2.40002,[33207169]=-132.991,[33207264]=-402.752,[33207360]=-3.96525,[33207361]=-611.794,[33207437]=-27.8364,[33207456]=-86.0438,[33210912]=-3.56951,[33211536]=-4.86498,[33211683]=-17.5104,[33211777]=-2.14144,[33211781]=-1.94632,[33211896]=-5.31689,[33211899]=-4.91164,[33211968]=-23.5229,[33211969]=-64.2073,[33212064]=-23.177,[33212065]=-3.27992,[33216288]=-11.8712,[33216579]=-4.81979,[33233280]=-80.0186,[33234816]=-13.7867,[33234818]=-31.2202,[33234840]=-23.5045,[33234912]=-22.4478,[33234914]=-115.446,[33234916]=-87.1463,[33234987]=-102.588,[33235008]=-208.194,[33235009]=-6.95245,[33235010]=-693.829,[33235011]=-18.1415,[33235012]=-2.42615,[33235083]=-48.7851,[33235104]=-124.444,[33235105]=-289.306,[33235106]=-364.031,[33235107]=-165.741,[33235108]=-139.305,[33235109]=-3.00444,[33238275]=-52.5477,[33238368]=-0.861757,[33238371]=-0.988087,[33238564]=-31.9857,[33239136]=-17.3425,[33239425]=-1.86626,[33239427]=-43.0096,[33239428]=-27.1132,[33239522]=-2.5145,[33239524]=-26.5814,[33239525]=-39.5273,[33239616]=-24.8456,[33239619]=-70.7967,[33239620]=-15.1841,[33239621]=-43.1567,[33239713]=-95.2167,[33239714]=-20.1518,[33239715]=-54.3202,[33239716]=-61.6348,[33239717]=-43.2756,[33242977]=-45.9048,[33243172]=-19.6691,[33244032]=-4.95558,[33244033]=-55.7918,[33244083]=-6.56567,[33244128]=-21.628,[33244132]=-6.34702,[33244224]=-11.684,[33244321]=-0.80882,[33244323]=-20.7122,[33262464]=-71.3241,[33262466]=-6.81572,[33262468]=-45.4349,[33262469]=-369.736,[33262561]=-126.935,[33262563]=-74.9269,[33262564]=-41.824,[33262585]=-168.58,[33262656]=-366.654,[33262657]=-53.1174,[33262659]=-949.996,[33262661]=-379.78,[33262753]=-107.61,[33267073]=-30.3998,[33267074]=-70.2384,[33267075]=-52.4099,[33267076]=-14.429,[33267077]=-41.4402,[33267170]=-22.7274,[33267173]=-5.33207,[33267266]=-28.5681,[33267267]=-0.638254,[33267269]=-41.3284,[33267360]=-47.7168,[33267361]=-39.9414,[33267362]=-21.2576,[33267432]=-22.0367,[33270624]=-61.0202,[33271680]=-6.20035,[33271681]=-28.7193,[33271685]=-8.15772,[33271704]=-38.1703,[33271728]=-8.78411,[33271872]=-32.6152,[33271876]=-14.0429,[33271968]=-13.7167,[33271969]=-1.08376,[33288576]=-60.1596,[33288866]=-93.0667,[33289348]=-15.9338,[33289419]=-842.664,[33289632]=-477.765,[33289707]=-67.4583,[33289728]=-1.83002,[33289729]=-34.5578,[33289731]=-26.0497,[33289756]=-480.714,[33289824]=-247.862,[33289825]=-23.2486,[33289826]=-19.6306,[33289877]=-14.8495,[33289925]=-23.629,[33289944]=-138.549,[33289945]=-50.4185,[33289971]=-24.0566,[33289995]=-56.766,[33289996]=-133.892,[33290016]=-31.867,[33290017]=-27.8529,[33290021]=-273.208,[33290041]=-422.763,[33290091]=-17.8272,[33290115]=-64.9804,[33290117]=-235.202,[33290163]=-16.6541,[33290209]=-274.153,[33290212]=-152.015,[33290213]=-695.344,[33290304]=-417.052,[33290305]=-3.19451,[33290355]=-45.5546,[33290400]=-275.105,[33290401]=-224.286,[33290402]=-300.294,[33290404]=-160.015,[33293088]=-22.7369,[33293664]=-1.15646,[33293856]=-40.0128,[33294048]=-1.77661,[33294147]=-6.07195,[33294244]=-26.0309,[33294337]=-4.86592,[33294432]=-21.9915,[33294483]=-47.1945,[33294507]=-6.16939,[33294531]=-4.58513,[33294624]=-22.1928,[33294625]=-1.19465,[33294628]=-8.3338,[33294629]=-8.29638,[33294648]=-23.406,[33294720]=-9.10727,[33294721]=-49.0691,[33294723]=-41.7623,[33294724]=-3.73046,[33294744]=-42.9443,[33294770]=-11.3139,[33294771]=-13.2041,[33294819]=-9.38348,[33294820]=-58.7114,[33294821]=-35.8069,[33294891]=-21.2662,[33294914]=-38.1942,[33294963]=-43.0626,[33295009]=-64.9778,[33295010]=-33.5353,[33295013]=-64.5113,[33295035]=-3.61371,[33295058]=-26.5545,[33298562]=-18.8191,[33298752]=-8.79596,[33298922]=-15.5771,[33298947]=-33.284,[33298948]=-14.2407,[33299040]=-2.57011,[33299136]=-42.9585,[33299232]=-16.1301,[33299333]=-8.71154,[33299448]=-24.4883,[33299520]=-3.53148,[33299524]=-11.8503,[33299573]=-8.47035,[33299618]=-15.002,[33299620]=-7.50984,[33299692]=-51.8565,[33317377]=-358.285,[33317425]=-115.332,[33317473]=-56.5465,[33317544]=-630.249,[33317573]=-87.505,[33317665]=-23.9898,[33317666]=-72.2378,[33317760]=-204.771,[33317761]=-386.973,[33317763]=-162.14,[33317784]=-129.434,[33317785]=-163.927,[33317786]=-5.10569,[33317856]=-78.975,[33317857]=-124.762,[33317858]=-38.55,[33317904]=-42.4376,[33317952]=-71.07,[33317953]=-36.2563,[33317954]=-49.0226,[33317955]=-43.5265,[33317976]=-210.316,[33317977]=-679.891,[33318048]=-556.376,[33318053]=-76.6543,[33318096]=-224.439,[33321216]=-39.5478,[33321264]=-29.7937,[33321605]=-4.15438,[33321889]=-12.9755,[33321989]=-14.0941,[33322010]=-91.6391,[33322080]=-86.6287,[33322106]=-3.29405,[33322152]=-52.2814,[33322176]=-22.5534,[33322177]=-31.0889,[33322178]=-6.73809,[33322224]=-56.3112,[33322272]=-4.17396,[33322274]=-21.4131,[33322296]=-29.4174,[33322370]=-8.69745,[33322392]=-38.9721,[33322560]=-20.1384,[33322562]=-53.8128,[33322563]=-42.3716,[33322586]=-40.5278,[33322608]=-25.5297,[33322656]=-20.4109,[33322657]=-7.15939,[33325344]=-11.2151,[33326596]=-11.1831,[33326785]=-68.9524,[33326929]=-15.6611,[33326976]=-11.9116,[33327168]=-18.6101,[33327169]=-6.38469,[33344931]=-24.5555,[33373157]=-1.16826,[33377760]=-16.6139,[33377952]=-39.0463,[33377957]=-51.8793,[33382464]=-25.3184,[33399936]=-640.521,[33399937]=-556.368,[33399938]=-21.1971,[33400032]=-66.7274,[33400323]=-50.3563,[33400417]=-186.095,[33400418]=-235.49,[33400512]=-104.076,[33400608]=-221.367,[33404640]=-62.739,[33405024]=-9.17427,[33405029]=-131.641,[33405194]=-2.47851,[33405216]=-32.2709,[33405408]=-61.0432,[33405410]=-70.3581,[33409898]=-40.6518,[33427872]=-32.3869,[33427876]=-18.4537,[33427877]=-43.1254,[33427969]=-368.277,[33428016]=-86.565,[33428165]=-161.514,[33428256]=-97.5518,[33428450]=-237.188,[33428544]=-182.687,[33428545]=-310.763,[33428640]=-1266.01,[33428641]=-3.39213,[33432576]=-1.31458,[33432577]=-140.045,[33432672]=-19.2319,[33432769]=-1.98075,[33432864]=-17.559,[33433056]=-27.9414,[33437448]=-61.796,[33509765]=-30.8345,[33510816]=-44.577,[33510820]=-8.41697,[33510938]=-3.21462,[33511107]=-160.725,[33511128]=-120.674,[33511155]=-17.6963,[33511200]=-18.1277,[33511201]=-62.8246,[33511202]=-83.2467,[33511297]=-426.16,[33511298]=-236.656,[33511299]=-36.4488,[33511300]=-103.532,[33511347]=-0.697986,[33511392]=-143.476,[33511394]=-19.5134,[33511395]=-88.9329,[33511416]=-13.6019,[33511488]=0.706817,[33511489]=-75.2269,[33511539]=-90.6235,[33511541]=-121.96,[33511584]=-39.6944,[33511585]=-132.525,[33511586]=-2.21997,[33511587]=-415.79,[33511588]=-17.9358,[33511635]=-64.9776,[33515236]=-1.24421,[33515328]=-14.799,[33515522]=-32.9017,[33515524]=-7.56014,[33515616]=-4.35446,[33515617]=-93.7746,[33515691]=-5.69876,[33515713]=-1.71116,[33515763]=-11.1332,[33515808]=-47.2794,[33515810]=-7.34806,[33515904]=-27.4464,[33515906]=-123.135,[33515909]=-7.55616,[33515928]=-70.2468,[33515955]=-13.8087,[33516000]=-19.4945,[33516002]=-37.451,[33516003]=-96.9287,[33516024]=-150.768,[33516051]=-3.29647,[33516096]=-35.2463,[33516097]=-3.13855,[33516195]=-51.3681,[33516196]=-44.7916,[33519074]=-7.91174,[33519120]=-45.752,[33519360]=-11.7516,[33519480]=-6.146,[33519648]=-27.1605,[33519960]=-0.555623,[33520081]=-3.26949,[33520083]=-8.55749,[33520131]=-4.88125,[33520179]=-3.25298,[33520204]=-1.82425,[33520228]=-4.89217,[33520298]=-1.28229,[33520299]=-7.29978,[33520320]=-55.3077,[33520416]=-41.4071,[33520418]=-4.05267,[33520420]=-30.6403,[33520421]=-3.07004,[33520491]=-2.53262,[33520512]=-0.364102,[33520513]=0.273869,[33520586]=-6.17157,[33520608]=-113.436,[33520609]=-23.2942,[33520610]=-3.43073,[33520637]=-121.737,[33520682]=-1.08537,[33520800]=-46.3139,[33520801]=-4.11243,[33520804]=-2.33275,[33520824]=-11.3662,[33520851]=-23.4836,[33538584]=-40.8821,[33538656]=-10.262,[33538753]=-23.9191,[33538848]=-102.544,[33538944]=-91.4022,[33538971]=-2.44123,[33539041]=-157.09,[33539042]=-47.1155,[33539304]=-21.3349,[33540288]=-23.0992,[33543841]=-1.15012,[33547105]=-7.08454,[33547129]=-40.7216,[33547392]=-9.62302,[33547968]=-8.02131,[33548160]=-42.9638,[33548161]=-42.6081,[33548162]=-12.4396,[33548355]=-6.098,[33565440]=-6.4024,[33565443]=-417.532,[33565636]=-55.8541,[33565779]=-72.3374,[33566595]=-185.471,[33566596]=-0.891272,[33566597]=-39.3581,[33566690]=-17.6147,[33566692]=-114.295,[33566693]=-131.261,[33566712]=-86.2299,[33566785]=-137.687,[33566788]=-100.154,[33566880]=-28.1554,[33566882]=-125.006,[33566884]=-83.2061,[33567744]=-27.2054,[33567936]=-20.6731,[33571200]=-12.4922,[33571201]=-13.338,[33571203]=-26.788,[33571296]=-14.6998,[33571299]=-4.7676,[33571300]=-23.5199,[33571394]=-88.1277,[33571492]=-64.1928,[33574658]=-15.5563,[33574752]=-22.0544,[33574753]=-38.7818,[33574754]=-16.1144,[33574755]=-39.2701,[33574756]=-7.41901,[33574757]=-30.536,[33574945]=-23.7645,[33574947]=-10.2222,[33575808]=-72.7543,[33575809]=-48.2078,[33575810]=-68.4262,[33575811]=-6.96574,[33575813]=-5.40728,[33575909]=-31.1195,[33576000]=-2.14612,[33576096]=-12.5666,[33576098]=-4.2278,[33576099]=-5.50334,[33576100]=-31.8164,[33593376]=-75.845,[33593377]=-8.49395,[33594240]=-201.85,[33594243]=-25.6707,[33594244]=-87.5285,[33594288]=-15.464,[33594340]=-174.281,[33594341]=-90.6541,[33594433]=-55.3565,[33594434]=-112.398,[33594436]=0.361276,[33594530]=-108.904,[33594531]=-13.3772,[33594576]=-136.507,[33595488]=-27.5135,[33598368]=-18.4917,[33598416]=-1.8367,[33598728]=-4.94378,[33598848]=-12.7753,[33598852]=-70.4841,[33598853]=-2.40675,[33598920]=-16.263,[33598944]=-4.14399,[33598948]=-5.484,[33599043]=-6.54994,[33599136]=-13.2462,[33599137]=-30.5686,[33599138]=-17.6151,[33599139]=-40.635,[33599141]=-3.88615,[33602304]=-88.2017,[33602305]=-14.8452,[33602306]=-41.4093,[33602307]=-30.8156,[33602308]=-37.3087,[33602499]=-31.5667,[33603456]=-9.5403,[33603457]=-86.6821,[33603460]=-54.2746,[33603461]=-52.6902,[33603553]=-3.00217,[33603648]=-0.769737,[33603649]=-24.7406,[33603651]=-16.7173,[33603722]=-1.93144,[33603744]=-28.2702,[33603748]=-17.3125,[33603749]=-15.8968,[33621408]=-21.8581,[33621409]=-11.1789,[33621555]=-23.9401,[33621600]=-70.0322,[33621602]=-43.4564,[33621605]=-31.3473,[33621696]=-22.5653,[33621697]=-77.0608,[33621725]=-92.8297,[33621771]=-7.8201,[33621792]=-55.8112,[33621795]=-6.34464,[33621888]=-233.223,[33621889]=-28.3102,[33621890]=-200.658,[33621893]=-77.8018,[33621937]=-29.803,[33621962]=-5.87546,[33621985]=-146.258,[33621986]=-152.223,[33621988]=-17.8584,[33622083]=-73.4035,[33622085]=-153.669,[33622131]=-11.4405,[33622180]=-40.4716,[33622181]=-556.387,[33625153]=-4.03507,[33625226]=-5.19912,[33625803]=-13.9541,[33625824]=-0.0360078,[33625827]=-0.962803,[33625899]=-0.0311741,[33626112]=-10.037,[33626209]=-29.369,[33626283]=-7.8353,[33626400]=-50.1031,[33626500]=-16.4202,[33626501]=-5.44542,[33626520]=-70.6708,[33626521]=-20.288,[33626592]=-1.61671,[33626594]=-21.3667,[33626595]=-22.7638,[33626736]=-14.5508,[33626740]=-8.69059,[33626786]=-54.0513,[33626808]=-41.7833,[33626835]=-2.62241,[33629281]=-7.223,[33629665]=-29.7527,[33629666]=-38.2974,[33629668]=-5.49901,[33629669]=-34.408,[33629954]=-15.444,[33630048]=-23.0972,[33630049]=-18.3717,[33630051]=-22.4034,[33630052]=-21.8902,[33630053]=-3.52912,[33630123]=-7.96013,[33630529]=-0.701535,[33630624]=-6.45007,[33630720]=-2.47002,[33630721]=-36.3482,[33630723]=-48.2834,[33630817]=-22.7027,[33630840]=-5.76202,[33630841]=-1.01624,[33630844]=-0.673661,[33630912]=0.0266699,[33630963]=-0.446143,[33631008]=-46.9816,[33631009]=-31.1923,[33631010]=-40.676,[33631104]=-1.87304,[33631128]=-9.95721,[33631152]=-94.2945,[33631157]=-4.87475,[33631178]=-4.50681,[33631179]=-75.5171,[33631202]=-27.0524,[33631205]=-15.6323,[33631251]=-3.38297,[33631253]=-0.874768,[33631392]=-45.1356,[33631393]=-15.1095,[33631394]=-22.9132,[33631443]=-23.1103,[33649154]=-309.67,[33649155]=-51.4627,[33649176]=-47.2419,[33649248]=-67.746,[33649273]=-2.92702,[33649347]=-12.7549,[33649392]=-17.9456,[33649537]=-44.5965,[33649538]=-111.956,[33649637]=-133.377,[33649680]=-107.349,[33649683]=-37.0477,[33649728]=-50.5844,[33649729]=0.510974,[33649825]=-1.93061,[33649827]=-18.4213,[33649849]=-18.3566,[33653761]=-40.0605,[33653857]=-9.09316,[33653928]=-12.0801,[33653954]=-104.906,[33654144]=-1.54801,[33654145]=-1.99017,[33654146]=-10.0316,[33654148]=-56.0061,[33654149]=-18.6523,[33654169]=-11.7774,[33654242]=-53.3548,[33654244]=-6.852,[33654245]=-1.14497,[33654339]=-41.3147,[33654433]=-47.0513,[33654457]=-137.81,[33657216]=-17.074,[33657312]=-4.95498,[33657504]=-7.74935,[33657602]=-16.4064,[33657603]=-16.3709,[33657604]=-21.4826,[33657624]=-75.7675,[33657625]=-62.6574,[33657696]=-17.8825,[33657697]=-29.5118,[33657698]=-68.9644,[33657699]=-26.8458,[33657700]=-43.3525,[33657701]=-14.4018,[33657792]=-41.9653,[33658276]=-2.39233,[33658296]=-3.14944,[33658560]=-12.6228,[33658562]=-61.8332,[33658752]=-8.63498,[33658753]=-7.49895,[33658754]=-86.8435,[33658755]=-38.2277,[33658756]=-1.88255,[33658776]=-44.9899,[33658800]=-66.1782,[33658801]=-107.93,[33658925]=-2.37296,[33658945]=-31.4533,[33658992]=-0.606796,[33659041]=-20.3064,[33659042]=-23.2759,[33659043]=-8.65343,[33659044]=-2.45735,[33704832]=-204.767,[33709440]=-28.5156,[33709540]=-16.061,[33709634]=-1.13128,[33709637]=-0.969196,[33732193]=-81.5285,[33732676]=-16.9604,[33736609]=-25.3394,[33736704]=-74.4023,[33736900]=-11.5436,[33736971]=-16.628,[33736995]=-19.0419,[33737088]=-32.6472,[33737380]=-14.3167,[33739872]=-9.52069,[33740641]=-64.9213,[33741312]=-63.0858,[33741792]=-48.6525,[33759001]=-556.368,[33759648]=-16.4298,[33759840]=-23.1965,[33759843]=-30.0355,[33759984]=-44.4926,[33760032]=-137.823,[33760036]=-1.49221,[33760128]=-9.24501,[33760320]=-556.368,[33760416]=-157.816,[33764448]=-48.102,[33764544]=-51.9268,[33764641]=-7.39927,[33765028]=-5.63127,[33769152]=-61.037,[33769344]=-41.2793,[33847680]=1.73023,[33855030]=0.268007,[33855363]=-43.4199,[33855746]=-18.0915,[33855748]=-94.7573,[33855749]=-19.3033,[33855800]=-52.506,[33856128]=-1.33651,[33856182]=-69.6786,[33856512]=-33.2463,[33856514]=-14.0816,[33856516]=-87.179,[33856560]=0.129741,[33856563]=-1.71589,[33856565]=1.2725,[33856566]=-13.1842,[33856896]=-190.136,[33856898]=-54.8984,[33856900]=-52.905,[33856901]=-3.04798,[33856944]=2.86787,[33856946]=-56.2145,[33856949]=-401.152,[33856950]=-143.547,[33856952]=-72.1336,[33857282]=1.71749,[33857664]=-26.6022,[33857667]=1.27206,[33858099]=-20.0218,[33859971]=-1.07817,[33860022]=-3.7652,[33860352]=-8.82434,[33860354]=-17.3806,[33860366]=-1.46979,[33860406]=-22.7743,[33860739]=-26.4034,[33860784]=-28.7336,[33860785]=-21.435,[33860787]=12.5047,[33860792]=-26.8403,[33861120]=-0.166157,[33861122]=-20.3446,[33861504]=-15.9652,[33861505]=-28.39,[33861508]=-28.8881,[33861512]=-45.9391,[33861516]=0.131027,[33861552]=11.8552,[33861553]=3.47977,[33861554]=0.800891,[33861555]=32.8464,[33861557]=3.73294,[33861579]=6.74958,[33861584]=-23.9245,[33861888]=0.934437,[33862323]=0.666086,[33865728]=-15.8091,[33865730]=-27.3694,[33865733]=-0.155553,[33865776]=-17.2976,[33866113]=-19.8358,[33866116]=-2.49669,[33866161]=1.0217,[33866163]=4.52857,[33866165]=0.0399669,[33866169]=-6.42416,[33883392]=-58.2113,[33883398]=3.18169,[33883777]=-3.85993,[33884160]=-5.10726,[33884177]=-4.3801,[33884549]=-19.1906,[33884550]=-39.4682,[33884551]=-367.571,[33884552]=-83.5933,[33884553]=-23.7419,[33884554]=2.87596,[33884557]=-11.203,[33884560]=-6.89661,[33885700]=0.927553,[33887622]=2.87743,[33888007]=-28.9054,[33888010]=1.61469,[33888462]=-10.5517,[33888779]=3.07164,[33888780]=0.0873095,[33888798]=3.68032,[33889153]=-6.31688,[33889161]=-31.8212,[33889164]=-26.2782,[33889187]=11.8832,[33889230]=-9.22645,[33890310]=-20.6646,[33893760]=-5.43831,[33893766]=-40.6107,[33893767]=-18.6003,[33893768]=-0.584397,[33893770]=-9.88431,[33893771]=1.21734,[33893772]=-5.80479,[33893790]=-17.8739,[33898373]=92.6726,[33902980]=82.5234,[33902981]=-8.23483,[33903050]=-10.4522,[33911042]=-69.3203,[33911043]=-35.3593,[33911116]=-76.5696,[33912192]=-48.442,[33912194]=-4.57153,[33912195]=-40.0932,[33912196]=-153.615,[33912197]=-126.602,[33912198]=-100.558,[33912200]=-163.543,[33912203]=-77.6037,[33912224]=-13.6159,[33912244]=13.6482,[33912245]=-23.6839,[33912246]=-22.5757,[33912249]=-399.283,[33912250]=-15.3504,[33912266]=9.06508,[33912267]=-3.43527,[33912273]=-22.5272,[33913346]=-361.483,[33913348]=-75.0466,[33913374]=-16.7237,[33913401]=-26.3635,[33913418]=-8.98642,[33915649]=-0.523574,[33915651]=-9.87694,[33915653]=-7.46648,[33915658]=-1.74588,[33915702]=-9.71624,[33915711]=-5.65787,[33916800]=-39.2822,[33916801]=-17.2026,[33916802]=-8.9887,[33916803]=-9.40265,[33916805]=-16.6618,[33916807]=-42.6604,[33916834]=1.98664,[33916851]=8.06839,[33916852]=41.5197,[33916853]=-31.1368,[33916854]=-102.939,[33916856]=-16.1132,[33916858]=-30.9868,[33916874]=-13.499,[33916881]=-49.2188,[33917952]=-12.6649,[33917954]=-17.1473,[33917958]=-0.0546236,[33917982]=-51.8193,[33918003]=-9.69862,[33921411]=-1.92896,[33921456]=-18.7035,[33921458]=-23.2267,[33921459]=-37.8088,[33921461]=-13.8565,[33921462]=-18.608,[33921465]=-56.1433,[33921483]=-19.8441,[33922560]=-0.0606468,[33922565]=-0.100664,[33922566]=-0.828714,[33922619]=-1.29901,[33938693]=-8.76857,[33938694]=-41.7903,[33939840]=-19.3343,[33939845]=-10.4528,[33939846]=-529.226,[33939847]=-219.279,[33939848]=-278.274,[33939850]=-1.35284,[33939852]=-13.6961,[33939854]=-7.39592,[33939870]=-152.033,[33939871]=4.40249,[33939875]=7.48779,[33939895]=-67.5821,[33940614]=-389.585,[33940998]=2.45506,[33941002]=4.33417,[33941046]=-1.22879,[33943297]=-0.307894,[33943303]=-25.3996,[33943308]=0.190428,[33944448]=-25.1684,[33944449]=0.183998,[33944453]=-0.297456,[33944454]=-14.3707,[33944455]=-32.1247,[33944456]=-8.55234,[33944457]=6.32464,[33944460]=-14.4676,[33944505]=-6.3035,[33944526]=0.295542,[33944528]=-76.8003,[33945600]=-0.0204776,[33945606]=-12.7693,[33949057]=-7.66228,[33949062]=-69.6051,[33949063]=-38.3407,[33949065]=0.342777,[33949067]=-28.1377,[33949070]=-9.96264,[33949072]=-4.1361,[33950214]=-29.3954,[33967488]=0.792139,[33967492]=4.0504,[33967512]=0.687325,[33967542]=1.29918,[33967545]=-18.0527,[33967550]=-2.68174,[33968314]=-292.368,[33970617]=-22.6972,[33971001]=-24.1015,[33972096]=21.0031,[33972120]=-1.60268,[33972153]=-31.0944,[33972864]=-33.7097,[33973305]=-18.4592,[33976017]=-34.9014,[33976704]=-24.4357,[33993996]=-17.3205,[33994368]=-1.4623,[33994440]=-3.35806,[33994752]=-5.06393,[33994753]=-4.4732,[33995139]=-2.299,[33995141]=-34.4512,[33995172]=-14.811,[33995208]=-10.6712,[33995214]=-30.6773,[33996288]=-0.317131,[33998208]=1.65026,[33998212]=9.00058,[33998592]=1.61714,[33998670]=-39.9334,[33999745]=-4.20418,[33999749]=4.31197,[33999820]=0.0123653,[33999821]=-5.29219,[34000128]=-0.108851,[34003272]=-3.88479,[34003992]=-1.78091,[34004356]=-1.8741,[34004379]=-0.278929,[34008963]=40.4648,[34022784]=-20.2907,[34022787]=2.62147,[34022789]=27.0262,[34022847]=-3.92256,[34023940]=0.576899,[34026240]=10.1695,[34026241]=4.60286,[34026245]=2.55142,[34026291]=3.55316,[34027394]=14.3728,[34027396]=0.045761,[34027443]=9.85112,[34027468]=1.9967,[34032000]=-0.13315,[34032004]=-1.29907,[34032052]=-1.23997,[34049309]=6.2659,[34049332]=-2.51443,[34049355]=-7.23403,[34050432]=28.9902,[34050433]=64.7495,[34050434]=-5.32482,[34050435]=-7.60053,[34050456]=0.964946,[34050480]=-55.9763,[34050482]=-9.62727,[34050483]=-3.14495,[34050485]=-1.39897,[34050504]=-39.8025,[34050505]=-3.27366,[34051584]=3.26248,[34051585]=0.468939,[34051589]=-82.5224,[34051632]=-111.996,[34051633]=-1.83182,[34051635]=-151.277,[34053504]=0.768606,[34053888]=2.61926,[34053889]=15.226,[34053938]=-2.53712,[34055040]=0.865775,[34055041]=18.0958,[34055042]=-1.36846,[34055043]=10.4309,[34055044]=2.4487,[34055045]=-9.93528,[34055065]=2.16029,[34055089]=20.3842,[34055090]=-1.59413,[34055112]=19.6749,[34056192]=2.31507,[34059653]=0.905646,[34059674]=-0.103292,[34059696]=2.45017,[34059724]=-2.53028,[34064258]=-2.12498,[34068480]=-4.74617,[34068484]=-6.2514,[34068867]=-0.357735,[34077771]=-1.15283,[34078080]=0.949942,[34078084]=26.1749,[34081536]=9.39942,[34081593]=-7.52935,[34082689]=30.3078,[34082690]=0.612852,[34082691]=15.8187,[34082693]=2.65964,[34082763]=8.2786,[34083459]=-0.13732,[34104192]=-6.27025,[34104579]=-4.76032,[34104581]=-0.371662,[34105345]=37.85,[34105346]=0.122342,[34105349]=-1.95903,[34105728]=-39.9362,[34105729]=-1.78063,[34105733]=-33.367,[34106112]=-60.2592,[34106880]=-192.824,[34106881]=0.819365,[34109568]=-6.34182,[34109952]=24.9392,[34109956]=-0.0675857,[34110337]=5.39317,[34110340]=-2.24947,[34111490]=-5.16149,[34114944]=-3.30856,[34114947]=-3.06175,[34173696]=-4.16347,[34173701]=-5.47479,[34174848]=22.4098,[34179461]=36.9641,[34186809]=-163.996,[34187138]=-136.042,[34187140]=0.204266,[34187187]=6.53575,[34187523]=4.996,[34187524]=-102.125,[34187955]=3.68015,[34187958]=0.0608642,[34188288]=-312.547,[34188290]=19.759,[34188291]=1.17003,[34188292]=-6.38244,[34188293]=-60.9685,[34188338]=-48.686,[34188339]=2.57561,[34188344]=-14.2689,[34188345]=-21.24,[34188346]=-38.4896,[34188672]=-103.176,[34188675]=-207.743,[34188676]=-28.0358,[34188677]=-79.5248,[34188678]=-163.317,[34188680]=-0.609566,[34188681]=-42.6271,[34188698]=-11.3035,[34188720]=-38.4486,[34188722]=-92.9359,[34188723]=14.5933,[34188724]=5.30269,[34188725]=1.06152,[34188726]=-249.203,[34188728]=-27.4121,[34188729]=-15.165,[34188731]=-42.3022,[34188746]=-55.3668,[34189443]=-10.3943,[34189491]=7.2811,[34189829]=0.0934077,[34189848]=9.49635,[34189851]=5.56876,[34189875]=-2.62474,[34189881]=-0.118035,[34191360]=-8.98453,[34191409]=-20.0886,[34191744]=-5.8216,[34191748]=13.2205,[34191819]=-7.4375,[34192128]=9.81727,[34192129]=-44.6775,[34192131]=-0.55449,[34192152]=5.99614,[34192180]=12.4484,[34192184]=2.43499,[34192185]=-26.9445,[34192512]=-13.4933,[34192515]=-34.2216,[34192565]=0.860971,[34192587]=1.09739,[34192896]=-3.36993,[34192900]=-10.1799,[34192901]=-35.888,[34192947]=-5.91894,[34192953]=-4.80211,[34192955]=-13.0242,[34192972]=4.75375,[34193280]=-23.7397,[34193281]=-31.8979,[34193282]=-43.4563,[34193283]=-14.7401,[34193284]=0.208519,[34193285]=-41.2451,[34193287]=-34.217,[34193296]=-7.69377,[34193308]=0.837264,[34193328]=-67.4313,[34193329]=-39.7542,[34193330]=16.0242,[34193331]=8.82901,[34193332]=-16.8411,[34193333]=-19.9595,[34193335]=-63.6552,[34193337]=-36.6095,[34193343]=-6.10486,[34193355]=7.07396,[34194483]=-19.7456,[34194490]=-30.2207,[34194507]=0.458694,[34197504]=1.83391,[34197508]=-17.2529,[34197555]=-8.44671,[34197889]=-31.0912,[34197890]=-53.6707,[34197891]=-19.3138,[34197892]=-23.3715,[34197893]=-13.312,[34197942]=-39.9697,[34197945]=-14.9187,[34197963]=0.662052,[34214801]=-7.2959,[34215942]=-50.0215,[34216331]=-33.1913,[34216402]=1.9476,[34217472]=-271.306,[34217476]=-7.5504,[34217478]=-8.1606,[34217480]=-1.56353,[34217484]=-5.72084,[34219782]=0.517793,[34219811]=-6.51503,[34219830]=-71.3763,[34220932]=-11.2818,[34220933]=-2.74801,[34220934]=-83.3126,[34220935]=-39.8007,[34220936]=-1.10975,[34220938]=4.72082,[34220939]=-12.8975,[34220940]=-4.77902,[34220983]=-20.3453,[34221006]=5.72398,[34221318]=-31.4503,[34222086]=-11.5415,[34225158]=-13.0993,[34226304]=-0.131178,[34228995]=2.41956,[34230144]=18.7762,[34230148]=12.1875,[34230149]=34.1925,[34231296]=17.2293,[34231298]=5.55718,[34233600]=51.5302,[34233604]=26.0991,[34234753]=139.749,[34242866]=-35.8159,[34242870]=-69.7152,[34242875]=-61.7428,[34243968]=-264.003,[34243971]=-73.8653,[34243972]=-160.528,[34243973]=-107.383,[34243977]=0.461051,[34243984]=-3.42268,[34244000]=-3.13009,[34244016]=-707.557,[34244018]=-175.092,[34244019]=-21.8105,[34244020]=-276.719,[34244021]=-257.886,[34244026]=-5.71137,[34244027]=-158.664,[34244042]=-634.696,[34244043]=-90.3065,[34244044]=16.9348,[34244055]=-2.70201,[34245120]=-44.9619,[34245125]=-4.61759,[34245126]=-9.51243,[34245172]=-12.0992,[34245178]=-31.1652,[34247425]=2.19709,[34247426]=-54.5812,[34247427]=-16.3475,[34247429]=0.841273,[34247430]=-3.47559,[34247475]=10.5233,[34247477]=3.60544,[34247480]=-17.3465,[34247481]=-57.2609,[34247487]=-3.71983,[34248192]=0.528021,[34248576]=-28.4148,[34248577]=-40.2701,[34248578]=-29.0843,[34248580]=-49.7648,[34248581]=-4.43807,[34248583]=-20.4038,[34248584]=-20.8095,[34248588]=0.552907,[34248592]=1.47584,[34248600]=-15.4539,[34248610]=-20.0799,[34248624]=-15.1948,[34248625]=-10.871,[34248628]=8.38137,[34248630]=-154.09,[34248631]=-76.4089,[34248632]=-47.1929,[34248650]=-72.551,[34249728]=-38.2028,[34249732]=-37.4249,[34249734]=-21.6433,[34249776]=-22.7032,[34249781]=-55.6915,[34249784]=1.80996,[34252060]=-0.623573,[34253184]=-17.3416,[34253186]=-23.6949,[34253187]=-26.6974,[34253219]=-32.88,[34253233]=-54.1998,[34253234]=-24.2808,[34253236]=0.680729,[34253238]=-145.615,[34253239]=-84.1759,[34253240]=-36.1828,[34253241]=-70.6797,[34253242]=-72.469,[34253243]=-74.7528,[34253259]=0.865277,[34270465]=-26.6316,[34270468]=-2.55204,[34270472]=5.04908,[34270475]=-37.0783,[34270476]=-36.3144,[34270477]=-1.97049,[34271616]=-146.653,[34271618]=-53.3439,[34271621]=-44.526,[34271623]=-77.0469,[34271625]=-40.8946,[34271626]=-1.47208,[34271627]=-292.343,[34271649]=-48.9846,[34271650]=-219.367,[34271670]=0.607131,[34271673]=-143.005,[34271694]=-495.886,[34272776]=3.96557,[34275073]=0.730416,[34275076]=-0.853852,[34275082]=-10.8578,[34275846]=-57.4058,[34276224]=-26.0322,[34276225]=0.49003,[34276226]=-12.918,[34276228]=-33.6775,[34276230]=-111.128,[34276233]=-32.531,[34276234]=-8.0168,[34276241]=-2.11752,[34276259]=2.17772,[34277376]=-7.84049,[34277383]=-53.5074,[34277386]=-2.61816,[34277388]=-13.1759,[34277406]=-42.5429,[34279682]=-6.72745,[34279692]=-5.10336,[34280832]=-6.06607,[34280833]=-7.97949,[34280838]=-10.0387,[34280839]=-8.26826,[34280888]=-0.469553,[34280890]=-4.9429,[34284288]=1.83614,[34285440]=47.1148,[34285442]=17.9739,[34286592]=29.06,[34288896]=11.9456,[34290048]=70.3404,[34297401]=-81.099,[34298112]=16.042,[34298169]=0.630744,[34298880]=2.01263,[34298939]=-19.0707,[34299267]=3.4993,[34299268]=16.6209,[34299269]=3.93809,[34299288]=-56.7947,[34299290]=-42.5581,[34299320]=-69.4012,[34299321]=-29.9494,[34299323]=-29.8726,[34299327]=-9.2276,[34299339]=7.83055,[34300443]=0.711349,[34302337]=1.01972,[34302394]=-2.88074,[34302771]=6.9001,[34302777]=-6.00061,[34303161]=0.401592,[34303546]=-49.5165,[34303926]=-4.06225,[34303931]=-65.5232,[34303948]=18.7504,[34303953]=-1.99066,[34303954]=-4.58588,[34308561]=-4.13382,[34325381]=0.506631,[34325760]=-1.35809,[34325761]=17.7648,[34325765]=-0.532768,[34325772]=-43.7325,[34325808]=-20.52,[34325832]=1.30744,[34325835]=-17.1401,[34326918]=-344.679,[34326943]=-27.6745,[34326945]=3.84438,[34326984]=1.79431,[34328065]=16.0674,[34329600]=2.50649,[34330014]=-15.5837,[34330063]=-30.4306,[34330368]=2.15483,[34330397]=1.44347,[34330752]=-9.49271,[34331193]=2.87489,[34331521]=52.3051,[34331522]=-7.71987,[34331524]=0.379674,[34331525]=13.2368,[34331527]=2.59263,[34331529]=-12.658,[34331568]=11.689,[34335000]=-0.934626,[34335432]=8.35058,[34339586]=-3.31789,[34339587]=-3.64655,[34340736]=-18.4973,[34340738]=-54.9438,[34340739]=8.51343,[34340740]=7.75571,[34340741]=12.9146,[34341888]=50.6634,[34341890]=25.6969,[34341892]=17.2621,[34341893]=8.77512,[34344192]=48.645,[34344193]=74.2851,[34344195]=6.5651,[34344197]=21.3457,[34345345]=169.996,[34345346]=142.356,[34345368]=3.13027,[34345370]=26.6576,[34345393]=1.24003,[34354562]=15.5897,[34354563]=-9.07392,[34354636]=1.16744,[34355787]=0.144201,[34358066]=-0.334574,[34358068]=3.46108,[34358079]=-2.00428,[34359168]=21.0487,[34359169]=66.2814,[34359171]=-4.63623,[34359172]=6.93919,[34359173]=12.1751,[34359216]=3.32027,[34359217]=-2.88971,[34359219]=-5.8972,[34359243]=14.7741,[34363776]=2.4667,[34381056]=-18.9781,[34381080]=1.63956,[34381104]=11.2775,[34381107]=-0.334512,[34381109]=-3.20296,[34381128]=-53.026,[34381132]=-31.7559,[34382208]=2.53506,[34382211]=-12.1962,[34382213]=56.9311,[34382256]=-24.114,[34382259]=0.953065,[34382281]=16.1132,[34382283]=-6.40442,[34383360]=16.6238,[34383363]=-4.34809,[34385664]=11.6729,[34385665]=34.322,[34385667]=2.36446,[34385668]=0.889328,[34385717]=7.141,[34386817]=89.6576,[34386819]=-5.23977,[34386821]=4.77764,[34386864]=4.73918,[34386865]=7.35344,[34386868]=1.19957,[34386869]=36.3778,[34386889]=50.1996,[34390324]=-1.17148,[34391424]=-4.82998,[34391426]=3.06042,[34391429]=2.10848,[34391448]=-1.31296,[34391472]=5.09648,[34391474]=0.32007,[34391497]=-3.48171,[34394880]=1.32089,[34396032]=36.5767,[34396034]=-20.8737,[34396035]=-5.05079,[34397184]=22.4073,[34399488]=36.4218,[34400645]=55.1423,[34408325]=0.336148,[34409472]=2.13673,[34409475]=-5.21572,[34409856]=-12.1403,[34409858]=-2.0688,[34409860]=-4.22605,[34409930]=-1.83615,[34411008]=12.3617,[34412932]=1.39397,[34413313]=12.9903,[34413363]=1.38504,[34414080]=8.83144,[34414464]=34.8766,[34414467]=2.36136,[34414469]=43.5279,[34414488]=3.31148,[34417921]=-0.756913,[34435968]=-4.41692,[34436352]=-9.45159,[34436353]=-11.0505,[34437120]=-31.8616,[34437122]=-7.33363,[34437504]=-15.7504,[34437506]=-37.9754,[34437507]=-4.06239,[34437509]=1.33165,[34438661]=0.258762,[34438681]=0.406954,[34440960]=-2.02506,[34440963]=-2.65565,[34440964]=-1.72577,[34440965]=1.05921,[34441728]=29.5304,[34441729]=28.0833,[34442112]=3.71052,[34445568]=-2.97047,[34446336]=0.35419,[34446338]=-4.0133,[34519297]=-14.5393,[34519680]=-1.67534,[34520448]=-6.7505,[34520452]=-10.9421,[34520453]=-9.67687,[34520454]=-80.2896,[34520482]=-11.041,[34520504]=-27.9001,[34520505]=-4.58751,[34520506]=-29.0082,[34520522]=-28.9002,[34523531]=-8.91215,[34524672]=0.140114,[34524676]=-30.1874,[34524729]=-3.61627,[34525057]=-63.4132,[34525058]=-7.8125,[34525063]=-11.1826,[34525110]=-15.7686,[34525112]=-10.0316,[34525113]=-44.9711,[34525131]=-1.56665,[34526262]=0.980519,[34529718]=-13.1115,[34529720]=-7.09263,[34529721]=-2.17629,[34529722]=-8.36545,[34529738]=-2.8717,[34529739]=-13.1681,[34546950]=3.80526,[34546953]=1.26627,[34547712]=-2.53678,[34547717]=-9.11743,[34548102]=-48.3192,[34548104]=-5.51249,[34548105]=1.75019,[34548107]=2.59261,[34548109]=-7.89857,[34548174]=35.2197,[34548182]=-19.0858,[34551990]=1.72868,[34552328]=-17.284,[34552329]=-12.9774,[34552704]=-5.22411,[34552710]=-36.2653,[34552712]=-109.366,[34552713]=2.78847,[34552734]=-46.7087,[34556930]=-9.31198,[34556958]=-14.0686,[34557319]=-11.2446,[34557322]=0.309655,[34561922]=1.20978,[34574595]=-25.6528,[34574646]=-22.3078,[34574650]=-14.1237,[34575031]=-97.2527,[34575744]=-178.544,[34575745]=-155.014,[34575752]=-62.6573,[34575753]=-96.3185,[34575755]=1.46085,[34575775]=-214.972,[34575799]=-8.66057,[34575803]=-94.015,[34576902]=-6.08002,[34576904]=-298.524,[34576951]=-92.5021,[34579200]=-17.52,[34579206]=-20.2408,[34579209]=1.82584,[34579210]=-11.8366,[34580359]=-11.959,[34580360]=-53.1313,[34580363]=-8.4461,[34580410]=-62.0744,[34584968]=-31.2327,[34584971]=-23.2172,[34585014]=-13.3217,[34585015]=-30.8203,[34585016]=-12.3601,[34585018]=-22.5993,[34602244]=-10.9647,[34602246]=-24.9075,[34603399]=-277.095,[34603400]=-216.857,[34603403]=-12.4388,[34603407]=-10.4944,[34603422]=-87.4352,[34603423]=-57.1349,[34603446]=-385.569,[34603447]=-14.9271,[34603450]=-20.7152,[34603471]=-52.2351,[34603472]=-36.0354,[34604551]=-0.078881,[34604574]=1.39592,[34604623]=-556.379,[34606848]=-7.08944,[34606878]=-27.508,[34606907]=2.77899,[34608008]=-24.8204,[34608009]=-4.57434,[34608031]=-7.00948,[34608034]=-26.1685,[34608058]=18.0742,[34612638]=-39.4319,[34612640]=-74.3652,[34612641]=-11.0632,[34617216]=2.06971,[34629942]=-34.1151,[34631047]=1.44618,[34631072]=-20.9441,[34631097]=-14.3647,[34631883]=-45.293,[34634954]=-9.35825,[34635321]=-29.5221,[34635705]=-37.2087,[34635709]=-15.978,[34639878]=-16.1242,[34657184]=1.71071,[34657595]=-291.129,[34657936]=-2.95182,[34658689]=51.5847,[34658699]=-123.596,[34658719]=-389.559,[34663297]=32.0229,[34663298]=-0.536083,[34663306]=4.89821,[34663369]=7.93435,[34663680]=-0.0709066,[34664118]=-40.2032,[34664452]=-2.27769,[34667522]=-5.13285,[34667910]=-156.534,[34667911]=-73.9446,[34667976]=-1.59326,[34676356]=-10.9312,[34677123]=-2.76938,[34713989]=-7.92975,[34717441]=11.7167,[34719744]=2.72929,[34719748]=-3.9284,[34723200]=-3.7827,[34727808]=-1.3661,[34731648]=-8.25751,[34732037]=9.43734,[34732420]=-3.61678,[34741248]=5.32962,[34741250]=0.678289,[34742400]=-35.3487,[34744326]=-2.66344,[34746624]=1.28161,[34750088]=-22.92,[34768896]=12.5504,[34768897]=22.1574,[34768898]=-1.20397,[34768900]=-2.27045,[34768901]=0.625756,[34773125]=-0.0219427,[34773507]=-5.44156,[34774656]=-2.96148,[34778112]=-3.90691,[34778497]=-1.46182,[34841856]=21.9879,[34843008]=108.822,[34843010]=7.33931,[34850688]=-12.6561,[34851456]=-73.026,[34851480]=4.83156,[34851840]=-176.807,[34851841]=-18.8459,[34851846]=-6.36679,[34852224]=-109.24,[34852225]=-113.031,[34852226]=-0.871975,[34852227]=-57.8801,[34852228]=-47.2322,[34852230]=-313.629,[34852232]=-25.868,[34852233]=3.38304,[34852278]=-23.0733,[34852281]=-183.339,[34852608]=-33.5409,[34852684]=-17.6426,[34853376]=-67.0186,[34853431]=0.671222,[34855683]=-4.12388,[34855684]=-1.08946,[34855685]=1.52976,[34856122]=-22.1011,[34856448]=-10.3275,[34856451]=-14.9619,[34856454]=-16.3906,[34856457]=-7.97278,[34856501]=13.4642,[34856502]=-65.92,[34856834]=1.88584,[34856835]=-12.8484,[34856836]=-9.46442,[34856838]=-93.4877,[34856889]=-13.102,[34861067]=-4.2618,[34861107]=-4.92677,[34861440]=-10.0511,[34879496]=-52.4965,[34879878]=-21.416,[34879880]=-311.007,[34879881]=-28.0785,[34879884]=-10.9814,[34879903]=-55.0292,[34879927]=-27.0936,[34879951]=-0.215131,[34881031]=-54.6268,[34882947]=-2.89244,[34882954]=2.16487,[34883001]=-11.4068,[34883792]=-13.9889,[34884484]=2.16453,[34884486]=-47.1122,[34884488]=-91.7494,[34884491]=-12.1145,[34884493]=-13.2822,[34884512]=-35.4945,[34884534]=15.0012,[34885639]=-2.02009,[34888716]=-5.88581,[34889095]=-45.776,[34889098]=-10.6116,[34889101]=-0.943539,[34893700]=38.5382,[34906368]=-38.9775,[34906370]=-8.3594,[34906377]=-164.737,[34906378]=-29.657,[34907521]=-20.849,[34907526]=-592.851,[34907528]=-55.6957,[34907530]=-22.4695,[34907544]=0.846454,[34907550]=-125.226,[34908683]=-123.21,[34910978]=-10.453,[34911029]=-26.6993,[34911033]=-12.362,[34911417]=0.592674,[34912128]=-68.1939,[34912134]=-172.955,[34912135]=-56.6359,[34912182]=-62.507,[34916736]=-6.36142,[34934024]=-406.47,[34934025]=6.11992,[34934026]=2.88457,[34935169]=-387.975,[34935174]=-39.9149,[34935179]=-25.9401,[34935200]=-25.8335,[34935202]=-23.2459,[34935203]=-3.3197,[34935223]=-52.5279,[34935226]=-4.31848,[34936328]=0.072133,[34938629]=-7.89867,[34938635]=0.60609,[34938637]=-5.98215,[34938654]=4.93775,[34939401]=4.96876,[34939783]=-62.5827,[34939785]=-34.1974,[34939787]=-4.95782,[34939806]=-16.2836,[34939830]=-27.2789,[34939831]=-55.8652,[34944390]=-15.9531,[34944393]=-13.4667,[34944395]=1.28813,[34948993]=6.47218,[34948994]=-7.09363,[34950144]=20.413,[34952448]=28.0895,[34960905]=0.151143,[34961727]=-9.55173,[34962105]=-11.164,[34962816]=-2.62374,[34962822]=-11.8884,[34962872]=2.09274,[34962876]=34.116,[34964025]=-218.682,[34965561]=-40.1435,[34966278]=-3.24158,[34967424]=33.8918,[34967426]=48.8043,[34971654]=-26.0219,[34972036]=0.218316,[34989318]=-219.482,[34989320]=-18.7494,[34990112]=4.44821,[34990465]=67.327,[34990468]=-31.0743,[34991238]=-0.0366503,[34991617]=12.6356,[34993921]=14.1206,[34995077]=-0.472315,[34995079]=-17.3514,[34995084]=-8.52055,[34995130]=2.3165,[34998558]=-25.7337,[34998912]=6.8815,[34999686]=-8.61297,[34999687]=0.184216,[35000835]=-0.154073,[35005440]=11.4405,[35016960]=-10.936,[35018112]=-0.645561,[35018113]=8.19215,[35018128]=-11.6524,[35021568]=2.05418,[35022720]=54.4065,[35045761]=43.8783,[35045836]=-2.5446,[35049216]=-14.2869,[35050371]=5.05976,[35050372]=9.38869,[35054976]=8.03018,[35059205]=-6.65738,[35059584]=6.67218,[35063040]=5.70584,[35064192]=23.8236,[35071953]=-123.104,[35073024]=24.3335,[35073028]=3.18883,[35073471]=-31.761,[35076480]=22.4844,[35077632]=8.78611,[35078021]=-3.10224,[35082240]=5.62049,[35082315]=5.61354,[35099908]=-3.36974,[35100673]=39.7043,[35101056]=-11.5825,[35101057]=15.1352,[35103744]=1.87872,[35104128]=-0.571863,[35104129]=-0.687996,[35104133]=-3.4652,[35104143]=-2.22589,[35104516]=-0.484726,[35105280]=33.6444,[35105282]=-2.26037,[35105664]=83.7837,[35109888]=2.40257,[35182854]=-95.8012,[35182859]=-218.494,[35183262]=-28.2338,[35183646]=-116.264,[35184000]=-206.652,[35184001]=-11.5733,[35184006]=-217.004,[35184007]=-37.7432,[35184008]=-550.691,[35184009]=-69.5623,[35184011]=-26.4602,[35184030]=-564.082,[35184034]=-11.4684,[35185158]=-283.882,[35186695]=-1.36278,[35186770]=-1.71918,[35187078]=-9.83832,[35187153]=-6.67057,[35188224]=1.19161,[35188256]=-10.4356,[35188258]=2.82726,[35188614]=-45.4663,[35188615]=-60.673,[35188617]=-17.7897,[35188689]=-1.95307,[35189840]=-1.11645,[35193222]=-103.841,[35193223]=-42.7126,[35193225]=-7.05584,[35193227]=-39.2523,[35210148]=-8.28264,[35210526]=-292.446,[35211266]=3.79789,[35211268]=2.78939,[35211270]=5.01731,[35211294]=-41.3743,[35211653]=-1.88779,[35211655]=-287.158,[35211656]=-65.2302,[35211657]=-38.2188,[35211659]=-72.0146,[35211680]=-190.665,[35211681]=-36.5669,[35211703]=0.823161,[35212800]=-60.7775,[35212806]=1.88106,[35214343]=-15.1284,[35214774]=-20.6954,[35215111]=0.745428,[35215879]=-16.8239,[35215881]=1.61565,[35216263]=-51.5304,[35216265]=8.44324,[35216266]=3.27307,[35216288]=-8.39562,[35216291]=3.73039,[35216311]=8.25206,[35216336]=-17.2417,[35216643]=-41.8419,[35217416]=-3.41524,[35220481]=0.471627,[35220870]=-34.1923,[35220871]=-12.9223,[35220873]=-7.45506,[35220875]=-4.48269,[35220891]=-14.6706,[35220894]=-8.48776,[35220923]=0.456364,[35222022]=-76.7215,[35238151]=-123.661,[35238153]=-6.70688,[35239302]=-184.314,[35239303]=-132.596,[35239305]=-75.2599,[35239306]=-15.7704,[35239350]=-80.7123,[35239377]=-292.348,[35240455]=-23.2036,[35242425]=-8.81618,[35242758]=-27.3421,[35243912]=-48.441,[35243915]=-96.0087,[35245062]=-18.0977,[35245066]=0.403607,[35248513]=-37.4925,[35248517]=-27.8663,[35248518]=-49.1598,[35249666]=-1.65712,[35249675]=0.0645288,[35265799]=-101.872,[35265800]=-389.689,[35266944]=8.80516,[35266947]=-5.3329,[35266951]=-184.322,[35266952]=-75.4307,[35266953]=-148.359,[35266975]=-475.534,[35266979]=-34.6966,[35267003]=27.1749,[35267023]=-389.541,[35268150]=-417.539,[35270406]=-57.4882,[35270410]=-4.94398,[35270431]=-53.8801,[35271558]=8.17711,[35271560]=3.95082,[35271629]=-9.31209,[35272710]=-67.6518,[35276160]=2.92446,[35276166]=-44.3838,[35276167]=-19.544,[35276168]=-12.2383,[35276169]=-7.82635,[35293830]=-126.007,[35294215]=-16.9149,[35294218]=-27.9402,[35294598]=-42.6763,[35294599]=-27.9941,[35294600]=1.7559,[35298826]=0.254039,[35299207]=-35.1155,[35303430]=-21.0732,[35303435]=-3.25335,[35321886]=-87.9083,[35322246]=-23.4544,[35322251]=-116.37,[35322294]=-56.1613,[35326518]=3.7941,[35326854]=-34.8025,[35340288]=-1.09648,[35383296]=-0.0203361,[35403270]=-60.9056,[35407878]=-30.176,[35408646]=-1.2532,[35409030]=-40.1587,[35514240]=-16.7935,[35514630]=-87.1966,[35515393]=-60.9342,[35515398]=-23.9541,[35515401]=-39.8415,[35515423]=-49.5524,[35515425]=-12.0055,[35515467]=-54.8482,[35515783]=-149.369,[35515787]=-139.309,[35515806]=-53.0255,[35516555]=-0.0831475,[35516934]=-41.4619,[35516958]=-96.7404,[35516959]=-41.043,[35518539]=-16.3448,[35518853]=-22.8882,[35519239]=-30.9474,[35519616]=-16.6384,[35520001]=-10.6709,[35520006]=-29.4983,[35520010]=-6.03776,[35520082]=-6.32595,[35520384]=-24.4928,[35520390]=-68.9108,[35520392]=-34.5411,[35520394]=-9.30978,[35520408]=-26.6878,[35520414]=-87.0417,[35521159]=-28.6179,[35521542]=-17.0817,[35524614]=-36.6944,[35524999]=-30.0456,[35542278]=3.84425,[35543049]=-62.6118,[35543425]=0.859282,[35543429]=-1.19377,[35543430]=-125.767,[35543431]=-162.603,[35543432]=-646.428,[35543434]=-0.546597,[35543456]=-21.6249,[35543458]=-23.8616,[35543482]=1.63334,[35544194]=3.5753,[35544583]=3.75079,[35546886]=0.41086,[35546890]=-8.61432,[35546934]=-14.3967,[35547342]=-14.0886,[35548032]=6.27823,[35548041]=0.256312,[35548043]=-4.99834,[35548062]=-41.1414,[35548063]=-23.8281,[35548086]=-8.38939,[35548089]=1.08477,[35549218]=-17.8031,[35552640]=0.932762,[35552642]=-11.7847,[35552645]=0.348514,[35552650]=-6.51359,[35569926]=-108.012,[35571078]=-598.757,[35571081]=-8.18533,[35571083]=-256.875,[35571105]=-29.8413,[35571129]=-36.0511,[35572231]=-12.6037,[35572234]=-164.136,[35574537]=-12.8754,[35574538]=-4.558,[35575681]=-5.33988,[35575684]=-9.65585,[35575686]=-136.09,[35575688]=-15.4221,[35575710]=-84.8453,[35575712]=-3.36618,[35575738]=-2.15719,[35575761]=1.3153,[35576838]=-33.7735,[35576839]=1.34205,[35576841]=-22.7308,[35580295]=-72.2331,[35580323]=-28.468,[35581447]=-1.03032,[35597627]=-20.0663,[35598726]=-115.295,[35598727]=-191.616,[35598728]=-23.2668,[35598730]=-29.1762,[35598731]=5.72796,[35598750]=-558.927,[35598751]=-574.636,[35598752]=3.17849,[35598774]=-88.908,[35598779]=-0.465769,[35599878]=2.39463,[35599879]=2.84275,[35599902]=-0.000800135,[35602206]=-108.461,[35603329]=4.83359,[35603334]=16.1465,[35603338]=-58.0814,[35603384]=1.36652,[35603387]=-17.6539,[35604486]=-71.5821,[35604489]=0.168276,[35604510]=0.0741054,[35625222]=-39.4518,[35625635]=-51.2237,[35626041]=-9.948,[35626375]=-1.4369,[35626402]=-10.835,[35626450]=-17.3679,[35629443]=-9.96074,[35629446]=-13.2012,[35629830]=-16.4016,[35629857]=-17.0857,[35630598]=-30.9894,[35630602]=1.36172,[35631034]=-11.4663,[35631750]=-0.0989515,[35652486]=0.888753,[35653639]=-41.1181,[35654022]=-149.817,[35654025]=-30.9072,[35656713]=-21.7098,[35657088]=-4.54415,[35657478]=-5.37497,[35657483]=-4.08858,[35657496]=-53.6105,[35657551]=-19.1134,[35658246]=0.402824,[35658273]=-43.1281,[35658630]=-48.785,[35658631]=-63.1019,[35659425]=-23.6533,[35662090]=-14.9123,[35667840]=-8.7986,[35741184]=3.82904,[35845920]=-135.183,[35846114]=-32.8612,[35846692]=-120.116,[35846693]=-178.696,[35846738]=-37.2713,[35846752]=-169.697,[35847072]=-260.037,[35847074]=-115.386,[35847096]=-10.8807,[35847159]=-171.82,[35847288]=-42.2564,[35847339]=-53.6972,[35847456]=-351.486,[35847459]=-162.005,[35847460]=-398.869,[35847461]=-62.8465,[35847485]=-11.4982,[35847507]=-102.037,[35847744]=-7.98193,[35847842]=-155.292,[35847843]=-276.976,[35847844]=-184.54,[35847845]=-339.677,[35847856]=-8.68292,[35847864]=-18.9887,[35847867]=-152.733,[35847888]=-223.921,[35847890]=-65.3289,[35847891]=-125.172,[35847893]=-32.3042,[35847903]=-43.5785,[35847914]=-38.3012,[35847915]=-505.21,[35847916]=-439.445,[35847927]=-26.8515,[35848224]=-18.0924,[35848228]=-5.131,[35848659]=-13.676,[35848992]=-13.6723,[35848994]=-46.1225,[35849016]=-9.19787,[35850913]=-6.03044,[35851296]=-36.6369,[35851320]=-56.2903,[35851359]=-26.1494,[35851683]=-109.239,[35851704]=-43.5087,[35852065]=-89.2357,[35852068]=-41.3912,[35852113]=-67.0348,[35852451]=-55.7086,[35852452]=-40.2653,[35852460]=-9.79175,[35852462]=-12.3432,[35852475]=-6.08492,[35852496]=-52.0099,[35852522]=-90.4402,[35852524]=-23.5424,[35852856]=-6.87512,[35853217]=9.72793,[35853600]=1.35398,[35856673]=-7.38008,[35857105]=-39.9769,[35857107]=-8.62633,[35857108]=4.2956,[35857109]=-56.2674,[35857131]=-21.4832,[35874025]=-96.8055,[35874338]=-6.15968,[35874339]=-15.7986,[35874413]=-9.29704,[35874720]=-19.9589,[35874768]=-124.982,[35875104]=-120.182,[35875128]=-125.033,[35875488]=-220.914,[35875490]=-92.8446,[35875493]=-31.9312,[35875537]=-156.664,[35875562]=-46.6575,[35880096]=-61.9055,[35880100]=-28.5027,[35901986]=-143.874,[35901988]=-198.343,[35901989]=-578.918,[35902000]=-16.7421,[35902008]=-146.7,[35902032]=-108.826,[35902034]=-78.4592,[35902060]=-139.432,[35902944]=-173.977,[35903040]=-125.314,[35903042]=-10.5639,[35903044]=-21.9309,[35903136]=-349.234,[35903138]=-350.589,[35903139]=-568.742,[35903140]=-305.072,[35903141]=-467.118,[35903162]=-308.218,[35903198]=-8.59852,[35903199]=-7.33475,[35903210]=-196.801,[35903211]=-241.078,[35904290]=-5.32892,[35904292]=-389.591,[35904293]=-291.259,[35904351]=-121.066,[35906594]=-74.8312,[35906595]=-74.6928,[35906596]=-55.2318,[35906597]=-69.9773,[35906617]=-48.5713,[35906667]=-61.5716,[35907555]=-89.7087,[35907557]=-56.9364,[35907648]=-24.1792,[35907653]=-32.1512,[35907744]=-150.322,[35907745]=-174.557,[35907746]=-152.051,[35907747]=-136.116,[35907748]=-80.4994,[35907749]=-148.149,[35907756]=-31.0831,[35907761]=-5.2622,[35907770]=-147.728,[35907772]=-41.4582,[35907795]=-48.5766,[35907819]=-141.45,[35907820]=-84.1651,[35907830]=-133.691,[35908947]=9.89713,[35908959]=2.30854,[35912354]=-100.448,[35912400]=-89.8586,[35912401]=-46.7334,[35912404]=-31.4008,[35912405]=-61.173,[35929632]=-147.667,[35930787]=-51.4606,[35930788]=-260.092,[35930832]=-55.6299,[35930856]=-267.615,[35930857]=-6.50726,[35930860]=-33.9216,[35931941]=-16.6529,[35935397]=-66.6474,[35935420]=-7.44789,[35935465]=-82.3713,[35936544]=1.7174,[35957282]=-17.3788,[35957666]=-14.3669,[35958050]=-191.151,[35958051]=-550.001,[35958052]=-15.0765,[35958072]=-95.2547,[35958096]=-409.843,[35958122]=-331.767,[35958123]=-681.488,[35958243]=-302.18,[35958434]=-96.3647,[35958435]=-441.495,[35958436]=-285.122,[35958437]=-254.176,[35958456]=-11.3013,[35958459]=-70.0459,[35958496]=-15.4219,[35958497]=-402.406,[35958508]=-97.2006,[35958816]=-23.9784,[35958891]=-36.6571,[35959584]=-218.471,[35961889]=-125.834,[35961892]=-45.3541,[35962299]=-53.8666,[35962469]=-16.6651,[35962656]=-11.9034,[35962658]=-94.0789,[35962659]=-153.384,[35963040]=-29.5373,[35963041]=-90.3665,[35963043]=-50.8907,[35963044]=-135.936,[35963064]=-2.30362,[35963065]=-50.4971,[35963066]=-164.075,[35963091]=1.41291,[35963092]=-82.8137,[35963100]=-5.99649,[35963114]=-154.225,[35963116]=-20.0524,[35963809]=9.59285,[35964216]=12.6635,[35964266]=15.4741,[35966955]=-58.7834,[35966956]=-24.4339,[35967288]=-25.6793,[35967338]=-111.179,[35967672]=-4.53756,[35967676]=-44.5846,[35984593]=-173.71,[35985385]=-194.851,[35986081]=-9.6528,[35986082]=-93.4585,[35986084]=-3.54946,[35986128]=-136.083,[35989540]=-19.7213,[35989925]=-5.68925,[35989968]=-4.36971,[35990353]=-2.02981,[35990376]=-9.52119,[35990688]=-2.29879,[35990712]=8.27342,[36013632]=-12.6381,[36068282]=-168.885,[36068664]=-706.868,[36068714]=-706.847,[36069408]=-129.253,[36077664]=-59.2865,[36077860]=-18.4341,[36077931]=-33.6823,[36100972]=-57.7318,[36177746]=-180.094,[36177747]=-53.6618,[36178080]=-192.308,[36178104]=-14.9285,[36178368]=-18.5974,[36178371]=-24.7119,[36178464]=-151.359,[36178466]=-148.57,[36178467]=-75.176,[36178476]=-44.339,[36178481]=-51.3515,[36178539]=-23.6902,[36178552]=-25.2913,[36178848]=-411.566,[36178851]=-321.376,[36178872]=-82.9813,[36178874]=-60.9949,[36178913]=-44.7085,[36178922]=-109.822,[36179232]=-467.876,[36179234]=-575.157,[36179237]=-504.564,[36179307]=-105.701,[36179308]=-53.8618,[36179424]=-16.1005,[36179520]=-29.1548,[36179524]=-38.7825,[36179616]=-568.008,[36179618]=-588.166,[36179619]=-171.731,[36179644]=-503.462,[36179692]=-327.708,[36180384]=-33.1897,[36180459]=-3.95085,[36180672]=-8.16243,[36180677]=-6.18006,[36180773]=-161.219,[36182688]=-11.1288,[36182690]=-36.7103,[36182713]=-7.00305,[36182762]=-8.92942,[36182763]=-22.985,[36182976]=-3.50169,[36183075]=-24.7412,[36183137]=-8.50531,[36183147]=-2.23026,[36183159]=-8.4511,[36183457]=1.58931,[36183460]=-32.7463,[36183461]=-49.1454,[36183519]=-39.1249,[36183842]=-47.1057,[36183843]=-37.4775,[36183888]=-102.875,[36183914]=-21.1987,[36184225]=-9.61196,[36184227]=-67.1091,[36184228]=-24.8612,[36184229]=-93.6569,[36184236]=-2.55578,[36184249]=-0.894656,[36184275]=-33.041,[36184277]=-12.9156,[36184299]=-20.6719,[36184300]=-1.07047,[36184310]=-36.7687,[36184683]=-8.93992,[36185067]=-5.25949,[36185208]=-11.7803,[36185376]=6.07585,[36185451]=7.46565,[36188448]=-6.52706,[36188452]=-8.15984,[36188496]=-64.5733,[36188522]=1.45649,[36188523]=-24.6476,[36188524]=-10.8195,[36188832]=-17.9109,[36188836]=-10.5547,[36188837]=-26.4776,[36206163]=-8.58111,[36206187]=-6.53952,[36206568]=-26.466,[36207265]=-706.868,[36207312]=-156.737,[36207336]=-41.3874,[36210768]=-105.982,[36210792]=-25.8739,[36211541]=-12.555,[36211872]=-9.06215,[36211944]=-10.1509,[36211947]=-66.8884,[36233668]=-14.0096,[36233763]=-235.298,[36233765]=-203.435,[36233772]=-35.3259,[36233847]=-45.6309,[36233848]=-51.5479,[36234720]=-167.815,[36234771]=-113.416,[36234796]=-94.5512,[36234816]=-136.592,[36234818]=-108.963,[36234912]=-301.434,[36234914]=-355.541,[36234915]=-244.191,[36234916]=-236.077,[36234917]=-444.831,[36234939]=-127.656,[36234941]=-4.27692,[36234960]=-595.308,[36234964]=-168.18,[36234988]=-134.545,[36235875]=-31.8232,[36236019]=-10.8045,[36236066]=-67.5651,[36238277]=-4.59279,[36238347]=-5.98457,[36238370]=-151.034,[36238371]=-51.8919,[36238372]=-7.66943,[36238373]=-111.476,[36238431]=-1.72905,[36238443]=-15.7752,[36239520]=-106.977,[36239521]=-74.6621,[36239522]=-61.8807,[36239524]=-75.1773,[36239525]=-73.8043,[36239571]=-44.914,[36239594]=-148.897,[36239595]=-83.1986,[36239596]=-94.5473,[36239607]=-6.15661,[36240673]=6.69561,[36240747]=8.34372,[36244128]=-34.919,[36244129]=-22.5653,[36244132]=-0.350132,[36244202]=-2.8291,[36244203]=-27.5443,[36244204]=-34.213,[36261408]=-78.5457,[36261432]=-37.1494,[36261437]=-35.3314,[36262584]=-154.231,[36262634]=-369.225,[36262637]=-7.84435,[36266019]=-35.6407,[36266064]=-1.35298,[36266091]=-11.9048,[36267170]=-72.4011,[36267171]=-21.4037,[36267173]=-37.9455,[36267217]=-58.1372,[36267240]=-64.599,[36267242]=-28.6852,[36267245]=1.56383,[36288363]=-39.206,[36288747]=-101.486,[36289104]=-71.4447,[36289119]=-11.3021,[36289132]=-17.1074,[36289440]=-285.063,[36289442]=-12.5768,[36289443]=-12.9566,[36289515]=-119.765,[36289827]=-25.0252,[36289828]=-165.145,[36289852]=-181.167,[36289876]=-90.2753,[36289898]=-146.438,[36289900]=-45.8212,[36290210]=-540.128,[36290211]=-205.479,[36290235]=-30.8731,[36290236]=-71.5721,[36290237]=-23.2644,[36290259]=-18.9922,[36290284]=-280.453,[36290643]=-48.721,[36290976]=-56.2128,[36290978]=-19.0188,[36291036]=-3.07133,[36291243]=-14.3257,[36291435]=-42.2784,[36293282]=-10.4572,[36293548]=-7.90189,[36293664]=-159.591,[36293668]=-25.3755,[36293712]=-20.9505,[36293740]=-35.3802,[36294074]=-10.9227,[36294432]=0.0153655,[36294434]=-3.98463,[36294483]=-23.8034,[36294508]=-71.4161,[36294518]=-7.01297,[36294816]=-62.6332,[36294817]=-109.002,[36294841]=-3.50436,[36294845]=-20.6494,[36294864]=-41.9676,[36294890]=-109.013,[36294891]=-68.3582,[36294892]=-38.9807,[36295970]=10.6936,[36296042]=-49.8559,[36298657]=-9.81989,[36299040]=-16.5853,[36299115]=-2.01428,[36299424]=-51.729,[36299427]=-12.5452,[36299448]=-14.2854,[36299472]=-45.4635,[36299475]=-35.7465,[36299498]=-65.5234,[36299499]=-17.3491,[36299500]=-27.9153,[36316345]=-128.419,[36316373]=-14.3476,[36316392]=-10.8209,[36316752]=-29.3695,[36316776]=-20.9791,[36317089]=-706.918,[36317136]=-118.168,[36317160]=-22.7808,[36317472]=-38.7355,[36317906]=-211.451,[36317930]=-204.427,[36319056]=-64.7993,[36319080]=-88.9196,[36321336]=-2.40302,[36322129]=-5.50714,[36322488]=-6.82029,[36322490]=1.01177,[36327072]=0.54655,[36327098]=-1.8285,[36399264]=-63.8229,[36399268]=-45.7171,[36400491]=-31.761,[36401184]=-97.0819,[36401643]=-72.9432,[36405098]=-4.28464,[36409248]=-44.7562,[36409632]=-44.067,[36409706]=-2.54999,[36427685]=-31.2684,[36509856]=-10.5095,[36509931]=-211.581,[36510241]=-432.486,[36510243]=-38.2568,[36510625]=-25.5067,[36510626]=-395.236,[36510627]=-12.4758,[36510628]=-1.1316,[36510699]=-124.156,[36510700]=-389.552,[36511008]=-246.627,[36511009]=-357.183,[36511010]=-139.314,[36511011]=-614.018,[36511013]=-136.214,[36511032]=-45.4399,[36511033]=-18.6418,[36511056]=-605.272,[36511083]=-24.6287,[36511296]=-83.4846,[36511392]=-149.129,[36511393]=-444.99,[36511394]=-326.327,[36511395]=-226.78,[36511406]=-103.061,[36511416]=-34.2336,[36511418]=-215.997,[36511452]=-51.9352,[36511455]=-230.965,[36511466]=-429.631,[36511467]=-116.498,[36511480]=-5.40986,[36512162]=-706.985,[36512544]=-454.949,[36512549]=-90.5676,[36512619]=-530.564,[36514465]=-108.667,[36514517]=-9.54429,[36514850]=-50.0692,[36514911]=-4.62571,[36514913]=-5.70305,[36514936]=-7.26221,[36515257]=2.18114,[36515616]=-88.4554,[36515618]=-109.245,[36515628]=-43.0786,[36515691]=-82.0646,[36516001]=-65.4352,[36516004]=-85.3148,[36516012]=-10.2612,[36516061]=-20.3976,[36516074]=-33.3461,[36516088]=-27.9133,[36520252]=-28.4977,[36520613]=-5.05044,[36520632]=-16.9222,[36537504]=-20.9213,[36538656]=-26.3736,[36538657]=-292.355,[36539040]=-142.614,[36539041]=-15.3303,[36539043]=-1.24667,[36539116]=-122.073,[36543650]=-55.3766,[36543651]=-38.4516,[36543652]=-27.6549,[36543653]=-142.912,[36543696]=-18.708,[36544800]=3.27032,[36565536]=-462.186,[36565537]=-39.443,[36565538]=-52.3646,[36565539]=-223.533,[36565540]=-164.398,[36565541]=-1.41358,[36565560]=-81.755,[36566497]=-51.6469,[36566592]=-62.872,[36566595]=-29.7439,[36566597]=-22.373,[36566688]=-271.753,[36566689]=-314.383,[36566690]=-357.821,[36566691]=-371.009,[36566692]=-264.713,[36566693]=-432.517,[36566712]=-642.215,[36566713]=-282.545,[36566738]=-5.11446,[36566764]=-35.2049,[36566775]=-62.2056,[36567840]=-75.9266,[36567844]=-122.115,[36567845]=-64.1137,[36567901]=-22.0599,[36567927]=-29.4837,[36570144]=-131.582,[36570145]=-137.049,[36570148]=-98.3917,[36570149]=-14.4939,[36571109]=0.459497,[36571200]=-42.776,[36571297]=-124.288,[36571300]=-61.7337,[36571301]=-54.656,[36571356]=-100.9,[36571370]=-88.4484,[36571372]=-57.9665,[36572448]=-45.3482,[36572453]=-60.3042,[36572524]=-78.2579,[36575905]=-60.8783,[36575906]=-8.65705,[36575909]=-6.5965,[36593185]=-67.4603,[36594336]=-184.265,[36594338]=-33.818,[36594340]=-55.2577,[36594384]=-66.8244,[36594387]=-35.1032,[36594410]=-250.091,[36595488]=-101.169,[36597794]=-14.7814,[36598945]=-64.0418,[36598946]=-23.7997,[36599016]=-21.3364,[36620448]=-193.237,[36620834]=-237.825,[36620836]=-208.786,[36620837]=-129.04,[36620856]=-281.855,[36621216]=-150.113,[36621221]=-16.5532,[36621240]=-3.89311,[36621600]=-361.635,[36621602]=-131.389,[36621603]=-97.2046,[36621604]=-400.415,[36621605]=-402.392,[36621624]=-1.05123,[36621676]=-292.436,[36621985]=-295.542,[36621986]=-842.076,[36621988]=-407.016,[36621989]=-603.806,[36622035]=-137.341,[36622044]=-88.4014,[36622047]=-34.8913,[36622059]=-50.476,[36622060]=-70.2891,[36622071]=-23.4404,[36623136]=-162.677,[36625057]=-57.7117,[36625084]=-40.1178,[36625440]=-67.0915,[36625441]=-74.0185,[36625442]=-114.769,[36625443]=-40.7104,[36625444]=-30.202,[36625826]=-55.7944,[36625899]=-57.4977,[36625911]=-9.20914,[36626211]=-97.653,[36626213]=-137.214,[36626284]=-38.4985,[36626592]=-106.041,[36626597]=-107.295,[36626616]=-148.367,[36626618]=-23.6269,[36630432]=-32.4302,[36630433]=-45.779,[36648865]=-146.301,[36649248]=-369.201,[36649249]=-17.2204,[36649250]=-278.856,[36649632]=-102.447,[36649633]=-422.232,[36649637]=-120.702,[36650832]=-4.11885,[36653091]=-6.42554,[36653496]=-44.5974,[36653857]=-32.4236,[36654240]=-105.536,[36654245]=0.366971,[36654316]=0.60684,[36655392]=-104.165,[36677184]=-12.444,[36677189]=-16.8425,[36732192]=-480.148,[36732193]=-537.285,[36732279]=-26.5385,[36736418]=-63.3623,[36736801]=-61.0091,[36759840]=-15.7809,[36759912]=-20.8978,[36764114]=-28.976,[36841251]=-55.7787,[36841632]=-159.017,[36841635]=-9.40848,[36841636]=-96.126,[36841637]=-28.437,[36842017]=-66.497,[36842018]=-47.7054,[36842019]=-157.236,[36842020]=-98.1493,[36842021]=-22.9708,[36842079]=-5.5881,[36842400]=-375.879,[36842401]=-18.6774,[36842402]=-190.71,[36842403]=-548.115,[36842429]=-123.233,[36842487]=-36.9247,[36842784]=-189.646,[36842788]=-294.577,[36842789]=-196.535,[36842808]=-58.2402,[36842834]=-17.7265,[36842858]=-370.098,[36842976]=-550.327,[36843000]=-27.26,[36843073]=-6.04462,[36843168]=-583.562,[36843169]=-782.343,[36843170]=-653.6,[36843171]=-635.053,[36843172]=-214.845,[36843173]=-584.314,[36843181]=-116.693,[36843192]=-311.983,[36843204]=-98.0657,[36843205]=-141.957,[36843216]=-140.966,[36843218]=-446.982,[36843228]=-126.623,[36843230]=-167.05,[36843232]=-292.404,[36843255]=-131.628,[36844128]=-28.1492,[36844322]=-0.161879,[36844323]=-55.2444,[36844336]=-25.0038,[36844349]=-12.1241,[36846240]=-75.0851,[36846241]=-16.2026,[36846244]=-2.89826,[36846245]=-62.9939,[36846315]=-34.7166,[36846533]=-2.68303,[36846624]=-6.5565,[36847392]=-43.7697,[36847393]=-74.2772,[36847394]=-16.9294,[36847416]=-75.4806,[36847440]=-10.244,[36847444]=-36.894,[36847777]=-27.0014,[36847779]=-36.6292,[36847780]=-31.6597,[36847781]=-42.1126,[36847789]=-36.156,[36847800]=-13.2079,[36847840]=0.347908,[36847851]=-26.1419,[36847852]=-157.29,[36848544]=3.65714,[36848549]=-4.14144,[36848619]=4.68627,[36848991]=2.77731,[36851616]=-40.4152,[36851621]=-17.1289,[36852000]=-32.6166,[36852001]=-18.6496,[36852004]=-19.8986,[36852005]=-12.7051,[36852017]=-48.5514,[36852051]=-7.469,[36852384]=-55.6617,[36852408]=-28.9146,[36852413]=-56.0684,[36852432]=-166.55,[36852433]=-150.569,[36852434]=-69.1373,[36852435]=-18.5051,[36852436]=-68.3798,[36852437]=-158.71,[36852459]=-5.70509,[36869664]=-96.8533,[36870816]=-499.093,[36870818]=-704.062,[36870840]=-161.523,[36870869]=-706.911,[36873888]=-26.8428,[36874656]=-29.457,[36875424]=-69.5033,[36875427]=-25.2099,[36879264]=-23.7456,[36879648]=-138.877,[36880082]=-20.2364,[36897216]=-10.5673,[36897312]=-266.99,[36897313]=-312.463,[36897315]=-130.023,[36897317]=-542.717,[36897324]=-49.3771,[36897363]=-56.6732,[36898368]=-47.2411,[36898369]=-42.7985,[36898464]=-1040.39,[36898465]=-426.519,[36898466]=-456.202,[36898467]=-571.612,[36898468]=-268.503,[36898469]=-916.129,[36898478]=-146.67,[36898489]=-712.229,[36898526]=-55.2275,[36898527]=-95.2269,[36898539]=-257.978,[36899524]=-4.69265,[36899620]=-104.282,[36899691]=-16.024,[36899703]=-7.87235,[36901921]=-31.4707,[36901924]=-8.66414,[36901925]=-23.5967,[36901994]=-40.1081,[36902977]=-18.1977,[36903072]=-28.9067,[36903074]=7.05032,[36903075]=-92.1471,[36903077]=-89.4998,[36903084]=-10.8644,[36903096]=-60.4041,[36903123]=-13.0828,[36903135]=-17.7168,[36903146]=-24.6602,[36904032]=4.04074,[36904224]=6.90437,[36907681]=-3.78975,[36924960]=-164.468,[36924961]=-616.419,[36925013]=-4.24849,[36926113]=-407.382,[36926114]=-17.0134,[36926116]=-50.8081,[36926136]=-48.377,[36926160]=-116.468,[36926161]=-389.55,[36927264]=-6.06377,[36929568]=-59.5203,[36929569]=-15.7318,[36930720]=-7.06104,[36930723]=-5.44604,[36930768]=-131.279,[36935357]=-56.78,[36951840]=-93.5668,[36952037]=-46.019,[36952225]=-33.2518,[36952226]=-323.365,[36952227]=-82.6515,[36952228]=-76.202,[36952608]=-187.717,[36952609]=-154.156,[36952610]=-271.152,[36952611]=-391.777,[36952612]=-150.048,[36952613]=-145.513,[36952632]=-125.773,[36952659]=-57.2313,[36952683]=-99.5099,[36952994]=-124.707,[36952995]=-175.642,[36953079]=-139.541,[36953185]=-92.8103,[36953376]=-359.124,[36953377]=-453.739,[36953379]=-472.482,[36953380]=-227.08,[36953381]=-202.567,[36953427]=-104.872,[36953570]=-64.5208,[36953761]=-150.242,[36953762]=-347.117,[36953763]=-238.688,[36953764]=-160.244,[36953765]=-372.985,[36953788]=-79.144,[36953836]=-292.394,[36954528]=-78.3454,[36954912]=-21.2218,[36954914]=-4.2743,[36956832]=-47.6288,[36956833]=-77.2764,[36956834]=-15.2169,[36957220]=-19.2638,[36957279]=-47.3663,[36957624]=-65.4254,[36957984]=-55.6561,[36957986]=-89.5173,[36957987]=-119.231,[36957989]=-20.8194,[36958008]=-74.0834,[36958049]=-4.90544,[36958059]=-45.4232,[36958369]=-124.719,[36958370]=1.69382,[36958455]=-9.024,[36962208]=-53.7297,[36962592]=-21.7528,[36962593]=-101.973,[36962594]=-31.9595,[36962596]=-17.9177,[36979876]=-26.6066,[36980260]=-20.0643,[36980285]=-66.315,[36980640]=-187.884,[36980641]=-88.7641,[36981410]=-135.016,[36981413]=-484.182,[36981480]=-45.3296,[36982563]=-2.40544,[36985248]=-4.18723,[36985635]=-22.203,[36986016]=-30.9466,[36986018]=-2.26861,[36986019]=-7.42912,[36986088]=-7.12375,[37008960]=-56.983,[37008961]=-35.5014,[37008964]=-4.59103,[37010112]=-3.57662,[37012419]=-2.06877,[37013573]=-13.7097,[37063612]=-706.851,[37063971]=-77.9242,[37063973]=-40.6954,[37063994]=-389.62,[37064416]=-13.3561,[37072851]=-12.9531,[37090849]=-14.1423,[37091232]=-124.536,[37091616]=-54.1031,[37096224]=-54.2685,[37173409]=-226.032,[37173459]=-3.7167,[37173793]=-48.1934,[37173821]=-4.81894,[37173840]=-21.4413,[37173867]=-6.09331,[37174176]=-180.391,[37174181]=-296.104,[37174263]=-19.2391,[37174584]=-58.0544,[37174634]=-120.398,[37174635]=-32.9844,[37174636]=-153.479,[37174646]=-1.68666,[37174647]=-1.58736,[37174948]=-166.796,[37174957]=-66.8889,[37174996]=-112.115,[37174997]=-2.64657,[37175018]=-64.3022,[37175019]=-660.115,[37175020]=-81.091,[37175031]=-36.461,[37176097]=-48.2935,[37177632]=-16.6394,[37177656]=-22.0419,[37178019]=-12.5858,[37178091]=-58.18,[37178401]=-76.3495,[37178451]=-33.867,[37178808]=-43.9727,[37178859]=-59.539,[37179169]=-7.97523,[37179172]=-94.8373,[37179217]=-53.0808,[37179219]=-29.3258,[37179242]=-17.3427,[37179243]=-71.9285,[37179555]=-64.267,[37179556]=-22.1046,[37179557]=-38.3843,[37179569]=0.914771,[37179576]=-114.906,[37179581]=-31.5541,[37179602]=-8.91818,[37179626]=-23.2114,[37179628]=-39.9284,[37180704]=-19.3891,[37183779]=-37.8463,[37202664]=-103.254,[37202665]=-364.488,[37203816]=-410.236,[37229088]=-301.114,[37229100]=-27.7487,[37229101]=-10.8638,[37229139]=-16.1888,[37229856]=-530.46,[37230241]=-70.0563,[37230291]=-2.04142,[37230314]=-263.596,[37231392]=-69.9884,[37231416]=-706.827,[37233771]=-28.2163,[37233783]=-25.5918,[37233784]=-31.8667,[37234731]=-29.0048,[37234848]=-72.9658,[37234850]=-24.7074,[37234851]=-23.9874,[37234897]=-57.2794,[37234923]=-27.5018,[37236000]=-49.5761,[37256736]=-8.20693,[37257509]=-389.568,[37257888]=-138.807,[37257960]=-43.7393,[37284000]=-7.98641,[37284600]=-76.0403,[37284842]=-5.99362,[37284843]=-2.97671,[37284960]=-77.2386,[37285152]=-58.2382,[37285155]=-348.288,[37285226]=-1.27711,[37285227]=-57.1552,[37285228]=-2.28913,[37285536]=-368.212,[37285537]=-83.6944,[37285538]=-3.18107,[37285548]=-46.6499,[37285552]=-28.5875,[37285610]=-14.7145,[37285611]=-102.53,[37288824]=-37.4713,[37289376]=-7.05257,[37289403]=-9.26489,[37289834]=-30.3993,[37290145]=-35.0131,[37290146]=-69.5749,[37290148]=-55.5489,[37290149]=-38.5221,[37290231]=-46.3771,[37312872]=-120.863,[37317864]=-64.7192,[37322400]=-50.3058,[37395434]=-17.2928,[37400354]=-73.8994,[37428000]=-112.916,[37428408]=-36.4996,[37505187]=-24.3038,[37505188]=-41.9073,[37505235]=-31.4994,[37505568]=-16.7392,[37505569]=-26.2032,[37506336]=-52.253,[37506337]=-553.895,[37506339]=-530.545,[37506341]=-88.7398,[37506411]=-139.636,[37506412]=-231.587,[37506528]=-13.8088,[37506721]=-91.6383,[37506794]=-544.731,[37506795]=-421.08,[37506807]=-51.1521,[37507492]=-1.53094,[37507896]=-214.734,[37507946]=-151.481,[37509216]=-18.9862,[37509408]=-46.1347,[37509792]=-3.51327,[37509867]=-7.75499,[37510176]=-10.201,[37510944]=2.19104,[37510946]=-29.8738,[37510949]=5.37135,[37511331]=-38.1313,[37511403]=-35.5762,[37511404]=-27.3326,[37512480]=1.85136,[37512567]=-3.10313,[37515952]=-41.8649,[37516011]=-2.31027,[37533604]=-64.3241,[37534056]=-12.8211,[37534368]=-69.1447,[37534369]=-292.341,[37535520]=-1.90582,[37538665]=-98.6016,[37560864]=-44.2429,[37560867]=-37.8258,[37560876]=-706.905,[37560913]=-32.3172,[37562016]=-638.137,[37562017]=-315.062,[37562018]=-190.669,[37562020]=-420.082,[37562040]=-118.135,[37562079]=-53.2753,[37565472]=-17.806,[37565474]=-25.1696,[37565475]=-3.78854,[37567776]=2.48251,[37588585]=-530.503,[37589665]=-58.2087,[37589666]=-121.505,[37598880]=-25.6243,[37598882]=-32.7523,[37598885]=-2.07064,[37616933]=-68.5016,[37617120]=-414.51,[37617313]=-104.182,[37617316]=-202.972,[37620768]=-13.4611,[37620769]=-4.9751,[37621538]=-117.738,[37626219]=-30.4252,[37644579]=-48.3191,[37653411]=-31.5129,[37671360]=-7.98445,[37730616]=-14.3466,[37730617]=-61.3524};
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
