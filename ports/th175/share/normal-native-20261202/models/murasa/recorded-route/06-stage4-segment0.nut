local practice_code=0;
local practice_stage=4,practice_slot=1,practice_native=true;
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
local wait_for=1474;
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
local AE_TARGET=4;
local AE_PRACTICE=false;
local AE_LAST_STAGE=7;
local AE_WIN="murasa_stage4_win";
local AE_NEXT="murasa_stage5";
local AE_ENDING="ending/murasa";
local AE_SEED=2176450;
local AE_EPSILON=0.15;
local AE_ALLOWED=0;
local AE_NEAR=120;
local AE_FAR=240;
local AE_DURATION=24;
local AE_CHARGE=96;
local AE_CAUTION=70;
local AE_CRITICAL=40;
local AE_GUARD=true;
local AE_PALETTE=[0,1,2,3,4,5];
local AE_CHECKPOINT={["stage"]=3.0,["phase"]=3.0,["ehp"]=-2.0,["emax"]=280.0,["hp"]=40.0,["shield"]=0.0,["water"]=115.0,["water_max"]=1000.0,["stock"]=0.0,["energy"]=0.0,["enabled"]=0.0,["event"]="murasa_stage3_win",["continues"]=0.0,["px"]=750.0,["py"]=319.0,["ex"]=578.0,["ey"]=203.85,["com"]=0.0,["attack"]=0.0,["frame"]=31020};
local AE_EVALUATION=false;
local AE_Q={[127411392]=18.6134,[127411776]=19.1918,[127411800]=1.48876,[127412160]=4.6463,[127412164]=1.12814,[127412548]=0.30706,[127412928]=11.0206,[127412929]=0.354057,[127412932]=1.83178,[127412952]=0.488791,[127412979]=0.902304,[127413003]=0.556515,[127413312]=6.15361,[127413317]=4.53507,[127413336]=8.79162,[127413338]=11.3898,[127413387]=0.406976,[127425267]=-10.9062,[127426035]=22.4952,[127426371]=0.764946,[127426753]=6.25245,[127426803]=-8.20031,[127427136]=0.223692,[127427140]=0.319488,[127427187]=-6.25563,[127439472]=2.10624,[127440576]=-3.75508,[127440580]=0.773965,[127440581]=2.18743,[127440984]=2.69177,[127452912]=6.27999,[127454400]=0.443311,[127454832]=8.377,[127467456]=24.4967,[127468608]=27.8655,[127481280]=18.4963,[127481282]=12.6624,[127482433]=4.96354,[127496258]=2.85712,[127521984]=2.64728,[127521988]=0.144797,[127522008]=1.95481,[127522035]=0.687726,[127522368]=34.5433,[127522392]=3.22594,[127522417]=2.4332,[127522419]=17.3397,[127522443]=11.8983,[127522444]=-4.31976,[127522656]=26.6215,[127522658]=10.186,[127522680]=-26.0785,[127522683]=3.01251,[127522685]=-13.2945,[127522707]=15.7599,[127522752]=43.6793,[127522754]=2.14182,[127522776]=7.53621,[127522803]=-4.06193,[127522826]=-1.30356,[127522827]=0.929156,[127522828]=0.202318,[127523136]=-2.19207,[127523211]=0.351436,[127523520]=11.6131,[127523524]=9.14755,[127523525]=2.99345,[127523544]=3.46356,[127523545]=0.553724,[127523548]=18.5636,[127523571]=-2.7397,[127523596]=-1.68937,[127523904]=-2.27539,[127523905]=1.80763,[127523928]=-4.7132,[127523931]=16.2359,[127523955]=-6.68395,[127536192]=1.26867,[127536243]=-0.358459,[127536576]=28.2988,[127536627]=0.183295,[127536960]=3.60311,[127537011]=1.26746,[127537056]=14.5618,[127537348]=13.7851,[127537395]=2.07716,[127537491]=11.2485,[127537728]=30.8208,[127537732]=1.48291,[127537757]=2.07235,[127537778]=0.49707,[127549632]=0.762845,[127550064]=0.291749,[127550400]=1.19075,[127550784]=1.03063,[127551600]=2.0595,[127563840]=1.07464,[127578048]=0.847254,[127578050]=2.24176,[127578099]=-4.6783,[127579200]=45.7869,[127579203]=-5.87193,[127579204]=0.400614,[127579205]=15.2244,[127579251]=0.928885,[127579276]=0.49919,[127591872]=-2.17216,[127591923]=1.52056,[127592640]=3.81858,[127593024]=19.4599,[127593073]=24.1605,[127593075]=0.663161,[127593099]=1.48093,[127632576]=0.42145,[127632651]=1.76579,[127632652]=0.521072,[127632960]=-1.82823,[127632962]=23.5857,[127632984]=5.86041,[127633011]=0.30236,[127633344]=7.13135,[127633397]=1.6632,[127633728]=-2.74309,[127633729]=0.343298,[127633730]=3.51303,[127633779]=1.0331,[127634112]=4.49737,[127634114]=0.0702688,[127634115]=0.162961,[127634116]=4.18895,[127634117]=4.66733,[127634163]=-3.46886,[127634496]=17.3052,[127634497]=1.78834,[127634501]=0.88815,[127634547]=1.13015,[127646784]=9.28217,[127647168]=3.99106,[127647936]=2.95757,[127647939]=2.76471,[127647961]=2.97285,[127660224]=2.80842,[127660608]=2.92826,[127660636]=2.14974,[127660992]=-1.01134,[127661760]=3.23822,[127661765]=1.21265,[127674432]=13.8963,[127675200]=3.88119,[127675204]=1.37791,[127675584]=3.60354,[127688640]=0.95479,[127688643]=0.719876,[127688644]=1.26389,[127689792]=-0.698064,[127689794]=-0.887715,[127703232]=0.0849629,[127703616]=0.951573,[127703619]=0.125247,[127703667]=0.777838,[127743168]=17.7088,[127743243]=0.434932,[127743552]=5.04774,[127743554]=25.4992,[127743556]=0.929521,[127743557]=-0.0682227,[127743603]=-4.5395,[127743936]=34.6077,[127744704]=1.14361,[127744707]=3.09759,[127744755]=-8.50076,[127744779]=-3.38593,[127745088]=4.3665,[127745115]=0.132272,[127745139]=-5.76717,[127745163]=0.134603,[127757376]=6.52003,[127757760]=32.5915,[127758528]=6.8487,[127758603]=17.8383,[127758648]=8.87844,[127758912]=-2.86166,[127758936]=4.17553,[127771248]=7.4042,[127771584]=1.78658,[127772352]=-6.96002,[127772736]=-0.0473271,[127772739]=-0.0314831,[127799232]=23.1543,[127799283]=4.45797,[127800384]=45.3915,[127813056]=29.5615,[127813107]=0.577852,[127814304]=18.8414,[127826880]=4.73629,[127826904]=3.6413,[127840752]=12.5089,[127853760]=1.5528,[127853811]=0.324174,[127854072]=-4.95384,[127854144]=64.4309,[127854146]=1.13964,[127854149]=2.92786,[127854168]=25.4201,[127854172]=1.19333,[127854193]=-6.02205,[127854195]=6.66059,[127854219]=-7.89541,[127854432]=-6.75622,[127854433]=-5.94603,[127854456]=-14.6287,[127854481]=4.64737,[127854482]=6.46209,[127854483]=-17.9241,[127854528]=0.893209,[127854579]=27.0106,[127854603]=2.13432,[127854604]=1.14281,[127854912]=0.02267,[127854963]=-6.28792,[127854964]=0.354101,[127855296]=27.43,[127855298]=26.8879,[127855300]=1.16404,[127855347]=3.65822,[127855370]=7.07704,[127855680]=-9.95062,[127855684]=0.0944781,[127855704]=1.29368,[127855731]=26.013,[127855754]=1.50495,[127867584]=0.635592,[127867968]=1.52463,[127868019]=7.52518,[127868020]=2.98289,[127868352]=20.0331,[127868376]=0.587959,[127868403]=22.6957,[127868427]=1.43508,[127868736]=3.46307,[127868787]=0.974487,[127869120]=2.49548,[127869122]=3.53249,[127869171]=3.93759,[127869508]=2.15011,[127869555]=0.981939,[127881456]=-10.3579,[127881816]=2.49957,[127882224]=2.4167,[127882992]=5.94593,[127895232]=3.88465,[127895280]=4.83618,[127896768]=10.3895,[127909824]=-1.79887,[127909825]=2.47887,[127909827]=3.54863,[127909828]=-2.60008,[127909829]=-5.23216,[127909875]=2.0365,[127909876]=-12.7785,[127910976]=10.8062,[127911051]=13.2932,[127923699]=0.242701,[127924851]=0.735817,[127924875]=1.9449,[127937525]=3.15355,[127964352]=13.4638,[127964354]=1.37691,[127964355]=1.30654,[127964376]=0.704666,[127964379]=0.220995,[127964427]=0.891055,[127964428]=0.530397,[127964642]=2.01039,[127964736]=5.99777,[127964737]=-7.29402,[127964738]=5.77791,[127964739]=1.40613,[127964740]=0.480244,[127964741]=1.11329,[127964787]=1.53227,[127964811]=0.826468,[127965120]=5.05048,[127965125]=5.49488,[127965195]=0.816857,[127965504]=3.05263,[127965507]=0.40832,[127965508]=-23.8486,[127965528]=-8.24279,[127965555]=1.36546,[127965888]=14.3697,[127965889]=9.76433,[127965892]=0.250405,[127965939]=-2.65973,[127965962]=0.472736,[127965963]=2.0553,[127966272]=6.16007,[127966347]=2.12662,[127978178]=2.79221,[127978560]=20.4099,[127978611]=2.13738,[127979712]=13.4276,[127979714]=5.64944,[127979736]=4.5379,[127979739]=0.957144,[127979763]=1.72615,[127980096]=0.537053,[127980099]=0.88725,[127992384]=1.26824,[127992386]=1.66886,[127992456]=2.79395,[127992769]=1.9995,[127992792]=1.30834,[127992816]=-0.79202,[127993152]=1.08101,[127993968]=3.50874,[128006208]=-0.180907,[128007360]=6.27982,[128007365]=8.01787,[128020416]=3.24648,[128020417]=-0.311807,[128020418]=0.390596,[128020420]=1.18066,[128020464]=-0.151788,[128021568]=0.319154,[128049216]=0.354809,[128075328]=25.043,[128075329]=3.62555,[128075331]=3.50359,[128075379]=4.05004,[128075712]=4.5189,[128076099]=1.99282,[128076480]=4.88399,[128076483]=2.36117,[128076531]=1.82227,[128076864]=2.36751,[128089152]=4.7474,[128089536]=2.21108,[128090306]=5.46492,[128090688]=0.930887,[128090690]=5.78808,[128102976]=0.556637,[128103360]=0.407312,[128104131]=0.916824,[128117184]=0.946533,[128118336]=11.4809,[128132160]=1.17459,[128132161]=14.7593,[128185920]=14.8141,[128185921]=4.52344,[128185971]=-13.8699,[128185995]=5.10289,[128186304]=17.1278,[128186305]=3.64358,[128186308]=0.0772939,[128186688]=1.52727,[128186738]=1.96086,[128187072]=35.096,[128187076]=1.5839,[128187077]=27.0814,[128187096]=2.05533,[128187124]=-12.25,[128187148]=1.49384,[128187456]=1.56666,[128187457]=11.8203,[128187460]=13.3511,[128187461]=-2.42961,[128187507]=-8.35839,[128199744]=14.1053,[128199746]=10.0686,[128200896]=16.4052,[128201280]=5.02747,[128201282]=4.95179,[128213184]=4.52699,[128213592]=0.749583,[128214000]=2.68972,[128215104]=3.98539,[128228208]=1.07757,[128228928]=8.86317,[128242752]=32.3684,[128242754]=4.95737,[128242755]=24.373,[128256196]=0.279819,[128256576]=0.392025,[128283072]=-0.699239,[128296128]=2.7322,[128296512]=13.1903,[128296514]=-1.38647,[128296517]=1.8946,[128296536]=-4.71589,[128296563]=0.919601,[128296587]=1.34274,[128296896]=-2.08482,[128296901]=0.147685,[128296947]=1.72204,[128296971]=4.89875,[128297280]=2.94913,[128297282]=2.82162,[128297331]=-2.85351,[128297664]=56.3664,[128297668]=31.7997,[128297669]=5.42289,[128298048]=0.739624,[128298050]=-7.76556,[128298072]=-13.2702,[128310336]=15.451,[128310338]=25.4698,[128310387]=0.374456,[128310720]=9.14599,[128311488]=10.7511,[128311492]=1.87867,[128311493]=10.6471,[128311872]=9.04629,[128324928]=1.36231,[128337984]=20.4111,[128339136]=4.68938,[128339188]=14.2421,[128339522]=6.99966,[128339568]=10.9989,[128353344]=0.548454,[128406771]=0.919238,[128407104]=16.218,[128407107]=0.716959,[128407109]=-0.224034,[128407179]=0.260313,[128407488]=10.3322,[128407490]=2.06247,[128407872]=2.28392,[128407877]=2.36355,[128408256]=6.72661,[128408260]=0.223089,[128408307]=0.159057,[128408640]=1.0319,[128434752]=3.72898,[128434755]=0.61647,[128434756]=0.471757,[128435140]=1.35826,[128435904]=1.89549,[128435952]=0.0165879,[128449728]=1.95127,[128449776]=-10.7591,[128463936]=2.83836,[128463938]=3.1466,[128463940]=1.25575,[128476608]=2.49392,[128490504]=-13.598,[128491584]=1.0681,[128491589]=1.14913,[128504257]=5.04972,[128505504]=24.3691,[128517312]=2.24693,[128517313]=-12.9093,[128517600]=-3.78832,[128517696]=23.3141,[128517698]=0.0494963,[128517720]=-9.96513,[128517747]=0.738391,[128517771]=-12.6613,[128517989]=1.53275,[128518080]=18.8052,[128518129]=0.652297,[128518464]=1.74397,[128518467]=1.32608,[128518848]=4.57542,[128518849]=1.16554,[128518850]=24.8535,[128518872]=0.385339,[128518922]=1.19645,[128518923]=0.238334,[128519232]=21.9872,[128519234]=0.0919439,[128519236]=3.65375,[128519283]=1.09784,[128531520]=14.0132,[128531568]=5.99592,[128531904]=0.687861,[128532672]=6.31985,[128532673]=2.70296,[128533056]=3.27324,[128545344]=-0.807587,[128546112]=2.88522,[128546496]=2.48112,[128546568]=0.0519168,[128546883]=1.47637,[128560728]=4.64987,[128572992]=1.88732,[128573280]=6.32338,[128573281]=4.20465,[128573283]=2.85755,[128573285]=3.4364,[128573376]=17.3791,[128574528]=0.666518,[128574529]=24.9473,[128574530]=1.95,[128588352]=10.0146,[128602176]=0.095399,[128614872]=6.55491,[128616000]=4.18338,[128627904]=6.53635,[128627907]=0.106019,[128627928]=0.38198,[128628288]=5.34446,[128628292]=0.283885,[128628672]=3.67446,[128628676]=0.607663,[128628747]=-1.042,[128629056]=-6.06952,[128629061]=3.00583,[128629440]=15.1488,[128629441]=0.195648,[128629443]=2.06357,[128629445]=4.45314,[128629824]=3.65723,[128629899]=-1.57745,[128642112]=4.22098,[128642880]=2.17318,[128643264]=4.87642,[128643339]=1.19562,[128643648]=1.17679,[128643723]=1.50004,[128656704]=1.42792,[128657088]=0.195661,[128657162]=0.0976305,[128669784]=18.0756,[128683872]=15.8669,[128683873]=3.43211,[128683874]=-4.84493,[128683876]=-0.240891,[128683968]=4.11132,[128685120]=0.226143,[128698948]=1.57945,[128738880]=19.1951,[128738931]=0.43204,[128738955]=0.689757,[128739264]=14.2346,[128739265]=3.52491,[128739288]=0.58896,[128739648]=3.06997,[128740032]=0.299053,[128740467]=-5.92237,[128752779]=3.64971,[128753163]=2.80033,[128766149]=2.24418,[128767296]=2.34483,[128767680]=1.03412,[128780808]=1.25467,[128781196]=0.810216,[128781505]=4.15177,[128781580]=0.603357,[128781890]=7.20433,[128794560]=1.24044,[128823360]=3.06056,[128823361]=0.508892,[128837188]=5.3944,[128849088]=3.28722,[128849472]=11.1446,[128849496]=3.54777,[128849521]=-10.5645,[128849547]=2.19242,[128849856]=-6.77468,[128849861]=1.36148,[128850240]=-5.15913,[128850624]=1.12733,[128850627]=2.21797,[128851008]=-10.1075,[128851010]=-3.04172,[128851012]=-2.33511,[128851082]=-12.9476,[128863296]=0.360785,[128863347]=0.255677,[128864114]=4.68642,[128876736]=1.71251,[128876808]=3.98625,[128877892]=1.79094,[128890944]=2.60448,[128891328]=0.623467,[128892096]=3.18989,[128947776]=3.87337,[128959680]=4.13956,[128960064]=4.51604,[128960069]=0.27328,[128960448]=2.21397,[128960472]=0.245875,[128960832]=-7.07501,[128961216]=4.65577,[128961219]=0.554666,[128961221]=2.41167,[128961600]=0.850712,[128961604]=2.34301,[128961653]=-4.5244,[128961674]=0.441048,[128975040]=15.8286,[128975424]=0.85904,[128987714]=3.23441,[128987760]=2.47908,[129002688]=4.38763,[129016897]=0.654188,[129070656]=1.48678,[129070658]=1.18749,[129071040]=-1.37237,[129071808]=1.07429,[129071883]=0.495501,[129072192]=9.33364,[129084096]=5.06745,[129084101]=1.33977,[129084480]=-2.18953,[129084864]=1.76167,[129085632]=3.48826,[129086016]=4.9552,[129097920]=7.97305,[129098304]=0.107112,[129098736]=1.21845,[129099504]=-23.2913,[129113280]=0.675458,[129113328]=-14.1259,[129126341]=2.47044,[129141312]=2.05757,[129153984]=0.197044,[129155160]=0.075324,[129168964]=3.57485,[129180864]=1.88795,[129180869]=1.43723,[129181248]=-9.2821,[129181251]=3.2232,[129181299]=1.5218,[129181537]=-1.92752,[129181632]=6.30128,[129181707]=-0.169704,[129182067]=0.661465,[129182400]=18.3217,[129182859]=0.359647,[129194688]=0.851891,[129195072]=4.78068,[129195456]=-3.4937,[129196224]=5.98062,[129196608]=1.3002,[129208512]=6.14701,[129208517]=4.73366,[129208896]=0.757238,[129208948]=1.15995,[129208970]=-0.192505,[129209305]=-0.498655,[129209356]=0.873711,[129209665]=-13.7176,[129209666]=0.885505,[129222768]=-0.16089,[129223872]=5.19696,[129223920]=2.18886,[129224256]=2.08508,[129236931]=0.5795,[129238080]=4.03203,[129238133]=1.93153,[129250752]=2.84125,[129264576]=1.85599,[129291456]=-6.76769,[129291457]=1.01741,[129291461]=0.789056,[129291840]=-9.97206,[129292224]=0.206371,[129292608]=3.09669,[129292610]=0.11004,[129292682]=0.0579202,[129292683]=0.488159,[129292992]=1.11103,[129293016]=0.31581,[129293067]=-2.0448,[129293376]=1.64272,[129293400]=1.04326,[129305664]=1.81976,[129306048]=2.38136,[129306434]=1.2897,[129306816]=6.28925,[129306818]=4.22724,[129319107]=3.65952,[129319488]=2.91418,[129319896]=0.988362,[129320256]=-10.4369,[129320328]=-7.95542,[129320640]=0.127799,[129347520]=7.1597,[129347571]=-1.63493,[129348672]=0.783353,[129348675]=0.227419,[129362496]=5.72728,[129375168]=-0.625335,[129394176]=29.5403,[129394560]=2.23307,[129397632]=4.44226,[129397683]=1.9093,[129398016]=16.5395,[129398018]=7.9862,[129398400]=13.2888,[129398784]=20.7085,[129398787]=0.14347,[129398789]=0.719234,[129399168]=0.280636,[129399173]=0.392991,[129402240]=1.62495,[129402624]=-0.274431,[129402699]=2.02213,[129406850]=3.90116,[129406872]=-3.87254,[129406899]=2.9962,[129407232]=1.83886,[129407235]=-1.26573,[129407237]=2.94721,[129407283]=1.48822,[129407667]=-3.19223,[129407691]=0.205383,[129408051]=4.10354,[129408384]=3.15221,[129408389]=-12.625,[129408795]=-0.235029,[129411072]=3.45009,[129411077]=3.32029,[129411123]=-1.86018,[129411147]=2.65833,[129411456]=-0.472421,[129411507]=2.66176,[129411531]=-1.5216,[129411840]=36.4495,[129411841]=-0.341934,[129411844]=-1.15716,[129411891]=3.61332,[129411915]=1.59428,[129412224]=0.416408,[129412299]=0.849453,[129412608]=-8.51898,[129412659]=-3.5498,[129412992]=-1.12894,[129412995]=-0.0566137,[129412997]=1.38644,[129413016]=3.30872,[129413043]=-21.4506,[129413045]=-2.51598,[129413760]=-3.92558,[129414144]=-3.00684,[129415731]=-14.0824,[129416064]=-13.6129,[129416068]=-7.81342,[129416113]=0.0215297,[129416115]=0.144383,[129416448]=2.8002,[129416472]=0.123938,[129416832]=-8.67409,[129416883]=-0.0291917,[129417216]=-19.0367,[129417217]=-0.92912,[129417240]=2.57679,[129417265]=-2.87131,[129417266]=3.35955,[129417267]=-2.14756,[129417269]=-1.61706,[129417600]=-2.39803,[129417604]=-1.23338,[129417624]=3.68161,[129417648]=0.0128152,[129417651]=-11.0875,[129435650]=7.94227,[129435720]=6.12284,[129437189]=1.46264,[129439104]=3.39218,[129439176]=2.00729,[129439489]=3.20097,[129440261]=-3.31264,[129443328]=-4.20862,[129443712]=-3.27208,[129444864]=1.36741,[129444912]=3.72588,[129445248]=3.37596,[129453312]=2.04813,[129463731]=-9.57478,[129468288]=-36.2546,[129468290]=-19.7814,[129471744]=8.48147,[129471749]=3.28021,[129472129]=2.10641,[129472512]=5.42851,[129472896]=3.88261,[129472898]=-0.263009,[129472944]=-13.9351,[129472947]=-4.12817,[129494784]=-2.89093,[129499441]=0.0119334,[129500544]=1.7614,[129503232]=-0.0133011,[129503616]=2.8682,[129503640]=6.2979,[129503691]=5.68634,[129504000]=6.34601,[129504384]=5.65327,[129504768]=22.9415,[129504820]=4.35204,[129504843]=1.81548,[129505152]=32.505,[129505176]=5.2344,[129505203]=1.09786,[129507840]=8.68732,[129508248]=2.57801,[129508299]=2.58854,[129508608]=8.96883,[129508609]=23.7715,[129508611]=21.0723,[129508612]=10.6278,[129508613]=24.2288,[129508992]=5.68388,[129509376]=20.2108,[129509400]=23.6197,[129509760]=7.40404,[129509763]=1.12862,[129512832]=-0.0710313,[129513216]=1.8941,[129513217]=4.39965,[129513218]=1.4601,[129514008]=7.23812,[129514036]=3.2788,[129514059]=4.37744,[129514368]=-0.00178071,[129517056]=-0.947907,[129517108]=7.21314,[129517464]=4.10159,[129517491]=-12.7119,[129517493]=3.93097,[129517515]=5.94399,[129517516]=-1.1084,[129517824]=-8.24262,[129517848]=2.4266,[129517899]=-2.0304,[129518212]=-33.5078,[129518282]=-9.35937,[129518597]=-89.9453,[129518616]=11.4101,[129518976]=3.79548,[129519744]=0.379072,[129521688]=2.64658,[129521715]=2.52036,[129521716]=0.198219,[129522048]=8.80039,[129522051]=0.469599,[129522072]=-13.8214,[129522099]=3.89478,[129522123]=-22.1554,[129522432]=21.8215,[129522436]=-1.97344,[129522456]=-23.3696,[129522483]=20.3792,[129522507]=7.49662,[129522816]=1.79581,[129522821]=2.92668,[129522840]=12.6553,[129522867]=2.0005,[129522891]=-2.11009,[129523200]=-13.5887,[129523202]=-8.81975,[129523203]=1.30438,[129523584]=7.76863,[129523635]=5.5109,[129523659]=0.769679,[129526323]=-10.8938,[129526347]=4.07349,[129526656]=12.7708,[129526707]=-9.51056,[129526731]=-12.7478,[129527040]=12.2987,[129527064]=-4.31448,[129527091]=-0.236825,[129527424]=1.94969,[129527425]=-4.33154,[129527427]=0.226477,[129527448]=4.20623,[129527473]=3.8176,[129527475]=1.86515,[129527808]=3.99242,[129527812]=0.0460343,[129527832]=2.40038,[129527859]=0.871394,[129527883]=2.21953,[129528192]=4.6114,[129528195]=2.24345,[129528216]=-1.31839,[129528240]=-14.5581,[129528243]=-21.8904,[129528267]=0.031052,[129544757]=8.59381,[129545112]=-16.6471,[129545114]=-8.65233,[129546674]=4.39097,[129549696]=1.41123,[129550850]=14.4318,[129551232]=2.94006,[129551304]=1.78009,[129553920]=8.57746,[129553921]=3.12926,[129554304]=9.05707,[129554331]=2.47562,[129555072]=3.8129,[129555912]=3.03926,[129565056]=18.5915,[129565057]=2.48336,[129568512]=3.90157,[129577728]=-27.7137,[129578880]=1.04972,[129578931]=1.63797,[129578955]=-13.6245,[129580082]=-2.10197,[129582336]=-5.74016,[129582386]=-9.17378,[129582387]=0.646833,[129583488]=7.25967,[129583489]=-0.138741,[129583539]=1.9408,[129606528]=2.14706,[129613827]=1.19776,[129614208]=1.77744,[129614592]=0.798785,[129615360]=10.1042,[129615364]=2.33518,[129615384]=2.10955,[129615435]=0.733252,[129615744]=-22.4149,[129615747]=2.28973,[129615748]=0.25965,[129615749]=2.51881,[129618432]=-0.00618607,[129618816]=16.0198,[129618819]=-0.70692,[129618867]=-0.0281014,[129619200]=9.92856,[129619584]=0.216097,[129619659]=-0.162646,[129619968]=8.13374,[129619969]=0.161414,[129619972]=-0.354166,[129619973]=0.147284,[129620352]=0.538184,[129620353]=0.220444,[129623424]=-0.669459,[129623499]=2.64311,[129623808]=8.54176,[129623832]=-0.0698385,[129623883]=-0.0767332,[129624576]=0.695621,[129624960]=1.799,[129624961]=2.57413,[129625012]=0.312662,[129627648]=1.57769,[129628805]=-25.4893,[129629184]=-6.81919,[129629260]=-7.13652,[129629568]=8.52973,[129629572]=2.71819,[129630336]=1.54545,[129630365]=-1.70855,[129630411]=-4.49891,[129630720]=1.59945,[129632256]=-7.14854,[129632260]=0.54734,[129632261]=0.162561,[129632280]=0.400235,[129632308]=0.286363,[129632640]=4.78254,[129632642]=-0.27898,[129632715]=-6.78491,[129633024]=-8.98875,[129633048]=-1.02753,[129633075]=2.19903,[129633099]=-1.30277,[129633408]=-4.42097,[129633412]=-1.04014,[129633792]=0.896318,[129633794]=-4.81316,[129633795]=-0.813909,[129633843]=-12.2547,[129633867]=0.932856,[129634176]=-1.92776,[129634200]=1.02477,[129634944]=-1.96209,[129636864]=-3.78817,[129636915]=-13.6611,[129637248]=-5.58671,[129637323]=-10.3606,[129637632]=-0.606225,[129637707]=1.15272,[129638016]=-8.71392,[129638020]=-3.27666,[129638400]=-5.44498,[129638402]=-5.0375,[129638451]=-2.60852,[129638475]=0.747281,[129638784]=7.98964,[129656448]=-27.4931,[129656449]=-14.0228,[129656856]=-2.45699,[129656880]=-1.89071,[129657288]=3.37523,[129657600]=-5.88883,[129659904]=2.79888,[129660289]=1.76759,[129660291]=1.34476,[129660312]=1.81748,[129660360]=1.29206,[129660363]=-13.9382,[129660674]=9.87806,[129660676]=15.0255,[129660723]=-0.0711471,[129660744]=-0.0628251,[129661080]=-9.04083,[129661440]=-0.15681,[129661464]=5.30255,[129661512]=3.69918,[129661824]=2.75856,[129661825]=6.45419,[129661872]=1.35433,[129665280]=0.332319,[129665352]=2.20436,[129665665]=-1.16927,[129665668]=2.92811,[129666480]=3.26369,[129674496]=-1.45423,[129679104]=3.7762,[129680256]=0.853144,[129683717]=2.06848,[129684864]=2.46026,[129688320]=-16.7296,[129692928]=-1.08773,[129694080]=-0.318778,[129694085]=2.68855,[129717192]=1.57893,[129718320]=0.329099,[129718344]=0.231363,[129724420]=0.274297,[129724800]=-0.167328,[129724804]=2.84306,[129726336]=4.57244,[129726411]=7.5536,[129729408]=34.9645,[129729409]=16.2879,[129729410]=6.8089,[129729413]=2.69999,[129729792]=7.48082,[129729793]=2.075,[129729794]=4.49114,[129729797]=4.54242,[129730205]=1.30967,[129730251]=0.990133,[129730560]=0.928391,[129730564]=3.36137,[129730944]=0.728263,[129731331]=0.0701173,[129731714]=3.84252,[129731715]=0.0308176,[129734016]=0.208071,[129734429]=1.61153,[129738624]=-0.0839642,[129738627]=-15.61,[129738675]=-1.63464,[129739008]=-5.42512,[129739013]=-7.10753,[129739083]=0.578493,[129739420]=0.135326,[129739443]=-29.1688,[129739467]=-26.6293,[129739776]=5.58796,[129739778]=1.87172,[129740160]=-1.88884,[129740544]=-0.11021,[129742874]=2.18205,[129742899]=-2.41682,[129743232]=1.0091,[129743256]=-7.04945,[129743257]=-9.09042,[129743283]=-10.5277,[129743616]=3.01993,[129743645]=2.81264,[129744000]=-1.05318,[129744049]=-1.44775,[129744075]=1.05181,[129744384]=-6.71296,[129744408]=-0.0470029,[129744410]=-10.6028,[129744435]=-0.0683329,[129744459]=-1.28658,[129744768]=2.53802,[129744770]=-2.1121,[129744792]=-7.03066,[129744819]=14.4446,[129744843]=-7.62738,[129744844]=-4.68225,[129747840]=16.0445,[129748224]=3.62653,[129748229]=0.775063,[129748248]=7.443,[129748275]=-5.9616,[129748608]=-0.732108,[129748610]=-4.7947,[129748656]=-0.351147,[129748659]=-0.0076206,[129748992]=5.31337,[129749043]=-1.71045,[129749067]=-2.93841,[129749376]=1.6155,[129749379]=1.25615,[129749380]=1.07513,[129749381]=0.846991,[129749400]=0.290529,[129749427]=-5.37918,[129749451]=-1.78012,[129766344]=3.35703,[129766656]=-2.58649,[129766660]=-1.98913,[129770881]=5.17808,[129771269]=-2.2315,[129771288]=6.72005,[129772084]=11.148,[129772464]=1.47926,[129773189]=4.70609,[129794304]=1.21595,[129795456]=-2.45452,[129798912]=16.6147,[129800064]=-6.6352,[129803520]=3.32013,[129803524]=0.572929,[129803525]=2.52748,[129803544]=2.90035,[129803571]=2.28269,[129804672]=-0.898958,[129804674]=6.77834,[129804675]=-0.678712,[129804723]=-3.38244,[129804724]=-7.17162,[129827712]=-0.275034,[129827716]=-0.0903109,[129835392]=12.2784,[129835395]=0.188393,[129835397]=18.7112,[129835416]=2.12153,[129835467]=19.8812,[129835776]=12.0311,[129835800]=0.573345,[129835851]=0.738132,[129836544]=10.4907,[129836933]=20.4535,[129836952]=16.9803,[129837003]=4.0765,[129839617]=0.730847,[129840000]=3.02262,[129840024]=19.9807,[129840051]=0.541867,[129840075]=4.09635,[129840384]=34.7692,[129840387]=27.6754,[129840408]=16.9939,[129840409]=7.39389,[129840435]=9.52176,[129840459]=20.4711,[129840768]=4.37457,[129841152]=0.200378,[129841227]=11.9027,[129841536]=5.14469,[129841587]=4.06073,[129842304]=1.0422,[129844659]=3.94187,[129844992]=9.40641,[129845043]=2.26262,[129845784]=6.11469,[129849216]=-5.8344,[129849291]=-0.74381,[129849600]=-17.8332,[129849624]=1.36144,[129849651]=-9.60168,[129849675]=-0.760438,[129849984]=-22.1917,[129850368]=7.94629,[129850421]=-20.6075,[129850443]=12.8308,[129850752]=-50.8236,[129850827]=-61.2073,[129851187]=-0.202022,[129851211]=-18.0591,[129853440]=2.6984,[129853515]=1.68719,[129853516]=-0.776937,[129853824]=8.19916,[129853848]=-19.4591,[129853875]=8.5125,[129853899]=1.59504,[129854208]=-4.46435,[129854232]=4.72561,[129854259]=7.06316,[129854283]=6.80703,[129854592]=0.482287,[129854596]=0.789063,[129854667]=-0.134594,[129854976]=-12.3912,[129855000]=-1.40457,[129855051]=-6.89696,[129855052]=0.849309,[129855360]=3.70534,[129855361]=-17.6478,[129855363]=0.151103,[129855364]=1.51219,[129855385]=1.47635,[129855388]=0.227185,[129855411]=-10.1295,[129855434]=10.5947,[129855435]=1.42896,[129856203]=-5.13445,[129858053]=-0.785315,[129858432]=7.22673,[129858435]=-0.30521,[129858437]=-3.98436,[129858456]=-4.75365,[129858457]=-2.07984,[129858483]=0.0704191,[129858507]=-6.08142,[129858820]=-2.82042,[129858867]=-20.2551,[129858891]=2.25511,[129859200]=3.08478,[129859201]=0.90154,[129859203]=0.604805,[129859205]=0.916686,[129859224]=2.05413,[129859275]=0.187439,[129859584]=9.11348,[129859635]=-10.9358,[129859658]=7.53848,[129859659]=1.60159,[129859968]=4.59745,[129859970]=4.99994,[129860016]=-11.7148,[129860019]=-35.5825,[129860043]=1.83418,[129876480]=8.11042,[129878040]=-1.46034,[129878400]=18.7024,[129878424]=15.6247,[129882315]=-6.89443,[129882624]=-0.17554,[129882648]=-2.07049,[129883008]=1.1216,[129883059]=2.07049,[129883081]=3.10082,[129886083]=7.89573,[129886849]=4.95218,[129887232]=1.03471,[129887280]=2.86049,[129887619]=0.77723,[129895680]=10.9836,[129895685]=15.8595,[129895755]=12.2535,[129896832]=10.2982,[129900288]=0.206702,[129906050]=-57.3906,[129910661]=0.419171,[129910731]=-6.73218,[129914112]=0.22437,[129914117]=0.482399,[129914163]=0.151776,[129915268]=1.05153,[129915269]=1.1554,[129915288]=1.69377,[129915315]=0.156012,[129942916]=1.38901,[129942960]=1.82503,[129945600]=0.903654,[129945984]=27.5271,[129946371]=0.208237,[129947136]=21.5817,[129947138]=19.6121,[129947520]=0.878869,[129950208]=8.65047,[129950592]=10.7621,[129950593]=-0.0447571,[129950667]=-0.195401,[129950976]=21.0202,[129950981]=10.5156,[129951005]=22.8316,[129951027]=23.1089,[129951051]=0.229417,[129951360]=-0.00310408,[129951361]=0.0196049,[129951744]=1.26338,[129951747]=1.29406,[129951749]=-1.77681,[129952128]=4.74953,[129952130]=1.59554,[129952202]=0.0830245,[129955200]=8.42827,[129955584]=5.23804,[129956352]=2.3622,[129956736]=2.37341,[129956737]=0.276651,[129956738]=1.10978,[129956787]=-0.00746037,[129959808]=-0.875741,[129959810]=-31.4846,[129960192]=-89.3521,[129960197]=0.994385,[129960960]=1.53385,[129960984]=1.54144,[129961011]=-3.3594,[129961344]=0.393402,[129961346]=4.76487,[129961395]=-9.39348,[129961419]=0.510594,[129964032]=-25.4742,[129964033]=0.107803,[129964416]=-30.1701,[129964420]=-16.808,[129964440]=3.08464,[129964467]=-5.94655,[129964491]=-0.047118,[129964800]=7.69497,[129964851]=0.994822,[129965184]=4.42161,[129965185]=1.4809,[129965188]=1.88011,[129965189]=-1.52797,[129965213]=-11.5976,[129965235]=0.418608,[129965259]=0.571087,[129965568]=-13.4156,[129965569]=-0.548183,[129965570]=-3.49247,[129965572]=-8.83758,[129965643]=-11.5195,[129965644]=-6.24202,[129965952]=-1.00506,[129965976]=-13.2975,[129966027]=-1.25686,[129966336]=-6.72506,[129968715]=-6.18818,[129969024]=0.258045,[129969026]=4.42273,[129969028]=-1.02633,[129969099]=-4.74983,[129969408]=0.924209,[129969483]=-3.63327,[129969792]=4.49819,[129969795]=0.919618,[129969866]=-3.42947,[129970176]=-1.13591,[129970177]=5.65977,[129970178]=0.796554,[129970179]=3.13191,[129970181]=4.03826,[129970226]=8.07151,[129970560]=-9.29206,[129987456]=8.61856,[129987528]=0.290075,[129988296]=1.02749,[129988608]=-1.43373,[129988656]=0.690487,[129988992]=1.92469,[129989760]=3.64723,[129991680]=-10.3878,[129991728]=-13.6374,[129992064]=1.88921,[129992088]=7.31498,[129992136]=1.69938,[129992448]=2.87216,[129992832]=-0.607189,[129993216]=3.85136,[129993217]=1.35919,[129993221]=-1.59697,[129993240]=-1.01967,[129993264]=-11.5888,[129993288]=-10.6077,[129993600]=0.415672,[129993648]=7.51602,[129993672]=0.758755,[129993673]=0.563821,[129994418]=0.120225,[129996672]=0.145841,[129996749]=-13.6016,[129997440]=-1.60351,[129997445]=5.16813,[129997488]=1.91264,[129997512]=-8.65496,[129997896]=-2.20168,[129997900]=-3.76065,[130001664]=0.405497,[130001667]=0.554177,[130002432]=0.186346,[130006272]=21.1844,[130010880]=0.661823,[130012032]=0.219964,[130015488]=0.746254,[130016640]=-11.9707,[130021248]=-11.396,[130021323]=-5.13986,[130056576]=4.86664,[130056960]=7.96448,[130057728]=49.824,[130058112]=0.534661,[130058117]=22.9954,[130061184]=8.62808,[130061185]=10.2925,[130061568]=5.59279,[130062027]=22.229,[130062336]=8.83165,[130062337]=-1.05551,[130062339]=-0.703073,[130062411]=17.1847,[130065408]=4.56158,[130067328]=7.15519,[130070067]=5.55942,[130070400]=2.25804,[130070424]=-0.0880157,[130070475]=-41.8056,[130070784]=-0.969786,[130070808]=2.63467,[130070835]=-67.9171,[130071168]=-21.251,[130071243]=-7.30023,[130073141]=1.21429,[130074624]=3.33347,[130074627]=1.21077,[130074628]=-0.710658,[130075008]=0.531496,[130075083]=1.84361,[130075392]=1.97925,[130075776]=4.75596,[130075827]=-0.117047,[130076160]=-2.57342,[130076163]=-6.72061,[130076184]=-0.0806531,[130076189]=-4.28462,[130076211]=0.059649,[130076235]=-3.27971,[130076544]=-0.12322,[130079256]=-0.440407,[130079616]=0.0882737,[130080000]=1.68853,[130080001]=1.03167,[130080385]=-0.436996,[130080387]=0.323035,[130080408]=2.43999,[130080413]=-13.4049,[130080435]=1.6068,[130080768]=-14.2516,[130080773]=-0.719123,[130080795]=-0.891871,[130080819]=-1.14272,[130081152]=5.04949,[130099584]=5.5595,[130102274]=1.15868,[130103040]=4.6305,[130103424]=1.96777,[130104197]=2.57384,[130107648]=0.169818,[130108444]=-0.685271,[130108800]=0.577971,[130108801]=1.7973,[130113408]=3.41497,[130113412]=2.65833,[130116864]=2.67697,[130121472]=7.05006,[130126080]=1.12843,[130128385]=1.10875,[130130688]=5.5892,[130130691]=-5.82122,[130130763]=1.87545,[130131840]=2.07935,[130131891]=2.71658,[130135296]=1.95677,[130136448]=2.88238,[130136453]=-1.488,[130136476]=3.18258,[130153728]=-39.2701,[130154928]=2.96211,[130158336]=2.45376,[130159488]=3.53712,[130167168]=1.72975,[130167171]=5.66497,[130167552]=5.14126,[130168320]=0.481225,[130171393]=11.254,[130171776]=6.01144,[130172160]=8.58308,[130172549]=-0.0581632,[130172928]=38.9294,[130172931]=-0.0676041,[130173312]=13.9595,[130176384]=1.23425,[130177536]=8.51196,[130177538]=0.32901,[130177560]=6.4202,[130177920]=8.1868,[130177924]=4.72549,[130180992]=-0.63666,[130181067]=5.25433,[130181376]=-7.80633,[130182219]=-12.3157,[130182912]=-13.0252,[130185216]=-10.9202,[130185290]=-13.7245,[130185291]=1.83263,[130185600]=10.0539,[130185601]=-1.0816,[130185651]=1.84389,[130185676]=4.29123,[130185984]=4.7748,[130186008]=-0.0562923,[130186059]=5.79997,[130186368]=-3.12709,[130186392]=11.7225,[130186752]=2.72125,[130186755]=-21.48,[130187136]=-1.98298,[130187187]=0.116798,[130187211]=3.53971,[130189824]=8.17625,[130189875]=-15.0009,[130190208]=4.76746,[130190209]=5.2036,[130190213]=1.71836,[130190259]=-28.5499,[130190592]=-2.90123,[130190976]=2.43685,[130190977]=-2.14585,[130191027]=-22.3332,[130191051]=-14.3671,[130191360]=6.3916,[130191384]=-14.7252,[130191411]=-9.08357,[130191435]=3.36937,[130208664]=-23.9517,[130209096]=-3.48149,[130213248]=1.06867,[130213274]=-1.39237,[130213296]=1.38361,[130214833]=0.298266,[130218624]=-0.870883,[130219440]=3.20128,[130224001]=0.652892,[130228608]=22.0311,[130232064]=8.84323,[130241280]=10.8522,[130245888]=0.0724834,[130247040]=2.58407,[130277376]=0.0131239,[130277760]=-0.0524706,[130277763]=0.563568,[130277835]=1.19596,[130278147]=0.675371,[130278219]=0.901636,[130278912]=-1.75223,[130279296]=12.5498,[130282368]=4.57294,[130282752]=1.43162,[130283140]=0.880371,[130283520]=7.66692,[130283523]=0.657853,[130283571]=4.54316,[130283595]=0.0497008,[130283904]=0.0474196,[130283979]=0.0148448,[130286976]=5.51662,[130287051]=2.75356,[130287360]=0.553954,[130288128]=0.18031,[130288203]=0.0666797,[130288587]=0.028073,[130291584]=-11.7204,[130291635]=-12.9362,[130291968]=1.31492,[130292427]=-8.14076,[130292736]=-76.0664,[130292811]=-4.79953,[130293888]=-1.3219,[130295808]=-0.12985,[130295810]=-0.082111,[130296192]=-5.32538,[130296242]=0.637219,[130296267]=1.52729,[130296576]=7.10631,[130296627]=-35.5963,[130296963]=0.336761,[130296984]=-0.218419,[130296985]=-12.632,[130297011]=-12.648,[130297035]=-16.0524,[130297344]=-5.73622,[130297395]=-23.3622,[130297419]=0.056671,[130297728]=-17.3295,[130297752]=-10.3101,[130297755]=-13.5352,[130300416]=11.267,[130300800]=-15.5019,[130301184]=1.51939,[130301568]=-11.5436,[130301592]=-1.61996,[130301619]=-7.77508,[130301952]=-0.597961,[130301953]=-0.259987,[130301976]=-1.70393,[130302336]=0.738616,[130302411]=0.554863,[130319232]=-6.17931,[130319256]=-8.09988,[130320792]=2.51837,[130323888]=1.21559,[130323917]=0.917536,[130324224]=2.56446,[130324608]=-2.39999,[130324632]=-11.865,[130324656]=-1.84739,[130328472]=2.87839,[130328832]=1.99302,[130329216]=-3.40147,[130329264]=-6.43951,[130329600]=0.379386,[130329624]=0.476004,[130329672]=-2.21123,[130330056]=0.43648,[130333440]=0.0687035,[130334208]=-3.61186,[130338048]=14.5695,[130343808]=-0.00966633,[130353048]=-30.7089,[130387968]=21.0444,[130387970]=11.5067,[130388352]=31.3095,[130388355]=3.15369,[130389504]=9.30087,[130389508]=7.16621,[130392960]=17.6981,[130392965]=12.127,[130393344]=4.4577,[130397568]=2.12968,[130398722]=2.08213,[130401792]=-1.21646,[130402176]=-5.88568,[130402179]=-2.13027,[130402560]=-0.754407,[130402561]=-11.887,[130403328]=-1.13326,[130403403]=-22.6691,[130403713]=-13.1348,[130404096]=-0.114224,[130404481]=0.464845,[130406400]=-5.38098,[130406451]=-4.11295,[130406784]=-4.66586,[130406835]=-11.9303,[130406859]=-1.97132,[130407197]=0.428314,[130407603]=1.38932,[130407936]=-17.4677,[130407960]=-0.0175626,[130407987]=-0.0367476,[130408010]=0.257331,[130408320]=-3.63664,[130408371]=-12.4189,[130408395]=-0.0105523,[130408704]=-0.91601,[130409088]=-2.54964,[130411010]=-1.35194,[130411013]=-2.90241,[130411392]=-0.583866,[130411393]=-0.695257,[130411396]=-2.22923,[130411776]=-7.43285,[130411827]=0.203009,[130411851]=0.868853,[130412184]=0.150777,[130412544]=-1.40317,[130412596]=-7.08537,[130412928]=-1.92263,[130412932]=3.35501,[130412952]=14.8748,[130413003]=-2.50238,[130429824]=2.57499,[130430594]=-29.797,[130431048]=-1.11304,[130431408]=5.11233,[130431432]=2.19578,[130432152]=-0.135597,[130432176]=-0.147628,[130432512]=1.91976,[130434504]=0.746621,[130435273]=-14.681,[130435968]=1.94126,[130436736]=3.61956,[130438656]=-12.1062,[130445184]=2.33633,[130449792]=-0.00895595,[130454400]=1.54049,[130457856]=-10.0298,[130462464]=-19.7169,[130463616]=-0.117888,[130463664]=7.41984,[130467072]=-1.48424,[130468224]=1.89496,[130468275]=0.325561,[130490112]=3.69151,[130491264]=-0.265252,[130498560]=26.6439,[130498944]=8.07109,[130498946]=10.8356,[130498947]=14.5409,[130498948]=0.780138,[130498968]=23.522,[130498996]=8.54051,[130499019]=32.0513,[130499328]=0.521929,[130500096]=7.95479,[130500099]=-14.1727,[130503168]=11.0564,[130503552]=15.5635,[130503936]=35.3722,[130503937]=4.70286,[130504320]=-0.0297186,[130504704]=1.19665,[130504706]=3.40847,[130504707]=0.749792,[130505088]=0.0962737,[130508160]=10.2757,[130509312]=2.74805,[130509696]=4.65525,[130512768]=1.3335,[130512769]=-0.252241,[130512843]=2.34412,[130513203]=1.7901,[130513536]=1.82313,[130513920]=4.30138,[130513994]=6.79051,[130514308]=-0.654189,[130515072]=0.544894,[130515147]=-0.176937,[130516992]=1.66329,[130516994]=1.6033,[130516997]=-29.0414,[130517376]=1.7722,[130517379]=2.11029,[130517427]=2.09647,[130517760]=3.53644,[130517784]=-0.0774718,[130517811]=-2.9054,[130518144]=0.448586,[130518168]=0.773167,[130518194]=4.21325,[130518528]=6.54697,[130518530]=-4.26775,[130518603]=0.575044,[130518936]=-23.1901,[130518986]=2.4201,[130518987]=-31.0364,[130521600]=-0.57067,[130521675]=0.3106,[130521984]=9.3501,[130522059]=0.216894,[130522369]=-1.40044,[130522752]=11.4909,[130523136]=12.7158,[130523139]=3.10853,[130523140]=0.454124,[130523160]=0.560522,[130523165]=0.754545,[130523188]=0.609068,[130523211]=1.59503,[130523521]=1.68168,[130523523]=3.50367,[130543179]=4.74295,[130545048]=-28.5165,[130545866]=1.87418,[130546224]=1.78619,[130546248]=0.973235,[130546632]=2.37696,[130547331]=0.0953839,[130549253]=-0.720091,[130549320]=-14.6911,[130549325]=-5.11947,[130549656]=0.0893983,[130550067]=0.0457251,[130550400]=2.59002,[130550425]=4.00494,[130550809]=2.38834,[130554624]=1.08182,[130555776]=24.0102,[130559232]=30.8205,[130560384]=7.15155,[130563840]=4.73526,[130564995]=1.8135,[130564996]=3.58029,[130568448]=-0.0821727,[130569600]=12.0717,[130569624]=10.296,[130573056]=-19.3246,[130573061]=0.617075,[130577664]=3.01326,[130578816]=-2.61214,[130578817]=0.654815,[130578821]=0.948658,[130578867]=-4.80246,[130600705]=2.20996,[130605312]=3.55937,[130609536]=15.7632,[130609611]=15.1005,[130609920]=0.180678,[130611147]=-6.21173,[130613760]=0.00203524,[130613763]=3.63156,[130614144]=4.23016,[130614147]=7.41002,[130614528]=0.477372,[130614912]=-0.00831401,[130615296]=4.95836,[130615299]=-0.12448,[130618752]=2.45516,[130619979]=0.0206953,[130623360]=-111.22,[130623435]=-218.133,[130623744]=-118.821,[130624128]=-20.4457,[130624512]=-21.7864,[130624563]=-7.11261,[130624896]=-13.1622,[130627584]=0.431676,[130627659]=0.0969432,[130627968]=-19.0244,[130628019]=0.203811,[130628043]=-0.0383582,[130628355]=-12.5728,[130628376]=-3.7921,[130628427]=0.317898,[130628736]=1.18948,[130628760]=1.21031,[130628811]=3.23706,[130629120]=1.11477,[130629121]=-0.724401,[130629122]=4.28727,[130629124]=-0.602953,[130629144]=0.156394,[130629195]=0.205039,[130629504]=-0.495897,[130629579]=-0.270834,[130632192]=-12.4785,[130632216]=-3.52024,[130632243]=-6.82682,[130632576]=-0.652415,[130632581]=-2.68275,[130632627]=-8.46748,[130633344]=-1.00712,[130633395]=-5.93246,[130633418]=0.316947,[130633419]=0.221842,[130633728]=-4.18299,[130633731]=-4.58721,[130633732]=-0.891869,[130633733]=1.16448,[130633803]=0.711818,[130634112]=3.10846,[130634114]=-13.5482,[130651008]=3.3895,[130651080]=22.065,[130652568]=0.824637,[130653746]=6.15857,[130655232]=6.49097,[130655616]=15.0796,[130655688]=-14.4445,[130655691]=5.63798,[130656001]=0.0809922,[130656840]=-4.19508,[130657200]=2.70558,[130657997]=2.77838,[130658308]=0.000597044,[130658352]=2.12717,[130659840]=-4.60111,[130660272]=1.27878,[130660992]=10.5249,[130661064]=1.38036,[130661379]=0.874752,[130665220]=0.137458,[130666368]=-15.2981,[130669824]=0.91622,[130674432]=8.36945,[130675200]=1.38137,[130679040]=-0.0569277,[130683648]=0.529829,[130683672]=0.23086,[130684800]=2.30754,[130707840]=-26.9031,[130707888]=1.46539,[130711296]=21.6376,[130711297]=9.51592,[130711300]=0.0392578,[130715904]=4.58393,[130715928]=1.68262,[130720128]=0.341436,[130724811]=0.327695,[130725504]=-0.216696,[130726272]=-0.250563,[130726277]=0.789364,[130729779]=-0.330304,[130734003]=-1.24525,[130735947]=-0.10716,[130736256]=1.1346,[130736259]=0.834797,[130736331]=-1.71163,[130736691]=-0.278459,[130738176]=-5.50477,[130738181]=2.40859,[130738560]=-9.32599,[130738561]=-4.93777,[130738564]=-4.25457,[130738585]=-4.36765,[130738947]=-8.84866,[130739019]=1.96109,[130739328]=-3.19019,[130739712]=-5.65016,[130739714]=-6.66191,[130739717]=-0.108058,[130739786]=0.140683,[130739787]=-0.101702,[130739788]=-2.11278,[130740096]=-0.105524,[130740892]=-5.32904,[130742784]=-9.46216,[130742835]=-7.21465,[130742860]=-2.25591,[130743168]=1.15349,[130743173]=-2.26819,[130743243]=-10.25,[130743552]=-0.340836,[130743557]=-1.73079,[130743937]=2.51889,[130743987]=-0.551153,[130744011]=-0.639504,[130744320]=2.58469,[130744371]=-2.10906,[130744704]=1.97724,[130744706]=-1.62852,[130744754]=1.09261,[130744757]=-0.701222,[130761600]=-0.844564,[130761986]=-1.08048,[130763976]=-0.509731,[130763977]=-0.0902512,[130764360]=-0.639909,[130765824]=0.0184502,[130765829]=-0.00920255,[130765896]=0.873515,[130766210]=0.0543863,[130766593]=-3.09773,[130767024]=1.49884,[130767360]=-0.131757,[130767361]=0.0303382,[130767365]=-0.00569929,[130767408]=-0.142576,[130768128]=-12.6921,[130768920]=-4.07347,[130770432]=-12.4194,[130770504]=2.87938,[130771970]=2.35275,[130772016]=-2.74429,[130789632]=0.849933,[130791987]=0.916208,[130794240]=-0.869361,[130795392]=-6.8334,[130795466]=-0.724997,[130798848]=-4.66737,[130800000]=0.822277,[130800003]=0.440721,[130817280]=-51.6404,[130821888]=3.55997,[130823040]=-0.509283,[130827650]=-3.58407,[130827652]=0.219797,[130830341]=0.0917268,[130830720]=7.30692,[130831104]=3.74279,[130832256]=9.8555,[130835328]=6.61264,[130836100]=0.58656,[130836480]=0.640405,[130836864]=2.51713,[130840011]=-0.403821,[130844544]=0.746342,[130844547]=1.72448,[130844568]=-0.00507524,[130844619]=0.634367,[130844928]=-0.0272572,[130844977]=3.55572,[130845387]=-16.1741,[130846899]=0.626693,[130847283]=-0.335604,[130848768]=3.06244,[130848771]=-1.91137,[130848819]=0.943869,[130849152]=1.601,[130849156]=1.95121,[130849226]=-0.898131,[130849227]=-8.21231,[130849611]=0.787616,[130849920]=12.7318,[130849925]=-2.44794,[130849995]=2.65643,[130850304]=-0.101022,[130850308]=-5.13107,[130850328]=-0.102135,[130850378]=-25.793,[130850379]=-1.2828,[130850739]=0.0415702,[130851123]=-4.29933,[130851456]=-28.7884,[130851531]=-3.29089,[130853376]=-5.84108,[130853760]=-11.695,[130853761]=-3.89668,[130853763]=0.967715,[130853786]=-13.4561,[130853835]=-8.96893,[130854144]=-5.64616,[130854528]=-13.7407,[130854579]=2.45191,[130854603]=-9.22493,[130854912]=-8.73205,[130854913]=0.243935,[130854915]=2.82344,[130854916]=1.45086,[130854917]=1.47869,[130854963]=3.21432,[130854964]=-1.49307,[130855296]=-7.32174,[130855300]=1.87518,[130872240]=-28.7498,[130872245]=-18.2267,[130872264]=-49.0239,[130872648]=-13.8757,[130873344]=-204.773,[130873416]=4.27758,[130874544]=-0.410795,[130876416]=-5.77473,[130876420]=3.08362,[130876468]=1.08823,[130876800]=-3.96934,[130876872]=1.04769,[130877571]=-0.459942,[130877952]=0.108695,[130878720]=-9.6694,[130878725]=-5.62623,[130879104]=-1.85871,[130879105]=-16.6693,[130879106]=-4.10959,[130879132]=-3.14668,[130879176]=-21.9026,[130879560]=-3.11924,[130881024]=-23.6029,[130881048]=-7.65484,[130881072]=-13.9723,[130881096]=-13.1815,[130882560]=-20.4181,[130882968]=0.314329,[130887552]=14.0916,[130887554]=9.32347,[130891008]=16.3333,[130891776]=1.46462,[130892160]=3.05143,[130900275]=-5.95621,[130927872]=-4.55012,[130932480]=2.73143,[130940928]=0.0473945,[130941312]=2.40787,[130941696]=0.149074,[130942464]=8.16337,[130942469]=5.89305,[130942852]=0.366424,[130945920]=8.57078,[130946688]=0.536785,[130947072]=4.63503,[130947456]=1.92371,[130951680]=0.0894292,[130954752]=-21.4255,[130954776]=-0.0933366,[130954803]=-29.3443,[130954827]=-16.9905,[130955136]=-21.8349,[130955520]=-17.2933,[130955544]=-8.3196,[130955595]=-10.5689,[130955904]=-6.28438,[130956288]=-259.703,[130957131]=-9.92253,[130959360]=-5.04063,[130959413]=-1.15707,[130959435]=-5.50055,[130959744]=-37.6299,[130959795]=-3.36585,[130959819]=-35.4133,[130960512]=-9.04102,[130960513]=-0.219658,[130960514]=0.628279,[130960563]=-1.62707,[130960900]=1.05995,[130960901]=3.31902,[130960947]=-1.25997,[130960971]=-7.33473,[130961280]=2.36888,[130961331]=-0.485327,[130962048]=-4.61665,[130962050]=-6.9811,[130962432]=-6.78452,[130962435]=-4.02473,[130963968]=-16.1932,[130963971]=-8.50604,[130964019]=-8.11156,[130964376]=0.483824,[130965120]=-22.4957,[130965124]=-2.51366,[130965171]=-0.810664,[130965504]=-10.3417,[130965579]=-0.509423,[130983936]=3.28574,[130984776]=-7.71767,[130987392]=-15.1052,[130988160]=-9.74633,[130988161]=-0.534716,[130988162]=-15.5811,[130988184]=-7.34667,[130988544]=-0.768945,[130988592]=-0.392825,[130988616]=-0.98098,[130988620]=-5.60687,[130988954]=2.48803,[130989388]=-7.37214,[130989697]=-2.41488,[130989768]=-1.43602,[130991616]=-11.1614,[130992768]=-4.44483,[130993157]=0.088638,[131002752]=0.0132064,[131007360]=0.218528,[131016576]=1.90245,[131017728]=-3.0822,[131052288]=6.49114,[131053056]=-10.6831,[131056512]=-8.41151,[131056896]=-5.1892,[131057280]=0.470418,[131057664]=1.42604,[131058048]=0.374613,[131058437]=0.371987,[131061504]=1.2237,[131065344]=-1.11547,[131065728]=-2.2114,[131065779]=0.230452,[131066112]=1.04775,[131066496]=-0.884678,[131066501]=-0.695755,[131066880]=-26.8392,[131066931]=-21.274,[131067648]=-0.119505,[131070003]=-3.14924,[131070336]=2.15527,[131070387]=3.51224,[131070411]=-6.47125,[131070771]=-3.34165,[131071104]=-11.7174,[131071128]=0.0701863,[131071155]=-0.553575,[131071488]=-4.93056,[131071492]=-0.676557,[131071539]=-1.12237,[131071563]=-10.7348,[131071923]=-0.968988,[131072714]=-9.04385,[131074560]=-1.17116,[131074611]=0.431689,[131074635]=-0.9677,[131074636]=-0.762571,[131074944]=-2.86762,[131074995]=0.872183,[131075019]=0.408805,[131075328]=1.61422,[131075379]=0.292772,[131075712]=1.44322,[131075760]=0.020506,[131075787]=0.441969,[131076096]=-0.0275113,[131076120]=1.11928,[131076147]=0.318485,[131076171]=-4.49362,[131076480]=-0.0753631,[131076532]=0.450967,[131076555]=-2.60584,[131092992]=1.18335,[131093378]=-4.72821,[131093833]=0.299746,[131094577]=-3.28576,[131094600]=-4.29258,[131094912]=2.50683,[131097984]=-5.71922,[131097988]=0.294592,[131098056]=2.14453,[131098368]=-4.36864,[131098369]=0.410875,[131098800]=-11.181,[131099208]=-7.21434,[131102592]=-14.0424,[131121408]=0.569741,[131126016]=4.53927,[131127168]=-3.58191,[131127220]=-2.74565,[131130624]=1.27812,[131149056]=0.41755,[131151360]=-0.126454,[131154840]=-9.46177,[131158272]=4.62853,[131162112]=1.1248,[131162496]=8.56778,[131162499]=0.501115,[131162520]=10.5128,[131162880]=0.684552,[131163648]=1.78465,[131163723]=-8.14253,[131167104]=-3.21323,[131167488]=1.56481,[131168256]=0.315313,[131168331]=0.26636,[131168641]=2.54531,[131169408]=1.1132,[131171712]=-0.120385,[131172864]=0.591439,[131175936]=-1.56981,[131176320]=0.76635,[131177112]=-27.8626,[131177472]=-11.8238,[131177856]=-12.3291,[131180544]=2.55762,[131180928]=-41.334,[131180929]=-8.48402,[131180952]=-11.2818,[131181003]=-4.94155,[131181312]=-0.0394031,[131181363]=1.10873,[131181696]=2.20866,[131181698]=1.73887,[131182080]=0.318555,[131182104]=-0.357531,[131182133]=-0.421248,[131182154]=-4.08062,[131182155]=-0.295123,[131182468]=-0.284497,[131182848]=-0.719568,[131185152]=-13.9648,[131185176]=-14.3748,[131185536]=-1.81189,[131186355]=1.22081,[131186379]=3.35265,[131186688]=-4.19645,[131186692]=4.55659,[131186762]=22.5849,[131186763]=3.49548,[131205552]=3.93332,[131208576]=-7.4945,[131208600]=0.274512,[131209011]=0.561097,[131209800]=0.0946789,[131210112]=-1.89624,[131214360]=-14.5752,[131222784]=13.7168,[131222789]=7.34658,[131242368]=4.46808,[131260800]=4.67752,[131272704]=7.16511,[131272733]=0.36572,[131272780]=3.85723,[131273088]=1.04084,[131274624]=1.35767,[131277312]=0.993094,[131277313]=0.0240574,[131277315]=1.26761,[131277316]=1.66889,[131277696]=-5.98284,[131278080]=-3.03846,[131278464]=0.550876,[131278848]=4.74233,[131279616]=0.283837,[131279620]=0.264435,[131282304]=4.42567,[131283456]=1.25741,[131283461]=1.04574,[131283531]=0.43429,[131283840]=0.387846,[131286528]=-14.2199,[131286531]=-18.6796,[131286579]=-24.5477,[131286912]=-16.8198,[131286936]=-22.1006,[131291136]=-8.67654,[131291520]=-20.0871,[131291523]=3.33524,[131291544]=0.0341635,[131291595]=0.00320626,[131291953]=-11.9401,[131291979]=-15.7162,[131291980]=-0.0207968,[131292288]=-15.0921,[131292312]=-1.13645,[131292340]=-1.25181,[131292363]=-1.10669,[131292672]=-2.40592,[131293056]=-1.6511,[131293107]=-0.787245,[131293131]=-1.27823,[131293440]=-19.3286,[131293515]=-15.1953,[131293900]=-6.89673,[131295744]=-12.7804,[131295745]=-11.7632,[131295747]=0.829766,[131295795]=0.618761,[131295820]=-8.95187,[131296130]=1.32995,[131296179]=-7.97904,[131296203]=1.00584,[131296896]=0.852545,[131296971]=-0.290272,[131297280]=-10.4853,[131297284]=1.57897,[131297355]=-0.244006,[131297664]=-0.216942,[131297669]=-4.0061,[131297715]=-0.254661,[131297739]=1.21103,[131314248]=6.10555,[131315328]=-30.7304,[131315332]=1.75922,[131315712]=3.18199,[131318784]=-10.987,[131318856]=0.944058,[131319173]=0.204583,[131319193]=4.33994,[131319196]=0.188986,[131319552]=0.134915,[131319936]=-1.46454,[131319940]=-0.974772,[131319984]=-0.764227,[131320320]=-5.38072,[131323776]=-10.6956,[131323848]=-8.15209,[131324544]=7.37708,[131324616]=6.83575,[131333376]=0.099258,[131347200]=-0.0533464,[131347251]=5.93234,[131348352]=-0.621706,[131352192]=-0.188276,[131374848]=3.64106,[131383872]=16.2111,[131385024]=5.58726,[131385099]=6.16202,[131385408]=34.2231,[131385411]=10.4907,[131385412]=13.1786,[131385413]=2.85512,[131385459]=1.43943,[131388864]=4.2262,[131394240]=12.4841,[131397387]=1.56078,[131397504]=-2.52699,[131397579]=-12.0672,[131397696]=3.31748,[131397720]=0.682743,[131397888]=6.13713,[131398464]=-9.70004,[131398468]=0.252127,[131398656]=2.18115,[131398706]=3.19927,[131398707]=0.810017,[131398757]=2.84795,[131398776]=1.28386,[131398848]=-54.2039,[131398851]=-11.4742,[131398852]=1.1118,[131398853]=-0.124284,[131398872]=0.840191,[131398874]=0.870856,[131398900]=1.73023,[131399040]=6.75887,[131399045]=0.51203,[131399232]=-0.953579,[131399235]=0.976593,[131399236]=-51.9738,[131399256]=3.86559,[131399283]=6.01419,[131400000]=-29.644,[131400051]=-118.315,[131401728]=0.588442,[131402112]=-0.348041,[131402304]=1.58568,[131402496]=15.1358,[131402501]=3.5754,[131402688]=18.5209,[131402880]=2.16758,[131403264]=12.158,[131403456]=1.82771,[131403648]=3.23904,[131403650]=2.82333,[131403722]=0.209535,[131407873]=0.143487,[131408064]=1.4034,[131424964]=4.6099,[131426112]=2.71154,[131426328]=1.24199,[131426520]=0.429332,[131426544]=4.74797,[131426928]=1.50269,[131429760]=-5.04963,[131429952]=3.17677,[131430144]=7.75912,[131430336]=-10.1204,[131430360]=-13.2855,[131431296]=4.39547,[131431300]=2.40576,[131435712]=2.81765,[131440704]=21.8166,[131440706]=1.28051,[131444160]=5.4901,[131449920]=6.97571,[131453184]=-2.14011,[131454336]=9.48048,[131454432]=2.78712,[131454528]=-0.802063,[131454530]=6.75931,[131454532]=-2.3487,[131457792]=4.16421,[131457984]=-0.0163922,[131458104]=3.70426,[131458944]=4.83919,[131458949]=1.41469,[131482176]=4.47722,[131485440]=12.988,[131494464]=24.8041,[131494466]=20.9713,[131494488]=11.4682,[131494515]=0.200299,[131494539]=1.07566,[131494923]=2.2707,[131495237]=1.83949,[131495616]=50.8299,[131495618]=9.15721,[131495619]=8.84116,[131495620]=3.51873,[131495640]=32.6752,[131495691]=7.18215,[131496000]=19.5216,[131496002]=2.59878,[131496004]=3.63732,[131496050]=0.13936,[131496075]=7.11579,[131499456]=5.93284,[131500248]=8.43129,[131500608]=50.5783,[131504832]=11.0921,[131504856]=11.8409,[131505216]=7.02688,[131505220]=3.56654,[131505267]=9.70397,[131507714]=1.16996,[131507787]=0.82301,[131507979]=-21.0155,[131508149]=1.41656,[131508171]=0.613538,[131508339]=0.486737,[131508483]=3.05786,[131508531]=0.715826,[131508672]=14.5955,[131508723]=14.1046,[131508864]=-1.2082,[131508888]=2.04344,[131508939]=-1.12543,[131508964]=0.77492,[131509056]=5.06799,[131509061]=1.57748,[131509082]=-7.52005,[131509107]=-7.05741,[131509248]=2.08336,[131509251]=-5.54646,[131509272]=9.86805,[131509299]=3.16682,[131509322]=2.94738,[131509323]=2.13323,[131509440]=-4.77508,[131509491]=-20.2232,[131509632]=3.074,[131509634]=-0.655263,[131509656]=0.206899,[131509658]=4.60103,[131509661]=-7.39664,[131509683]=7.04807,[131509707]=2.47797,[131509731]=-8.95934,[131509733]=0.00397915,[131509824]=3.46637,[131509826]=-0.0286428,[131509827]=-2.5574,[131509875]=-25.6054,[131512320]=0.431761,[131512371]=-3.35827,[131512704]=0.191652,[131512728]=2.57507,[131512752]=5.71791,[131512755]=6.81703,[131512756]=-2.57568,[131512779]=3.22586,[131512920]=-5.7691,[131513088]=8.90116,[131513112]=2.40086,[131513184]=2.86871,[131513280]=13.6242,[131513284]=-11.663,[131513331]=-5.10081,[131513376]=-10.2543,[131513523]=1.06543,[131513856]=0.543667,[131513907]=5.9792,[131513931]=2.32863,[131514048]=-1.04058,[131514124]=0.711016,[131514240]=6.08362,[131514245]=1.91698,[131514264]=3.03884,[131514315]=3.54962,[131514387]=-0.814242,[131518272]=2.08738,[131518277]=0.726797,[131518468]=0.087613,[131518515]=-0.103578,[131518656]=2.41247,[131518852]=0.0443715,[131518872]=1.37591,[131535744]=0.954997,[131536512]=4.44179,[131536704]=0.75938,[131536707]=2.30482,[131536752]=5.09677,[131537088]=-7.20128,[131537116]=0.58497,[131537136]=9.94795,[131537472]=-0.768462,[131537475]=-4.13137,[131537496]=-2.57824,[131537520]=17.5037,[131537544]=11.5678,[131538648]=-1.4115,[131541696]=5.22677,[131541768]=1.01081,[131551296]=9.73444,[131551299]=2.20132,[131551300]=3.24301,[131551301]=3.48517,[131551346]=19.0665,[131564619]=4.90518,[131564928]=20.8858,[131564930]=-0.603758,[131564931]=6.66716,[131564932]=0.878754,[131564952]=5.64069,[131565146]=-28.1181,[131568384]=1.0291,[131568386]=0.790957,[131568435]=1.39271,[131569536]=2.49659,[131569587]=-0.424099,[131591424]=0.477112,[131592576]=4.91291,[131604672]=3.08247,[131604747]=0.404662,[131605056]=4.38617,[131605131]=0.289417,[131605824]=9.58047,[131606208]=12.1985,[131606212]=2.90412,[131606592]=2.49607,[131606595]=0.833125,[131606596]=0.0749923,[131606667]=0.452991,[131615808]=4.63838,[131618496]=-10.7943,[131618547]=-16.0519,[131618688]=-0.0455893,[131618739]=1.37534,[131618859]=-7.19618,[131618880]=-2.44524,[131618884]=-8.91617,[131618904]=-4.19373,[131619122]=-10.5411,[131619123]=0.104251,[131619456]=-0.117789,[131619461]=0.206051,[131619531]=-27.0849,[131619648]=-2.78373,[131619650]=2.72722,[131619840]=6.53197,[131619842]=2.64151,[131619844]=0.500202,[131619864]=0.674033,[131619891]=1.06996,[131619915]=-16.7328,[131619936]=-21.986,[131620032]=-10.0573,[131620034]=-1.41966,[131620035]=1.17381,[131620036]=0.212183,[131620082]=-28.5369,[131620083]=-3.3442,[131620132]=-9.79433,[131620224]=1.22494,[131620226]=-0.884337,[131620276]=0.970072,[131620299]=1.18323,[131620416]=0.178406,[131620440]=1.23503,[131623104]=0.0532899,[131623296]=4.83813,[131623371]=1.56047,[131623488]=-13.4552,[131623539]=-0.00969962,[131623754]=-5.58314,[131623872]=5.59911,[131624088]=0.906841,[131624256]=0.605817,[131624448]=8.37457,[131624523]=0.336155,[131624544]=3.62656,[131624641]=0.00460306,[131624644]=0.445391,[131624832]=-3.48394,[131624856]=0.918708,[131624883]=0.687717,[131624885]=1.48452,[131625003]=-8.79128,[131625024]=-0.0325401,[131625048]=-11.5367,[131625099]=-14.6596,[131628864]=7.53874,[131628867]=5.64688,[131628938]=5.6036,[131629252]=1.63599,[131646912]=3.6836,[131647104]=0.292032,[131647488]=-0.0172335,[131647490]=-10.9968,[131647681]=1.67711,[131647682]=3.68412,[131648064]=8.47546,[131648065]=1.22208,[131648112]=4.40385,[131651136]=6.96391,[131651904]=4.16901,[131656562]=7.32593,[131656755]=0.0556559,[131656896]=0.547015,[131716032]=4.87401,[131716490]=4.06383,[131716800]=5.25055,[131716804]=2.17618,[131717184]=0.591236,[131721408]=20.1192,[131721409]=19.5417,[131721792]=27.3947,[131728920]=1.07707,[131729088]=1.18457,[131729280]=-9.42099,[131729472]=2.12262,[131729547]=0.893367,[131729664]=3.24808,[131729715]=-7.18335,[131730240]=12.9414,[131730242]=2.55184,[131730245]=-12.3076,[131730507]=-0.104788,[131730624]=-4.56084,[131730648]=1.92927,[131730651]=-9.31305,[131730675]=0.28429,[131730677]=0.397691,[131730699]=1.4445,[131730816]=0.754762,[131730890]=-26.4216,[131731008]=-88.3107,[131731012]=2.98666,[131731013]=2.96812,[131731104]=0.560667,[131732160]=-10.9718,[131733888]=3.68693,[131733889]=-0.376428,[131733893]=3.47474,[131733963]=0.955232,[131734272]=1.98863,[131734323]=0.132095,[131734464]=30.9981,[131734488]=9.24972,[131735040]=0.60845,[131735043]=0.918313,[131735064]=0.816486,[131735116]=5.37719,[131735232]=-20.1131,[131735234]=4.10233,[131735424]=3.59684,[131735691]=1.41115,[131740083]=3.1867,[131757888]=1.14968,[131757893]=1.51596,[131757936]=1.52053,[131757960]=1.15298,[131758272]=3.12229,[131758277]=1.98922,[131758659]=3.29796,[131758680]=1.9349,[131758728]=5.61256,[131759064]=-155.647,[131761920]=2.25157,[131762016]=8.14726,[131784960]=1.33177,[131785056]=1.16097,[131786112]=7.41879,[131786304]=-188.717,[131786306]=12.9626,[131789568]=-0.785916,[131789572]=1.26311,[131789760]=1.19416,[131790722]=-1.74106,[131790724]=0.598529,[131791008]=-1.3384,[131795328]=3.22346,[131812608]=1.26393,[131813952]=2.49349,[131813954]=3.2517,[131826624]=4.53955,[131827008]=4.99799,[131827392]=8.45826,[131827418]=2.29037,[131827776]=6.48584,[131827778]=0.311987,[131827780]=3.00437,[131827827]=2.3887,[131827850]=2.63125,[131827851]=24.4892,[131827852]=5.54045,[131832000]=28.4326,[131832384]=41.0383,[131832389]=3.50232,[131832435]=3.35528,[131839947]=0.281,[131840256]=0.682414,[131840448]=35.7589,[131840640]=-1.77742,[131840642]=2.0115,[131840644]=0.508151,[131840664]=0.135768,[131840736]=0.68659,[131840832]=0.337258,[131840835]=2.67621,[131840837]=1.00078,[131840856]=-128.451,[131841024]=-7.49224,[131841027]=1.53319,[131841028]=0.242834,[131841074]=0.777537,[131841216]=-0.271766,[131841240]=-9.3307,[131841267]=-11.7778,[131841268]=-1.76694,[131841291]=-85.6734,[131841408]=-17.717,[131841412]=2.83138,[131841432]=-0.798913,[131841434]=7.06651,[131841459]=-8.11634,[131841482]=1.72005,[131841579]=-4.35262,[131841600]=-39.7041,[131841602]=-0.775328,[131841605]=-1.08927,[131841648]=16.4402,[131841651]=-139.096,[131841747]=1.18774,[131844147]=1.33856,[131844480]=24.9101,[131844483]=0.0369371,[131844531]=5.85526,[131844555]=1.01256,[131844864]=-0.300579,[131844915]=-4.62971,[131845056]=1.11272,[131845131]=9.01908,[131845632]=4.19543,[131845633]=-5.37344,[131845656]=5.27271,[131845683]=0.687352,[131845685]=7.06404,[131845728]=3.377,[131845729]=2.88147,[131845779]=3.36899,[131845803]=-8.29882,[131846016]=-3.87241,[131846019]=0.202475,[131846020]=-2.28119,[131846021]=2.30746,[131846040]=3.13798,[131846067]=-1.97684,[131846112]=0.332776,[131846208]=4.12583,[131850437]=19.4144,[131868120]=3.9975,[131868480]=7.40304,[131868720]=1.07659,[131868888]=-204.771,[131869248]=-1.50838,[131869252]=2.52971,[131869272]=1.97056,[131870400]=-2.37244,[131872176]=-6.59189,[131872320]=2.43475,[131873280]=3.17164,[131873472]=-13.3029,[131873520]=-6.05127,[131883072]=2.40682,[131887682]=2.54623,[131896467]=0.33733,[131896704]=0.438131,[131896755]=-0.0445291,[131896779]=-0.531353,[131896896]=7.36124,[131896900]=2.53453,[131896925]=1.37071,[131900019]=6.91805,[131900160]=4.54668,[131900235]=1.26828,[131900352]=8.39662,[131901312]=-7.55348,[131901316]=-3.68554,[131901362]=1.13997,[131901363]=0.858912,[131905922]=8.48077,[131936448]=10.3152,[131937605]=0.130798,[131937675]=2.86158,[131937984]=15.4444,[131937987]=1.14182,[131938059]=8.16788,[131938368]=0.894442,[131938371]=0.174545,[131938372]=2.33184,[131938442]=-0.295207,[131938443]=1.44136,[131950272]=-48.7632,[131950464]=1.03757,[131950515]=1.24843,[131950539]=-0.0843379,[131950656]=-3.21063,[131950848]=-0.0797777,[131951232]=-16.0775,[131951282]=-2.34218,[131951424]=-10.825,[131951448]=1.93474,[131951475]=2.7247,[131951498]=0.384086,[131951616]=5.31848,[131951619]=1.20778,[131951621]=3.02194,[131951640]=3.01868,[131951666]=2.11346,[131951712]=2.42099,[131951808]=-17.0041,[131951811]=0.516246,[131951860]=2.08722,[131951882]=0.45991,[131951904]=1.30995,[131952000]=6.63024,[131952003]=1.72256,[131952004]=6.39745,[131952051]=-4.88202,[131952098]=-11.3972,[131952192]=-0.573388,[131952196]=0.932587,[131952243]=-16.5209,[131954689]=0.144219,[131955072]=9.4991,[131955147]=0.126402,[131955169]=6.28192,[131955264]=29.1861,[131955288]=16.5771,[131955315]=21.4442,[131955339]=0.0177758,[131955456]=0.444483,[131955458]=1.86663,[131955507]=-1.47186,[131955648]=3.91868,[131955840]=-10.4875,[131956224]=6.69743,[131956227]=-6.62356,[131956228]=-1.19516,[131956248]=-1.60327,[131956300]=-0.738397,[131956416]=0.321232,[131956608]=1.24029,[131956661]=0.85047,[131960472]=0.102191,[131960643]=0.985933,[131961024]=0.548785,[131961027]=24.3536,[131961075]=0.739498,[131961266]=2.96058,[131978880]=0.407491,[131978928]=0.556627,[131979312]=0.00801362,[131979456]=1.24494,[131979840]=-0.709738,[131979841]=1.02368,[131980992]=-1.82645,[131982768]=-0.680902,[131983152]=4.9036,[131983872]=3.85889,[131984256]=3.1246,[131984280]=-4.44815,[131988480]=0.0196421,[131988672]=0.737748,[132007488]=2.63298,[132007493]=0.122393,[132034944]=-3.45084,[132034945]=-4.50978,[132047424]=13.8278,[132047427]=6.85777,[132047499]=1.39155,[132048192]=6.67638,[132048576]=24.7259,[132048579]=7.43096,[132048581]=15.1755,[132048626]=19.6336,[132048960]=11.8893,[132048965]=2.33149,[132052416]=0.362638,[132060864]=3.54419,[132060915]=-26.5307,[132061056]=-0.595585,[132061081]=1.80717,[132061248]=1.47995,[132061824]=2.5578,[132062018]=4.25105,[132062208]=1.51974,[132062211]=0.0745045,[132062404]=2.26562,[132062448]=1.62569,[132062592]=0.338823,[132062593]=6.38916,[132062616]=3.7477,[132062789]=6.95554,[132062808]=9.01687,[132062835]=1.94285,[132063552]=-187.128,[132065280]=2.58885,[132065664]=1.07581,[132066048]=6.80941,[132066053]=1.26757,[132066432]=1.65421,[132071307]=1.64649,[132071616]=1.84366,[132089305]=5.98676,[132089352]=2.0468,[132089496]=1.90415,[132089664]=-34.8686,[132089712]=1.75951,[132089736]=-21.2368,[132089859]=1.63493,[132090048]=-0.475888,[132090052]=3.26203,[132093312]=2.27728,[132093576]=4.13557,[132093912]=1.76106,[132094656]=6.32458,[132098881]=2.15751,[132099264]=0.460676,[132108864]=28.0164,[132117888]=4.83053,[132121035]=0.494527,[132121344]=4.38975,[132145536]=3.48099,[132145584]=2.49038,[132149184]=3.00952,[132149256]=2.30578,[132150360]=8.20343,[132157707]=1.82265,[132158016]=3.37111,[132158020]=0.587186,[132158475]=2.3852,[132158784]=16.9514,[132159168]=23.7378,[132159552]=9.07929,[132159553]=2.83475,[132163008]=0.499463,[132163416]=7.83117,[132163466]=7.84046,[132164162]=4.3653,[132168384]=16.9853,[132168768]=8.53606,[132168773]=5.77209,[132171648]=9.43585,[132171650]=4.35782,[132171840]=6.62103,[132172032]=8.17202,[132172033]=3.38901,[132172418]=0.535431,[132172800]=5.59287,[132172875]=4.16294,[132172896]=0.73309,[132172992]=-5.33873,[132172996]=1.97099,[132173020]=1.11591,[132173067]=2.20632,[132173330]=0.156657,[132173376]=0.895344,[132175875]=-4.38798,[132176256]=0.620861,[132176331]=1.30754,[132176448]=0.233279,[132176472]=1.20364,[132176736]=1.40637,[132177024]=2.03684,[132177216]=0.813097,[132177291]=-0.0599792,[132177408]=-25.9557,[132177409]=-4.55334,[132182040]=-0.10212,[132182400]=-0.101011,[132200256]=1.47212,[132200328]=-204.761,[132200331]=-155.642,[132200448]=3.24766,[132200496]=2.65227,[132200640]=5.69461,[132200641]=2.50134,[132201024]=3.00858,[132201026]=6.21046,[132201048]=2.54165,[132203592]=1.71947,[132204096]=6.63678,[132204168]=-27.9533,[132205249]=1.86311,[132209880]=0.39951,[132214848]=6.31684,[132224067]=7.48773,[132228480]=14.1949,[132228482]=5.69159,[132228672]=-14.1743,[132228673]=7.30675,[132228676]=6.80193,[132232128]=6.50576,[132233088]=7.63573,[132268224]=0.789507,[132268608]=6.37433,[132268992]=3.11194,[132269376]=4.57806,[132269760]=29.4743,[132269761]=2.98361,[132269762]=-0.280823,[132270144]=3.69404,[132270149]=5.85491,[132279360]=7.47377,[132282048]=-32.7779,[132283008]=-26.6734,[132283104]=3.01842,[132283200]=1.4613,[132283228]=-0.0635518,[132283276]=-7.49372,[132283296]=-16.083,[132283392]=7.32913,[132283397]=4.99911,[132283416]=-0.50064,[132283488]=1.3017,[132283584]=-6.24542,[132283586]=-22.7211,[132283588]=-12.0133,[132283589]=-2.58611,[132283608]=-3.69453,[132283635]=1.68444,[132283659]=-5.71863,[132283778]=8.29552,[132283851]=-0.0511381,[132283877]=3.84842,[132283968]=-2.83124,[132286680]=0.0991932,[132286848]=1.47868,[132286944]=-2.27191,[132287040]=4.29587,[132287136]=2.8558,[132287232]=-0.377024,[132287424]=1.80174,[132287616]=-12.3363,[132287621]=-14.9641,[132287808]=7.01411,[132287810]=7.83283,[132287832]=-0.0481305,[132288000]=-26.4858,[132288096]=-10.8887,[132288192]=0.104012,[132288195]=0.105137,[132288459]=-1.38225,[132288746]=-19.2582,[132292226]=0.585179,[132292416]=5.70193,[132292421]=1.22226,[132292659]=0.429476,[132309912]=0.34558,[132310080]=3.65317,[132310849]=-12.4424,[132311093]=1.53096,[132311112]=-7.80322,[132311232]=-19.7976,[132311235]=-9.47964,[132311237]=1.91416,[132311429]=-28.3744,[132311472]=1.16153,[132311499]=-6.39292,[132311664]=10.9807,[132314688]=-21.2679,[132315268]=-25.836,[132315456]=5.41688,[132316106]=-5.82204,[132328896]=6.65137,[132366914]=1.85043,[132379968]=3.35846,[132380352]=7.82488,[132393024]=2.77271,[132393216]=-0.0880345,[132393602]=0.435809,[132393792]=-10.893,[132393794]=0.752067,[132393816]=-22.3259,[132393867]=-28.3787,[132393984]=0.523196,[132393989]=0.0782359,[132394008]=0.462138,[132394176]=3.30305,[132394180]=-5.24787,[132394251]=-8.29163,[132394419]=-6.853,[132394560]=-4.93793,[132395328]=-22.5528,[132395712]=-21.8243,[132397440]=1.81318,[132397824]=2.92068,[132397829]=1.87957,[132397848]=1.68182,[132398593]=2.7061,[132398784]=1.55829,[132398976]=2.58455,[132399027]=0.215208,[132399264]=2.92903,[132403635]=2.26847,[132421056]=3.07059,[132421441]=0.304107,[132421827]=0.558622,[132422209]=0.423389,[132422664]=-204.769,[132423364]=-3.09084,[132426240]=0.620654,[132434880]=-0.0235083,[132434885]=-0.000142544,[132448512]=2.3497,[132448517]=0.580808,[132448536]=-0.0903063,[132448704]=2.35309,[132449664]=-3.34996,[132449668]=2.40893,[132449856]=-22.8433,[132449859]=2.01931,[132454176]=2.24398,[132454272]=1.25063,[132454464]=2.76439,[132476184]=1.66297,[132477504]=0.571814,[132480773]=1.44645,[132480816]=1.09602,[132481923]=1.60115,[132481944]=1.40666,[132481968]=1.84743,[132481996]=0.832219,[132489408]=1.53324,[132489792]=0.131385,[132490176]=2.15643,[132490560]=3.87557,[132490561]=1.97634,[132490944]=18.0027,[132490945]=0.423991,[132491328]=2.48518,[132491333]=0.572103,[132503064]=1.78519,[132503616]=-1.52248,[132503712]=0.194097,[132504000]=1.10182,[132504192]=-0.107089,[132504243]=-16.8918,[132504384]=3.4873,[132504387]=-16.9911,[132504389]=-22.8029,[132504408]=1.53861,[132504459]=-17.9311,[132504480]=1.73937,[132504576]=2.6883,[132504581]=0.672073,[132504600]=1.19677,[132504650]=1.50417,[132504672]=-1.6034,[132504768]=-8.68743,[132504960]=-2.08067,[132504963]=5.64137,[132505152]=7.552,[132506304]=-17.1635,[132507648]=0.0780335,[132508032]=3.14946,[132508083]=0.155372,[132508224]=3.57057,[132508440]=1.61653,[132509184]=-18.9164,[132509185]=-10.3735,[132509188]=0.308381,[132509259]=5.44481,[132509376]=5.77383,[132509381]=-28.08,[132509760]=10.2803,[132513792]=1.13365,[132513890]=0.235413,[132513984]=15.0053,[132514368]=12.5668,[132531893]=-11.6912,[132532032]=0.211817,[132532104]=-23.5627,[132532224]=4.15188,[132532420]=3.02202,[132532827]=0.768984,[132536885]=0.456902,[132537240]=1.01087,[132545472]=2.21638,[132550848]=10.405,[132551232]=15.2146,[132559104]=2.91597,[132559107]=2.53819,[132559296]=2.40247,[132559899]=-1.57788,[132560257]=3.7915,[132560331]=5.31812,[132560448]=0.891947,[132563328]=2.2029,[132563712]=-2.50556,[132563904]=6.18751,[132563905]=-0.897092,[132600000]=1.16192,[132601155]=1.00402,[132601536]=13.693,[132601537]=1.56882,[132601540]=0.753046,[132601611]=1.54099,[132601920]=1.46692,[132601995]=1.16849,[132614016]=-0.0922307,[132614067]=-0.0819284,[132614208]=1.38136,[132614592]=1.87503,[132614786]=-0.132626,[132614976]=0.697822,[132614977]=-21.474,[132614978]=-28.2282,[132615072]=1.32308,[132615168]=2.96132,[132615170]=1.90773,[132615172]=-1.3675,[132615243]=0.0799606,[132615360]=-23.0038,[132615362]=0.248664,[132615365]=-2.29836,[132615603]=-1.02041,[132615605]=-0.0598929,[132615744]=-7.09625,[132618240]=0.216766,[132618624]=0.0122313,[132618816]=6.33123,[132618820]=0.202908,[132618821]=0.59794,[132619200]=4.94246,[132619224]=0.293286,[132619392]=-8.68442,[132619776]=-11.3674,[132619968]=5.56874,[132620161]=0.183974,[132620163]=1.33605,[132624052]=0.162319,[132642432]=-8.90871,[132642816]=0.0406478,[132643416]=6.53625,[132647232]=3.20311,[132647620]=2.45549,[132647835]=1.10555,[132652032]=-0.0363208,[132669696]=0.0571623,[132670848]=5.01871,[132670852]=-3.73373,[132671040]=5.0352,[132674304]=-1.50989,[132674328]=0.380121,[132674496]=-0.811557,[132675456]=0.12363,[132701952]=3.01837,[132701976]=0.900672,[132703152]=-3.404,[132711051]=2.58544,[132711744]=2.66765,[132724416]=1.99639,[132724608]=-1.45907,[132724992]=-0.0747125,[132725067]=-1.13229,[132725376]=0.948346,[132725573]=2.95722,[132725760]=3.70354,[132725952]=5.64639,[132726027]=1.21579,[132726048]=1.31323,[132726101]=1.7275,[132726144]=0.795523,[132726336]=3.44057,[132727104]=-38.9744,[132729216]=1.32243,[132729240]=1.73904,[132729600]=0.81899,[132729675]=3.57651,[132729696]=1.66845,[132730369]=1.48641,[132730373]=-2.22817,[132730776]=-2.90102,[132734976]=0.30896,[132735360]=0.215681,[132753051]=0.202647,[132753288]=1.01126,[132753412]=0.13345,[132753600]=-0.369698,[132753672]=1.33661,[132781440]=2.26283,[132781536]=0.0978728,[132786053]=0.806454,[132809281]=0.652876,[132821619]=0.409566,[132822027]=1.97736,[132822336]=18.1608,[132822337]=3.29521,[132822720]=26.8023,[132822723]=1.21973,[132835008]=1.52166,[132835200]=-49.9627,[132835275]=2.36385,[132836352]=-19.2566,[132836448]=0.481678,[132836832]=0.671313,[132836883]=2.95458,[132837024]=0.724583,[132839424]=-14.7499,[132839499]=-12.6447,[132839808]=15.2835,[132840000]=0.345808,[132840192]=3.64755,[132840193]=4.52816,[132840384]=2.18646,[132840960]=1.63476,[132841056]=1.07302,[132841152]=2.32378,[132841299]=0.455159,[132864192]=3.84749,[132864194]=3.14061,[132864242]=1.75685,[132864576]=2.82265,[132864624]=1.84657,[132868032]=1.84707,[132868800]=1.41762,[132878400]=0.0541243,[132878401]=2.26872,[132891072]=14.9344,[132919872]=4.78349,[132931851]=0.75459,[132932235]=0.560028,[132932928]=23.7895,[132932929]=7.88834,[132932931]=7.92084,[132932932]=13.0991,[132933003]=6.1246,[132933312]=6.49426,[132933317]=2.46682,[132933696]=0.100746,[132945600]=1.94828,[132945792]=-0.0580479,[132945867]=-0.0801815,[132945984]=0.245588,[132946560]=-24.5268,[132946563]=-12.5104,[132946756]=0.392579,[132946776]=0.537445,[132947136]=-10.4488,[132947141]=-16.7343,[132947232]=-21.988,[132947328]=-16.3793,[132947520]=-0.015398,[132950016]=-7.52562,[132950208]=0.365251,[132950691]=3.72067,[132950976]=4.57752,[132951744]=-14.2965,[132973440]=0.243834,[132973824]=0.16513,[132974400]=3.67889,[132974832]=1.08681,[132974856]=-27.4726,[132975216]=-0.181523,[132979781]=-29.4114,[133002816]=-0.0872465,[133006272]=3.51914,[133043904]=2.5475,[133043905]=0.0881856,[133043979]=0.125922,[133044288]=1.326,[133057152]=0.888316,[133057347]=-5.54388,[133057536]=0.752148,[133057728]=1.46999,[133057730]=0.962292,[133057732]=1.11443,[133057733]=0.0957791,[133057803]=1.10847,[133058112]=0.627093,[133058188]=0.83434,[133060992]=2.66615,[133061184]=4.60006,[133061619]=0.458428,[133061643]=0.622807,[133062220]=0.169286,[133062528]=0.794355,[133084800]=3.17267,[133084992]=4.27381,[133085760]=3.03889,[133090204]=0.759108,[133113408]=-1.99926,[133113409]=-1.54284,[133122432]=1.73262,[133144320]=0.452387,[133145088]=0.778972,[133145472]=0.347855,[133154496]=22.2918,[133154880]=0.778561,[133167744]=0.46614,[133168128]=-0.513033,[133168130]=4.12977,[133168226]=1.17398,[133168320]=0.451791,[133168344]=1.54126,[133168346]=1.54719,[133168512]=-2.66111,[133168515]=1.91064,[133168587]=0.876506,[133168608]=2.49932,[133168704]=-0.449881,[133168706]=2.47303,[133168707]=-1.19596,[133171968]=2.04021,[133172736]=-18.8746,[133172811]=0.784065,[133173120]=-1.9441,[133177344]=-0.105498,[133178016]=0.854047,[133178067]=0.637605,[133195584]=-31.5127,[133195586]=0.77619,[133195589]=-24.7075,[133195608]=-4.23675,[133195801]=-26.8044,[133195968]=0.408896,[133196352]=4.31986,[133199232]=0.22933,[133199233]=0.326643,[133200384]=0.416348,[133200388]=1.85883,[133200432]=2.43168,[133209409]=3.87541,[133210176]=7.55775,[133224000]=2.38134,[133224002]=1.84747,[133233216]=0.470065,[133256066]=0.479736,[133263552]=1.43022,[133264320]=1.50674,[133264704]=0.760187,[133265088]=1.77895,[133265472]=6.71842,[133265476]=-0.354011,[133278336]=-21.3835,[133278411]=-29.0517,[133278432]=-16.8856,[133278528]=2.88588,[133278720]=-5.01095,[133278721]=-1.76855,[133278912]=4.30086,[133278913]=1.81969,[133278914]=-1.58875,[133278916]=0.850135,[133279082]=0.643513,[133279104]=0.554778,[133279296]=-7.26379,[133279301]=-0.707917,[133281792]=0.310544,[133281793]=0.129923,[133281794]=0.198198,[133282368]=1.80473,[133282560]=-1.42651,[133282752]=1.64119,[133287552]=2.19908,[133287581]=0.240008,[133287649]=0.340383,[133287960]=-0.108024,[133288010]=-0.123532,[133288324]=-0.0459367,[133306176]=-63.0489,[133306181]=0.135668,[133306200]=-14.3021,[133306368]=-15.5234,[133306392]=3.19011,[133306416]=-20.3947,[133306560]=1.46529,[133306610]=1.92325,[133306944]=1.11077,[133306968]=0.293012,[133309824]=-0.865135,[133309848]=0.824791,[133309872]=0.614862,[133319616]=1.14251,[133334400]=0.405653,[133339059]=0.59129,[133362288]=3.31939,[133365120]=-1.10755,[133373952]=4.51727,[133374336]=3.30228,[133374720]=-0.0118269,[133375922]=1.3668,[133380171]=-0.0390117,[133380555]=-0.0530489,[133388160]=3.63995,[133388211]=1.37849,[133388544]=8.64609,[133388932]=-0.704407,[133389312]=-49.0541,[133389363]=-149.467,[133389696]=-111.928,[133389747]=-78.9536,[133392768]=-1.59519,[133392819]=-21.7208,[133394354]=-9.73673,[133398579]=1.54855,[133415472]=0.935645,[133416624]=6.65777,[133417008]=-97.5328,[133417009]=-4.24607,[133417392]=2.5945,[133417395]=4.924,[133420080]=-28.5493,[133426608]=2.28532,[133431168]=1.51551,[133431170]=1.98838,[133440384]=4.65312,[133440387]=6.04113,[133444992]=-4.56296,[133444997]=-9.95919,[133445016]=-67.8115,[133448832]=1.6577,[133484928]=-0.0323621,[133484952]=3.03134,[133485003]=0.302114,[133485312]=-0.045467,[133485363]=0.204751,[133485696]=-0.0801234,[133486156]=-0.0842938,[133486464]=2.20062,[133495322]=-0.207295,[133495347]=0.209056,[133495683]=0.277268,[133498368]=4.5406,[133498776]=4.69464,[133498803]=3.85809,[133498827]=0.810889,[133499136]=6.39784,[133499187]=-2.54962,[133499525]=1.29898,[133499571]=-51.8416,[133499904]=16.3188,[133499906]=0.0970544,[133499907]=-3.05515,[133499908]=-16.9164,[133499928]=-10.8867,[133499930]=-204.753,[133499954]=-204.752,[133499955]=-16.414,[133499956]=-37.473,[133500288]=-51.581,[133500290]=1.22479,[133500292]=1.59452,[133500312]=-64.436,[133500315]=0.374155,[133500339]=1.81826,[133500363]=-1.11468,[133503360]=-17.1965,[133503384]=-8.91335,[133503411]=-1.66393,[133504512]=10.8612,[133504516]=1.87598,[133504538]=6.86787,[133504587]=18.049,[133504896]=-7.90218,[133504920]=0.00416524,[133508760]=-0.884668,[133509120]=3.78642,[133509171]=0.634684,[133509504]=4.25277,[133509555]=0.467681,[133526448]=3.35106,[133527576]=4.34153,[133527600]=-20.3425,[133527938]=9.0699,[133541784]=1.74091,[133541834]=2.1836,[133555584]=5.20485,[133555587]=1.48862,[133555635]=0.895621,[133595520]=7.36543,[133595904]=3.80073,[133596672]=-1.91394,[133596674]=-6.30186,[133596675]=6.14684,[133597056]=-6.36113,[133597060]=-0.310985,[133601280]=1.12694,[133601283]=1.54104,[133601664]=0.144165,[133601665]=-0.0476094,[133601669]=0.217234,[133601689]=0.19046,[133601739]=0.0784701,[133605504]=-0.230783,[133605506]=-0.328254,[133609344]=14.0046,[133610115]=-11.0425,[133610160]=-68.695,[133610496]=4.93491,[133610498]=1.84136,[133610883]=-0.0249465,[133613952]=0.182833,[133614336]=2.39627,[133614720]=2.0165,[133615104]=10.4154,[133615488]=0.867753,[133615512]=-0.020188,[133619715]=-0.552168,[133620099]=2.22692,[133636608]=5.39285,[133636992]=1.5638,[133637016]=0.894904,[133637376]=2.95391,[133638576]=3.55931,[133652352]=0.448935,[133706112]=23.9946,[133706163]=17.7463,[133706880]=11.2889,[133706931]=6.58161,[133706932]=8.53405,[133707264]=26.6603,[133707267]=6.7036,[133707268]=2.26643,[133707269]=5.4913,[133707288]=0.0554296,[133707315]=2.09971,[133707338]=3.57545,[133707648]=24.1182,[133712256]=23.5169,[133712257]=8.05936,[133712259]=11.0819,[133712280]=10.5511,[133712307]=13.7125,[133719603]=-67.362,[133719936]=-3.02712,[133719960]=-5.23516,[133719987]=1.81143,[133720320]=0.121469,[133720371]=-82.536,[133720704]=0.636362,[133720755]=-204.762,[133721088]=-191.45,[133721090]=-34.5998,[133721138]=-9.70176,[133721139]=7.56486,[133721141]=5.72463,[133721472]=-25.7535,[133721525]=-89.1949,[133724544]=-10.0319,[133724928]=1.0162,[133725312]=-7.38662,[133725363]=-0.266093,[133725720]=-0.194879,[133725747]=-4.41145,[133729920]=-1.13325,[133730688]=7.43464,[133730737]=-5.58703,[133730739]=-7.32057,[133748784]=3.35574,[133749172]=-8.06655,[133753392]=6.52109,[133758000]=-9.60154,[133761792]=17.1582,[133762944]=11.7926,[133767552]=3.08539,[133767554]=2.32766,[133767603]=0.570363,[133776768]=-15.3769,[133776771]=-12.5133,[133776772]=-79.8409,[133780224]=4.665,[133781427]=2.17237,[133816320]=3.4731,[133817112]=3.22996,[133817139]=3.56406,[133817856]=44.7706,[133817858]=16.1576,[133817884]=2.11006,[133817907]=1.15613,[133818240]=47.2303,[133818243]=10.869,[133818244]=7.43103,[133818291]=11.0498,[133822464]=0.461046,[133822515]=19.8851,[133822848]=20.9982,[133822850]=9.62206,[133822851]=0.333278,[133827076]=8.27824,[133830144]=0.311793,[133830168]=0.502308,[133830195]=-7.10241,[133830528]=-93.5214,[133830552]=3.89063,[133830579]=-332.458,[133830603]=-6.69894,[133830912]=3.27439,[133830963]=3.02189,[133831296]=-7.07605,[133831320]=-39.4995,[133831322]=-124.937,[133831371]=-2.27917,[133831372]=-31.2771,[133831680]=-52.9899,[133831683]=-204.755,[133831685]=-4.87088,[133831704]=3.40359,[133831731]=-75.0549,[133831733]=5.13185,[133831755]=-50.9727,[133831756]=-23.794,[133832066]=2.55997,[133832068]=-3.71762,[133832088]=4.95855,[133832115]=-51.9373,[133832139]=-38.7626,[133834752]=-9.2644,[133834803]=-4.95239,[133835187]=-8.5803,[133835571]=3.00138,[133835904]=2.45437,[133836288]=22.0143,[133836290]=21.8342,[133836339]=5.4946,[133836672]=2.44773,[133840512]=1.0803,[133840896]=2.90739,[133840899]=1.20263,[133841282]=2.07745,[133841284]=1.11872,[133858176]=9.8428,[133858200]=-17.3544,[133858224]=-26.1333,[133858945]=0.157769,[133859332]=0.0986412,[133859376]=1.44517,[133872384]=8.22583,[133878144]=4.22377,[133878145]=1.95828,[133887360]=-35.7707,[133887364]=0.472626,[133890867]=0.585732,[133896579]=0.856006,[133926912]=0.915747,[133927296]=4.42385,[133927680]=5.6827,[133928448]=3.88047,[133928450]=3.74788,[133928451]=0.871313,[133928832]=-1.80136,[133932747]=3.86081,[133933056]=0.399625,[133933058]=5.04949,[133933060]=0.587518,[133933440]=16.584,[133933441]=0.206806,[133937356]=-0.198795,[133937740]=-0.174484,[133941120]=3.44711,[133941504]=-0.361721,[133941888]=-45.8057,[133941892]=-117.34,[133942272]=-0.0496673,[133942296]=4.72703,[133942656]=3.07164,[133942680]=-18.4706,[133942682]=-24.2726,[133945728]=4.66883,[133945752]=-0.826543,[133946496]=5.70361,[133946501]=3.6807,[133946880]=20.0809,[133946904]=12.8557,[133951872]=3.45517,[133970304]=1.11356,[133970352]=4.62853,[133970376]=0.838349,[133974197]=4.78607,[133979568]=3.28264,[133982976]=4.18831,[133984128]=0.65486,[133984132]=0.487498,[133996875]=0.458707,[133997952]=-11.9206,[134037888]=2.76719,[134038656]=-6.05612,[134044032]=0.0232111,[134051712]=6.04056,[134051763]=0.996507,[134052480]=-24.0288,[134052530]=-48.5577,[134052531]=1.79769,[134052864]=-119.199,[134052866]=1.92181,[134053248]=2.80742,[134053299]=-22.4464,[134056320]=-1.98162,[134056704]=1.34295,[134057472]=26.3397,[134057523]=-3.29725,[134057907]=-2.52931,[134079024]=2.6583,[134079408]=40.2785,[134079792]=2.08443,[134080560]=1.76767,[134080562]=-133.516,[134080563]=1.9849,[134080565]=0.48418,[134080896]=-25.4615,[134089776]=1.74554,[134107392]=8.75191,[134108544]=6.16716,[134108545]=3.77286,[134108546]=-9.20411,[134108547]=-6.01312,[134108549]=3.2849,[134108595]=3.10798,[134108597]=-1.61107,[134113152]=4.44216,[134136192]=6.39047,[134136267]=-204.76,[134145408]=1.92468,[134148096]=0.420752,[134148480]=3.10815,[134148864]=6.44815,[134149248]=-2.13043,[134149632]=7.27436,[134149637]=3.64994,[134150016]=-5.22354,[134154624]=1.28348,[134158848]=0.13843,[134158851]=0.388562,[134161920]=13.3341,[134162304]=-1.02892,[134162688]=-1.2566,[134163101]=-36.9021,[134163456]=-17.1012,[134163458]=-10.7171,[134163460]=2.52454,[134163845]=1.46911,[134167731]=1.25937,[134168064]=14.1346,[134168092]=0.951098,[134172290]=5.03467,[134172747]=5.24631,[134189568]=9.07056,[134189952]=2.91872,[134190000]=7.1905,[134190768]=0.852469,[134191104]=3.98002,[134200320]=2.65716,[134200392]=1.0229,[134200776]=2.51717,[134204160]=0.134771,[134219136]=2.53484,[134258688]=1.21365,[134259072]=2.61618,[134259840]=-0.775729,[134260224]=-2.22653,[134260227]=-0.378077,[134260275]=0.162742,[134260299]=-1.92678,[134260608]=0.723487,[134260609]=0.347376,[134260659]=0.0854985,[134260683]=0.140651,[134264832]=0.122371,[134264907]=0.292948,[134265291]=0.247886,[134269056]=-0.272873,[134269824]=2.0342,[134272896]=2.62579,[134273280]=1.19285,[134273664]=-21.3558,[134273667]=-0.46668,[134273691]=-28.069,[134274048]=1.18819,[134274052]=-0.0236561,[134274122]=-5.60806,[134278656]=5.04886,[134278661]=3.08369,[134282880]=-0.695748,[134300160]=6.9976,[134300544]=1.18673,[134301312]=-14.4988,[134314752]=1.24005,[134369355]=0.685194,[134369664]=1.25482,[134370048]=0.927648,[134370816]=12.494,[134370821]=1.47902,[134370867]=16.2464,[134375424]=-0.0205418,[134383104]=-11.5266,[134383155]=-1.9056,[134383488]=-3.18581,[134383539]=-21.8044,[134383872]=3.2176,[134383923]=4.50825,[134384256]=-121.795,[134384306]=-16.8148,[134384308]=-89.8565,[134384640]=0.873594,[134384643]=-0.448049,[134384689]=-7.28941,[134384690]=6.80118,[134384691]=5.55296,[134385024]=5.80962,[134385025]=-16.5308,[134385076]=-258.72,[134388864]=-9.68845,[134389248]=-24.7385,[134389250]=5.9523,[134389299]=-5.63723,[134389632]=-18.3224,[134393472]=4.42631,[134393475]=-2.50727,[134394240]=-3.90522,[134411184]=3.52114,[134411568]=2.30014,[134411904]=-21.015,[134412336]=-180.462,[134412720]=7.64203,[134412722]=-12.6729,[134412723]=-14.0348,[134412725]=-155.638,[134417280]=6.33882,[134425344]=17.1425,[134426112]=0.26868,[134426496]=11.5297,[134439168]=2.46702,[134439219]=-6.36595,[134440320]=-33.9591,[134440321]=-20.4926,[134440322]=-29.9298,[134440323]=-29.0652,[134440324]=-1.20408,[134440371]=-285.92,[134440373]=-67.0385,[134444933]=1.54708,[134449536]=8.354,[134466864]=0.656228,[134468019]=-10.5831,[134480256]=0.151155,[134480640]=3.12528,[134481408]=40.9572,[134481409]=5.3809,[134481411]=2.10901,[134481792]=2.25759,[134485632]=8.23811,[134486016]=4.52478,[134486018]=0.812602,[134493696]=2.68073,[134493771]=3.68592,[134494080]=-4.829,[134494104]=1.12421,[134494131]=3.80435,[134494155]=2.37075,[134494848]=-20.6659,[134495232]=-7.80233,[134495233]=-8.28003,[134495234]=3.76165,[134495237]=-0.244405,[134495283]=-12.8026,[134495616]=-31.8218,[134495620]=-3.18331,[134498304]=-6.48551,[134498739]=0.116395,[134499507]=-2.73673,[134499840]=1.69345,[134499891]=-2.10332,[134504450]=3.22009,[134521728]=8.63583,[134521776]=-29.0856,[134521800]=0.669056,[134522112]=3.73293,[134522880]=10.0831,[134522904]=2.0679,[134523264]=7.24308,[134535936]=10.042,[134537088]=16.4641,[134541696]=8.15495,[134541700]=0.0744662,[134549760]=4.83841,[134550912]=2.95639,[134550913]=1.21169,[134550915]=-2.44271,[134590539]=5.69118,[134590848]=4.04046,[134591232]=0.347302,[134591616]=-1.33619,[134591618]=-0.0579156,[134591620]=-2.48767,[134592000]=7.20557,[134592384]=-1.65788,[134596224]=10.6935,[134596608]=0.591388,[134601216]=-0.761301,[134601240]=8.48898,[134601291]=8.90882,[134604672]=-3.41013,[134605440]=-8.51866,[134605824]=3.8986,[134605827]=-6.41933,[134605829]=0.490292,[134606208]=5.84841,[134606211]=-0.0423594,[134609280]=1.9633,[134610432]=1.74036,[134610433]=-1.62192,[134614656]=4.38328,[134614660]=3.40272,[134632008]=3.09333,[134632368]=-22.1284,[134633544]=-46.9916,[134633861]=-16.3036,[134642305]=3.32007,[134642760]=4.27154,[134647680]=-0.263592,[134652288]=0.896939,[134660352]=-0.298308,[134661504]=-0.0258303,[134701056]=1.33391,[134702595]=-3.99329,[134702976]=0.476951,[134707584]=1.05308,[134707658]=1.67981,[134707659]=0.0314567,[134715264]=0.983391,[134716032]=2.9041,[134716083]=5.1294,[134716416]=-49.8046,[134716419]=-19.3741,[134716467]=3.94639,[134716800]=0.388981,[134720640]=0.716069,[134720643]=5.59157,[134721024]=1.18017,[134721412]=7.25444,[134721413]=1.28457,[134725632]=0.627162,[134743680]=-33.7344,[134744112]=0.287506,[134744448]=2.52793,[134744472]=-5.86969,[134772148]=3.78159,[134776704]=4.86181,[134799744]=-14.7939,[134812032]=1.75382,[134813184]=0.646933,[134813186]=0.204433,[134813568]=0.345457,[134822784]=1.55132,[134826624]=-3.34815,[134826628]=2.22471,[134827008]=2.37226,[134827013]=-6.17114,[134827032]=1.23931,[134827083]=-3.14256,[134827392]=1.92948,[134827467]=0.690138,[134831232]=4.30435,[134831307]=0.324904,[134831620]=1.69087,[134831667]=10.9178,[134832000]=9.40251,[134836229]=0.840768,[134853576]=9.32133,[134854272]=2.42987,[134854656]=-8.69893,[134854728]=0.873379,[134867712]=0.107572,[134878080]=1.17746,[134922240]=4.17212,[134922291]=0.772185,[134922315]=0.574067,[134922624]=0.0373731,[134923008]=-0.0591845,[134923776]=-1.87401,[134923778]=-1.4309,[134928384]=0.853808,[134928459]=0.0710969,[134932992]=1.85471,[134936448]=3.36537,[134937600]=2.30342,[134941824]=2.59556,[134941827]=3.30796,[134964864]=-25.6615,[134974464]=1.11678,[135033216]=1.63266,[135033984]=3.05917,[135038976]=1.35391,[135046656]=1.12651,[135046707]=-60.2552,[135046731]=-4.42186,[135047040]=1.0945,[135047091]=-30.6641,[135047424]=-11.9775,[135047808]=-7.10083,[135048192]=-170.149,[135048194]=0.888745,[135048243]=-12.2224,[135048576]=-9.31241,[135048652]=-3.20135,[135052032]=0.345914,[135052467]=-34.2131,[135052803]=-0.972399,[135053184]=0.983249,[135053186]=-10.5119,[135053235]=-0.762423,[135057024]=2.46215,[135057028]=-1.90779,[135074352]=2.50848,[135074688]=-26.954,[135074736]=1.31549,[135075504]=0.460494,[135075840]=-57.4865,[135075843]=-68.3991,[135075890]=-24.2271,[135076276]=-18.436,[135103872]=10.0283,[135103875]=1.44102,[135103923]=-204.766,[135107328]=0.381181,[135107379]=-14.6496,[135130416]=1.33732,[135131520]=6.29831,[135131571]=0.625346,[135143808]=1.26158,[135144960]=3.9836,[135149568]=3.80733,[135149569]=-0.0668081,[135157248]=4.11095,[135157299]=-5.78744,[135157323]=-38.9495,[135157632]=-8.02137,[135157683]=-22.5384,[135157707]=-29.625,[135158400]=-11.2527,[135158404]=4.84947,[135158784]=-118.618,[135158789]=0.664098,[135158813]=-118.31,[135158835]=-22.5627,[135158859]=-29.657,[135159219]=-17.1711,[135159243]=0.13584,[135161856]=-11.1571,[135162240]=0.681725,[135162291]=0.0667032,[135162624]=0.0282332,[135162675]=-0.00154803,[135163008]=-7.80656,[135163392]=0.138118,[135167616]=1.80743,[135168000]=4.14082,[135168384]=1.47576,[135184896]=0.780499,[135184920]=0.949861,[135185328]=-16.841,[135185664]=2.19505,[135186053]=0.332912,[135186098]=-204.825,[135186432]=-89.968,[135186484]=-155.69,[135240960]=2.86611,[135245568]=-27.5744,[135254400]=-0.00532619,[135255168]=3.00192,[135255173]=2.34375,[135255552]=2.13052,[135260160]=2.13971,[135260161]=0.59822,[135260548]=-0.0571159,[135267840]=0.580517,[135268992]=4.78953,[135268993]=-5.82772,[135269376]=-25.6589,[135269377]=0.205595,[135269378]=-5.44389,[135269379]=-7.19666,[135269451]=1.70733,[135269760]=-3.30754,[135272448]=-8.50278,[135272832]=0.641637,[135296640]=0.234177,[135297072]=-118.348,[135300096]=-44.0614};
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
