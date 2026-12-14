local practice_code=0;
local practice_stage=7,practice_slot=1,practice_native=true;
local trained_murasa_final_a=[[46560, 5], [47040, 0], [47520, 4], [48000, 11], [48480, 4], [48960, 0], [49440, 3], [49920, 2], [50400, 0], [50880, 2], [51360, 3], [51840, 0], [52320, 0]];
local trained_murasa_story_b=[[22080, 0], [22560, 0], [23040, 5], [23520, 5], [24000, 0], [24480, 0], [24960, 0], [25440, 0], [25920, 0], [26400, 6], [26880, 0], [27360, 2], [27840, 1], [28320, 3], [28800, 8], [29280, 0], [29760, 7], [30240, 0], [30720, 0], [31200, 0], [31680, 0], [32160, 0], [32640, 0], [33120, 6], [33600, 3], [34080, 0], [34560, 1], [35040, 1], [35520, 8], [36000, 4], [36480, 4], [36960, 4], [37440, 8], [37920, 0], [38400, 0], [38880, 0], [39360, 0], [39840, 0], [40320, 6], [40800, 5], [41280, 2], [41760, 0], [42240, 2], [42720, 2], [43200, 0], [43680, 0], [44160, 8], [44640, 0], [45120, 0], [45600, 0]];
local verified_actions=[[5280, 0], [5760, 4], [6240, 4], [6720, 1], [7200, 7], [7680, 0], [8160, 0], [8640, 0], [9120, 0], [9600, 7], [10080, 2], [10560, 5], [11040, 0], [11520, 0], [12000, 0], [12480, 0], [12960, 0], [13440, 2], [13920, 4], [14400, 1], [14880, 1], [15360, 0], [15840, 0], [16320, 0], [16800, 0], [17280, 0], [17760, 3], [18240, 2], [18720, 0], [19200, 7], [19680, 2], [20160, 0], [20640, 1], [21120, 0], [21600, 7]];
goal_character <- "murasa"; goal_variant <- 0;
local choice=goal_character;
local function read(x,k){if(x==null)return null;try{return x[k];}catch(e){return null;}}
local function num(x,k,fallback=0){local v=read(x,k);return typeof v=="integer"||typeof v=="float" ? v : fallback;}
local function str(x,k,fallback="-"){local v=read(x,k);return typeof v=="string" ? v : fallback;}
local function match(obj,name){local c=read(obj,name);return c!=null&&read(obj,"func_update")==c;}
local function abs(v){return v<0 ? -v:v;}
local function scalar(v){local t=typeof v;return t=="string"||t=="integer"||t=="float"||t=="bool" ? ""+v : "-";}
local wait_for=1478;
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


local AE_ROLE="murasa";
local AE_DIFFICULTY="normal";
local AE_TARGET=7;
local AE_PRACTICE=false;
local AE_LAST_STAGE=7;
local AE_WIN="murasa_stage7_win";
local AE_NEXT="murasa_stage8";
local AE_ENDING="ending/murasa";
local AE_SEED=2240862;
local AE_EPSILON=0.35;
local AE_ALLOWED=0;
local AE_NEAR=120;
local AE_FAR=240;
local AE_DURATION=24;
local AE_CHARGE=96;
local AE_CAUTION=70;
local AE_CRITICAL=40;
local AE_GUARD=true;
local AE_PALETTE=[0,1,2,3,4,5];
local AE_CHECKPOINT={["stage"]=7.0,["phase"]=1.0,["ehp"]=69.0,["emax"]=260.0,["hp"]=70.0,["shield"]=0.0,["water"]=685.0,["water_max"]=1000.0,["stock"]=0.0,["energy"]=0.0,["enabled"]=1.0,["event"]="murasa_stage7",["continues"]=0.0,["px"]=326.003,["py"]=280.617,["ex"]=282.75,["ey"]=249.0,["com"]=0.0,["attack"]=23.0,["frame"]=73200};
local AE_EVALUATION=false;
local AE_Q={[222960000]=10.9714,[222960005]=9.084,[222963072]=97.8129,[222963456]=94.1005,[222963531]=13.0723,[222963840]=85.0101,[222964224]=146.43,[222964299]=94.0545,[222964608]=169.787,[222964609]=57.5632,[222964610]=20.6665,[222964611]=150.277,[222964636]=77.2098,[222964637]=106.92,[222964661]=127.881,[222964682]=164.449,[222976512]=62.4461,[222976560]=42.2603,[222976896]=-8.74912,[222976944]=50.0055,[222976947]=-23.1608,[222976949]=32.0341,[222976970]=30.036,[222976971]=49.6008,[222976972]=5.28831,[222977281]=16.7116,[222977331]=21.6214,[222977355]=25.1669,[222977356]=21.5408,[222977712]=33.8509,[222977715]=75.7373,[222977716]=31.5204,[222977739]=-20.8756,[222978122]=54.5102,[222978123]=5.8026,[222978432]=60.9141,[222978433]=25.0881,[222978456]=71.6721,[222978480]=10.181,[222978507]=16.2338,[222978508]=20.7952,[223006080]=26.1799,[223015300]=67.0312,[223018752]=70.3256,[223019904]=179.327,[223019905]=112.483,[223019906]=148.962,[223019908]=127.181,[223019909]=122.444,[223019979]=58.0328,[223032576]=20.1306,[223032579]=13.372,[223032627]=63.8046,[223032650]=74.6153,[223033419]=-4.24915,[223033728]=82.4186,[223033731]=31.9606,[223033733]=47.3506,[223033752]=15.5318,[223033776]=8.74236,[223033781]=18.7827,[223033803]=7.95765,[223061378]=30.9375,[223061380]=60.8877,[223061381]=51.5729,[223069131]=53.8653,[223069440]=105.639,[223069464]=41.9197,[223069515]=191.674,[223070208]=3.83606,[223070592]=18.2465,[223070596]=18.6945,[223073280]=63.0091,[223073664]=84.9224,[223073688]=99.9285,[223073739]=84.1129,[223074048]=141.451,[223074053]=46.713,[223074072]=24.6971,[223074073]=22.8813,[223074099]=48.1447,[223074122]=52.7163,[223074123]=85.0799,[223074432]=65.4846,[223074507]=61.4094,[223074508]=100.253,[223074816]=109.809,[223074818]=149.383,[223074821]=63.4362,[223074867]=94.0393,[223074890]=112.885,[223074891]=59.7598,[223074892]=127.006,[223075200]=192.957,[223075201]=132.177,[223075202]=69.129,[223075203]=125.606,[223075204]=92.4266,[223075205]=142.205,[223075224]=206.197,[223075228]=141.43,[223075251]=161.862,[223075252]=89.6757,[223075274]=152.185,[223075275]=144.213,[223075276]=137.894,[223084421]=50.9891,[223084491]=66.5846,[223087155]=13.3813,[223087178]=50.9167,[223087179]=-66.955,[223087180]=6.78945,[223087490]=68.6083,[223087492]=18.6037,[223087513]=53.3187,[223087539]=21.5673,[223087562]=28.4494,[223087563]=35.7366,[223087564]=10.7721,[223087872]=20.8653,[223087873]=100.547,[223087874]=42.7868,[223087896]=73.8665,[223087899]=19.5921,[223087921]=38.0908,[223087923]=68.6192,[223087925]=25.3837,[223087946]=59.2113,[223087947]=50.5301,[223087948]=51.7741,[223088260]=72.875,[223088307]=36.1983,[223088330]=54.0208,[223088331]=-8.76499,[223088644]=70.3592,[223088688]=94.768,[223088691]=54.6189,[223088714]=30.0221,[223088715]=53.0291,[223088716]=72.7032,[223089026]=115.955,[223089027]=47.3574,[223089028]=60.8497,[223089048]=28.0652,[223089051]=107.429,[223089053]=32.2024,[223089072]=63.582,[223089074]=35.7703,[223089075]=60.7627,[223089077]=67.8401,[223089098]=86.6109,[223089099]=54.9162,[223110912]=95.4647,[223114824]=74.4808,[223114828]=14.1363,[223115136]=57.2484,[223115209]=12.1379,[223115520]=173.899,[223115524]=23.3989,[223115596]=30.6593,[223115904]=48.9173,[223115976]=34.4923,[223116340]=27.0993,[223116360]=71.3066,[223116673]=107.012,[223116676]=40.4753,[223116698]=50.9358,[223116720]=72.9378,[223116747]=18.0843,[223116748]=106.446,[223125892]=36.6463,[223129344]=92.3377,[223129419]=56.6741,[223130496]=174.304,[223130497]=147.943,[223130498]=100.318,[223130499]=104.214,[223130500]=30.1127,[223130501]=132.864,[223130520]=130.911,[223130545]=18.3857,[223130549]=42.1559,[223130570]=89.5961,[223130571]=112.775,[223139712]=50.3618,[223139715]=2.12145,[223139763]=21.4094,[223143169]=64.8207,[223143170]=23.7421,[223143173]=95.4577,[223143197]=98.3128,[223143216]=39.213,[223143219]=15.3264,[223143220]=-49.152,[223143221]=-0.0780333,[223143242]=12.6358,[223143243]=72.5925,[223143244]=59.6635,[223144320]=87.6673,[223144321]=73.1952,[223144322]=94.8542,[223144323]=88.8364,[223144324]=76.8566,[223144325]=52.8332,[223144347]=57.7608,[223144368]=36.1509,[223144369]=58.2078,[223144370]=19.4837,[223144371]=40.962,[223144372]=76.1079,[223144373]=59.8852,[223144394]=41.0199,[223144395]=35.1344,[223144396]=25.766,[223170864]=23.1757,[223170888]=78.5911,[223170893]=12.9129,[223171968]=120.23,[223171992]=40.1684,[223172016]=52.7168,[223172042]=40.4594,[223172044]=22.7746,[223172045]=44.8821,[223179648]=63.5081,[223180032]=47.9188,[223181184]=140.069,[223183872]=83.1785,[223183896]=20.6274,[223183947]=42.3426,[223184256]=93.2259,[223184260]=84.2181,[223184261]=36.0947,[223184330]=98.9613,[223184331]=30.6029,[223184641]=84.3786,[223185025]=58.5612,[223185027]=35.9737,[223185072]=33.9646,[223185073]=27.2871,[223185099]=102.868,[223185408]=102.098,[223185409]=47.8425,[223185410]=49.1314,[223185411]=21.6096,[223185412]=77.0221,[223185413]=124.152,[223185433]=103.467,[223185459]=64.7992,[223185483]=69.3092,[223185792]=147.802,[223185793]=101.294,[223185794]=51.2756,[223185796]=35.6918,[223185866]=167.307,[223193089]=9.97712,[223193547]=7.7589,[223197696]=42.5161,[223197697]=30.2657,[223197698]=73.6117,[223197744]=75.0684,[223197745]=20.502,[223197747]=38.7052,[223197749]=18.9082,[223197770]=98.3173,[223197771]=56.0798,[223197772]=36.5119,[223198080]=83.644,[223198083]=50.0163,[223198085]=59.0203,[223198104]=73.8293,[223198131]=49.2841,[223198154]=62.3411,[223198155]=68.0689,[223198156]=57.1831,[223198464]=72.1114,[223198488]=68.934,[223198489]=44.4685,[223198491]=15.9413,[223198492]=71.8203,[223198493]=47.5448,[223198515]=17.9998,[223198538]=71.0093,[223198539]=54.5493,[223198540]=42.1055,[223198848]=55.4116,[223198850]=39.1439,[223198851]=55.1822,[223198852]=25.2996,[223198853]=53.7906,[223198872]=25.791,[223198897]=42.9831,[223198898]=75.3191,[223198899]=15.8131,[223198900]=32.6637,[223198901]=32.6817,[223198924]=43.0632,[223199232]=50.4176,[223199233]=37.8925,[223199234]=-14.5416,[223199236]=78.6752,[223199256]=72.2335,[223199281]=46.7418,[223199282]=57.767,[223199283]=30.0867,[223199306]=13.1973,[223199307]=59.5273,[223199308]=53.4005,[223199616]=29.9591,[223199617]=25.7041,[223199618]=80.075,[223199620]=1.53914,[223199640]=84.4632,[223199667]=75.5963,[223199668]=-4.02297,[223199690]=77.8963,[223199691]=70.635,[223222277]=22.7642,[223225392]=19.0317,[223225421]=1.78159,[223225728]=57.3185,[223225731]=8.27043,[223225800]=27.4722,[223226496]=48.9049,[223226497]=72.3773,[223226546]=78.9312,[223226568]=19.262,[223226880]=54.7184,[223226881]=36.2865,[223226883]=111.229,[223226952]=120.993,[223226956]=35.9614,[223227288]=84.3095,[223227312]=62.9498,[223227336]=127.419,[223290240]=15.5472,[223290675]=12.1217,[223294852]=17.6124,[223294924]=14.7463,[223295232]=184.703,[223296002]=74.1348,[223296004]=68.2838,[223296005]=167.103,[223296384]=151.83,[223296385]=131.302,[223296387]=95.2353,[223296388]=75.5713,[223296408]=88.5069,[223296458]=100.436,[223308312]=68.8638,[223308362]=78.2495,[223308720]=33.786,[223308721]=57.9555,[223308724]=23.9634,[223308747]=-14.2637,[223309080]=50.8566,[223309107]=56.2767,[223309131]=31.4767,[223309132]=-2.8051,[223309825]=0.757155,[223309877]=8.22919,[223309898]=30.469,[223309899]=56.0266,[223310210]=113.664,[223310232]=64.2989,[223310257]=23.8697,[223310283]=4.65666,[223310284]=44.52,[223337473]=64.708,[223337857]=67.8075,[223337860]=37.2138,[223347076]=67.3036,[223350528]=153.283,[223350532]=41.9338,[223351680]=168.04,[223351681]=29.7031,[223351683]=99.3704,[223351684]=68.0986,[223351685]=133.03,[223364352]=23.7585,[223364402]=2.48786,[223364403]=13.9133,[223365504]=67.4024,[223365505]=38.2603,[223365506]=44.7933,[223365508]=14.9534,[223365528]=-15.2352,[223365529]=34.494,[223365553]=5.39382,[223365555]=0.597266,[223365557]=-22.3891,[223365578]=-15.2814,[223365579]=15.6856,[223392072]=66.8914,[223393152]=159.576,[223393225]=82.0308,[223400832]=34.3262,[223401240]=185.125,[223401291]=136.514,[223402368]=105.389,[223402372]=95.1744,[223402395]=109.067,[223402443]=52.4028,[223402444]=2.95795,[223405440]=95.0796,[223405444]=27.8335,[223405467]=29.9158,[223405824]=122.719,[223405829]=127.127,[223405848]=102.031,[223405875]=83.0079,[223405898]=30.0369,[223405899]=124.746,[223406208]=45.8642,[223406209]=75.5065,[223406210]=52.0446,[223406211]=31.7787,[223406212]=43.5614,[223406594]=177.827,[223406595]=18.9511,[223406596]=59.5638,[223406619]=50.3589,[223406621]=62.1931,[223406643]=149.266,[223406667]=113.712,[223406976]=168.02,[223406977]=160.177,[223406978]=194.535,[223406979]=124.526,[223406980]=172.179,[223406981]=126.677,[223407000]=225.719,[223407003]=129.409,[223407005]=149.077,[223407026]=26.3094,[223407027]=150.315,[223407050]=139.735,[223407051]=57.8972,[223407052]=136.124,[223415064]=90.1257,[223416245]=22.1949,[223418880]=47.7866,[223418885]=14.2615,[223418955]=73.0534,[223419264]=16.9505,[223419266]=-45.3042,[223419267]=37.5911,[223419269]=44.0432,[223419317]=85.8164,[223419338]=31.9268,[223419339]=24.3675,[223419340]=26.6552,[223419648]=99.404,[223419649]=16.1734,[223419650]=-6.16454,[223419651]=22.2436,[223419652]=37.724,[223419672]=61.2568,[223419674]=24.1767,[223419675]=5.65769,[223419677]=-8.93655,[223419697]=81.4545,[223419698]=22.4709,[223419699]=73.5943,[223419722]=7.72885,[223419723]=59.2404,[223419724]=48.4974,[223420034]=45.9818,[223420036]=47.5064,[223420083]=42.6109,[223420416]=86.212,[223420417]=39.3493,[223420418]=70.8866,[223420440]=60.949,[223420466]=-28.0187,[223420467]=82.7568,[223420469]=36.7576,[223420491]=66.7323,[223420492]=44.0129,[223420800]=74.6832,[223420801]=55.4883,[223420802]=68.7086,[223420803]=47.3574,[223420804]=56.6241,[223420805]=68.7002,[223420825]=30.1364,[223420826]=23.4205,[223420828]=105.366,[223420829]=5.00267,[223420848]=44.2719,[223420849]=59.8716,[223420850]=105.328,[223420851]=77.4637,[223420852]=76.5729,[223420874]=27.8892,[223420875]=81.5982,[223420876]=75.3695,[223443912]=48.3918,[223446912]=54.4835,[223447300]=47.4961,[223447344]=211.673,[223447368]=203.325,[223447728]=19.5673,[223448064]=62.2684,[223448115]=15.2747,[223448449]=120.654,[223448453]=192.577,[223448472]=31.5479,[223448496]=59.7795,[223448524]=11.6865,[223457664]=67.0369,[223457668]=42.3648,[223460736]=57.7485,[223461120]=178.412,[223461121]=110.259,[223461122]=95.2273,[223461123]=54.9285,[223461125]=117.193,[223461169]=55.4923,[223461195]=47.1895,[223461196]=35.654,[223461963]=117.431,[223462272]=173.94,[223462273]=54.8087,[223462275]=117.312,[223462276]=115.83,[223462277]=146.296,[223462296]=23.3452,[223462321]=103.257,[223462323]=25.8319,[223462347]=108.505,[223470387]=50.4341,[223470411]=64.6492,[223471489]=38.2608,[223474944]=83.1372,[223474945]=91.0978,[223474946]=65.9714,[223474947]=76.3665,[223474948]=26.7095,[223474949]=84.9377,[223474968]=55.6,[223474971]=10.067,[223474995]=7.95462,[223474997]=121.501,[223475019]=61.0331,[223475020]=40.391,[223475763]=15.0973,[223476096]=116.776,[223476097]=65.0339,[223476098]=63.2815,[223476099]=71.9488,[223476100]=64.3557,[223476101]=93.0398,[223476120]=128.864,[223476125]=21.6787,[223476144]=83.4111,[223476145]=92.4614,[223476146]=107.68,[223476147]=75.0703,[223476148]=102.277,[223476149]=142.094,[223476170]=51.5536,[223476171]=48.0012,[223476172]=49.9278,[223502592]=98.5933,[223502594]=-6.30971,[223502596]=26.9473,[223502597]=74.9116,[223502616]=90.8332,[223502664]=34.0949,[223503744]=149.452,[223503746]=94.5209,[223503747]=24.5044,[223503768]=140.005,[223503792]=27.9159,[223503797]=163.061,[223503820]=8.56867,[223503821]=83.3719,[223511040]=179.496,[223511424]=142.463,[223511808]=57.455,[223512576]=168.041,[223515648]=124.145,[223515650]=21.2693,[223516032]=127.43,[223516800]=109.224,[223516801]=38.7956,[223516804]=24.2964,[223517184]=132.761,[223517185]=115.923,[223517187]=11.0549,[223517189]=37.6832,[223517235]=69.9809,[223517259]=114.941,[223517568]=132.106,[223517569]=57.948,[223517592]=17.8945,[223517621]=55.6185,[223524864]=33.0331,[223525252]=7.53321,[223526400]=58.4255,[223526784]=22.8186,[223526859]=59.9086,[223529475]=42.9771,[223529476]=20.1838,[223529477]=13.893,[223529496]=13.0536,[223529522]=80.4617,[223529523]=10.7929,[223529546]=83.6585,[223529856]=64.2685,[223529857]=25.9395,[223529858]=27.7372,[223529859]=33.0326,[223529860]=43.3158,[223529861]=62.5838,[223529905]=8.85094,[223529909]=44.7117,[223529931]=30.4284,[223529932]=11.3014,[223530291]=54.5768,[223530315]=92.179,[223530624]=63.8853,[223530625]=11.0657,[223530626]=52.9971,[223530627]=58.0617,[223530628]=36.1829,[223530629]=-21.9214,[223530648]=57.9072,[223530673]=40.3557,[223530675]=13.6912,[223530676]=56.7199,[223530698]=27.4077,[223531008]=67.5822,[223531009]=58.5714,[223531010]=80.09,[223531011]=23.6535,[223531012]=22.9917,[223531013]=44.914,[223531032]=43.3943,[223531056]=74.0072,[223531059]=45.8623,[223531061]=82.0174,[223531082]=29.7609,[223531083]=37.2519,[223531084]=9.68743,[223531392]=95.4743,[223531393]=20.4959,[223531394]=95.0552,[223531416]=4.54937,[223531441]=75.3291,[223531443]=55.0304,[223531444]=42.5114,[223531467]=11.2307,[223531468]=66.8812,[223552512]=190.085,[223552536]=155.383,[223552896]=132.35,[223554048]=133.619,[223557120]=43.0528,[223557123]=12.1397,[223557504]=61.7649,[223557505]=35.7346,[223557509]=14.1264,[223557578]=29.2394,[223558272]=40.7657,[223558273]=65.7504,[223558275]=69.4514,[223558276]=50.035,[223558344]=-8.93045,[223558656]=94.1585,[223558680]=44.9959,[223558709]=47.7095,[223558729]=108.57,[223558730]=7.92458,[223558731]=33.8033,[223559040]=87.2649,[223559041]=109.867,[223559064]=-6.05533,[223559088]=41.8235,[223559112]=88.309,[223559114]=44.5468,[223622016]=46.1376,[223626624]=87.9887,[223627083]=82.5731,[223627396]=66.5893,[223627781]=177.026,[223628164]=119.047,[223628165]=47.4132,[223640523]=20.9333,[223640834]=55.4232,[223641984]=79.3254,[223642059]=6.14176,[223669248]=33.8672,[223669682]=46.8344,[223669685]=15.4929,[223678848]=106.571,[223683456]=171.822,[223683458]=131.602,[223683459]=129.347,[223683460]=34.5288,[223697280]=63.4786,[223697356]=14.9328,[223732608]=64.9142,[223732997]=31.6484,[223733376]=22.0779,[223734172]=50.4709,[223736832]=70.7022,[223737604]=65.568,[223737984]=35.1648,[223738059]=45.2178,[223738368]=110.874,[223738369]=103.386,[223738442]=72.7071,[223738443]=143.319,[223738752]=126.547,[223738753]=117.713,[223738754]=64.328,[223738756]=48.4216,[223738757]=28.1127,[223738803]=38.2248,[223738827]=122.816,[223747968]=17.4177,[223750656]=22.4216,[223750732]=24.4155,[223751040]=91.1739,[223751424]=87.0508,[223751426]=17.1672,[223751808]=89.338,[223751883]=57.843,[223752192]=43.9349,[223752194]=42.6453,[223752195]=73.2832,[223752196]=33.2576,[223752197]=31.6437,[223752240]=21.5386,[223752243]=-26.8616,[223752267]=58.9068,[223752576]=45.1889,[223752579]=32.7507,[223752581]=78.9594,[223752600]=1.83277,[223752625]=7.24356,[223752650]=29.0764,[223752651]=28.105,[223752652]=58.4414,[223773696]=12.8114,[223778688]=25.3249,[223779072]=97.3293,[223779096]=37.8458,[223779842]=39.8472,[223779912]=65.1064,[223780227]=30.7101,[223780272]=16.0728,[223780296]=30.5405,[223788288]=51.9436,[223789440]=143.005,[223792896]=114.264,[223792897]=128.097,[223792900]=65.7951,[223792901]=37.7062,[223794048]=204.616,[223794049]=135.127,[223794050]=84.5678,[223794051]=163.53,[223794052]=138.276,[223794053]=150.211,[223794122]=194.21,[223794123]=144.452,[223803264]=76.4777,[223806720]=66.9306,[223806721]=21.8894,[223806722]=40.6018,[223806723]=79.4853,[223806745]=6.03417,[223806795]=37.3251,[223807128]=9.10483,[223807872]=79.365,[223807873]=22.4079,[223807874]=78.9626,[223807875]=65.9291,[223807877]=67.8741,[223807896]=13.9236,[223807900]=37.7431,[223807921]=52.3804,[223807924]=10.1848,[223807946]=57.1239,[223807947]=4.95203,[223807948]=64.6856,[223829760]=16.4321,[223834368]=24.4486,[223835523]=75.2789,[223835525]=60.8745,[223835568]=33.395,[223843968]=18.7311,[223844356]=94.0889,[223848576]=132.124,[223848580]=52.7159,[223848600]=56.7353,[223848651]=52.1639,[223848960]=101.802,[223848964]=93.9585,[223848965]=111.789,[223849034]=40.4958,[223849344]=116.88,[223849348]=16.2554,[223849418]=122.993,[223857024]=6.02308,[223858176]=4.51699,[223858564]=2.77141,[223861248]=57.8087,[223861322]=-83.5061,[223861324]=31.9954,[223861632]=50.304,[223861683]=136.087,[223861685]=10.8195,[223861708]=19.8849,[223862016]=39.8233,[223862067]=26.0907,[223862400]=37.3826,[223862404]=11.5111,[223862448]=29.8262,[223862452]=120.484,[223862475]=15.8658,[223862476]=7.08481,[223862784]=65.2908,[223862786]=78.6952,[223862787]=53.3084,[223862788]=58.7689,[223862833]=48.7293,[223862834]=67.1945,[223862837]=8.93261,[223862858]=-8.00685,[223862859]=27.1386,[223862860]=47.5316,[223863171]=27.899,[223863173]=36.102,[223863193]=10.4048,[223863219]=49.6254,[223863242]=109.832,[223863243]=-72.7765,[223889280]=58.4521,[223890434]=86.25,[223953792]=40.0658,[223959552]=142.886,[223959627]=102.624,[223959939]=97.2296,[223960012]=92.8154,[223972224]=30.2071,[223972272]=20.5359,[223972299]=51.9402,[223972300]=26.7817,[223973376]=46.2714,[223973451]=31.3287,[223973762]=61.6489,[223973808]=-8.0933,[223973834]=35.529,[224001408]=56.5914,[224015232]=180.265,[224015236]=55.3756,[224015307]=92.4898,[224027906]=14.9418,[224027909]=34.1765,[224027956]=15.0192,[224029059]=10.3439,[224029061]=50.8488,[224029107]=10.0781,[224029130]=-20.6832,[224056704]=9.8279,[224056707]=25.0058,[224064384]=134.534,[224068613]=28.9958,[224068995]=63.5552,[224068997]=23.6296,[224069376]=38.4626,[224069760]=141.519,[224069835]=54.1469,[224070146]=176.054,[224070147]=129.708,[224070149]=126.549,[224070528]=187.137,[224070529]=112.066,[224070533]=57.6786,[224078208]=81.9475,[224079365]=26.4221,[224079820]=15.1348,[224082432]=108.221,[224082435]=79.6615,[224082816]=68.6785,[224082817]=12.4104,[224082867]=45.0764,[224082892]=56.81,[224083200]=67.9732,[224083201]=65.5233,[224083202]=51.0661,[224083203]=48.8491,[224083204]=57.8193,[224083205]=65.2752,[224083251]=79.0984,[224083584]=25.5316,[224083586]=66.4898,[224083635]=46.0998,[224083968]=62.0206,[224083969]=73.848,[224083973]=73.5341,[224083992]=15.9355,[224084018]=28.1628,[224084021]=46.7107,[224084042]=26.8206,[224084043]=29.2123,[224084352]=71.2259,[224084353]=58.8395,[224084354]=36.6855,[224084355]=64.0779,[224084356]=79.2277,[224084357]=72.0314,[224084376]=11.1526,[224084402]=77.0034,[224084403]=82.8302,[224084427]=59.6376,[224110080]=35.5311,[224110848]=92.6789,[224110850]=20.7648,[224111616]=83.3672,[224111617]=40.0317,[224111618]=134.316,[224111619]=62.0065,[224111620]=23.0698,[224111621]=16.8473,[224112000]=114.257,[224112002]=32.4612,[224112003]=64.5444,[224112005]=141.805,[224112072]=83.2684,[224112076]=1.28049,[224120068]=91.1721,[224121218]=94.5939,[224124672]=124.223,[224124674]=49.5906,[224124675]=20.9228,[224124676]=66.0225,[224124677]=30.0736,[224125056]=124.026,[224125824]=185.436,[224125825]=157.323,[224125826]=180.634,[224125827]=169.534,[224125828]=126.461,[224125829]=97.1259,[224133888]=97.1945,[224135040]=15.1151,[224135045]=15.9796,[224138112]=15.8286,[224138496]=79.3751,[224138497]=61.9936,[224138499]=51.8414,[224138500]=62.2071,[224138501]=66.2177,[224138544]=49.3071,[224138545]=105.58,[224138546]=103.209,[224138547]=50.7356,[224138549]=54.441,[224138882]=83.0619,[224139648]=96.6995,[224139649]=95.5843,[224139650]=83.6912,[224139651]=63.533,[224139652]=67.3504,[224139653]=72.0499,[224139698]=105.409,[224139699]=37.7056,[224139700]=12.803,[224139722]=10.1557,[224139723]=56.0607,[224166146]=33.4845,[224166147]=88.5153,[224167296]=158.295,[224167297]=70.6353,[224167299]=137.218,[224167301]=68.8087,[224174592]=208.548,[224175746]=12.398,[224176128]=149.496,[224176131]=9.66256,[224179200]=114.485,[224179275]=154.258,[224179584]=112.069,[224179968]=40.6919,[224179969]=30.4533,[224180352]=152.982,[224180357]=71.8668,[224180427]=67.2218,[224180736]=161.14,[224180739]=13.6431,[224180740]=55.0813,[224180741]=99.6095,[224180812]=44.9612,[224181120]=154.351,[224181125]=107.638,[224189235]=58.8896,[224193024]=60.522,[224193026]=19.3505,[224193028]=13.7814,[224193029]=17.8019,[224193072]=18.9279,[224193075]=50.3373,[224193408]=84.4022,[224193409]=71.3108,[224193410]=71.7092,[224193411]=57.2396,[224193412]=34.3985,[224193413]=8.44157,[224193458]=47.5597,[224193460]=35.6484,[224193482]=11.4958,[224193483]=34.3324,[224193792]=117.271,[224193793]=31.5062,[224193797]=18.3042,[224193842]=62.9218,[224193867]=35.6783,[224194176]=73.7995,[224194178]=31.1698,[224194180]=2.61158,[224194181]=67.2521,[224194226]=8.52373,[224194228]=60.0891,[224194229]=75.62,[224194251]=-38.3056,[224194252]=27.3862,[224194560]=62.0828,[224194563]=67.0108,[224194565]=44.7493,[224194612]=58.8252,[224194946]=73.1842,[224194949]=17.4615,[224194968]=47.7223,[224194969]=8.68816,[224194993]=107.711,[224216112]=138.006,[224216448]=51.681,[224217600]=50.9653,[224220675]=22.9368,[224220744]=46.013,[224220748]=13.3241,[224221056]=65.1745,[224221057]=13.9975,[224221058]=42.4625,[224221440]=57.029,[224221824]=61.73,[224221826]=40.4737,[224221827]=68.3165,[224221829]=69.2802,[224221852]=36.3739,[224221872]=59.2653,[224222208]=127.282,[224222209]=77.4132,[224222210]=140.747,[224222211]=50.4826,[224222212]=60.9361,[224222213]=90.3069,[224222232]=4.1859,[224222236]=-2.76571,[224222280]=129.649,[224222595]=25.2093,[224222597]=159.429,[224305536]=-3.7133,[224305539]=35.0118,[224332416]=39.1473,[224333184]=4.25036,[224333186]=29.0546,[224360837]=3.84188,[224388480]=22.7048,[224388481]=18.0379,[224396160]=22.5832,[224400771]=58.9033,[224401541]=19.7992,[224401922]=41.7406,[224402304]=134.93,[224414666]=15.8659,[224415050]=11.8248,[224415051]=7.59567,[224415360]=20.0646,[224415434]=36.6835,[224415744]=62.3074,[224415796]=58.4258,[224415819]=20.004,[224416130]=54.7064,[224416133]=2.53388,[224416176]=10.549,[224416202]=50.9508,[224416203]=-12.3054,[224442240]=82.3473,[224442264]=38.1799,[224443777]=59.1596,[224443780]=41.7102,[224451840]=24.5359,[224456448]=105.59,[224457600]=120.911,[224457603]=88.8063,[224457605]=28.3197,[224466820]=14.4576,[224470272]=199.398,[224470275]=18.0419,[224471426]=90.5854,[224471429]=86.963,[224471473]=29.7473,[224471475]=42.5673,[224471477]=-11.201,[224471498]=-0.206929,[224471499]=20.4523,[224471500]=-11.3202,[224497924]=75.7926,[224499072]=79.1754,[224507979]=76.5588,[224508363]=62.2062,[224510976]=96.852,[224511051]=55.24,[224511361]=16.5715,[224511363]=84.2777,[224512128]=73.7248,[224512177]=12.575,[224512203]=41.6395,[224512587]=58.1617,[224520627]=4.66494,[224521011]=3.60246,[224524801]=43.2093,[224525184]=170.221,[224525957]=65.3172,[224526002]=33.4316,[224526026]=17.8293,[224526336]=5.9327,[224526338]=56.5183,[224526341]=10.2954,[224526384]=73.1718,[224526387]=-0.000594048,[224526389]=10.3559,[224526411]=9.18716,[224526412]=59.2597,[224552880]=41.7072,[224553601]=56.6898,[224553986]=73.5616,[224554056]=18.2008,[224635443]=28.278,[224635828]=7.45191,[224636211]=61.487,[224636928]=45.7002,[224636979]=36.093,[224636980]=20.1005,[224637312]=40.2368,[224637364]=10.3981,[224664960]=109.979,[224691456]=60.2252,[224691457]=50.3452,[224691458]=33.18,[224691459]=52.5066,[224691460]=57.0676,[224691461]=57.7619,[224692608]=9.26847,[224692610]=-8.85252,[224719488]=16.8826,[224720328]=96.1538,[224732549]=41.7871,[224732928]=10.2678,[224733698]=71.213,[224733699]=171.595,[224733771]=91.2858,[224733772]=15.5821,[224734080]=103.34,[224734082]=39.484,[224734085]=103.206,[224734156]=66.4281,[224745984]=47.5949,[224746368]=37.9491,[224746369]=57.9829,[224746370]=64.7186,[224746373]=57.4174,[224746392]=59.9612,[224746752]=61.3822,[224746753]=12.4084,[224746754]=32.7235,[224746757]=37.5508,[224746803]=10.2167,[224747137]=33.3229,[224747210]=106.42,[224747520]=46.7731,[224747521]=41.6971,[224747522]=99.9263,[224747525]=35.4973,[224747569]=7.51515,[224747572]=45.3351,[224747594]=125.342,[224747595]=64.0022,[224747596]=32.7905,[224747904]=69.4238,[224747905]=22.7449,[224747906]=34.5562,[224747907]=27.0284,[224747952]=31.6902,[224747955]=25.5882,[224747957]=43.9486,[224747978]=29.582,[224747979]=105.92,[224747980]=20.2628,[224773632]=19.5815,[224774018]=70.077,[224774404]=35.7666,[224774451]=16.9245,[224774784]=56.9844,[224774789]=87.0179,[224775168]=75.745,[224775169]=39.0315,[224775172]=10.6086,[224775173]=41.2387,[224775216]=88.1539,[224775244]=53.6211,[224775552]=81.7141,[224775553]=141.957,[224775554]=44.5241,[224775556]=50.2233,[224775576]=20.0968,[224784768]=90.1327,[224788224]=54.899,[224789376]=47.3423,[224789378]=116.036,[224797440]=25.9703,[224798596]=26.4255,[224802048]=56.7266,[224802049]=54.8827,[224802050]=45.6854,[224802051]=50.7635,[224802052]=14.0612,[224802053]=53.6264,[224802099]=19.737,[224802123]=15.7822,[224803201]=19.8186,[224803202]=44.5145,[224803203]=20.8526,[224803205]=121.28,[224803251]=96.0623,[224803275]=48.1623,[224826244]=19.4591,[224829696]=40.2736,[224830848]=51.3291,[224830849]=71.939,[224830851]=59.4265,[224830853]=132.446,[224843136]=53.4613,[224843141]=22.4793,[224843904]=83.3891,[224843905]=33.4131,[224843909]=23.4259,[224843979]=35.3114,[224844289]=56.1297,[224851971]=123.128,[224852352]=95.2031,[224852403]=108.07,[224852427]=95.0156,[224852787]=76.9743,[224853504]=58.2599,[224856577]=30.0713,[224856578]=64.3074,[224856579]=43.1106,[224856627]=20.8292,[224856651]=58.4926,[224856960]=66.571,[224856961]=62.6848,[224856962]=71.6678,[224856964]=46.3398,[224856965]=16.7306,[224857011]=73.8507,[224857012]=9.50368,[224857346]=45.2352,[224857728]=47.3522,[224857731]=100.837,[224857778]=31.5149,[224857803]=8.3685,[224858112]=97.0721,[224858117]=4.38269,[224858136]=70.9206,[224858163]=96.9936,[224858164]=10.588,[224858186]=50.1208,[224858187]=9.36036,[224858496]=46.4182,[224858501]=61.3846,[224884224]=28.6578,[224884611]=15.2961,[224884613]=60.6673,[224885376]=96.0455,[224885377]=16.3712,[224885379]=53.4503,[224885760]=108.918,[224885762]=59.3509,[224885808]=80.8071,[224885832]=35.6267,[224944896]=26.184,[224945666]=75.5739,[224945669]=12.9312,[224946048]=111.176,[224946052]=19.724,[224946077]=31.109,[224949121]=88.7927,[224949123]=14.5895,[224949124]=45.0023,[224949195]=28.8605,[224949504]=65.4658,[224949528]=33.0163,[224949579]=31.8067,[224950272]=86.3776,[224950273]=14.4107,[224950276]=6.77815,[224950277]=8.82381,[224950296]=16.1271,[224950346]=18.6005,[224950347]=79.9497,[224950656]=110.031,[224950657]=10.4603,[224950658]=16.183,[224950659]=10.6186,[224950660]=2.01887,[224950661]=36.684,[224950731]=40.206,[224951424]=3.16997,[224951811]=2.43195,[224953803]=70.7901,[224954885]=36.1606,[224957952]=-5.10237,[224957955]=57.3319,[224958336]=-12.7165,[224958338]=-7.84051,[224958339]=-66.0513,[224958341]=-3.25027,[224958387]=0.585102,[224958720]=-6.1793,[224958723]=-55.3119,[224958724]=-38.3042,[224958771]=14.874,[224958796]=-43.7946,[224959104]=8.02581,[224959128]=1.00094,[224959490]=-6.95297,[224959492]=-58.5938,[224959493]=-129.848,[224959538]=-25.5941,[224959872]=13.3109,[224959875]=25.1623,[224959898]=2.76721,[224959899]=21.7836,[224959923]=2.68152,[224961024]=5.13359,[224962560]=5.80022,[224962561]=-14.4862,[224962564]=-30.3022,[224962565]=-3.3968,[224962589]=10.7575,[224962608]=-35.8061,[224962611]=-2.21636,[224962635]=-37.3515,[224962944]=0.862541,[224962945]=8.52717,[224962948]=31.8061,[224962949]=-6.63749,[224962969]=-10.3732,[224962972]=46.4677,[224962992]=-40.1725,[224962993]=19.0243,[224962995]=3.34026,[224963018]=13.2986,[224963019]=-6.96856,[224963020]=-0.772071,[224963328]=22.8731,[224963329]=0.27308,[224963332]=31.201,[224963333]=10.1794,[224963352]=18.8184,[224963354]=36.4215,[224963357]=-4.49595,[224963377]=-14.575,[224963380]=2.12461,[224963403]=-7.71982,[224963404]=14.7012,[224963712]=0.452838,[224963713]=6.03039,[224963736]=8.22763,[224964096]=46.7827,[224964097]=-32.1315,[224964099]=2.1537,[224964100]=0.645278,[224964120]=56.9288,[224964122]=-50.6364,[224964125]=1.39709,[224964144]=-5.42674,[224964145]=-7.713,[224964146]=46.3551,[224964147]=-10.0459,[224964148]=-18.2316,[224964171]=26.5241,[224964172]=20.3401,[224964480]=56.6226,[224964481]=-9.03475,[224964482]=7.3239,[224964484]=20.6779,[224964505]=37.2806,[224964509]=0.807414,[224964529]=23.0796,[224964554]=46.4731,[224964555]=-102.078,[224964915]=4.88497,[224965248]=-55.4837,[224965249]=33.6981,[224965299]=-15.5942,[224965632]=6.78132,[224965633]=-5.60952,[224965635]=2.96061,[224965661]=27.8604,[224967168]=-40.8757,[224967173]=26.3124,[224967192]=-102.359,[224967193]=5.97249,[224967553]=7.21692,[224967556]=-10.3666,[224967576]=19.5233,[224967605]=13.3316,[224967627]=-0.231653,[224967936]=38.6922,[224967937]=7.70084,[224967939]=-21.0145,[224967940]=14.2262,[224967960]=-55.2807,[224967965]=33.6362,[224967984]=18.5611,[224968010]=30.4991,[224968321]=-1.59113,[224968704]=-0.523171,[224968705]=-5.24977,[224968706]=-24.989,[224968707]=-20.6104,[224968708]=-8.94431,[224968728]=-33.2192,[224968729]=0.273947,[224968730]=-4.79923,[224968732]=7.13798,[224968752]=-3.28733,[224968753]=2.02038,[224968754]=5.48841,[224968757]=-9.19816,[224968778]=0.49599,[224968779]=-31.5032,[224969088]=0.179492,[224969089]=-21.9172,[224969090]=-6.04088,[224969091]=-31.2956,[224969092]=-34.1322,[224969093]=-8.71092,[224969112]=10.4456,[224969113]=-26.7363,[224969114]=-25.4283,[224969115]=-13.3146,[224969117]=-0.824734,[224969136]=-20.6328,[224969137]=-7.1911,[224969139]=-20.5394,[224969141]=-12.5806,[224969162]=4.74693,[224969163]=-24.4581,[224969164]=-37.7669,[224969496]=-7.81627,[224969858]=57.12,[224970240]=21.3982,[224986824]=-114.664,[224987136]=26.7047,[224987160]=65.0006,[224987520]=39.2241,[224990208]=3.60412,[224990597]=19.3301,[224990616]=1.55967,[224990640]=40.7455,[224991024]=18.702,[224991744]=32.0083,[224991748]=7.70126,[224991749]=14.4373,[224991768]=-17.0075,[224991795]=-44.1819,[224991816]=-20.8875,[224991818]=-0.369779,[224992128]=23.113,[224992129]=12.0559,[224992200]=17.9568,[224993284]=10.3436,[224995200]=22.0194,[224995584]=55.3862,[224995608]=16.5869,[224995656]=8.98455,[224996808]=-0.465513,[224996812]=4.6267,[225000192]=15.1644,[225001347]=69.3709,[225004800]=96.6984,[225004803]=9.1102,[225005953]=107.06,[225005954]=21.4637,[225005955]=3.00779,[225014020]=2.28171,[225015168]=-16.9892,[225015170]=32.3833,[225015173]=63.4305,[225015194]=11.2488,[225015242]=-13.5803,[225015243]=-137.155,[225015244]=-10.5121,[225016320]=40.0605,[225018624]=30.5067,[225018627]=3.76264,[225018629]=54.1246,[225018648]=36.6629,[225018672]=39.5684,[225018674]=-1.63024,[225018699]=11.2705,[225019776]=25.3391,[225019777]=27.5769,[225019778]=10.9457,[225019779]=-49.7655,[225019780]=8.14513,[225019781]=41.8872,[225019800]=0.416401,[225019801]=-58.9319,[225019803]=46.3144,[225019824]=-87.8122,[225019850]=-111.986,[225019851]=12.6313,[225020928]=35.2339,[225020931]=6.63785,[225020932]=6.22866,[225022848]=20.7925,[225023232]=44.539,[225023233]=25.9773,[225023235]=35.0999,[225023236]=54.2614,[225023237]=48.9829,[225023256]=86.1214,[225023259]=8.75059,[225024384]=-6.11721,[225024385]=1.78406,[225024386]=7.97476,[225024387]=-13.0927,[225024388]=-4.44936,[225024389]=13.1856,[225024408]=12.2811,[225024433]=17.6493,[225024458]=33.5333,[225024459]=-2.77803,[225025539]=17.8053,[225042888]=-5.12546,[225046274]=-7.95565,[225046276]=29.0775,[225047424]=62.4987,[225052032]=20.9345,[225052056]=-1.73852,[225052057]=15.7793,[225055155]=18.7122,[225055538]=19.9899,[225055564]=31.781,[225056258]=79.8597,[225056282]=32.0662,[225056307]=102.767,[225056640]=158.624,[225056644]=36.5784,[225056645]=38.5365,[225056664]=99.9741,[225056691]=76.1897,[225056716]=60.635,[225059712]=42.2536,[225060096]=121.083,[225060097]=37.4493,[225060147]=46.3069,[225060171]=63.8249,[225060480]=12.9529,[225060864]=90.9722,[225060915]=80.6047,[225060939]=19.701,[225060940]=19.7778,[225061248]=161.971,[225061249]=112.148,[225061250]=4.46647,[225061252]=28.0308,[225061253]=52.9133,[225061272]=177.927,[225061273]=18.1862,[225061274]=34.8486,[225061275]=1.88997,[225061276]=8.20949,[225061277]=8.77548,[225061299]=113.704,[225061323]=132.956,[225062400]=26.5282,[225062403]=14.8681,[225064011]=81.3862,[225064395]=86.9465,[225065472]=45.7897,[225068568]=10.2755,[225068931]=-16.6136,[225068933]=-53.428,[225068978]=-2.0339,[225069003]=1.55969,[225069312]=57.0278,[225069363]=-20.5062,[225069386]=25.7961,[225069696]=11.0733,[225069699]=-23.5869,[225069720]=18.9602,[225069748]=-49.1385,[225070080]=-12.4574,[225070082]=-44.8815,[225070083]=-47.104,[225070085]=-6.72997,[225070131]=-62.193,[225070154]=39.7086,[225070155]=44.1508,[225070466]=-85.8145,[225070467]=11.3701,[225070468]=-27.662,[225070469]=10.01,[225070488]=7.45592,[225070512]=-87.6316,[225070514]=18.3589,[225070515]=-25.104,[225070539]=5.65288,[225070922]=3.24351,[225071232]=61.0615,[225071256]=-19.6095,[225073153]=32.3323,[225073154]=74.5819,[225073201]=6.45153,[225073226]=-14.9136,[225073227]=-3.97521,[225073536]=75.5324,[225073537]=33.0422,[225073538]=1.1621,[225073539]=40.2969,[225073563]=-67.854,[225073587]=15.3732,[225073610]=24.6267,[225073920]=63.8057,[225073948]=21.6362,[225073969]=33.0122,[225073971]=33.4644,[225073994]=13.1844,[225073995]=11.4136,[225073996]=35.4077,[225074304]=40.5714,[225074306]=-19.9983,[225074307]=31.6524,[225074309]=0.745636,[225074329]=65.2114,[225074331]=-8.08344,[225074352]=20.8629,[225074355]=45.8846,[225074688]=25.8797,[225074690]=-24.2391,[225074691]=-1.34063,[225074692]=8.5564,[225074693]=13.0445,[225074712]=19.6893,[225074713]=-0.495709,[225074717]=7.29786,[225074736]=-21.8443,[225074738]=40.301,[225074739]=-30.4402,[225074762]=8.47549,[225074763]=11.2885,[225075072]=32.3223,[225075073]=42.9537,[225075074]=-17.9559,[225075075]=9.98943,[225075076]=41.5118,[225075077]=41.6644,[225075096]=39.1854,[225075097]=14.4824,[225075100]=-11.3101,[225075120]=-6.01381,[225075121]=14.3399,[225075122]=0.164369,[225075123]=42.088,[225075146]=9.61698,[225075147]=-28.6715,[225075148]=38.5235,[225075456]=-58.2617,[225075459]=5.51675,[225075840]=32.3439,[225075845]=19.2939,[225075891]=64.2786,[225075915]=10.3091,[225076224]=11.7188,[225076248]=17.4843,[225076299]=13.5963,[225077760]=-58.2578,[225077765]=9.58382,[225077784]=-13.6913,[225077785]=9.62911,[225077787]=-49.7505,[225077811]=-13.4822,[225077835]=-3.00203,[225078144]=-14.9499,[225078145]=101.667,[225078146]=8.657,[225078148]=93.8185,[225078168]=0.413419,[225078169]=7.87383,[225078170]=3.78761,[225078193]=32.2344,[225078195]=-61.9631,[225078196]=-7.56218,[225078197]=-1.00003,[225078218]=-30.5993,[225078219]=24.2276,[225078528]=33.3739,[225078529]=42.5724,[225078530]=-8.04564,[225078532]=-6.37474,[225078552]=50.3261,[225078553]=19.3442,[225078554]=33.4327,[225078576]=36.4154,[225078581]=-8.26126,[225078604]=-2.52018,[225078912]=-0.499971,[225078913]=-9.09258,[225078914]=-44.3711,[225078937]=-24.8718,[225078961]=-0.89694,[225078962]=-0.731804,[225078987]=-9.84447,[225078988]=-26.0672,[225079296]=7.66366,[225079297]=-14.7497,[225079298]=-12.3946,[225079300]=-25.4428,[225079301]=-1.64668,[225079320]=12.0578,[225079321]=-16.9837,[225079344]=3.04638,[225079345]=-23.2031,[225079347]=6.17503,[225079349]=23.1629,[225079370]=-27.5228,[225079371]=-32.318,[225079372]=-30.7704,[225079680]=-27.0239,[225079681]=11.5443,[225079682]=-23.1351,[225079683]=7.11062,[225079684]=19.2287,[225079685]=33.1242,[225079705]=10.8414,[225079706]=74.2781,[225079728]=-8.44494,[225079729]=4.37081,[225079731]=-9.40822,[225079732]=-7.43736,[225079733]=26.513,[225079754]=7.70727,[225079755]=-31.5664,[225079756]=16.4139,[225080064]=-5.24291,[225097418]=12.2195,[225097728]=41.13,[225097757]=2.08168,[225101184]=70.2413,[225101568]=197.603,[225101592]=132.881,[225102336]=41.7404,[225102340]=3.26865,[225102408]=38.274,[225102411]=10.2437,[225102720]=36.5961,[225102770]=67.8496,[225103896]=33.4445,[225105792]=79.2786,[225106560]=-28.1866,[225106946]=37.068,[225106968]=50.2258,[225106992]=3.13865,[225107017]=-44.9878,[225107328]=21.9325,[225107376]=20.5041,[225110784]=22.0088,[225111936]=88.0572,[225111938]=69.0227,[225112011]=24.4838,[225115392]=96.4725,[225116544]=89.8191,[225116619]=4.37142,[225117771]=0.849199,[225120024]=91.4028,[225120075]=101.659,[225124608]=57.4654,[225124611]=-21.9374,[225124612]=20.0634,[225125760]=67.6488,[225125786]=-68.6684,[225126963]=4.44716,[225129216]=108.314,[225129220]=7.45815,[225129240]=13.1514,[225129264]=-19.1265,[225129265]=7.38988,[225129267]=-12.0686,[225129291]=12.0918,[225130368]=45.353,[225130369]=-41.2646,[225130371]=2.48733,[225130373]=6.90843,[225130392]=20.8003,[225130418]=-2.58931,[225130419]=19.6168,[225130420]=18.2486,[225130442]=29.9741,[225130443]=5.94895,[225130444]=-9.41364,[225131521]=99.0313,[225131571]=4.75492,[225133824]=1.89634,[225133825]=53.0567,[225133827]=23.6341,[225133848]=-7.5241,[225133851]=3.34182,[225133876]=82.7287,[225133899]=20.3396,[225134976]=-10.8434,[225134977]=4.27392,[225134978]=-29.2492,[225134979]=4.22611,[225135000]=-7.13475,[225135024]=14.0484,[225135025]=13.8818,[225135027]=30.3788,[225135028]=-4.67144,[225135029]=13.7647,[225135050]=22.137,[225135051]=17.9649,[225135052]=-2.17217,[225136128]=-13.7787,[225136178]=-23.2478,[225153408]=102.312,[225153457]=35.2612,[225166466]=70.3085,[225166848]=118.926,[225166850]=47.2145,[225168384]=78.4995,[225169920]=26.9647,[225169922]=12.9875,[225170304]=121.753,[225170355]=18.0996,[225170688]=39.5691,[225171072]=11.8847,[225171074]=-3.75867,[225171146]=14.7226,[225171457]=99.6377,[225171531]=9.12599,[225172608]=129.339,[225179141]=2.63241,[225179211]=-33.8783,[225179212]=0.664785,[225179520]=-6.96111,[225179522]=-5.19517,[225179595]=-13.4644,[225180675]=14.1141,[225180723]=0.748288,[225181130]=56.717,[225181824]=57.5595,[225181875]=9.02247,[225181900]=19.9052,[225183744]=-14.0121,[225183746]=-9.94422,[225183747]=5.08348,[225183795]=-42.9981,[225183819]=-4.61513,[225183820]=17.0989,[225184129]=24.0242,[225184131]=7.82726,[225184132]=18.8985,[225184133]=-26.0397,[225184155]=-22.8909,[225184202]=-4.06014,[225184203]=26.1398,[225184204]=31.3646,[225184515]=-4.36388,[225184517]=17.4988,[225184539]=-4.10493,[225184563]=17.1276,[225184587]=18.7435,[225184588]=18.9629,[225184896]=25.8668,[225184898]=-12.1946,[225184899]=12.7221,[225184900]=-59.134,[225184901]=4.84371,[225184944]=-51.0036,[225184945]=-28.8022,[225184972]=-11.2986,[225185280]=-15.426,[225185282]=4.11963,[225185283]=-6.38452,[225185284]=-27.5308,[225185285]=11.66,[225185304]=20.1649,[225185305]=16.6851,[225185306]=-4.9519,[225185328]=-141.73,[225185331]=-7.36129,[225185354]=-30.8837,[225185355]=45.5244,[225185356]=-30.397,[225185664]=-12.1088,[225185665]=17.9542,[225185667]=-24.8147,[225185668]=11.0992,[225185689]=31.6481,[225185738]=45.4771,[225185740]=-14.3958,[225186123]=-79.2145,[225186432]=-16.27,[225186434]=30.9274,[225186483]=-44.3406,[225186818]=25.3121,[225188353]=1.61245,[225188357]=10.3328,[225188400]=-19.2469,[225188403]=-4.36346,[225188426]=-21.341,[225188427]=19.2698,[225188428]=-4.82518,[225188736]=-12.9832,[225188737]=25.9762,[225188739]=32.3519,[225188761]=21.5034,[225188787]=19.1646,[225188810]=-3.96155,[225188812]=6.99171,[225189121]=-23.5579,[225189124]=-3.95028,[225189144]=-16.9522,[225189195]=52.5107,[225189196]=54.7335,[225189505]=6.45081,[225189506]=-3.1444,[225189507]=-19.5791,[225189552]=-0.647209,[225189553]=16.2998,[225189578]=-6.84897,[225189579]=-37.3528,[225189580]=3.37917,[225189888]=-2.44342,[225189889]=-25.1227,[225189890]=-9.67122,[225189891]=-12.1804,[225189892]=1.96117,[225189893]=-11.3202,[225189912]=11.5554,[225189936]=22.2255,[225189962]=-45.7636,[225189963]=-9.38472,[225189964]=-5.04971,[225190272]=14.2302,[225190275]=-3.04913,[225190346]=17.3807,[225190348]=15.782,[225190656]=-5.80241,[225190661]=-1.16006,[225190680]=-3.10666,[225190731]=-0.926162,[225191115]=-0.613304,[225207987]=9.81119,[225208320]=20.1059,[225208321]=-46.6417,[225208322]=-30.7528,[225208325]=1.77947,[225208344]=20.225,[225208392]=1.17285,[225208706]=20.0467,[225209472]=3.10259,[225211392]=10.2577,[225211776]=-10.6343,[225211780]=8.18881,[225211800]=11.0595,[225211848]=38.7718,[225212546]=-36.0237,[225212928]=-3.25035,[225212931]=-10.4465,[225213001]=-14.8234,[225213002]=27.7432,[225213384]=-41.3108,[225214080]=83.6914,[225214157]=22.5969,[225216387]=-2.04269,[225216432]=3.60146,[225217224]=24.8381,[225217537]=-9.03971,[225217538]=0.942015,[225217608]=-15.0199,[225239808]=-13.7798,[225239809]=17.0741,[225239832]=23.388,[225240961]=-5.31569,[225240985]=19.2417,[225243699]=-5.68282,[225244416]=2.22708,[225245568]=-0.0557275,[225245569]=1.58031,[225245620]=1.86428,[225264005]=79.4919,[225275904]=11.3594,[225276696]=7.28739,[225277442]=89.5595,[225277824]=111.649,[225280897]=65.1761,[225280901]=30.5944,[225281280]=120.425,[225282048]=169.883,[225282432]=53.9822,[225285888]=80.6892,[225289728]=65.0899,[225289733]=7.52228,[225289779]=-86.4643,[225290116]=56.4775,[225290139]=-9.03471,[225290141]=8.03347,[225290496]=-5.60365,[225290498]=-8.22557,[225290499]=17.0411,[225290501]=6.96863,[225290525]=2.27029,[225290880]=34.133,[225290904]=-7.75236,[225291264]=7.9441,[225291268]=-248.48,[225291269]=39.0406,[225291288]=17.6989,[225291312]=9.60963,[225291315]=-0.832011,[225291648]=10.2233,[225291651]=-47.5783,[225291652]=6.28903,[225291674]=28.099,[225291699]=6.85678,[225292800]=3.91488,[225292826]=18.6577,[225292875]=9.7467,[225294337]=20.4395,[225294339]=6.35349,[225294360]=-33.7532,[225294387]=75.7067,[225294720]=21.7167,[225294721]=-54.5411,[225294723]=8.77087,[225294725]=34.7553,[225294744]=30.8292,[225294748]=0.572792,[225294749]=8.97594,[225294768]=22.3739,[225294772]=43.4792,[225294794]=18.4759,[225294795]=23.3293,[225294796]=18.4576,[225295104]=20.9067,[225295106]=3.90118,[225295108]=54.0961,[225295128]=58.4333,[225295129]=1.80287,[225295132]=-3.1869,[225295133]=22.2203,[225295152]=-8.30465,[225295155]=-18.1507,[225295157]=-0.620123,[225295178]=10.2508,[225295180]=-30.8525,[225295492]=34.0476,[225295516]=-1.49175,[225295540]=17.4152,[225295541]=5.18664,[225295872]=-12.4758,[225295873]=9.35813,[225295874]=0.483828,[225295875]=-11.5235,[225295877]=36.4247,[225295897]=41.9452,[225295900]=-24.9353,[225295920]=7.68616,[225295921]=-15.5794,[225295924]=2.56701,[225295946]=-1.47411,[225295948]=10.4949,[225296256]=18.2086,[225296257]=-0.850711,[225296258]=27.0049,[225296259]=-40.2139,[225296260]=20.929,[225296261]=52.5072,[225296280]=-2.62315,[225296283]=-28.3484,[225296285]=48.2016,[225296304]=-32.6658,[225296305]=-11.6307,[225296309]=19.7493,[225296330]=-14.5691,[225296331]=-45.3403,[225296332]=-30.02,[225297025]=8.66588,[225297410]=14.166,[225297412]=25.5152,[225297458]=-3.89429,[225297459]=2.27245,[225297483]=1.92532,[225298995]=43.392,[225299328]=26.6598,[225299329]=-12.5654,[225299332]=15.3778,[225299333]=-25.3839,[225299352]=19.3079,[225299378]=3.91462,[225299402]=1.72859,[225299403]=13.2205,[225299404]=-17.6147,[225299712]=13.681,[225299713]=24.4514,[225299714]=1.58075,[225299716]=14.7112,[225299717]=17.9149,[225299738]=76.6861,[225299762]=26.13,[225299787]=-3.9483,[225300096]=-9.85564,[225300097]=12.592,[225300099]=-64.1993,[225300120]=15.1115,[225300124]=-57.796,[225300147]=-0.813899,[225300480]=0.587728,[225300481]=-13.7926,[225300482]=-1.88327,[225300483]=-17.7602,[225300484]=1.58196,[225300485]=-1.77655,[225300504]=5.67901,[225300505]=4.96584,[225300509]=-16.8326,[225300528]=-7.81356,[225300554]=-110.873,[225300555]=4.75716,[225300864]=15.8611,[225300865]=-18.0405,[225300866]=-11.6703,[225300867]=-16.1068,[225300869]=-17.2343,[225300888]=-3.57514,[225300889]=-28.2128,[225300891]=6.76151,[225300912]=-17.9136,[225300913]=18.9183,[225300914]=-2.19597,[225300915]=-3.74695,[225300938]=-2.07533,[225300939]=10.1091,[225300940]=-3.59115,[225301633]=24.561,[225320115]=3.37987,[225320448]=1.97027,[225322032]=-2.37694,[225322369]=42.0012,[225322371]=-1.85099,[225322753]=24.3298,[225323520]=12.6493,[225323544]=11.6703,[225323592]=31.3801,[225323904]=-13.1349,[225323928]=-35.4729,[225323929]=18.0207,[225323952]=-10.2881,[225323976]=63.4584,[225325080]=-0.217142,[225326593]=4.936,[225326616]=5.97176,[225326981]=1.6234,[225327049]=1.22672,[225328129]=10.8593,[225328176]=0.67797,[225328512]=-0.0626593,[225328584]=33.3035,[225331972]=56.756,[225345795]=132.888,[225345816]=98.1934,[225345843]=1.73465,[225346944]=-0.341837,[225346947]=32.7158,[225346948]=29.1768,[225346971]=-12.3656,[225348098]=49.2525,[225348100]=3.0175,[225350016]=65.0607,[225350400]=82.2568,[225350401]=33.6357,[225350403]=56.8274,[225350405]=30.5464,[225350429]=26.2024,[225350450]=-8.21829,[225351552]=41.9726,[225351553]=23.1461,[225351554]=-5.59625,[225351555]=3.56977,[225351556]=-5.68442,[225351557]=13.7357,[225351576]=17.965,[225351577]=-6.0484,[225351603]=26.764,[225351604]=15.4124,[225352704]=28.9608,[225355008]=-36.3915,[225355009]=25.5359,[225355011]=-52.0225,[225355012]=15.9253,[225355013]=40.7619,[225355059]=-3.89147,[225356160]=9.47825,[225356161]=-32.6479,[225356162]=3.72103,[225356163]=11.9619,[225356164]=4.0594,[225356165]=-27.1226,[225356184]=-43.8452,[225356185]=30.081,[225356208]=8.76425,[225356209]=-19.9107,[225356210]=-78.5868,[225357314]=-33.832,[225375744]=2.59876,[225378048]=125.84,[225379200]=-11.1194,[225379202]=-13.3981,[225379228]=-15.1027,[225380355]=4.52549,[225382659]=8.9921,[225386496]=8.84578,[225386880]=15.0914,[225386904]=95.2255,[225387266]=47.0419,[225387315]=19.8524,[225387339]=23.7541,[225388032]=137.275,[225388416]=159.063,[225388440]=41.8477,[225388467]=154.557,[225388491]=54.5832,[225391488]=100.158,[225391872]=88.7768,[225391873]=101.725,[225391896]=118.552,[225391923]=145.941,[225391947]=52.6997,[225392261]=70.4787,[225392280]=94.5648,[225392640]=173.394,[225392664]=29.8338,[225392691]=107.914,[225393024]=83.9692,[225393029]=152.376,[225393048]=133.916,[225393072]=14.2448,[225393075]=163.574,[225393076]=10.7263,[225393098]=1.87527,[225393099]=133.421,[225394176]=111.268,[225395712]=58.0787,[225396096]=66.9813,[225396147]=79.0052,[225396480]=93.5548,[225400320]=33.7357,[225400322]=-64.8476,[225400344]=13.1843,[225400704]=-9.29471,[225400728]=14.6057,[225400756]=121.753,[225400778]=56.4323,[225400779]=-52.0866,[225400780]=-7.66706,[225401093]=35.3152,[225401472]=-5.19434,[225401523]=-18.1811,[225401547]=17.0189,[225401856]=18.5397,[225401859]=-37.9305,[225401880]=-17.9597,[225401909]=-76.4887,[225401930]=0.815251,[225401931]=-90.6884,[225402240]=29.0115,[225402245]=47.9537,[225402264]=40.3432,[225402288]=81.1837,[225402293]=47.4771,[225402314]=108.645,[225402316]=10.2824,[225403032]=2.93486,[225403084]=3.22821,[225403392]=3.84803,[225403416]=17.8626,[225403467]=10.4427,[225404928]=29.6585,[225404929]=55.6239,[225404930]=-29.1081,[225404932]=-0.414675,[225404954]=-0.469481,[225404981]=-40.8569,[225405003]=35.169,[225405312]=65.2687,[225405316]=-2.10506,[225405317]=-13.9103,[225405336]=52.6441,[225405338]=-11.5254,[225405360]=-11.4136,[225405363]=-36.3776,[225405365]=12.9728,[225405386]=25.9167,[225405387]=-7.12182,[225405388]=-38.2586,[225405696]=38.1886,[225405697]=60.6467,[225405699]=10.4818,[225405700]=31.6828,[225405720]=47.051,[225405745]=66.5562,[225405747]=23.6456,[225405771]=57.9735,[225405772]=53.7513,[225406081]=35.3743,[225406083]=3.27311,[225406105]=36.3894,[225406128]=-1.43801,[225406154]=-84.9688,[225406465]=9.26022,[225406466]=36.5919,[225406467]=6.18165,[225406468]=66.3827,[225406469]=39.0579,[225406488]=5.21892,[225406489]=45.9018,[225406490]=-79.0568,[225406491]=6.02339,[225406493]=1.72112,[225406512]=15.2774,[225406513]=23.7368,[225406517]=16.3519,[225406538]=7.01721,[225406539]=-12.0143,[225406848]=28.0693,[225406849]=35.309,[225406850]=-17.7425,[225406851]=3.82768,[225406852]=4.07041,[225406853]=70.5749,[225406872]=22.912,[225406899]=16.9893,[225406900]=-30.973,[225406901]=81.9253,[225406922]=75.7469,[225406923]=-53.9793,[225406924]=-19.5122,[225407618]=67.5757,[225408000]=31.7313,[225409537]=9.20219,[225409539]=-28.291,[225409540]=-2.6135,[225409541]=-25.0963,[225409560]=20.9136,[225409584]=-5.11112,[225409587]=-8.13755,[225409920]=18.8778,[225409921]=-30.215,[225409923]=10.9786,[225409945]=14.6792,[225409968]=-33.6442,[225409971]=22.9985,[225409994]=-4.23501,[225409995]=1.43289,[225410304]=41.727,[225410305]=38.3181,[225410308]=0.401016,[225410329]=20.9396,[225410330]=38.8614,[225410356]=6.34232,[225410357]=44.7759,[225410378]=-39.9569,[225410379]=-6.14223,[225410380]=18.2787,[225410688]=-9.15456,[225410692]=-38.0369,[225411072]=8.07776,[225411073]=-9.82403,[225411074]=-19.4454,[225411075]=-0.536718,[225411076]=-23.5398,[225411077]=-11.5379,[225411096]=12.1076,[225411097]=-3.11226,[225411123]=-12.5026,[225411125]=1.0407,[225411146]=8.40527,[225411147]=-11.7225,[225411148]=-42.0639,[225411456]=29.5605,[225411458]=-23.9779,[225411460]=2.10141,[225411461]=2.90922,[225411480]=0.971279,[225411481]=-0.0986459,[225411504]=16.0863,[225411505]=15.2057,[225411507]=8.31776,[225411508]=18.1351,[225411530]=13.6867,[225411531]=-21.1091,[225411532]=-9.81402,[225412224]=-23.6574,[225429576]=9.80524,[225432960]=77.7818,[225433344]=137.538,[225433368]=23.1932,[225433392]=133.92,[225434112]=57.5076,[225434136]=81.0567,[225434138]=6.43294,[225434161]=16.4837,[225434184]=-6.04046,[225434496]=51.7916,[225434520]=42.3292,[225434568]=-7.86349,[225435648]=8.88357,[225437568]=0.91593,[225437571]=2.1296,[225437640]=23.3025,[225437952]=79.4208,[225438720]=-44.4611,[225439104]=14.5879,[225451776]=30.0218,[225457536]=-39.2109,[225457560]=-12.3503,[225457611]=-16.7619,[225458688]=8.48874,[225460992]=100.212,[225460997]=91.4118,[225461016]=38.5844,[225461043]=16.4376,[225461067]=-6.46208,[225461068]=23.9302,[225462144]=5.24503,[225462145]=-11.9208,[225462146]=-0.944851,[225462147]=6.87713,[225462148]=10.5185,[225462168]=14.9163,[225462195]=-0.75306,[225462218]=-44.2775,[225462219]=27.9305,[225463296]=9.54443,[225463299]=9.41012,[225465600]=48.7567,[225465601]=28.6776,[225465603]=-2.42062,[225465624]=58.1048,[225465648]=-31.8843,[225465649]=-3.90861,[225465651]=-88.6709,[225465652]=-92.2292,[225465653]=-13.7906,[225465674]=-22.3363,[225465675]=21.2017,[225466371]=35.9487,[225466752]=14.9935,[225466753]=-5.53793,[225466756]=8.10527,[225466776]=17.8169,[225466800]=-28.5997,[225466801]=-19.5091,[225466802]=26.1899,[225466803]=-7.23007,[225466804]=-1.00548,[225466805]=15.5884,[225466826]=17.1846,[225466827]=18.7371,[225466828]=14.5749,[225484104]=-9.94309,[225488645]=18.0464,[225489797]=29.9958,[225497088]=46.9751,[225497093]=41.9621,[225497472]=35.6737,[225498243]=48.678,[225498315]=22.9627,[225498627]=77.6703,[225499013]=99.5041,[225501696]=88.1246,[225502848]=-4.50891,[225503232]=98.8174,[225503235]=11.549,[225503618]=60.5231,[225503691]=24.7434,[225504384]=105.131,[225506688]=68.2682,[225510915]=-50.2493,[225510917]=27.8593,[225510987]=-25.783,[225511322]=15.2327,[225511371]=-24.3983,[225511684]=-17.3024,[225511704]=-1.55254,[225512064]=0.509925,[225512069]=10.2935,[225512448]=-12.4198,[225512450]=-8.41197,[225512451]=9.73055,[225512453]=23.2737,[225512834]=59.0041,[225513600]=-3.94812,[225513984]=5.25333,[225515521]=0.157124,[225515523]=0.364717,[225515595]=-38.3596,[225515904]=53.3414,[225515905]=24.68,[225515906]=9.86746,[225515907]=41.859,[225515908]=55.7187,[225515933]=35.7393,[225515957]=-15.5067,[225515978]=-14.0563,[225515979]=-45.6538,[225515980]=23.6925,[225516288]=41.2393,[225516362]=17.6553,[225516363]=-1.2385,[225516672]=19.6584,[225516673]=-17.2517,[225516696]=-6.853,[225516697]=-50.2086,[225516720]=-59.5607,[225516746]=-2.49476,[225516747]=-62.3448,[225516748]=2.20129,[225517056]=21.4616,[225517057]=5.17442,[225517058]=31.0592,[225517059]=16.6396,[225517060]=-13.5084,[225517061]=-24.9123,[225517080]=13.6443,[225517108]=-55.7197,[225517109]=33.9681,[225517130]=34.61,[225517131]=-15.1032,[225517440]=-7.39725,[225517441]=-4.19402,[225517442]=-39.6345,[225517443]=-0.470344,[225517445]=23.3801,[225517464]=13.7577,[225517490]=-16.6835,[225517491]=4.20401,[225517516]=21.2373,[225517899]=-107.476,[225518213]=11.9921,[225518282]=36.4527,[225518592]=16.9483,[225520128]=24.17,[225520129]=12.9601,[225520133]=42.332,[225520177]=9.95265,[225520179]=30.1603,[225520203]=-81.3004,[225520512]=17.5004,[225520514]=24.017,[225520515]=2.5732,[225520516]=15.6062,[225520588]=13.379,[225520896]=34.6818,[225520947]=-0.185314,[225520971]=35.6992,[225521280]=-26.4027,[225521281]=9.20281,[225521284]=-15.0896,[225521285]=-10.3542,[225521331]=-25.9219,[225521355]=-2.34432,[225521356]=-20.7031,[225521664]=-11.3517,[225521665]=-6.13601,[225521666]=-11.4326,[225521667]=8.83698,[225521668]=-24.3356,[225521669]=16.1494,[225521712]=6.73413,[225521713]=6.22367,[225521714]=5.41208,[225521715]=-8.08396,[225521717]=-6.73077,[225521738]=-64.0679,[225521739]=-21.8522,[225521740]=-21.6355,[225522048]=-20.4108,[225522049]=9.86124,[225522050]=-6.2791,[225522051]=-9.6376,[225522052]=7.72983,[225522053]=-2.05909,[225522072]=-16.0038,[225522097]=3.59268,[225522122]=-30.9742,[225522124]=-8.33817,[225522891]=-0.748402,[225539354]=-28.9587,[225541248]=3.14398,[225541250]=23.96,[225541252]=3.50882,[225543552]=13.2365,[225543936]=36.1612,[225544705]=36.0017,[225544729]=46.7128,[225544776]=-14.9155,[225545089]=26.93,[225545136]=23.0648,[225545138]=-22.1962,[225546240]=29.4755,[225546312]=30.1544,[225547776]=11.3909,[225547777]=14.0493,[225548164]=22.6247,[225548165]=-3.98231,[225548208]=15.5976,[225548928]=5.27156,[225549312]=21.8795,[225549384]=11.8734,[225549696]=9.90911,[225549744]=5.86354,[225549768]=4.54583,[225566976]=89.1472,[225566980]=1.14554,[225567000]=79.915,[225567052]=94.6947,[225569280]=4.67894,[225569283]=4.13266,[225572736]=3.8274,[225576192]=34.8957,[225577348]=4.8183,[225577420]=3.71269,[225595781]=3.90196,[225596928]=4.01605,[225599232]=-20.3572,[225603840]=-5.09474,[225609216]=101.028,[225609291]=45.3303,[225609600]=116.956,[225612672]=33.046,[225612673]=21.6072,[225612676]=51.4054,[225612747]=117.899,[225613056]=64.3747,[225613131]=99.2806,[225613824]=132.361,[225614208]=119.067,[225621890]=62.1384,[225621962]=13.842,[225622273]=-3.11292,[225622277]=19.2479,[225622298]=81.6458,[225622347]=27.5372,[225622658]=55.2231,[225622680]=-131.807,[225623040]=25.4927,[225623042]=35.2614,[225623091]=9.46141,[225623424]=-76.6939,[225623451]=-62.4357,[225623475]=21.611,[225623499]=24.1246,[225626112]=-27.2572,[225626136]=28.7198,[225626188]=-20.9547,[225626497]=-5.30471,[225626498]=-0.588732,[225626501]=25.0543,[225626520]=4.11351,[225626545]=16.9981,[225626547]=5.02166,[225626571]=25.3759,[225626572]=-27.7485,[225626880]=-13.0592,[225626882]=-26.6389,[225626884]=16.2901,[225626904]=28.2283,[225626931]=11.9547,[225626955]=10.3706,[225626956]=8.44637,[225627266]=-2.53905,[225627268]=5.72847,[225627292]=-9.90122,[225627316]=-47.2943,[225627338]=55.1366,[225627339]=-20.5458,[225627648]=14.8809,[225627649]=53.4064,[225627650]=-73.7278,[225627651]=26.7958,[225627652]=30.2679,[225627672]=-48.1941,[225627673]=-20.9857,[225627674]=-10.5988,[225627675]=-18.6717,[225627697]=16.5532,[225627698]=0.283098,[225627722]=12.0633,[225627723]=-19.57,[225627724]=-30.3645,[225628032]=55.0409,[225628033]=9.05048,[225628057]=31.3463,[225628083]=92.3966,[225628106]=30.6914,[225628466]=10.4153,[225628824]=3.54477,[225629184]=45.4567,[225629259]=-19.9361,[225630720]=10.6009,[225630744]=7.21587,[225631104]=-9.03012,[225631105]=2.44691,[225631108]=-6.00059,[225631152]=-27.5494,[225631490]=-3.95305,[225631491]=7.19027,[225631492]=3.59559,[225631493]=59.3155,[225631539]=-3.10745,[225631563]=13.1763,[225631873]=-55.366,[225632256]=-22.6065,[225632257]=-21.0215,[225632258]=-39.0443,[225632259]=-15.7153,[225632260]=-13.6213,[225632261]=-15.5225,[225632281]=-3.93211,[225632331]=-4.09367,[225632332]=2.06331,[225632640]=7.39492,[225632641]=-15.3554,[225632642]=-2.98331,[225632643]=-17.8071,[225632644]=-3.00466,[225632664]=-18.8225,[225632688]=1.56939,[225632691]=-4.80439,[225632692]=-45.658,[225632715]=-6.42531,[225633409]=19.6727,[225649152]=-116.764,[225650739]=47.3762,[225651840]=1.05425,[225654145]=21.2708,[225654528]=4.19133,[225654531]=7.80808,[225654912]=16.4601,[225655297]=-28.2298,[225655320]=17.8973,[225655344]=-0.592386,[225655368]=-29.5976,[225655680]=-88.7976,[225655682]=0.577377,[225655709]=-67.1257,[225655754]=81.9744,[225656880]=-137.159,[225659905]=10.9574,[225659976]=0.693015,[225664896]=83.164,[225668352]=53.0723,[225668427]=76.8473,[225668811]=16.4047,[225669504]=17.0503,[225677568]=-23.0299,[225677569]=14.5975,[225677571]=-11.3406,[225677573]=30.5663,[225677643]=31.7585,[225678720]=-34.5019,[225678721]=-17.3307,[225678723]=-9.45128,[225678725]=82.547,[225678744]=11.8584,[225678768]=10.4294,[225678794]=-71.8774,[225678795]=15.1855,[225682176]=34.9319,[225682177]=17.2463,[225682179]=30.2157,[225682180]=1.03704,[225682181]=29.5353,[225682200]=1.35028,[225682227]=31.4233,[225682251]=18.4755,[225682252]=19.3419,[225682560]=51.8224,[225683328]=21.2479,[225683329]=48.1301,[225683330]=-0.689495,[225683331]=23.1844,[225683332]=-5.59593,[225683333]=18.4289,[225683376]=28.5939,[225683402]=25.1601,[225683403]=16.4259,[225683404]=46.0994,[225684480]=-15.4193,[225684483]=14.759,[225684504]=25.388,[225684556]=31.0819,[225686400]=20.8572,[225686785]=24.5686,[225686787]=19.0822,[225686788]=14.6102,[225686789]=25.1644,[225686808]=-3.13683,[225686859]=24.1978,[225687552]=20.3021,[225687936]=2.1078,[225687937]=18.2934,[225687938]=13.392,[225687939]=17.991,[225687940]=22.5582,[225687941]=12.4856,[225687960]=16.5143,[225687987]=6.5948,[225688012]=18.6675,[225689093]=28.2729,[225709824]=63.459,[225709896]=68.9588,[225710976]=3.51381,[225710981]=34.9956,[225711000]=18.7354,[225711027]=4.22727,[225712152]=-6.27195,[225714432]=63.1058,[225715585]=30.8682,[225715587]=3.92725,[225715588]=-0.987356,[225715608]=4.06195,[225715632]=27.2367,[225716741]=5.12101,[225719808]=119.774,[225720192]=99.4061,[225723264]=140.267,[225723648]=117.306,[225724416]=177.137,[225724491]=135.748,[225724802]=2.73028,[225724803]=49.6903,[225732096]=-5.63694,[225732171]=-20.6432,[225732485]=-9.81383,[225732864]=6.20094,[225732888]=-55.583,[225733248]=65.4449,[225733635]=-6.46084,[225734016]=-31.3193,[225734018]=-6.05078,[225734021]=-13.9077,[225736709]=14.8901,[225736733]=12.5598,[225736779]=-11.3437,[225737088]=25.9873,[225737089]=38.4464,[225737091]=21.3122,[225737139]=9.51238,[225737163]=24.8344,[225737472]=-42.6496,[225737473]=-20.2875,[225737477]=20.6963,[225737547]=40.1089,[225737856]=23.751,[225737859]=-58.4597,[225737860]=14.4246,[225737930]=60.6527,[225737931]=58.8626,[225737932]=3.93533,[225738240]=-15.4344,[225738241]=10.1098,[225738242]=-13.2361,[225738245]=11.2734,[225738266]=-70.149,[225738268]=11.2776,[225738288]=10.4088,[225738291]=-52.3226,[225738314]=-35.2309,[225738315]=19.1169,[225738316]=-1.61105,[225738625]=33.5528,[225738628]=1.67713,[225738629]=5.8883,[225738648]=26.1208,[225738699]=-115.994,[225738700]=-22.6529,[225739008]=6.3001,[225739392]=0.954361,[225739393]=-30.434,[225739394]=-4.78634,[225739396]=-0.00291568,[225739416]=-16.8379,[225739777]=-1.27199,[225741315]=-16.3184,[225741365]=-33.598,[225741386]=-9.37497,[225741700]=10.9977,[225741701]=-39.9696,[225741771]=-18.5167,[225742080]=94.9465,[225742131]=6.85388,[225742155]=-15.9604,[225742464]=-20.0389,[225742465]=15.4253,[225742539]=-20.6529,[225742848]=-11.5872,[225742849]=-0.567279,[225742850]=2.3163,[225742852]=1.44051,[225742853]=-19.0305,[225742872]=0.85767,[225742875]=-37.1563,[225742899]=-11.1683,[225742922]=0.461122,[225742923]=-4.38132,[225742924]=-10.0832,[225743232]=-22.3691,[225743233]=-11.682,[225743234]=-13.5199,[225743235]=-0.224204,[225743236]=-8.88023,[225743237]=-0.96127,[225743306]=7.56854,[225744025]=-0.42445,[225760944]=-87.2548,[225761352]=4.49779,[225762437]=2.38494,[225764355]=9.33432,[225765888]=-25.6739,[225765889]=-11.5226,[225765936]=-1.22487,[225765960]=42.1298,[225766272]=16.6161,[225766347]=14.133,[225767448]=-0.140564,[225768984]=30.6303,[225769348]=4.59925,[225769416]=-6.21441,[225769728]=10.9392,[225770112]=21.3559,[225770113]=17.9205,[225770544]=22.312,[225770568]=29.9261,[225774336]=53.8217,[225775488]=107.777,[225778944]=53.5991,[225780096]=118.008,[225780099]=59.4975,[225780144]=10.245,[225780145]=9.20369,[225780146]=11.8951,[225780147]=114.186,[225780148]=2.57605,[225780170]=23.3963,[225780171]=108.046,[225780172]=23.9558,[225788160]=2.60977,[225788163]=-6.17295,[225789312]=-4.01915,[225789313]=27.2539,[225789317]=14.3317,[225789336]=36.0742,[225792768]=51.519,[225793536]=22.988,[225793920]=25.7803,[225793922]=-16.3241,[225793924]=54.5279,[225793944]=26.5767,[225795072]=10.3694,[225797377]=47.4535,[225797400]=31.1426,[225798528]=9.71309,[225798529]=28.572,[225798530]=19.6332,[225798533]=6.62292,[225798553]=6.98414,[225798603]=36.5076,[225798604]=16.7144,[225825024]=74.7989,[225825025]=-0.921414,[225826176]=7.82904,[225830016]=70.0276,[225830400]=8.74272,[225830403]=45.7852,[225833472]=56.5724,[225833547]=84.1931,[225834624]=7.71181,[225834625]=4.00853,[225835008]=51.9424,[225835013]=-0.297002,[225836160]=159.309,[225842688]=-66.586,[225842763]=-59.9767,[225843073]=41.6394,[225843096]=0.359212,[225843840]=42.3405,[225844228]=-45.2225,[225845376]=6.76139,[225845761]=6.80963,[225847297]=-32.2575,[225847298]=-10.9861,[225847299]=-16.1256,[225847301]=-7.62747,[225847371]=7.04127,[225847680]=14.6535,[225847681]=47.1068,[225847682]=8.41815,[225847683]=-6.0847,[225847705]=-0.679749,[225847731]=-25.2996,[225847754]=2.21832,[225847755]=-30.5942,[225847756]=12.5102,[225848064]=39.2027,[225848140]=-9.21656,[225848448]=-37.544,[225848449]=0.921435,[225848450]=4.89466,[225848451]=-32.9785,[225848452]=-44.6393,[225848453]=3.47525,[225848472]=-27.9444,[225848473]=-16.3367,[225848500]=-6.57033,[225848522]=19.8143,[225848523]=32.6512,[225848832]=-18.9746,[225848833]=-15.1338,[225848834]=-12.2313,[225848836]=-47.727,[225848837]=-10.2877,[225848859]=0.738154,[225848880]=2.58022,[225848883]=-7.16391,[225848907]=44.5205,[225849216]=-11.7287,[225849290]=-13.3908,[225849291]=56.97,[225849984]=-1.61509,[225849989]=-27.525,[225850059]=-27.6312,[225851904]=-105.626,[225851909]=-5.42224,[225851979]=-16.2381,[225852288]=22.0502,[225852291]=-12.1803,[225852292]=-6.38833,[225852673]=20.16,[225853056]=3.76783,[225853058]=-27.0098,[225853059]=14.5892,[225853080]=13.363,[225853440]=-47.6695,[225853441]=-29.8492,[225853442]=-40.0586,[225853443]=-39.0411,[225853444]=19.8577,[225853445]=-24.6794,[225853464]=-16.2902,[225853516]=12.2987,[225853824]=13.6473,[225853826]=7.47084,[225853827]=2.90165,[225853898]=-82.1805,[225854208]=-1.87276,[225854284]=-1.46781,[225854668]=-0.510629,[225871899]=-66.4239,[225872305]=18.1662,[225874968]=-15.1104,[225875332]=10.6766,[225876120]=-57.9889,[225876480]=-17.2366,[225876483]=1.14751,[225876528]=-1.58088,[225876936]=34.8208,[225879984]=-4.8853,[225880008]=17.2841,[225880320]=16.8411,[225880392]=-6.55845,[225880704]=-18.6313,[225880705]=5.07212,[225903364]=17.828,[225904512]=13.1546,[225904587]=51.5095,[225907968]=69.4092,[225909123]=-0.677718,[225939840]=20.2544,[225940996]=13.65,[225944448]=128.811,[225945600]=136.662,[225945984]=77.7475,[225948672]=53.3509,[225953281]=-106.649,[225953284]=42.7631,[225953304]=10.9372,[225953333]=20.3696,[225953664]=3.91191,[225953665]=24.5293,[225953668]=7.96541,[225953688]=42.3239,[225954049]=26.637,[225954053]=-5.39546,[225954072]=8.09881,[225954456]=-12.5238,[225954508]=3.49257,[225954818]=30.5678,[225954819]=-37.0959,[225954865]=20.3143,[225954892]=-4.85072,[225955202]=43.9797,[225955224]=-32.7144,[225955225]=-3.06042,[225955275]=42.9171,[225955968]=11.4391,[225957888]=-40.0826,[225957889]=-14.0595,[225957936]=47.0209,[225957963]=-53.7005,[225958272]=-10.6715,[225958273]=-9.62536,[225958274]=28.2391,[225958276]=-19.9922,[225958299]=-31.4873,[225958320]=31.374,[225958321]=19.132,[225958325]=22.3209,[225958347]=15.0986,[225958657]=27.6568,[225958658]=21.9512,[225958681]=-28.6588,[225958707]=-8.15484,[225958730]=-20.7052,[225959043]=-5.513,[225959091]=6.4882,[225959115]=-97.1312,[225959425]=32.5799,[225959426]=12.0819,[225959428]=-14.8188,[225959429]=23.6266,[225959448]=17.0795,[225959450]=-35.1426,[225959451]=-36.1553,[225959453]=-47.451,[225959472]=26.2455,[225959498]=25.3598,[225959499]=10.6176,[225959500]=6.73676,[225959808]=-24.0631,[225959809]=-3.19593,[225959811]=18.5515,[225959812]=-1.67365,[225959813]=-15.0379,[225959832]=16.4302,[225959857]=27.9477,[225959859]=-31.8834,[225959882]=12.6252,[225959883]=11.3592,[225959884]=-34.1064,[225960192]=-141.341,[225960576]=4.30861,[225960627]=64.886,[225960960]=11.7824,[225962496]=-8.7673,[225962497]=39.1425,[225962499]=1.66856,[225962501]=9.62138,[225962547]=6.02056,[225962572]=-21.643,[225962880]=11.8161,[225962881]=-79.4426,[225962904]=6.05164,[225962931]=8.22477,[225962955]=5.41188,[225962956]=7.33932,[225963264]=26.4894,[225963312]=-63.0311,[225963314]=-46.5972,[225963315]=-50.6361,[225963339]=5.0069,[225963648]=27.4163,[225963676]=-79.742,[225963699]=2.85363,[225963723]=-8.60435,[225963724]=13.5745,[225964033]=-15.0754,[225964035]=-3.13991,[225964036]=-41.2896,[225964037]=-21.9855,[225964056]=7.28292,[225964083]=58.3795,[225964106]=-15.6877,[225964107]=-120.445,[225964416]=28.9764,[225964417]=9.96373,[225964421]=7.69325,[225964442]=-4.89503,[225964490]=-23.9929,[225964491]=-3.22668,[225964492]=-9.3589,[225981696]=19.3245,[225982490]=57.1898,[225982512]=1.51343,[225985608]=-6.43268,[225985922]=1.36181,[225985968]=-6.10113,[225986305]=14.9188,[225987077]=9.09311,[225987097]=-4.61415,[225987120]=1.1139,[225987504]=14.1007,[225987528]=28.9524,[225987530]=5.0696,[225988608]=-104.351,[225991704]=11.9882,[225991752]=-0.469964,[225995520]=12.3905,[226000128]=176.299,[226001280]=98.9945,[226009344]=7.24287,[226009345]=33.7882,[226009346]=-3.69572,[226009347]=5.75241,[226009368]=-0.429528,[226009395]=25.3621,[226010496]=-123.009,[226010498]=-44.2971,[226010499]=27.5138,[226010500]=-0.516166,[226010547]=-5.32429,[226010571]=22.2222,[226013952]=44.3425,[226013953]=31.6959,[226013955]=37.7709,[226013956]=47.1484,[226013957]=79.6241,[226013976]=59.3014,[226013979]=-4.08573,[226014001]=27.3304,[226014027]=-9.47984,[226014028]=13.81,[226015104]=22.7206,[226015106]=-62.7651,[226015107]=3.62282,[226015108]=4.83603,[226015109]=48.729,[226015128]=32.8481,[226015129]=10.0064,[226015178]=20.3799,[226015179]=-11.8558,[226015180]=9.24873,[226016256]=3.61405,[226016257]=-2.94613,[226016307]=-30.4436,[226016331]=-83.8725,[226018560]=42.9879,[226018563]=29.3717,[226018564]=42.6054,[226018611]=-5.06178,[226018635]=-18.2228,[226019712]=22.7974,[226019713]=2.33288,[226019714]=-11.2793,[226019715]=8.13079,[226019716]=-12.4864,[226019736]=2.32337,[226019740]=4.10588,[226019764]=42.3787,[226019787]=4.80091,[226036992]=87.7426,[226038144]=80.1999,[226041600]=129.055,[226041672]=-5.17767,[226042755]=46.5199,[226042824]=-48.4197,[226043906]=67.0921,[226047432]=-0.274903,[226050048]=14.5688,[226050816]=37.0709,[226051584]=71.8238,[226051968]=170.462,[226055040]=212.438,[226055424]=136.847,[226055429]=66.2272,[226055808]=113.132,[226056192]=145.697,[226056196]=2.43087,[226056576]=93.9302,[226056579]=10.49,[226057728]=51.1017,[226059648]=68.2704,[226060032]=69.1748,[226064256]=98.7146,[226064307]=-69.5653,[226064330]=-29.5037,[226064331]=-5.83785,[226064643]=-5.17992,[226065024]=13.4563,[226065026]=-43.0296,[226065408]=-53.1043,[226065409]=-757.317,[226065411]=-42.1431,[226065413]=-7.28662,[226065433]=8.05862,[226065459]=12.3388,[226065794]=83.9101,[226065797]=8.59915,[226065816]=14.632,[226068480]=-5.55491,[226068482]=-12.0301,[226068555]=40.4683,[226068864]=9.53328,[226068867]=18.6703,[226068868]=2.27974,[226068869]=-13.8761,[226068939]=-37.0004,[226068940]=-14.8425,[226069248]=28.0061,[226069249]=6.57108,[226069322]=-23.8239,[226069323]=-0.604973,[226069635]=2.87307,[226069656]=9.61925,[226069706]=6.85226,[226069708]=10.8251,[226070016]=10.2372,[226070018]=-12.3953,[226070019]=17.6619,[226070021]=-13.1322,[226070040]=-26.623,[226070044]=-1.85199,[226070090]=-27.136,[226070091]=-25.8813,[226070092]=1.01083,[226070400]=48.9635,[226070404]=14.7068,[226070405]=13.3198,[226070474]=4.00376,[226070475]=11.6231,[226071168]=17.4485,[226073089]=31.5072,[226073112]=-13.9478,[226073163]=-0.157636,[226073472]=-19.2269,[226073473]=-19.2536,[226073475]=-2.864,[226073477]=17.3374,[226073496]=0.567113,[226073523]=34.2545,[226073547]=7.6562,[226073859]=25.6202,[226073860]=28.4355,[226073881]=-3.1104,[226073932]=11.7242,[226074240]=-26.1445,[226074241]=3.19942,[226074243]=-25.1216,[226074264]=-95.9411,[226074314]=22.698,[226074315]=-27.9359,[226074624]=-22.2783,[226074628]=-13.2461,[226074629]=-14.4993,[226074699]=-14.9232,[226075008]=35.8809,[226075009]=4.23506,[226075011]=-5.53365,[226075034]=-18.0067,[226075059]=-50.294,[226075083]=-60.979,[226091522]=43.6854,[226091928]=-75.2181,[226091930]=38.1913,[226092292]=-12.9379,[226093488]=55.1966,[226096512]=-28.092,[226097664]=-22.0809,[226097736]=-9.21244,[226098048]=9.37419,[226098096]=-20.5292,[226098120]=40.8442,[226101120]=6.62326,[226101504]=2.13917,[226102272]=1.57397,[226106112]=83.7203,[226107267]=169.089,[226108416]=74.3312,[226110722]=164.481,[226110724]=39.1376,[226111872]=136.09,[226111873]=85.3279,[226113024]=86.8993,[226115328]=58.0586,[226119936]=-5.26117,[226119940]=-18.6077,[226121088]=42.3092,[226121140]=13.2712,[226122240]=29.4019,[226124544]=56.1694,[226124548]=49.6592,[226124549]=49.1591,[226124568]=30.7254,[226125696]=66.6826,[226125697]=-35.9612,[226125699]=10.5524,[226125701]=9.7522,[226125771]=1.41621,[226125772]=28.1919,[226126848]=10.9319,[226129152]=45.7139,[226129157]=2.17072,[226130304]=37.4118,[226130307]=36.878,[226130308]=10.0825,[226130309]=12.914,[226130355]=2.30473,[226130379]=10.0626,[226153347]=12.0281,[226153418]=7.81275,[226160640]=29.5093,[226161024]=10.0308,[226161408]=15.8894,[226161792]=17.4978,[226165248]=65.5937,[226165632]=74.0746,[226166400]=31.9083,[226166404]=17.0075,[226166784]=159.244,[226167168]=12.1654,[226167936]=89.0018,[226174467]=9.66986,[226174468]=-43.1022,[226174852]=18.3388,[226174853]=-17.3597,[226174873]=2.11201,[226174877]=-23.0276,[226176000]=17.4053,[226176002]=-351.86,[226176005]=-8.21718,[226176384]=8.76333,[226177152]=6.59764,[226179072]=-42.2775,[226179073]=-20.5805,[226179074]=-2.36105,[226179076]=-25.4392,[226179096]=-38.9967,[226179456]=28.7324,[226179458]=-42.2387,[226179461]=29.5675,[226179532]=27.7704,[226179843]=2.29704,[226179844]=16.086,[226179845]=11.874,[226179916]=3.69447,[226180224]=-25.5456,[226180225]=-16.7115,[226180226]=-32.0529,[226180228]=2.02877,[226180229]=-5.19684,[226180275]=9.27912,[226180299]=6.399,[226180608]=-51.8713,[226180609]=2.45361,[226180610]=-1.69102,[226180611]=5.67783,[226180612]=-7.22302,[226180613]=-7.9735,[226180632]=5.66973,[226180682]=-3.30069,[226180683]=10.205,[226180684]=3.85284,[226180993]=-0.527726,[226180995]=13.8549,[226181043]=11.2328,[226181066]=-4.72365,[226181067]=-0.206161,[226181760]=6.25303,[226183683]=-24.0658,[226183704]=2.31023,[226183709]=-2.40842,[226183731]=-3.36075,[226183755]=-25.7839,[226184064]=-8.3184,[226184065]=23.4215,[226184067]=10.2616,[226184113]=9.90761,[226184115]=1.76389,[226184139]=29.8503,[226184448]=-11.0096,[226184523]=18.3209,[226184832]=-19.7417,[226184833]=-29.7349,[226184834]=-3.7991,[226184907]=-11.5675,[226185216]=-6.84797,[226185217]=7.56741,[226185218]=-18.4367,[226185219]=-32.6758,[226185220]=-3.76016,[226185221]=-9.2455,[226185241]=-30.1956,[226185264]=12.7778,[226185290]=-14.9084,[226185291]=-33.1337,[226185601]=5.14719,[226185603]=-1.22749,[226185674]=-1.26482,[226185675]=-51.3752,[226186059]=6.05029,[226202112]=-225.089,[226202115]=-296.111,[226202136]=-389.561,[226202160]=-171.112,[226202880]=-3.36799,[226202928]=-4.37299,[226207104]=1.82962,[226207105]=7.8277,[226208256]=8.98633,[226208328]=26.5933,[226208329]=9.90401,[226208712]=55.4299,[226211712]=2.79327,[226211736]=26.7275,[226211784]=21.0719,[226212864]=-58.5143,[226212865]=-12.1023,[226212936]=-15.8656,[226235137]=98.9822,[226235138]=11.6043,[226236292]=1.97276,[226236312]=5.89219,[226237440]=22.1551,[226240896]=13.0686,[226285440]=0.236456,[226285824]=-89.4792,[226285899]=-32.8973,[226286259]=7.60238,[226286283]=-31.211,[226286666]=37.6448,[226286667]=2.70885,[226287744]=5.18089,[226289664]=6.70347,[226289667]=0.306512,[226289689]=0.447709,[226289715]=0.290396,[226290048]=15.1782,[226290051]=26.8472,[226290052]=13.0433,[226290053]=6.31653,[226290072]=15.4645,[226290077]=8.14872,[226290122]=10.8577,[226290437]=9.64374,[226290456]=-0.819486,[226290816]=18.627,[226290817]=32.155,[226290820]=-43.8981,[226290864]=32.7494,[226290867]=-33.306,[226290891]=38.9324,[226291200]=-51.1647,[226291201]=28.9045,[226291203]=-12.6743,[226291224]=16.8407,[226291225]=28.582,[226291251]=-9.05668,[226291275]=-20.1506,[226291276]=-3.30824,[226291584]=0.701169,[226291585]=17.4151,[226291586]=26.6395,[226291587]=8.59263,[226291608]=5.73557,[226291611]=27.025,[226291635]=11.5209,[226291660]=22.0014,[226291968]=8.10744,[226294323]=-1.21154,[226294347]=4.83304,[226294730]=31.3638,[226295114]=-6.87535,[226295424]=-27.3262,[226295426]=-55.5122,[226295499]=-7.02524,[226295859]=15.5789,[226295882]=0.357216,[226296192]=-14.1142,[226296194]=-1.87029,[226296195]=-17.7934,[226296196]=-2.18689,[226296243]=-14.2996,[226296267]=7.37568,[226296268]=5.25751,[226313928]=7.84795,[226314240]=-25.1912,[226314241]=3.47812,[226314292]=6.24932,[226314624]=-37.8543,[226314625]=2.67907,[226315440]=1.45194,[226317314]=6.00071,[226318152]=4.60371,[226318848]=-64.1403,[226318849]=-15.0898,[226318920]=-0.748666,[226322352]=-3.86839,[226323145]=7.33042,[226323528]=15.6375,[226323840]=13.2133,[226341120]=-7.35845,[226342274]=28.2914,[226342296]=-29.385,[226343424]=6.67585,[226345728]=37.2232,[226345733]=1.89362,[226345752]=-1.01969,[226345779]=16.9397,[226346881]=22.6861,[226346882]=27.3548,[226346885]=-3.50885,[226346955]=10.1673,[226348033]=26.3626,[226350336]=-10.4625,[226350337]=0.539772,[226350338]=-29.5932,[226351489]=-23.4234,[226351490]=-28.0296,[226351491]=3.66846,[226351492]=-19.2344,[226351562]=-4.98775,[226351563]=3.45764,[226351564]=6.85831,[226369920]=-0.888994,[226369924]=2.05301,[226371072]=2.8488,[226373426]=10.9078,[226374528]=11.5887,[226374552]=5.86698,[226374600]=-0.954298,[226379136]=21.5761,[226379210]=7.71408,[226387968]=4.95158,[226387970]=8.78731,[226388352]=2.76942,[226388427]=23.0846,[226389504]=10.0985,[226389506]=10.7853,[226395648]=-0.624976,[226396107]=-42.4984,[226396440]=0.140365,[226396800]=42.164,[226396802]=-19.5887,[226396805]=-119.071,[226396851]=4.86592,[226397184]=-49.2282,[226397186]=15.3588,[226397259]=-26.9748,[226397260]=-20.5453,[226398336]=4.01008,[226400256]=-11.5285,[226400331]=-8.80614,[226400640]=-27.176,[226400643]=-6.73719,[226400715]=27.3852,[226401024]=5.58109,[226401025]=32.2103,[226401099]=16.615,[226401408]=-44.2012,[226401409]=-36.2786,[226401410]=-10.7772,[226401411]=-34.0517,[226401412]=0.829555,[226401792]=66.2811,[226401794]=-5.97238,[226401867]=7.88281,[226402176]=4.74806,[226402177]=16.6521,[226402178]=12.5634,[226402250]=26.8583,[226402251]=-7.12212,[226402564]=-110.678,[226402635]=7.10781,[226402944]=-7.78229,[226404864]=-24.5051,[226404865]=11.8302,[226404866]=-18.8817,[226405248]=14.5779,[226405632]=31.2091,[226405683]=-9.84156,[226405707]=11.3746,[226406400]=-31.2934,[226406401]=-0.923827,[226406402]=-4.9737,[226406403]=-13.0312,[226406425]=-3.52229,[226406451]=-4.96328,[226406474]=6.26941,[226406475]=-27.3264,[226406476]=15.3396,[226406784]=1.908,[226406859]=-11.518,[226407552]=70.4112,[226424904]=28.738,[226429440]=-15.0986,[226430208]=11.7349,[226439040]=73.4066,[226443723]=118.994,[226444800]=7.85464,[226451713]=-0.763881,[226452867]=33.8246,[226456320]=13.9354,[226456321]=29.2356,[226457472]=-9.0936,[226457475]=35.6557,[226457476]=1.89093,[226457477]=9.28564,[226457496]=4.90639,[226460928]=58.4938,[226460952]=28.3344,[226461003]=23.3687,[226462080]=1.90414,[226462082]=-6.02481,[226462085]=0.669424,[226462154]=-13.6026,[226462155]=17.7517,[226485120]=17.0394,[226492800]=0.813459,[226497024]=8.73362,[226497408]=5.43409,[226497483]=6.79354,[226498178]=-0.732139,[226498181]=2.18774,[226498251]=1.67007,[226498564]=-0.569294,[226498565]=2.48903,[226498635]=1.26931,[226499712]=12.2849,[226506240]=-30.6043,[226506314]=1.19981,[226507467]=19.4857,[226507851]=-48.5803,[226510848]=-39.3516,[226510853]=-42.7319,[226511232]=-14.2777,[226511233]=-19.5985,[226511236]=7.43317,[226511283]=12.4825,[226511306]=26.137,[226511307]=-9.16501,[226511308]=-9.82786,[226512000]=-15.3281,[226512001]=-61.5618,[226512002]=-102.703,[226512004]=15.9508,[226512074]=3.61095,[226512384]=-13.8245,[226512385]=-17.9845,[226512386]=-23.0459,[226512387]=-0.372365,[226512388]=3.94854,[226512408]=16.6478,[226512458]=-13.7721,[226512459]=-4.23337,[226512842]=-166.134,[226513152]=9.1399,[226513536]=-83.6449,[226515459]=-26.5531,[226515530]=-33.2652,[226515531]=-22.7124,[226515840]=-21.3689,[226515841]=-0.417079,[226515842]=-20.1072,[226515914]=3.38972,[226515915]=-16.5298,[226516224]=-13.5701,[226516248]=17.2138,[226516299]=-9.68887,[226516608]=-7.60862,[226516609]=0.295888,[226516610]=-36.7391,[226516682]=10.8349,[226516683]=-16.2616,[226516684]=7.43066,[226516992]=-32.5617,[226516993]=-11.0762,[226516996]=-36.8888,[226517040]=-3.37735,[226517043]=-23.4333,[226517045]=-5.1959,[226517066]=-41.0245,[226517067]=-3.7932,[226517376]=12.2027,[226535498]=-104.892,[226539648]=-134.964,[226543488]=7.05151,[226544712]=-27.3491,[226568064]=14.8646,[226568115]=1.49308,[226617217]=11.8762,[226617291]=-6.89099,[226617624]=6.9851,[226617651]=16.8253,[226617984]=-74.7419,[226618060]=10.7613,[226618369]=11.256,[226618752]=-188.182,[226618754]=-57.0479,[226618776]=0.617066,[226618803]=-43.4009,[226618827]=0.624828,[226621440]=-12.5289,[226621491]=8.34967,[226621824]=-40.7126,[226621826]=-57.8743,[226621853]=-4.45069,[226621875]=-5.7976,[226621877]=-3.42704,[226622208]=33.6499,[226622209]=14.7032,[226622210]=48.7352,[226622211]=72.6743,[226622283]=33.9263,[226622592]=36.4999,[226622617]=21.464,[226622976]=28.6807,[226622977]=18.5287,[226622978]=15.2259,[226623000]=-38.674,[226623024]=32.4003,[226623050]=34.3047,[226623360]=-14.561,[226623361]=16.6753,[226623384]=-11.1333,[226623385]=1.48333,[226623434]=-46.6829,[226623435]=-36.1181,[226623436]=2.66288,[226623744]=68.5994,[226623749]=3.77711,[226624130]=-9.66937,[226624131]=19.6719,[226624513]=2.0616,[226626507]=-14.3841,[226626816]=30.929,[226626890]=-4.78405,[226626891]=-94.1237,[226627275]=2.46243,[226627584]=1.20444,[226627635]=1.15977,[226627968]=17.8861,[226627970]=10.9829,[226628042]=-63.4071,[226644480]=-1.24724,[226644481]=-56.6405,[226644864]=-44.8299,[226644869]=-10.3972,[226646400]=1.14211,[226649088]=-13.3638,[226649136]=10.5389,[226650293]=-18.6634,[226650624]=48.0144,[226650700]=7.04831,[226651032]=0.650338,[226655232]=16.0243,[226655256]=19.0845,[226655616]=47.304,[226655688]=-8.74822,[226672896]=38.548,[226674048]=-0.437871,[226674053]=-9.72283,[226674122]=1.39022,[226677505]=36.8396,[226677509]=0.336655,[226677579]=50.7997,[226677580]=25.0901,[226678656]=28.1592,[226678658]=14.5735,[226678680]=-18.1047,[226678681]=29.643,[226678731]=9.47005,[226679808]=32.4326,[226682112]=17.6967,[226682114]=15.6289,[226683264]=0.972347,[226683265]=1.29914,[226683267]=-0.250454,[226683269]=-10.7907,[226683338]=1.10511,[226700616]=-1.58253,[226706304]=-2.68768,[226706307]=10.8921,[226706308]=-2.5529,[226710912]=45.1218,[226710984]=-9.27782,[226710985]=-6.72109,[226715525]=38.8808,[226719360]=1.32914,[226719748]=66.7672,[226727426]=15.9141,[226727499]=-94.0356,[226727812]=-9.45749,[226727813]=9.68171,[226727859]=11.2233,[226728192]=24.6306,[226728576]=-106.889,[226728960]=-8.55822,[226728961]=36.6907,[226729034]=61.9923,[226729345]=43.2436,[226729395]=23.5154,[226729419]=57.5246,[226730496]=-7.50348,[226732032]=6.8478,[226732034]=3.43081,[226732036]=14.8815,[226732416]=-2.64907,[226732440]=1.02525,[226732467]=22.6448,[226732490]=-20.7394,[226732802]=9.53179,[226732804]=-0.124374,[226732875]=2.17505,[226733259]=31.368,[226733568]=16.7679,[226733569]=-26.8862,[226733570]=-20.347,[226733596]=-4.79421,[226733619]=-6.70634,[226733642]=-6.59672,[226733644]=-2.65444,[226733953]=5.20995,[226733955]=15.515,[226734000]=12.9068,[226734004]=4.27701,[226734028]=-5.79571,[226734336]=-24.4066,[226734725]=4.60768,[226734771]=-3.09872,[226736640]=-86.9557,[226736714]=-1.13911,[226736715]=-24.006,[226737024]=-12.1253,[226737025]=18.0667,[226737098]=6.50336,[226737099]=-47.0446,[226737100]=-13.8841,[226737411]=17.8439,[226737459]=-6.60165,[226737482]=37.1628,[226737483]=12.0979,[226737484]=9.08073,[226737792]=-37.3423,[226737793]=-25.8565,[226737866]=-6.32683,[226737867]=-8.2948,[226737868]=-31.5533,[226738178]=32.7199,[226738227]=6.27332,[226738251]=13.2162,[226738560]=24.4392,[226738561]=22.6967,[226738564]=2.1752,[226738635]=2.83529,[226755072]=-32.7939,[226755096]=-43.0913,[226755144]=-130.09,[226755456]=64.0447,[226755531]=-98.9126,[226755841]=23.8412,[226761675]=38.3299,[226769664]=48.6441,[226769667]=18.779,[226770816]=33.0048,[226774274]=63.7006,[226775424]=62.2204,[226783489]=38.0526,[226785792]=18.2499,[226788096]=66.4851,[226788097]=42.0776,[226788100]=54.6076,[226788120]=19.2762,[226788171]=46.4028,[226789248]=43.5007,[226789249]=-37.0375,[226789252]=-5.39166,[226789253]=-22.7538,[226789323]=-23.9421,[226792704]=38.3641,[226792728]=4.84909,[226793856]=12.8021,[226793907]=-62.6008,[226793930]=30.8772,[226793931]=-17.719,[226811212]=-2.02371,[226816896]=17.7614,[226816968]=56.6428,[226824193]=47.2734,[226824576]=25.6305,[226828803]=66.3892,[226829952]=113.432,[226829957]=66.9357,[226830336]=62.7475,[226838016]=-93.8241,[226838017]=12.4124,[226838020]=-52.0557,[226838400]=4.44357,[226838405]=-12.5916,[226838475]=-79.8356,[226838859]=-45.0798,[226839168]=-16.4201,[226839170]=-21.5468,[226839552]=10.3487,[226839603]=-41.7989,[226839626]=-19.6825,[226840704]=5.11712,[226841088]=24.9266,[226842625]=4.94796,[226842627]=-53.6183,[226842629]=-10.3161,[226842648]=16.0785,[226842672]=-0.514835,[226842675]=-54.0497,[226842698]=-65.4927,[226842699]=40.2386,[226843008]=2.86324,[226843009]=30.5992,[226843032]=42.7434,[226843083]=51.4416,[226843393]=21.235,[226843776]=-4.81234,[226843778]=-10.7509,[226843800]=15.5112,[226843824]=4.5976,[226843850]=-2.50872,[226843851]=-15.1782,[226843852]=-21.7583,[226844160]=-4.72281,[226844161]=-12.4769,[226844162]=14.3749,[226844163]=-3.5026,[226844187]=4.97409,[226844211]=-8.08844,[226844234]=-112.049,[226844236]=-13.6066,[226844544]=10.9803,[226845312]=-56.2977,[226845313]=-0.354133,[226845387]=-47.6726,[226847257]=-1.2349,[226847306]=-41.7252,[226847307]=-32.4746,[226847308]=-3.70998,[226847616]=22.6112,[226847617]=49.8093,[226847667]=-2.10776,[226847690]=3.55385,[226848000]=30.4066,[226848051]=31.8509,[226848768]=-12.003,[226848769]=-10.5076,[226848770]=-22.1399,[226848771]=-8.54079,[226848772]=3.95013,[226848773]=2.54251,[226848843]=-58.5611,[226848844]=-11.3418,[226849152]=5.02295,[226849203]=-24.7369,[226866432]=-2.60419,[226871880]=-5.40463,[226872197]=-11.936,[226875265]=-23.8368,[226875312]=5.14579,[226904448]=5.78748,[226927488]=-15.6467,[226932096]=-22.2732,[226950528]=99.8474,[226950556]=20.236,[226953987]=116.612,[226954059]=94.25,[226955139]=142.312,[226955211]=27.5331,[226956293]=10.473,[226958592]=153.075,[226959744]=76.6201,[227005824]=41.5045,[227009280]=115.565,[227010432]=84.3712,[227010436]=37.8593,[227064627]=123.78,[227064651]=97.5262,[227064652]=33.3815,[227065419]=35.2141,[227115338]=29.538,[227115339]=14.7662,[227116416]=63.7704,[227116420]=15.8005,[227119874]=180.323,[227119876]=13.5506,[227121024]=13.5327,[227121026]=162.114,[227170176]=48.0888,[227170560]=25.9617,[227175243]=175.223,[227176395]=69.6809,[227281152]=73.921,[227281176]=18.9229,[227282304]=9.42718,[227285760]=124.166,[227286912]=117.362,[227337600]=115.72,[227337602]=27.7276,[227341056]=142.336,[227342208]=144.168,[227391744]=42.104,[227396403]=17.2916,[227397553]=26.4352,[227447115]=80.6889,[227448192]=85.1928,[227448243]=93.1783,[227451648]=135.233,[227451699]=65.1179,[227452800]=124.065,[227452805]=17.5461,[227452851]=138.904,[227452875]=111.437,[227501952]=127.28,[227503104]=66.2213,[227507713]=160.041,[227618688]=109.266,[227778816]=77.8007,[227779969]=7.27393,[227779970]=135.746,[227783424]=118.133,[227783429]=20.1833,[227784576]=133.04,[227784652]=93.3299,[227785728]=8.0835,[227788032]=128.794,[227944704]=87.9725,[227945856]=90.8281,[227949312]=137.744,[227950464]=116.577,[228000000]=98.5501,[228001152]=100.981,[228004608]=115.326,[228005760]=142.249,[228005763]=15.4207,[228054912]=110.371,[228055296]=129.529,[228055299]=15.5961,[228061056]=17.5461,[228110592]=95.5278,[228111744]=97.0466,[228115200]=129.723,[228116352]=122.661,[228165504]=108.208,[228166656]=96.2015,[228166660]=29.6716,[228167043]=25.8964,[228170112]=131.952,[228171264]=158.855,[228171648]=103.036,[228442442]=29.538,[228451584]=80.0831,[228608256]=104.899,[228608261]=13.1768,[228609483]=12.0455,[228612864]=116.176,[228612940]=26.4684,[228614017]=90.1557,[228668160]=27.237,[228718464]=138.644,[228719616]=119.504,[228719691]=15.5903,[228720000]=90.7593,[228723072]=80.7916,[228723073]=122.899,[228723147]=133.474,[228723456]=139.288,[228723531]=58.8143,[228724224]=118.572,[228724228]=14.3143,[228724610]=170.871,[228725380]=17.5461,[228725765]=13.5595,[228727680]=203.567,[228728064]=162.176,[228774144]=19.0542,[228778752]=76.361,[228779904]=113.852,[228779907]=17.5461,[228833664]=18.5211,[228833665]=18.5211,[228834816]=18.5211,[228939648]=-5.36725,[228940083]=-147.889,[228940416]=-3.45087,[228940464]=-54.4996,[228940467]=-712.885,[228940468]=-18.7925,[228940848]=-589.597,[228940851]=-127.962,[228940852]=-63.2851,[228940853]=-29.3455,[228940874]=-612.476,[228940875]=-230.872,[228940876]=-337.113,[228941189]=-3.8379,[228941232]=-63.081,[228941234]=-228.734,[228941236]=-196.718,[228941237]=-148.866,[228941258]=-713.178,[228941259]=-640.343,[228941260]=-502.281,[228941956]=-6.4932,[228943923]=-121.69,[228944256]=0.898749,[228944257]=0.909478,[228944640]=1.52115,[228944714]=-16.5211,[228945456]=-45.0541,[228945459]=-11.4725,[228945484]=-12.9355,[228945795]=-0.630407,[228945840]=-3.10084,[228945841]=-139.058,[228945843]=-71.8168,[228945844]=-32.2073,[228945867]=-128.618,[228950400]=2.41635,[228995403]=-340.672,[228996482]=-67.2529,[228996483]=-19.8642,[228996485]=-8.35851,[228996530]=-389.58,[228996531]=-1708.51,[228996532]=-204.757,[228996554]=-406.329,[228996555]=-422.394,[228996556]=-339.159,[228999936]=22.0392,[229001088]=-5.40547,[229001089]=-16.7486,[229001090]=-28.9014,[229001091]=-2.42967,[229001137]=-55.1007,[229001162]=-71.7842,[229001163]=-5.78847,[229002240]=6.89208,[229004544]=11.0101,[229049907]=-7.43113,[229049931]=-47.7681,[229050264]=-8.5425,[229050288]=-283.582,[229050314]=-532.707,[229050315]=-115.446,[229050316]=-95.0917,[229050624]=-118.138,[229050626]=-219.149,[229050627]=-152.058,[229050628]=-95.8648,[229050629]=-59.2821,[229050650]=-70.7186,[229050672]=-142.955,[229050675]=-200.921,[229050677]=-517.99,[229050698]=-632.607,[229050699]=-397.667,[229050700]=-185.175,[229051008]=-60.6048,[229051056]=-28.6418,[229051058]=-76.2946,[229051059]=-430.743,[229051060]=-50.6533,[229051082]=-85.8962,[229051083]=-164.805,[229051084]=-278.751,[229051392]=-346.869,[229051394]=-195.579,[229051395]=-87.4231,[229051396]=-109.448,[229051397]=-110.493,[229051416]=-26.1025,[229051440]=-570.044,[229051442]=-285.446,[229051443]=-544.275,[229051444]=-476.176,[229051445]=-201.445,[229051466]=-670.322,[229051467]=-321.721,[229051468]=-391.458,[229051776]=-256.973,[229051778]=-218.325,[229051779]=-391.309,[229051780]=-297.179,[229051781]=-457.284,[229051800]=-193.922,[229051802]=-205.229,[229051803]=-136.239,[229051804]=-127.492,[229051805]=-170.33,[229051824]=-496.493,[229051826]=-346.7,[229051827]=-337.759,[229051828]=-336.953,[229051829]=-233.633,[229051850]=-574.683,[229051851]=-502.206,[229051852]=-225.7,[229052544]=-8.51289,[229052928]=36.0782,[229054539]=-24.5105,[229054848]=1.99094,[229054896]=-36.551,[229054899]=-43.2395,[229054923]=-43.7853,[229054924]=-14.0793,[229055237]=5.04432,[229055256]=17.4644,[229055257]=-26.7416,[229055280]=-18.1573,[229055281]=1.95722,[229055283]=-7.80591,[229055284]=-103.375,[229055307]=-60.3072,[229055640]=0.810847,[229055690]=-77.531,[229055691]=-0.315713,[229056002]=-21.6767,[229056048]=-111.031,[229056049]=-3.74648,[229056050]=-48.6542,[229056051]=-60.2791,[229056052]=-8.35253,[229056074]=-101.979,[229056075]=-42.3437,[229056076]=-100.082,[229056384]=-27.5806,[229056385]=-108.163,[229056386]=-40.3263,[229056387]=-41.7363,[229056388]=-39.096,[229056389]=-62.8747,[229056408]=5.13659,[229056409]=-18.053,[229056432]=-110.376,[229056433]=-42.504,[229056434]=-220.779,[229056435]=-71.4514,[229056436]=-80.0028,[229056437]=-44.5413,[229056458]=-220.097,[229056459]=-9.62002,[229056460]=-70.5683,[229059840]=4.85824,[229059891]=5.3988,[229061043]=4.88351,[229078704]=-37.9582,[229079088]=-58.3616,[229079472]=-9.819,[229079475]=-6.51084,[229079496]=-27.676,[229079501]=-15.1982,[229083336]=1.48303,[229084080]=1.05306,[229105611]=-19.2517,[229105920]=-113.487,[229105922]=-2.75759,[229105923]=-82.3045,[229105924]=-24.8773,[229105994]=-68.3635,[229105995]=-306.544,[229105996]=-152.677,[229106688]=-19.6484,[229106763]=-10.4061,[229107072]=-70.8978,[229107074]=-217.265,[229107075]=-149.089,[229107076]=-152.47,[229107077]=-248.752,[229107096]=-132.307,[229107098]=-46.8334,[229107100]=-36.2713,[229107120]=-88.421,[229107122]=-271.936,[229107123]=-435.99,[229107124]=-288.78,[229107125]=-112.793,[229107146]=-175.713,[229107147]=-176.039,[229107148]=-242.826,[229110528]=20.1686,[229110576]=-42.1453,[229110579]=2.91357,[229110603]=-20.3033,[229110604]=-1.6822,[229110987]=-50.4091,[229111371]=2.65521,[229111680]=-12.292,[229111681]=-12.1512,[229111682]=-12.9282,[229111683]=-44.409,[229111684]=-30.3898,[229111685]=-14.3922,[229111728]=-120.968,[229111729]=-64.7064,[229111730]=-75.8859,[229111731]=-32.0454,[229111754]=-70.9106,[229111755]=-51.7073,[229111756]=-54.8637,[229134720]=-5.15766,[229134792]=-49.1207,[229134793]=-1.02782,[229134794]=-3.84619,[229139376]=33.127,[229160448]=-90.8893,[229160450]=-62.943,[229160451]=-15.7653,[229160452]=-104.044,[229160453]=-39.1661,[229160496]=-321.378,[229160498]=-9.56709,[229160499]=-31.475,[229160500]=-181.811,[229160501]=-291.986,[229160522]=-130.074,[229160523]=-109.136,[229160524]=-271.905,[229160832]=-11.42,[229160834]=-135.947,[229160835]=-30.1629,[229160836]=-100.754,[229160858]=-47.263,[229160880]=-23.4701,[229160882]=-407.379,[229160883]=-28.6714,[229160884]=-101.077,[229160885]=-84.9833,[229160906]=-247.45,[229160907]=-233.608,[229160908]=-184.342,[229161216]=-0.999305,[229161264]=-73.6402,[229161268]=-24.9688,[229161291]=-183.368,[229161600]=-167.161,[229161602]=-588.594,[229161603]=-271.16,[229161604]=-260.484,[229161605]=-171.821,[229161648]=-260.17,[229161650]=-433.695,[229161651]=-291.292,[229161652]=-531.886,[229161653]=-348.478,[229161674]=-539.358,[229161675]=-334.51,[229161676]=-277.594,[229161984]=-204.287,[229161986]=-269.821,[229161987]=-383.41,[229161988]=-320.507,[229161989]=-167.902,[229162010]=-283.072,[229162032]=-324.74,[229162034]=-365.913,[229162035]=-377.896,[229162036]=-327.417,[229162037]=-516.803,[229162058]=-277.069,[229162059]=-386.006,[229162060]=-231.299,[229162368]=-27.3744,[229162370]=-110.644,[229162371]=-70.8,[229162373]=-296.392,[229162416]=-436.07,[229162418]=-299.422,[229162419]=-195.517,[229162420]=-375.504,[229162421]=-219.653,[229162442]=-109.278,[229162443]=-340.297,[229162444]=-184.93,[229165104]=-95.7068,[229165105]=-4.91595,[229165106]=-45.5504,[229165130]=-10.7065,[229165131]=-67.5701,[229165440]=-28.6076,[229165441]=-4.64753,[229165444]=-83.0183,[229165488]=-56.8233,[229165491]=-1.02092,[229165492]=-1.66044,[229165514]=3.49018,[229165515]=-6.20783,[229165824]=3.79736,[229166208]=-26.4923,[229166209]=-41.8289,[229166210]=-101.016,[229166211]=-27.4369,[229166212]=-114.835,[229166213]=-73.8946,[229166256]=-62.5791,[229166257]=-175.188,[229166258]=-133.137,[229166259]=-138.032,[229166260]=-32.7712,[229166261]=-77.6649,[229166282]=-50.8355,[229166283]=-37.8531,[229166284]=-6.43054,[229166592]=-3.51474,[229166593]=-23.7229,[229166594]=-32.4601,[229166595]=-10.734,[229166596]=-7.64147,[229166597]=-45.9345,[229166616]=-6.9582,[229166640]=-44.3838,[229166641]=-150.11,[229166642]=-18.7844,[229166643]=-70.0278,[229166644]=-26.2567,[229166645]=-52.4206,[229166666]=-102.195,[229166667]=-41.9601,[229166668]=-64.0188,[229166976]=-8.52432,[229166980]=-0.442707,[229167025]=-3.30947,[229167026]=2.01986,[229167027]=-16.7089,[229167028]=-33.3009,[229167029]=-54.0469,[229167050]=-74.9036,[229167051]=-17.8888,[229167052]=-155.057,[229169715]=-103.084,[229169739]=-90.6448,[229170048]=1.76794,[229188144]=11.7256,[229188533]=-2.46962,[229188552]=-6.66363,[229189248]=-10.4688,[229189296]=-20.5958,[229189297]=-9.6799,[229189298]=-7.72502,[229189299]=-2.64871,[229189325]=-13.0502,[229189633]=-28.2551,[229189680]=-27.3632,[229189681]=-326.56,[229189682]=-12.6264,[229189683]=-11.6853,[229189704]=-36.6929,[229189705]=-21.8057,[229189709]=-13.31,[229190064]=-4.97888,[229190069]=-3.82847,[229190090]=-12.0086,[229193520]=3.53624,[229271091]=-7.8983,[229271500]=-49.8868,[229271859]=-23.6237,[229271883]=-34.3885,[229272243]=-58.1965,[229272267]=-36.7794,[229272576]=-76.3559,[229272624]=-725.756,[229272627]=-252.36,[229272628]=-43.098,[229272650]=-236.006,[229272651]=-162.028,[229272652]=-267.374,[229273008]=-221.111,[229273010]=-408.079,[229273011]=-98.8057,[229273012]=-56.6846,[229273034]=-615.957,[229273035]=-318.749,[229273036]=-496.048,[229275648]=-4.25058,[229276467]=-166.262,[229276852]=-23.8109,[229276875]=-12.0559,[229277258]=-12.912,[229277259]=-191.521,[229277616]=-48.6914,[229277620]=-4.42264,[229277642]=-113.511,[229277643]=-265.055,[229277644]=-6.81864,[229278336]=7.06527,[229280640]=21.9145,[229327104]=-9.36323,[229328256]=-125.709,[229328258]=-89.4942,[229328259]=-51.6067,[229328260]=-26.3463,[229328261]=-9.31371,[229328307]=-204.758,[229328330]=-843.566,[229328331]=-394.825,[229328332]=-389.13,[229332864]=-0.466699,[229332938]=-97.4107,[229381632]=-5.77625,[229381707]=-6.81527,[229382016]=-15.8322,[229382018]=-26.2774,[229382019]=-31.0021,[229382020]=-65.2346,[229382064]=0.339327,[229382067]=-7.09536,[229382090]=-118.208,[229382091]=-287.817,[229382092]=-134.023,[229382400]=-82.2238,[229382402]=-281.865,[229382403]=-164.903,[229382404]=-29.5684,[229382405]=-42.7152,[229382424]=-48.9525,[229382450]=-242.499,[229382451]=-53.2733,[229382452]=1.40962,[229382474]=-328.313,[229382475]=-232.483,[229382476]=-158.544,[229382784]=-103.651,[229382786]=-31.3588,[229382787]=-421.424,[229382788]=-26.3167,[229382789]=-18.3641,[229382832]=-128.078,[229382834]=-194.171,[229382835]=-157.529,[229382836]=-868.051,[229382837]=-104.625,[229382858]=-356.5,[229382859]=-601.437,[229382860]=-392.6,[229383168]=-131.916,[229383170]=-145.196,[229383171]=-175.461,[229383172]=-131.984,[229383173]=-151.985,[229383192]=-93.9008,[229383194]=-82.4515,[229383216]=-710.682,[229383218]=-884.615,[229383219]=-241.561,[229383220]=-341.643,[229383221]=-267.194,[229383242]=-592.736,[229383243]=-490.148,[229383244]=-403.859,[229383552]=-183.756,[229383554]=-244.531,[229383555]=-179.389,[229383556]=-167.68,[229383557]=-305.397,[229383576]=-153.181,[229383578]=-219.82,[229383579]=-42.7578,[229383580]=-81.416,[229383581]=-16.6426,[229383600]=-600.018,[229383602]=-589.33,[229383603]=-281.232,[229383604]=-361.391,[229383605]=-196.761,[229383626]=-327.472,[229383627]=-272.999,[229383628]=-456.132,[229384395]=-4.95823,[229384779]=-3.79166,[229386314]=-10.1281,[229386315]=-22.1435,[229386624]=13.2833,[229386625]=-2.48269,[229386629]=-3.55553,[229386672]=-6.05648,[229386675]=-97.3027,[229386700]=-2.19379,[229387009]=1.80466,[229387012]=-26.2164,[229387033]=-44.9405,[229387056]=-174.971,[229387058]=-72.065,[229387082]=-151.532,[229387083]=-47.3991,[229387084]=8.84114,[229387442]=-15.0647,[229387466]=-75.9758,[229387467]=-72.1177,[229387468]=-108.668,[229387776]=-16.2658,[229387777]=-15.2083,[229387778]=-57.203,[229387779]=-3.95528,[229387824]=-17.7594,[229387827]=-18.4611,[229387828]=-3.97051,[229387850]=-174.82,[229387851]=-50.9285,[229387852]=-106.274,[229388160]=-44.4105,[229388161]=-10.0996,[229388162]=-18.5642,[229388163]=-21.8253,[229388164]=-54.192,[229388165]=-7.49785,[229388184]=-42.0043,[229388185]=-23.5746,[229388208]=-105.856,[229388209]=-14.8738,[229388210]=-191.755,[229388211]=-36.3355,[229388212]=-8.36372,[229388213]=-3.38208,[229388234]=-144.814,[229388235]=-158.728,[229388236]=-83.3376,[229391283]=-29.2969,[229391307]=-42.4739,[229391667]=4.9975,[229392819]=-6.48604,[229409352]=0.781708,[229410504]=-22.4581,[229411248]=-57.9912,[229411249]=-39.6038,[229411272]=-2.92147,[229411273]=-197.832,[229411274]=-326.39,[229411277]=-15.619,[229437696]=-71.1544,[229437699]=-14.9488,[229437747]=-23.0988,[229437749]=-16.1156,[229437770]=-367.848,[229437771]=-471.423,[229437772]=-417.332,[229438538]=-385.109,[229438848]=-104.031,[229438850]=-214.998,[229438851]=-157.141,[229438852]=-100.71,[229438853]=-96.6233,[229438872]=-116.83,[229438874]=-39.6634,[229438875]=-63.1628,[229438876]=-11.9398,[229438896]=-570.916,[229438898]=-194.309,[229438899]=-230.071,[229438900]=-195.954,[229438901]=-252.207,[229438922]=-388.293,[229438923]=-339.805,[229438924]=-276.509,[229442304]=35.6315,[229442328]=3.887,[229442352]=-17.246,[229442355]=-0.201394,[229442378]=-25.2441,[229442379]=-18.398,[229442380]=7.08381,[229443456]=-7.5411,[229443457]=-8.9274,[229443459]=-1.69061,[229443460]=1.29701,[229443461]=-0.339432,[229443504]=-28.3103,[229443505]=-54.3171,[229443506]=-23.2992,[229443507]=-32.9505,[229443530]=-27.1763,[229443531]=-27.8854,[229443532]=-35.6574,[229466544]=-5.46301,[229466548]=-5.89748,[229466568]=-17.6443,[229466569]=-40.8471,[229466570]=-24.9055,[229466571]=-40.8349,[229466573]=1.48722,[229492224]=-19.9298,[229492226]=-22.4011,[229492227]=-33.5501,[229492228]=-71.8413,[229492229]=-260.281,[229492272]=-343.697,[229492274]=-221.767,[229492275]=-15.1019,[229492298]=-538.268,[229492299]=-23.805,[229492300]=-321.511,[229492608]=-71.038,[229492610]=-123.414,[229492611]=-13.9945,[229492612]=-17.5567,[229492656]=-82.6506,[229492658]=-431.452,[229492659]=-351.271,[229492660]=-173.959,[229492661]=-236.616,[229492682]=-185.17,[229492683]=-452.632,[229492684]=-253.127,[229492992]=-35.972,[229493040]=-73.1621,[229493042]=-436.646,[229493043]=-8.62606,[229493066]=-249.015,[229493067]=-32.7951,[229493376]=-175.966,[229493378]=-322.005,[229493379]=-191.504,[229493380]=-470.075,[229493381]=-276.669,[229493400]=-86.6443,[229493424]=-329.763,[229493426]=-211.828,[229493427]=-231.723,[229493428]=-225.901,[229493429]=-491.701,[229493450]=-926.559,[229493451]=-518.36,[229493452]=-289.599,[229493760]=-180.756,[229493762]=-404.046,[229493763]=-209.303,[229493764]=-214.584,[229493765]=-176.411,[229493786]=-241.983,[229493808]=-392.124,[229493810]=-565.499,[229493811]=-253.628,[229493812]=-661.778,[229493813]=-409.698,[229493834]=-328.038,[229493835]=-254.323,[229493836]=-472.212,[229494144]=-63.0278,[229494146]=-33.3116,[229494147]=-168.811,[229494168]=-33.7708,[229494192]=-234.491,[229494194]=-244.571,[229494195]=-257.551,[229494196]=-280.292,[229494197]=-125.879,[229494218]=-222.377,[229494219]=-379.033,[229494220]=-219.181,[229496832]=-39.6352,[229496833]=-10.6455,[229496835]=-42.5528,[229496880]=-104.803,[229496881]=-117.748,[229496882]=-31.2103,[229496883]=-61.0628,[229496906]=-50.6008,[229496907]=-50.295,[229496908]=-45.1905,[229497216]=16.9151,[229497217]=-27.724,[229497218]=2.19172,[229497219]=-2.84542,[229497240]=-34.2601,[229497264]=-15.7643,[229497267]=-4.64706,[229497290]=-106.907,[229497291]=-117.973,[229497292]=-80.4911,[229497984]=-98.2765,[229497985]=-132.649,[229497986]=-23.9418,[229497987]=-11.2006,[229498032]=-44.0605,[229498033]=-104.399,[229498034]=-42.4755,[229498035]=-75.1105,[229498036]=-50.6022,[229498037]=-39.3708,[229498058]=-85.8456,[229498059]=-149.851,[229498060]=-88.4725,[229498368]=-84.4717,[229498369]=-31.0803,[229498370]=-1.16602,[229498371]=-6.98467,[229498372]=-3.25364,[229498373]=-10.2743,[229498392]=-130.239,[229498393]=-0.2594,[229498417]=-5.24866,[229498419]=-12.0328,[229498442]=-164.494,[229498443]=-98.0831,[229498444]=-115.42,[229498752]=-1.98156,[229498753]=-5.0955,[229498754]=7.06708,[229498800]=-26.9192,[229498802]=-71.4962,[229498803]=-93.1281,[229498804]=-7.54824,[229498826]=-28.2372,[229498827]=-69.33,[229498828]=-83.4629,[229501824]=25.3637,[229501899]=3.91567,[229502283]=4.86714,[229519872]=-0.16745,[229519921]=-0.150373,[229519925]=-0.13757,[229519944]=-0.190219,[229520328]=-18.927,[229520333]=-3.19343,[229521024]=-33.2917,[229521029]=-48.2729,[229521072]=-0.594211,[229521096]=-48.167,[229521097]=-24.2779,[229521098]=-22.4829,[229521484]=-19.996,[229521840]=-9.14995,[229521864]=-25.8588,[229521865]=-2.78957,[229521867]=-3.61191,[229524912]=-53.6477,[229525321]=4.59868,[229526088]=-45.2903,[229526089]=2.88758,[229526090]=4.86128,[229526093]=3.73986,[229603584]=-58.5328,[229604019]=-69.8934,[229604352]=-46.3897,[229604400]=-147.668,[229604401]=-508.804,[229604402]=-36.6331,[229604403]=-304.929,[229604426]=-75.7574,[229604427]=-89.3606,[229604428]=-239.767,[229604785]=-28.1311,[229604786]=-320.904,[229604787]=-238.068,[229604810]=-787.69,[229604811]=-363.876,[229604812]=-162.73,[229608240]=-26.7194,[229608243]=-227.363,[229608245]=-6.04341,[229608267]=-25.8856,[229608629]=-10.8025,[229608960]=-1.17317,[229609010]=-400.559,[229609392]=-3.44188,[229609395]=-47.6043,[229609418]=-36.7805,[229609419]=-86.341,[229612467]=-40.1881,[229658880]=-120.276,[229658954]=-190.698,[229658955]=-26.7606,[229659723]=-90.2781,[229660032]=-5.95464,[229660033]=-11.2266,[229660034]=-5.87527,[229660081]=-1304.76,[229660106]=-360.12,[229660107]=-713.841,[229660108]=-336.005,[229663562]=-36.1411,[229663563]=-37.7025,[229664640]=-7.57539,[229664641]=-8.30859,[229664642]=1.9654,[229664691]=-38.9078,[229664715]=-9.88272,[229664716]=-90.7931,[229713408]=-61.2378,[229713412]=-47.6757,[229713456]=-1133.2,[229713459]=-92.0062,[229713482]=-90.1206,[229713792]=-2.83808,[229713793]=-127.123,[229713796]=-43.1664,[229713866]=-19.6105,[229713867]=-945.586,[229714176]=-9.49783,[229714177]=-117.888,[229714178]=-68.0931,[229714227]=-64.1019,[229714250]=4.7422,[229714251]=-168.473,[229714561]=-324.226,[229714562]=-138.957,[229714608]=-170.867,[229714610]=-144.819,[229714611]=-100.742,[229714612]=-134.94,[229714634]=-34.5852,[229714635]=-88.4994,[229714636]=-106.872,[229714944]=-241.146,[229714945]=-158.532,[229714946]=-176.294,[229714947]=-186.54,[229714948]=-339.684,[229714949]=-244.83,[229714992]=-361.068,[229714993]=-432.204,[229714994]=-169.658,[229714995]=-217.608,[229714996]=-74.4575,[229714997]=-221.328,[229715018]=-179.605,[229715019]=-293.786,[229715020]=-208.316,[229715328]=-185.326,[229715329]=-178.586,[229715330]=-206.796,[229715331]=-228.831,[229715332]=-174.844,[229715333]=-226.612,[229715352]=-124.396,[229715376]=-166.145,[229715377]=-483.09,[229715378]=-251.66,[229715379]=-551.482,[229715380]=-226.645,[229715381]=-168.853,[229715402]=-589.168,[229715403]=-215.636,[229715404]=-73.5632,[229716096]=-11.6835,[229718016]=-67.1423,[229718017]=-11.6228,[229718018]=-7.63873,[229718021]=2.10575,[229718091]=-20.6067,[229718400]=-53.5129,[229718451]=-42.9939,[229718475]=-14.9045,[229718784]=13.7229,[229719168]=30.7159,[229719169]=0.348993,[229719216]=-30.5766,[229719217]=-82.065,[229719218]=-90.3161,[229719219]=-97.9961,[229719220]=-6.7346,[229719221]=-5.16681,[229719242]=-14.0099,[229719243]=-13.4997,[229719552]=-15.925,[229719600]=-27.2447,[229719603]=-10.7722,[229719936]=-80.429,[229719937]=-0.683802,[229719938]=-5.97922,[229719939]=-20.7564,[229719984]=-81.1381,[229719985]=-9.67151,[229719986]=-12.152,[229719987]=-82.7427,[229720011]=-25.9929,[229721090]=10.3167,[229723392]=11.7229,[229724544]=5.67499,[229741104]=1.20465,[229741107]=-1.18785,[229741128]=-4.1423,[229741129]=-5.32837,[229742280]=-26.7236,[229743024]=-20.1722,[229743025]=-5.27812,[229743048]=-26.4018,[229746096]=-10.3211,[229747248]=13.2518,[229769472]=-48.0944,[229769473]=-10.3096,[229769474]=-129.866,[229769475]=-30.89,[229769476]=-118.255,[229769547]=-483.565,[229770624]=-200.024,[229770625]=-197.109,[229770626]=-182.864,[229770627]=-173.067,[229770628]=-259.107,[229770629]=-216.281,[229770672]=-44.9037,[229770673]=-507.749,[229770674]=-501.61,[229770675]=-125.215,[229770677]=-337.108,[229770698]=-266.223,[229770699]=-423.888,[229770700]=-258.361,[229774080]=-19.9285,[229774081]=-19.6628,[229774082]=-17.6851,[229774083]=-5.61612,[229774084]=1.63874,[229774128]=-35.867,[229774154]=-95.1512,[229775232]=-54.7716,[229775233]=-32.425,[229775234]=-83.8225,[229775235]=-56.6826,[229775236]=-36.5177,[229775237]=-15.541,[229775280]=-79.1373,[229775281]=-49.8752,[229775282]=-33.961,[229775283]=-42.6729,[229775306]=-102.477,[229775307]=-122.402,[229775308]=-25.5725,[229778688]=13.5358,[229797120]=0.0812882,[229797192]=-1.50441,[229798320]=-12.0951,[229798321]=-34.9424,[229798347]=-20.0379,[229824000]=-207.084,[229824001]=-108.284,[229824002]=-139.814,[229824048]=-340.736,[229824049]=-299.064,[229824050]=-41.4886,[229824051]=-395.732,[229824052]=-19.3741,[229824053]=-71.8628,[229824384]=-51.3985,[229824385]=-97.6613,[229824386]=-149.96,[229824388]=-51.1512,[229824432]=-566.829,[229824433]=-60.372,[229824434]=-35.7784,[229824435]=-81.1369,[229824436]=-57.1192,[229824459]=-139.548,[229824768]=-21.5054,[229824816]=-148.9,[229824819]=-90.6579,[229824820]=-21.4023,[229825152]=-60.3006,[229825153]=-315.849,[229825154]=-186.073,[229825155]=-362.917,[229825156]=-160.072,[229825157]=-152.771,[229825177]=-69.6142,[229825200]=-178.022,[229825201]=-723.971,[229825202]=-192.346,[229825203]=-380.37,[229825204]=-263.78,[229825205]=-178.804,[229825227]=-186.696,[229825536]=-173.474,[229825537]=-287.976,[229825538]=-312.827,[229825539]=-346.231,[229825540]=-214.807,[229825541]=-324.413,[229825584]=-285.241,[229825585]=-289.225,[229825586]=-597.377,[229825587]=-359.943,[229825588]=-396.948,[229825589]=-446.678,[229825611]=-40.4876,[229825612]=-392.922,[229825920]=-42.7827,[229825921]=-71.6495,[229825922]=-992.952,[229825923]=-107.129,[229825924]=-14.531,[229825968]=-247.623,[229825969]=-197.357,[229825970]=-246.27,[229825971]=-183.878,[229825972]=-226.982,[229825973]=-392.81,[229825995]=-383.408,[229828608]=-30.2665,[229828609]=-11.8642,[229828612]=-1.43896,[229828613]=2.17715,[229828658]=-93.094,[229828992]=-6.47708,[229828993]=-17.4923,[229828994]=-5.60182,[229828996]=-36.2425,[229828997]=-6.08439,[229829040]=-10.7401,[229829042]=-104.253,[229829043]=-57.7272,[229829067]=-0.0106038,[229829376]=-29.9902,[229829377]=-2.19254,[229829379]=1.55913,[229829427]=2.71375,[229829760]=-6.17905,[229829761]=-12.6449,[229829762]=-85.367,[229829763]=-90.4475,[229829764]=-31.5713,[229829765]=-29.0315,[229829784]=-45.5614,[229829808]=-60.5618,[229829809]=-17.694,[229829810]=-193.311,[229829811]=-101.618,[229829812]=-3.09586,[229829813]=-4.87996,[229830144]=-70.2782,[229830145]=-14.1603,[229830146]=-17.6631,[229830147]=-16.0279,[229830148]=-41.5413,[229830149]=-39.9322,[229830192]=-208.695,[229830193]=-45.5129,[229830194]=-83.7598,[229830195]=-70.573,[229830196]=-109.719,[229830197]=-103.941,[229830220]=-0.159023,[229830532]=-0.359857,[229830533]=-0.296892,[229830576]=-54.3817,[229830577]=-13.7205,[229830578]=-20.6501,[229830579]=-92.1951,[229830580]=-9.27975,[229834752]=-44.6686,[229851653]=-13.7012,[229851696]=4.73721,[229851697]=-4.07296,[229852032]=-6.11857,[229852035]=-10.4574,[229852080]=-6.64296,[229852800]=-28.6822,[229852801]=-381.009,[229852802]=-2.3422,[229852848]=-28.7741,[229852849]=-9.96264,[229852852]=-25.6208,[229853232]=-14.3088,[229853233]=-185.258,[229853234]=-35.2529,[229853235]=-1.64381,[229853236]=-12.4626,[229853616]=-2.95415,[229857840]=36.5533,[229934641]=-5.84588,[229935051]=-86.2685,[229935360]=-6.08861,[229935744]=-18.0512,[229935745]=-3.55042,[229935795]=-15.9308,[229936131]=-10.5148,[229936152]=-17.6078,[229936176]=-17.5436,[229936177]=-182.947,[229936178]=-51.5502,[229936179]=-544.873,[229936202]=-22.2332,[229936203]=-145.241,[229936204]=-8.29346,[229936513]=-17.8203,[229936560]=-164.423,[229936563]=-155.666,[229936586]=-443.958,[229936587]=-199.936,[229936588]=-572.23,[229990656]=-18.7313,[229990707]=-9.11048,[229991808]=-81.6576,[229991809]=-95.1923,[229991810]=-374.697,[229991811]=-134.659,[229991859]=-207.419,[229991882]=-144.063,[229991883]=-273.984,[229991884]=-158.794,[229996416]=-0.583288,[230045189]=-9.27743,[230045232]=-700.119,[230045235]=-9.64497,[230045236]=-60.1355,[230045569]=-47.1829,[230045619]=-156.661,[230045642]=-14.863,[230045643]=-69.0218,[230045952]=-33.5969,[230045957]=-6.99752,[230045976]=-35.9029,[230046003]=-0.111374,[230046336]=-83.1992,[230046337]=-91.0887,[230046338]=-56.2356,[230046339]=-1.01823,[230046384]=-239.657,[230046385]=-110.421,[230046386]=-66.2469,[230046387]=-254.672,[230046388]=-387.814,[230046410]=-115.601,[230046411]=-327.418,[230046412]=-384.83,[230046720]=-175.021,[230046721]=-162.934,[230046722]=-249.949,[230046723]=-113.251,[230046724]=-154.01,[230046725]=-267.169,[230046768]=-557.991,[230046769]=-194.616,[230046770]=-414.611,[230046771]=-467.454,[230046772]=-170.784,[230046773]=-466.803,[230046794]=-592.353,[230046795]=-109.874,[230046796]=-281.135,[230047104]=-149.462,[230047105]=-153.483,[230047106]=-228.677,[230047107]=-158.55,[230047108]=-313.528,[230047109]=-203.84,[230047128]=-143.99,[230047129]=-22.8028,[230047152]=-239.129,[230047153]=-282.631,[230047154]=-289.328,[230047155]=-147.813,[230047156]=-148.929,[230047157]=-125.465,[230047178]=-403.26,[230047179]=-250.458,[230047180]=-240.104,[230049794]=-6.84928,[230049795]=-3.27496,[230049843]=-25.2244,[230050176]=-4.43539,[230050177]=-4.02687,[230050178]=-2.26209,[230050179]=-6.31827,[230050227]=-70.8723,[230050992]=-88.1702,[230050995]=-16.9786,[230051019]=-36.4979,[230051328]=-60.9432,[230051329]=9.44692,[230051332]=-7.90102,[230051403]=-14.4983,[230051712]=-0.31776,[230051713]=-14.1858,[230051714]=-29.7499,[230051715]=0.874097,[230051763]=-32.5075,[230054784]=31.3935,[230074800]=-13.4185,[230101248]=-244.537,[230101249]=-181.688,[230101250]=-9.17648,[230101253]=-25.5782,[230101296]=-12.66,[230101322]=-1137.5,[230101324]=-208.136,[230102400]=-323.813,[230102401]=-249.909,[230102402]=-443.94,[230102403]=-238.46,[230102404]=-240.15,[230102405]=-217.645,[230102448]=-134.949,[230102449]=-117.665,[230102450]=-58.9019,[230102451]=-160.646,[230102452]=-175.4,[230102474]=-569.388,[230102475]=-315.014,[230102476]=-333.174,[230105856]=0.998032,[230105931]=-40.3317,[230107008]=2.27312,[230107009]=-33.9883,[230107010]=-17.1901,[230107083]=-15.8322,[230128896]=-16.145,[230130120]=-27.0084,[230155776]=-196.909,[230155777]=-24.219,[230155778]=-17.9693,[230155824]=-163.318,[230155825]=-550.86,[230155826]=-119.924,[230155827]=-196.694,[230155828]=-73.4536,[230155829]=-118.334,[230155850]=-10.3444,[230155851]=-6.04723,[230156160]=-2.0316,[230156161]=-2.14632,[230156162]=-98.1601,[230156164]=-52.7207,[230156208]=-58.8142,[230156209]=-18.9412,[230156210]=-61.3125,[230156211]=-31.1818,[230156212]=-54.6483,[230156213]=-433.536,[230156235]=-6.77462,[230156592]=-212.849,[230156593]=-28.6351,[230156594]=-1064.58,[230156597]=-77.4553,[230156620]=-11.3193,[230156928]=-218.654,[230156929]=-457.738,[230156930]=-123.268,[230156931]=-176.18,[230156932]=-144.295,[230156933]=-130.538,[230156976]=-348.889,[230156977]=-441.48,[230156978]=-378.157,[230156979]=-440.123,[230156980]=-730.278,[230156981]=-410.946,[230157003]=-204.751,[230157004]=-253.053,[230157312]=-140.689,[230157313]=-120.599,[230157314]=-226.47,[230157315]=-182.074,[230157316]=-242.791,[230157317]=-273.109,[230157360]=-391.239,[230157361]=-345.905,[230157362]=-638.696,[230157363]=-299.216,[230157364]=-263.475,[230157365]=-440.956,[230157386]=-856.193,[230157387]=-115.867,[230157388]=-101.145,[230157696]=-74.0464,[230157697]=-260.18,[230157698]=-7.87685,[230157744]=-246.912,[230157745]=-458.431,[230157746]=-386.835,[230157747]=-0.898829,[230157749]=-650.519,[230157771]=-117.494,[230160384]=-13.3642,[230160386]=-2.27736,[230160433]=-5.53429,[230160435]=-135.39,[230160768]=12.4959,[230160769]=-2.10939,[230160772]=1.17465,[230160773]=2.9857,[230160792]=4.27789,[230160819]=-88.8512,[230160843]=-7.92326,[230161203]=-41.8816,[230161536]=-11.648,[230161585]=-12.6057,[230161921]=12.4454,[230161922]=-24.5114,[230161925]=-47.552,[230161968]=-29.1863,[230161969]=-101.983,[230161971]=-51.2153,[230161972]=-115.994,[230161994]=-73.4252,[230161995]=-33.3791,[230162355]=-85.9587,[230163072]=8.96467,[230163073]=5.44459,[230165376]=23.8485,[230166531]=19.0085,[230183429]=-12.3147,[230183472]=-4.07754,[230183473]=-6.78015,[230183477]=-9.40372,[230183856]=-3.17726,[230184624]=-25.9369,[230184960]=-10.139,[230185008]=-180.254,[230188080]=-214.518,[230266801]=-237.635,[230266803]=-17.8713,[230266827]=-15.0776,[230267187]=-204.759,[230267594]=-67.8446,[230267952]=-826.46,[230267953]=-213.334,[230267955]=-126.686,[230267978]=-194.313,[230268288]=-7.77648,[230268336]=-417.51,[230268339]=-13.7505,[230268362]=-617.506,[230268363]=-306.071,[230268364]=-1020.41,[230271819]=-26.5011,[230272179]=-106.681,[230272560]=-25.6025,[230272561]=0.998944,[230272944]=-32.0668,[230272945]=-2.93076,[230272947]=-62.6994,[230272949]=-12.945,[230272970]=-1.76531,[230272971]=-68.738,[230276019]=-52.6555,[230322506]=-137.535,[230322507]=-39.3113,[230323584]=-47.9873,[230323632]=-21.2621,[230323635]=-47.6458,[230323658]=-222.419,[230323659]=-189.71,[230323660]=-391.123,[230327116]=-20.1642,[230328192]=-6.03103,[230328193]=-3.67723,[230328240]=-19.8798,[230328241]=-66.3794,[230328243]=-5.63171,[230328266]=-172.161,[230328267]=-45.6055,[230328268]=-57.8761,[230377011]=-227.591,[230377036]=-3.02924,[230377345]=-18.7729,[230377346]=-75.9668,[230377394]=-39.359,[230377419]=-574.662,[230377728]=-61.6094,[230377729]=-6.4688,[230377731]=-18.6968,[230377776]=-16.6996,[230377779]=-35.1051,[230377803]=-389.565,[230377804]=-84.7772,[230378112]=-299.851,[230378113]=-244.262,[230378114]=-57.6274,[230378115]=-44.3277,[230378160]=-162.199,[230378161]=-113.573,[230378163]=-822.574,[230378186]=-764.442,[230378496]=-218.982,[230378497]=-59.7406,[230378498]=-29.1187,[230378500]=-85.1533,[230378520]=-13.0687,[230378544]=-483.614,[230378545]=-386.898,[230378546]=-89.6169,[230378547]=-42.3552,[230378548]=-199.063,[230378549]=-183.563,[230378570]=-644.169,[230378571]=-628.408,[230378572]=-175.92,[230378880]=-386.412,[230378881]=-227.125,[230378882]=-118.955,[230378883]=-169.154,[230378884]=-176.358,[230378885]=-218.65,[230378928]=-423.765,[230378929]=-214.998,[230378930]=-357.882,[230378931]=-301.021,[230378932]=-102.922,[230378933]=-858.481,[230378954]=-921.685,[230378955]=-361.601,[230378956]=-400.783,[230381568]=-40.1883,[230381620]=-13.7344,[230381643]=1.58011,[230381952]=-2.3831,[230381957]=-1.83456,[230382003]=-4.93076,[230382336]=-111.828,[230382337]=-2.38942,[230382410]=-32.4826,[230382411]=-76.5839,[230382720]=-9.83449,[230382768]=-23.9545,[230382769]=-35.3934,[230382771]=-95.7377,[230382772]=-8.83053,[230382794]=-0.798983,[230382795]=-31.4052,[230382796]=10.9907,[230383104]=-83.3312,[230383105]=-18.5974,[230383106]=-76.2506,[230383107]=-26.1797,[230383109]=-0.424154,[230383152]=-2.30794,[230383155]=-56.2604,[230383179]=-85.9541,[230383180]=-11.2897,[230383488]=-7.88101,[230383489]=-61.9238,[230383490]=-7.59111,[230383491]=-48.8297,[230383492]=-33.5525,[230383536]=-48.6203,[230383537]=-164.766,[230383538]=-95.0669,[230383539]=-59.2575,[230383540]=-1.46246,[230383541]=-41.4149,[230383562]=-26.8353,[230383563]=-131.271,[230383564]=-38.0765,[230388096]=5.16153,[230405376]=-4.55666,[230405760]=-22.3141,[230406192]=-46.9132,[230406528]=-17.6839,[230406600]=-13.4843,[230406601]=-9.21003,[230406602]=-21.6092,[230410416]=1.32434,[230411208]=2.36224,[230433024]=-17.6115,[230433026]=-67.66,[230433027]=-38.0257,[230433075]=-48.7619,[230433098]=-723.539,[230433099]=-68.5666,[230433100]=-589.217,[230434176]=-211.866,[230434177]=-221.568,[230434178]=-481.278,[230434179]=-230.44,[230434180]=-201.67,[230434181]=-196.485,[230434224]=-195.559,[230434225]=-821.767,[230434226]=-412.04,[230434227]=-714.241,[230434228]=-27.6616,[230434229]=-60.7653,[230434250]=-484.384,[230434251]=-629.964,[230434252]=-316.377,[230437632]=-54.5845,[230437633]=-47.8323,[230437706]=-210.942,[230437707]=2.07705,[230437708]=-10.0803,[230438784]=-27.1889,[230438785]=-40.1547,[230438786]=-92.6994,[230438787]=-18.5895,[230438788]=-24.4829,[230438789]=-17.6592,[230438832]=-85.6373,[230438833]=-15.192,[230438834]=-42.6145,[230438835]=-97.1125,[230438837]=-9.79646,[230438858]=-92.6807,[230438859]=-151.557,[230438860]=-89.3467,[230439936]=8.93576,[230442240]=10.8839,[230443392]=11.302,[230460744]=-26.4874,[230460745]=-6.82369,[230461824]=-63.366,[230461896]=-86.1324,[230461898]=-40.9082,[230461899]=-20.7643,[230461900]=-22.8969,[230487552]=-183.592,[230487553]=-8.33118,[230487600]=-380.298,[230487601]=-267.431,[230487602]=-14.7726,[230487603]=-193.45,[230487604]=-131.535,[230487936]=-20.155,[230487984]=-596.71,[230487986]=-136.747,[230487987]=-120.436,[230488320]=-51.7157,[230488321]=-25.6351,[230488368]=-121.034,[230488369]=-80.453,[230488370]=-25.7935,[230488371]=-28.1024,[230488373]=-585.096,[230488394]=-389.709,[230488395]=-2.57939,[230488704]=-218.543,[230488705]=-220.668,[230488706]=-432.296,[230488707]=-779.336,[230488708]=-226.76,[230488709]=-308.676,[230488752]=-569.401,[230488753]=-772.553,[230488754]=-187.376,[230488755]=-436.998,[230488756]=-328.227,[230488757]=-192.798,[230488778]=-204.801,[230488779]=-94.9693,[230488780]=-97.8485,[230489088]=-555.393,[230489089]=-228.384,[230489090]=-225.862,[230489091]=-418.226,[230489092]=-202.048,[230489093]=-129.693,[230489136]=-205.406,[230489137]=-534.262,[230489138]=-512.637,[230489139]=-400.476,[230489140]=-203.993,[230489141]=-369.414,[230489162]=-495.719,[230489163]=-116.373,[230489164]=-106.616,[230489472]=-68.0096,[230489473]=-50.7045,[230489474]=-164.118,[230489520]=-354.138,[230489521]=-391.249,[230489522]=-432.535,[230489523]=-166.691,[230489524]=-233.351,[230489525]=-332.219,[230489546]=-958.77,[230489547]=-28.7288,[230489907]=20.7084,[230492161]=1.72584,[230492163]=-0.788609,[230492164]=0.600521,[230492210]=-190.256,[230492211]=-62.8073,[230492544]=-2.62539,[230492592]=-7.90832,[230492595]=11.9423,[230492619]=0.458426,[230492976]=-24.1596,[230492978]=-13.2327,[230493312]=-0.578695,[230493313]=-13.8248,[230493315]=5.68555,[230493360]=-115.563,[230493361]=0.561084,[230493362]=-36.543,[230493363]=-0.263342,[230493364]=-39.9015,[230493386]=-0.175362,[230493387]=-20.2459,[230493388]=-16.835,[230493696]=-16.9257,[230493697]=-33.2111,[230493698]=-33.9556,[230493699]=-23.9277,[230493700]=-35.8189,[230493701]=-29.8776,[230493744]=-47.3498,[230493745]=-55.9724,[230493746]=-170.447,[230493747]=-39.3373,[230493748]=-49.1743,[230493749]=-152.391,[230493771]=5.7508,[230494080]=-11.6159,[230494082]=-12.001,[230494128]=-8.96534,[230494129]=-118.477,[230494130]=-108.333,[230494131]=-98.8174,[230494132]=-38.1723,[230494133]=-48.5606,[230494155]=7.37426,[230494156]=-10.9498,[230496819]=-82.9307,[230497152]=9.0134,[230515248]=-13.1551,[230515584]=-7.99218,[230516352]=-19.7796,[230516400]=-214.559,[230516402]=-70.8894,[230516405]=-155.888,[230516736]=-4.35529,[230516784]=-5.85476,[230516785]=-35.6774,[230517168]=-13.9476,[230521012]=1.00118,[230521013]=0.751124,[230598192]=-26.4207,[230598195]=-34.7333,[230598219]=-7.4145,[230598961]=-16.6271,[230598963]=-60.9039,[230598986]=-21.3087,[230598987]=-43.8297,[230599344]=-39.4935,[230599347]=-116.231,[230599370]=-86.0991,[230599371]=-308.482,[230599372]=-94.7897,[230599728]=-29.2911,[230599731]=-73.4739,[230599754]=-696.685,[230599755]=-36.7781,[230600064]=-43.0296,[230600066]=-78.5114,[230600112]=-132.646,[230600113]=-466.482,[230600114]=-167.517,[230600115]=-445.153,[230600116]=-129.895,[230600117]=-96.3239,[230600138]=-248.057,[230600139]=-250.031,[230600140]=-181.017,[230603571]=-26.613,[230604363]=-38.5532,[230604723]=-51.7419,[230604747]=-29.3238,[230653488]=-34.1051,[230654208]=-12.2615,[230654260]=-199.347,[230654282]=-442.651,[230654283]=-381.076,[230655360]=-73.717,[230655361]=-87.8468,[230655362]=-23.693,[230655408]=-105.847,[230655409]=-623.103,[230655410]=-508.473,[230655411]=-369.858,[230655412]=-16.8667,[230655434]=-464.146,[230655435]=-298.434,[230655436]=-188.204,[230658816]=8.66241,[230658891]=-46.1251,[230660019]=-97.6454,[230708736]=-41.8855,[230708737]=-20.8159,[230708784]=-311.941,[230708785]=-16.4991,[230708786]=-36.925,[230708787]=-171.353,[230708811]=-17.0792,[230708812]=-74.6479,[230709120]=-46.2414,[230709121]=-61.5378,[230709124]=-3.5818,[230709125]=-2.77215,[230709194]=-5.65634,[230709195]=-20.9572,[230709504]=-2.16805,[230709505]=-23.2346,[230709506]=-164.334,[230709528]=-10.4056,[230709555]=-41.9154,[230709579]=-0.136126,[230709580]=-7.18443,[230709888]=-363.068,[230709892]=-45.4265,[230709936]=-246.192,[230709937]=-203.512,[230709938]=-217.809,[230709939]=-108.753,[230709940]=-168.794,[230709941]=-1390.58,[230709962]=-960.235,[230709963]=-193.61,[230709964]=-348.117,[230710272]=-73.2571,[230710273]=-168.617,[230710274]=-107.634,[230710275]=-95.307,[230710276]=-100.718,[230710277]=-174.725,[230710320]=-602.735,[230710321]=-160.89,[230710322]=-497.244,[230710323]=-195.535,[230710324]=-773.724,[230710325]=-356.994,[230710346]=-366.06,[230710347]=-382.037,[230710348]=-131.93,[230710656]=-261.884,[230710657]=-273.775,[230710658]=-150.076,[230710659]=-128.149,[230710660]=-152.473,[230710661]=-162.014,[230710680]=-56.903,[230710681]=-41.8827,[230710682]=-76.7413,[230710683]=-18.4156,[230710704]=-275.246,[230710705]=-692.103,[230710706]=-945.432,[230710707]=-403.984,[230710708]=-343.124,[230710709]=-234.089,[230710730]=-289.4,[230710731]=-208.588,[230710732]=-359.937,[230713395]=-16.2815,[230713728]=0.203694,[230713731]=6.52081,[230713779]=-55.6569,[230713802]=-31.1434,[230713803]=-1.70878,[230714112]=15.0445,[230714497]=-3.35135,[230714882]=0.366121,[230714928]=-5.92289,[230714929]=-50.6971,[230714931]=-105.027,[230714955]=-130.106,[230715264]=-5.7905,[230715265]=-3.21851,[230715267]=-14.6834,[230715268]=-18.0283,[230715288]=8.10575,[230715312]=-4.40698,[230715315]=-44.5896,[230715338]=0.530386,[230715339]=-3.65071,[230715340]=-46.5715,[230716037]=6.8139,[230718336]=28.4798,[230719488]=11.6518,[230737536]=-1.009,[230737924]=-5.56912,[230737968]=-62.2525,[230737992]=-27.1416,[230737993]=-4.25593,[230738352]=-20.9283,[230738353]=-3.25791,[230738376]=-2.49941,[230738377]=-62.2059,[230738380]=-18.9916,[230764800]=-30.1213,[230764801]=-69.4458,[230764874]=-135.768,[230764875]=-721.51,[230764876]=-530.635,[230765184]=-59.7131,[230765952]=-319.302,[230765953]=-216.896,[230765954]=-362.164,[230765955]=-178.372,[230765956]=-125.412,[230765957]=-198.78,[230765976]=-22.7297,[230766000]=-516.171,[230766001]=-434.047,[230766002]=-109.057,[230766003]=-218.018,[230766004]=-131.313,[230766005]=-388.808,[230766026]=-547.103,[230766027]=-242.391,[230766028]=-412.955,[230769408]=-22.4034,[230769459]=-17.1445,[230770560]=-1.84745,[230770562]=3.29194,[230770563]=-25.5034,[230770565]=-70.6791,[230770611]=-58.1145,[230770635]=0.468137,[230770636]=-60.8678,[230792448]=-4.8405,[230793600]=-17.4878,[230793648]=-7.43465,[230793672]=-40.0697,[230793673]=-19.1918,[230793674]=-14.2977,[230793676]=-61.3123,[230819329]=-15.8646,[230819352]=-22.2113,[230819376]=-512.576,[230819377]=-396.519,[230819378]=-213.397,[230819379]=-373.794,[230819381]=-347.488,[230819403]=-12.1016,[230819712]=-32.2918,[230819714]=-65.8114,[230819760]=-33.6102,[230819762]=-522.468,[230819763]=-17.6366,[230819765]=-4.32221,[230820144]=-574.577,[230820145]=-57.1292,[230820146]=-404.281,[230820147]=-127.874,[230820148]=-0.996885,[230820481]=-290.043,[230820482]=-477.107,[230820483]=-693.471,[230820484]=-202.336,[230820485]=-921.811,[230820528]=-335.11,[230820529]=-835.501,[230820530]=-466.951,[230820531]=-498.222,[230820532]=-445.994,[230820533]=-441.451,[230820554]=-83.1821,[230820555]=-77.1147,[230820556]=-222.102,[230820864]=-209.807,[230820865]=-163.083,[230820866]=-321.214,[230820867]=-180.558,[230820868]=-351.198,[230820869]=-239.106,[230820888]=-204.759,[230820912]=-487.367,[230820913]=-477.207,[230820914]=-445.002,[230820915]=-732.027,[230820916]=-701.476,[230820917]=-328.558,[230820938]=-208.125,[230820939]=-489.375,[230820940]=-411.076,[230821248]=-162.088,[230821249]=-151.902,[230821250]=-210.784,[230821251]=-116.009,[230821252]=-104.58,[230821253]=-104.894,[230821296]=-253.14,[230821297]=-354.309,[230821298]=-428.581,[230821299]=-236.513,[230821300]=-526.799,[230821301]=-577.817,[230821322]=-396.102,[230821323]=-135.977,[230821324]=-204.672,[230823936]=-13.7553,[230823987]=-140.852,[230824011]=-193.181,[230824320]=-11.9251,[230824321]=0.611512,[230824371]=-89.4573,[230824395]=-55.5688,[230824755]=-68.9351,[230824779]=-34.5753,[230825088]=-14.1858,[230825138]=-304.716,[230825473]=-18.9152,[230825474]=-47.4555,[230825475]=-10.4774,[230825476]=0.106947,[230825520]=-12.6748,[230825523]=-107.37,[230825546]=-19.7267,[230825856]=-32.2622,[230825904]=-4.05876,[230825905]=-75.4663,[230825907]=-10.4129,[230825930]=-1.7472,[230847024]=-3.83108,[230847029]=-1.63235,[230848128]=-330.021,[230848130]=-0.751067,[230848176]=-480.83,[230848178]=3.02556,[230848179]=-99.156,[230848180]=-23.5111,[230848512]=-13.3353,[230848560]=-755.236,[230848561]=-10.1793,[230848562]=-35.4727,[230848586]=-9.40615,[230848944]=-1.15188,[230848945]=-38.844,[230851632]=-192.843};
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
