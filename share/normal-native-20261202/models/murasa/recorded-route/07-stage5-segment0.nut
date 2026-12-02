local practice_code=0;
local practice_stage=5,practice_slot=1,practice_native=true;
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
local wait_for=1471;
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
local AE_TARGET=5;
local AE_PRACTICE=false;
local AE_LAST_STAGE=7;
local AE_WIN="murasa_stage5_win";
local AE_NEXT="murasa_stage6";
local AE_ENDING="ending/murasa";
local AE_SEED=2186075;
local AE_EPSILON=0.5;
local AE_ALLOWED=0;
local AE_NEAR=120;
local AE_FAR=240;
local AE_DURATION=24;
local AE_CHARGE=96;
local AE_CAUTION=70;
local AE_CRITICAL=40;
local AE_GUARD=true;
local AE_PALETTE=[0,1,2,3,4,5];
local AE_CHECKPOINT={["stage"]=4.0,["phase"]=3.0,["ehp"]=-7.0,["emax"]=300.0,["hp"]=60.0,["shield"]=0.0,["water"]=380.0,["water_max"]=1000.0,["stock"]=0.0,["energy"]=0.0,["enabled"]=0.0,["event"]="murasa_stage4_win",["continues"]=0.0,["px"]=1572.0,["py"]=222.0,["ex"]=1748.0,["ey"]=286.0,["com"]=0.0,["attack"]=-1.0,["frame"]=44040};
local AE_EVALUATION=false;
local AE_Q={[159262080]=8.24568,[159262104]=9.37568,[159262109]=3.83669,[159262464]=-8.09388,[159289728]=31.5296,[159317760]=32.4428,[159317761]=2.63576,[159317810]=0.429071,[159317811]=0.0512434,[159318912]=28.3054,[159318916]=8.35402,[159345456]=27.7173,[159368524]=21.839,[159372312]=-0.815805,[159372363]=15.3485,[159372672]=23.342,[159372723]=26.3367,[159372747]=43.6138,[159373056]=17.8673,[159373061]=2.31041,[159373080]=20.5705,[159373083]=8.853,[159373109]=2.42843,[159373131]=3.50583,[159373490]=-14.1283,[159373899]=20.3126,[159374232]=23.9655,[159400320]=1.30326,[159428428]=11.1224,[159429579]=-0.187984,[159482880]=-1.29922,[159483264]=0.486594,[159483266]=-1.29673,[159483315]=1.35196,[159483339]=15.4441,[159483648]=-1.32676,[159483649]=1.42878,[159483672]=3.0161,[159483699]=7.71277,[159483723]=16.1933,[159484416]=9.00302,[159512064]=-0.368719,[159593472]=-0.418657,[159593474]=8.22849,[159593475]=-2.39573,[159593477]=-0.0856136,[159593521]=1.0839,[159593523]=3.65824,[159593856]=9.29173,[159593857]=5.00092,[159593858]=6.20268,[159593859]=1.00528,[159593860]=7.31672,[159593861]=1.07372,[159593906]=0.985503,[159593907]=20.9151,[159594240]=26.6063,[159594244]=1.78491,[159594245]=1.252,[159594264]=23.9616,[159594290]=-3.20728,[159594624]=1.91869,[159594626]=1.5154,[159595392]=15.0963,[159621504]=0.984615,[159621552]=-0.156943,[159621556]=4.13342,[159621936]=35.1256,[159649536]=4.45836,[159649541]=3.98223,[159649587]=1.62481,[159700273]=17.6628,[159704064]=0.834137,[159704069]=8.09984,[159704115]=-0.131711,[159704139]=0.61856,[159704448]=38.0961,[159704449]=-5.26062,[159704453]=1.79394,[159704472]=15.8633,[159704499]=11.857,[159704522]=-6.63205,[159704523]=19.6141,[159704832]=9.37461,[159704833]=-0.21327,[159704836]=-18.1712,[159704837]=1.99404,[159704856]=27.3219,[159704883]=-3.33113,[159704906]=15.8127,[159704907]=23.5843,[159705651]=24.7582,[159705984]=24.3536,[159706035]=22.9244,[159760128]=-9.63371,[159760176]=-2.66116,[159760178]=-0.191187,[159760179]=-15.6618,[159760181]=-5.35484,[159760203]=-3.39786,[159761355]=-0.2998,[159810891]=13.6494,[159814680]=0.912429,[159814731]=-3.98792,[159815040]=57.0108,[159815042]=-2.83264,[159815043]=2.16779,[159815045]=12.2154,[159815424]=9.47691,[159815429]=1.73379,[159815448]=-1.08063,[159815475]=0.659962,[159815500]=0.505604,[159816192]=11.6618,[159816243]=-0.910453,[159842712]=1.71516,[159925250]=0.0353137,[159925632]=31.4182,[159925635]=0.20348,[159925636]=-6.72852,[159925637]=-1.00729,[159926784]=6.94484,[159953280]=12.5136,[159953281]=2.7758,[159953285]=2.23458,[159980595]=0.321769,[159981312]=10.3285,[160008960]=6.41201,[160035845]=0.293855,[160036224]=9.16021,[160036608]=-7.43665,[160036610]=-10.1351,[160037376]=27.7555,[160063872]=2.41855,[160063877]=1.82324,[160064259]=24.1634,[160065408]=-0.216559,[160091904]=24.569,[160146816]=-4.91722,[160146867]=-13.5703,[160147251]=2.11309,[160147968]=-1.16717,[160174464]=1.33147,[160174466]=-2.11016,[160174848]=18.6822,[160257024]=38.3422,[160257408]=62.8743,[160257409]=18.4594,[160257411]=12.6092,[160257792]=1.48911,[160258176]=-10.7609,[160258563]=-8.20168,[160284720]=5.37084,[160285056]=0.683278,[160285061]=-0.0850792,[160285104]=0.935945,[160313088]=30.0871,[160313089]=-12.9294,[160313090]=-3.21554,[160313091]=2.50584,[160313139]=0.690538,[160367616]=-1.21843,[160368000]=14.3319,[160368004]=0.786592,[160368005]=-8.70583,[160368384]=3.36923,[160369152]=-6.25668,[160423680]=3.90612,[160478212]=1.72415,[160478592]=10.514,[160478593]=2.06395,[160478597]=5.3842,[160479744]=-4.77848,[160479795]=-0.715344,[160507776]=-0.567062,[160588802]=-0.653661,[160589571]=0.156468,[160589619]=0.0970024,[160590720]=5.35164,[160616832]=9.66853,[160644915]=1.2229,[160645632]=4.11843,[160672512]=12.5217,[160699392]=0.410822,[160699443]=-0.643412,[160699776]=-12.6095,[160699780]=-9.20657,[160699827]=17.2476,[160700211]=1.61119,[160700928]=3.16389,[160728576]=-0.528116,[160809984]=0.100076,[160809986]=0.753975,[160809988]=0.559001,[160810368]=9.51375,[160810419]=-10.3368,[160810752]=-7.14067,[160811520]=2.42508,[160920576]=0.155252,[160948272]=0.242028,[161004336]=0.389982,[161031168]=-0.0343038,[161031219]=-0.0896489,[161031987]=18.2339,[161087232]=3.55835,[161087285]=15.0664,[161141760]=11.6392,[161141763]=8.9859,[161142145]=2.73003,[161169409]=6.9694,[161170944]=-0.454367,[161245056]=15.042,[161256960]=-6.14486,[161257344]=-150,[161257346]=19.4318,[161257347]=-16.4926,[161257368]=0.208897,[161257395]=-2.73605,[161257728]=13.0652,[161258880]=48.3472,[161258932]=-22.1734,[161261568]=-28.8248,[161261571]=-4.46633,[161261619]=-19.3914,[161261643]=2.29274,[161261952]=-80.0672,[161261954]=-41.244,[161261976]=-6.09156,[161262003]=-0.357714,[161262336]=-7.14904,[161262337]=-8.91849,[161262360]=13.7306,[161262389]=-0.471741,[161262411]=49.5877,[161262720]=-2.1816,[161263104]=-0.69283,[161263106]=-14.6253,[161263155]=-15.8849,[161263179]=-4.74689,[161263488]=0.425049,[161263493]=-3.71306,[161263539]=1.77828,[161266176]=-33.5775,[161266227]=-10.1747,[161266560]=-40.8326,[161266562]=-17.2273,[161266563]=-7.16058,[161266565]=-9.83174,[161266584]=-21.7191,[161266611]=-7.96171,[161266944]=-30.9366,[161266946]=1.50579,[161266949]=1.13346,[161266968]=-6.48135,[161267712]=2.80657,[161267713]=-4.12342,[161267763]=-9.26865,[161284656]=3.65682,[161285040]=0.682254,[161285064]=0.501159,[161285376]=0.905716,[161289217]=-5.11903,[161289602]=-25.0693,[161289648]=-14.1129,[161289651]=-18.5389,[161289653]=-19.0761,[161290032]=-9.23628,[161290059]=-14.5212,[161290800]=-7.49802,[161295744]=-0.573007,[161313024]=26.8035,[161313029]=-2.67475,[161313075]=-1.72399,[161317632]=-5.95563,[161317633]=-5.84596,[161317637]=-28.5234,[161317656]=-8.18196,[161318784]=-2.83973,[161322240]=-41.6232,[161322245]=-1.60095,[161323395]=-1.29516,[161340675]=0.677689,[161345280]=-31.1161,[161345328]=5.18919,[161367603]=2.14895,[161367936]=-38.803,[161367986]=1.05399,[161367987]=-0.748012,[161368320]=13.6826,[161368322]=-2.03565,[161368324]=-3.23528,[161368325]=7.93958,[161368344]=18.7151,[161368347]=15.064,[161368371]=4.36666,[161368395]=-3.41529,[161369472]=24.5914,[161372160]=2.26607,[161372164]=-0.681511,[161372184]=2.51078,[161372544]=-45.0421,[161372595]=0.732416,[161372952]=-2.44465,[161372954]=-8.4301,[161372979]=0.00987983,[161373002]=-3.09859,[161373004]=-0.878126,[161373744]=1.07922,[161373747]=3.36044,[161374083]=2.57761,[161374104]=0.305229,[161374131]=-32.1325,[161374155]=8.9346,[161376768]=-17.4306,[161376773]=0.3153,[161376792]=-14.4043,[161376796]=-0.836808,[161376819]=-30.0616,[161376843]=-5.89956,[161377152]=-28.3006,[161377153]=-0.202238,[161377154]=-1.28089,[161377157]=0.0763535,[161377176]=-43.0699,[161377201]=-11.8653,[161377203]=-46.0948,[161377227]=-14.6361,[161377536]=-31.6828,[161377537]=-3.77068,[161377539]=-8.88332,[161377540]=-0.142205,[161377560]=-8.61102,[161377587]=0.301184,[161377589]=-1.78662,[161377611]=-7.90975,[161377612]=0.64524,[161378304]=-3.64034,[161378379]=4.91763,[161378688]=-6.23123,[161378712]=-12.2781,[161378739]=-1.67337,[161395248]=2.80687,[161395632]=-4.81584,[161395634]=-14.5419,[161395656]=-17.1657,[161399808]=-11.2445,[161400269]=-10.0916,[161400624]=6.73405,[161401752]=0.212562,[161401776]=0.140895,[161423616]=-21.7984,[161423667]=-1.17395,[161423691]=-32.9688,[161428248]=-14.2199,[161428250]=-18.6796,[161465856]=2.33368,[161466240]=0.474664,[161478528]=-9.50269,[161478530]=-1.13666,[161478579]=-117.342,[161478912]=13.4141,[161482757]=3.67028,[161482803]=-0.117838,[161483136]=-30.1373,[161483186]=-17.9762,[161483187]=-31.4122,[161483520]=-3.78069,[161484291]=12.5653,[161484339]=0.570886,[161487744]=-13.7117,[161488128]=-13.9942,[161488946]=0.676109,[161506224]=-155.649,[161506227]=-204.77,[161506608]=-14.2672,[161507328]=3.69882,[161510448]=-9.25432,[161510835]=-8.72573,[161511600]=0.768157,[161521536]=0.0609841,[161534208]=18.6986,[161534232]=-18.0898,[161534259]=-13.7717,[161588741]=1.6397,[161589120]=-59.1553,[161589124]=-17.5393,[161589504]=19.8006,[161589528]=-54.6624,[161589555]=-39.3731,[161590707]=6.70828,[161593344]=-29.804,[161593346]=-1.51514,[161593728]=-8.56214,[161593733]=0.795924,[161593752]=-7.23066,[161593776]=-22.0062,[161593779]=-31.4881,[161594112]=-21.187,[161594114]=-0.73628,[161594116]=-0.0157838,[161594136]=-3.5858,[161594163]=-5.08116,[161594880]=2.32842,[161594884]=3.41607,[161594904]=-6.13729,[161595264]=-4.68774,[161597952]=-7.44405,[161597954]=1.52692,[161597957]=1.40871,[161597976]=-5.91809,[161597977]=-5.75714,[161598336]=-50.1561,[161598338]=-38.5242,[161598360]=-10.2221,[161598387]=-17.1629,[161598720]=-30.8898,[161598744]=-13.4749,[161599488]=11.1855,[161599492]=0.519176,[161599493]=0.912695,[161599512]=4.04426,[161599876]=0.82851,[161620992]=-10.446,[161621376]=11.3069,[161621400]=-28.7454,[161621808]=-30.873,[161622576]=-2.74549,[161644800]=-18.7281,[161644848]=-2.23761,[161649408]=-18.2016,[161649411]=-8.99175,[161649432]=-2.45218,[161649457]=-12.8196,[161649459]=-4.84863,[161650560]=0.262731,[161654016]=-2.36671,[161654019]=-8.82729,[161654040]=-10.5977,[161654067]=-39.8897,[161655168]=5.21812,[161655169]=0.617694,[161682865]=-0.787568,[161699376]=-18.6226,[161699378]=4.58663,[161699379]=13.7585,[161699712]=-25.136,[161699760]=0.176827,[161699762]=-12.4731,[161699763]=-57.2264,[161700101]=-2.27998,[161700147]=-38.0858,[161703985]=12.2801,[161704347]=-15.1554,[161704370]=-12.0419,[161704371]=7.01682,[161704395]=-7.31494,[161704704]=-15.1368,[161704728]=-10.8647,[161704731]=-43.9894,[161704755]=-24.537,[161704779]=-16.3487,[161705088]=4.44397,[161705472]=-2.7739,[161705496]=-6.95911,[161705498]=4.37169,[161705523]=-0.986303,[161705856]=0.621657,[161705858]=1.00555,[161705859]=3.00283,[161705907]=0.75959,[161708544]=-36.3511,[161708595]=-13.3798,[161708928]=-19.4633,[161708929]=-6.59575,[161708931]=-2.83774,[161708952]=-0.969625,[161708976]=-4.15117,[161708978]=-13.0945,[161708979]=-26.1674,[161709312]=-34.6907,[161709313]=-22.3122,[161709315]=-0.60124,[161709336]=-0.659684,[161709361]=1.63893,[161710080]=-0.731738,[161710082]=-2.21726,[161710104]=-0.92852,[161710131]=-2.42759,[161710516]=-8.76974,[161728920]=-29.1447,[161731584]=7.63549,[161731632]=-4.64023,[161732016]=-11.0679,[161732019]=5.88701,[161732352]=12.811,[161732354]=-14.3399,[161732400]=14.7257,[161733168]=-1.62698,[161733173]=-2.10997,[161742795]=2.46624,[161760000]=-45.9118,[161760024]=-10.8305,[161761203]=22.0311,[161764608]=-49.5562,[161764609]=-17.9845,[161764612]=-13.5159,[161764613]=-22.1897,[161787648]=-15.5221,[161787696]=-6.86854,[161797632]=0.64389,[161797683]=0.862615,[161810304]=-14.7044,[161810355]=-11.1988,[161810688]=-1.03696,[161810712]=-1.33363,[161810739]=-4.46301,[161814528]=-0.213167,[161814579]=-0.76346,[161814912]=-19.3578,[161814963]=-41.0827,[161815298]=-2.93304,[161815371]=0.0430427,[161815731]=-2.79633,[161816064]=9.70307,[161816115]=-8.0446,[161816448]=34.7205,[161816451]=10.3653,[161816452]=-5.29718,[161819140]=-0.234663,[161819520]=-13.9141,[161819571]=-1.89635,[161819904]=-26.3781,[161819908]=-1.38291,[161819928]=0.0792366,[161820722]=25.2749,[161821056]=0.308775,[161821057]=-8.16972,[161837957]=-1.3581,[161838000]=0.364501,[161838024]=-1.05556,[161838384]=49.0201,[161838387]=-0.825622,[161842176]=-7.96233,[161842224]=-13.3376,[161842565]=0.0858947,[161842608]=-23.6288,[161843376]=-10.5542,[161870592]=0.369844,[161870641]=0.262899,[161922432]=28.2668,[161925504]=-42.4291,[161925506]=-7.35156,[161925555]=-5.54243,[161925888]=-7.74188,[161926656]=-11.1386,[161930112]=-1.68276,[161930115]=-3.85089,[161930496]=-2.05835,[161930498]=-0.336097,[161930499]=-2.7878,[161930501]=-1.68026,[161930520]=0.488156,[161931264]=-5.39476,[161931269]=-7.06758,[161931648]=0.215295,[161952768]=-3.95546,[161953152]=-10.2652,[161953536]=-2.48769,[161981184]=-3.3451,[161981188]=-5.03943,[161981235]=-0.54839,[161982336]=1.97162,[161985792]=-15.0039,[161985793]=0.281432,[161986944]=-4.27042,[162008832]=-0.81068,[162008885]=1.31482,[162031488]=-0.0603733,[162031512]=-4.22615,[162031872]=4.59609,[162031877]=9.59347,[162031896]=-0.913838,[162031948]=7.4025,[162036096]=-0.373806,[162036097]=-2.32594,[162036531]=-0.0503007,[162037248]=-9.45738,[162037656]=6.98603,[162040320]=-16.2775,[162040371]=-13.7128,[162040704]=-18.033,[162040705]=-1.24503,[162040707]=-10.6645,[162040708]=-15.8265,[162040709]=-8.12844,[162040755]=-1.47651,[162040779]=-16.9729,[162041088]=-5.76673,[162041092]=-0.480342,[162041163]=-1.55012,[162063360]=-0.185529,[162063408]=-14.7646,[162063744]=-0.639517,[162091776]=-2.2028,[162091781]=1.63634,[162092544]=-15.8228,[162092928]=-22.0716,[162096384]=-0.38846,[162096389]=0.00560763,[162119472]=-16.539,[162146304]=2.07515,[162147840]=1.87069,[162148224]=21.0376,[162150912]=-0.201744,[162151296]=-13.0635,[162151300]=-0.176726,[162151680]=-1.60741,[162151684]=-4.75223,[162174000]=1.22952,[162174005]=1.85852,[162174384]=8.72952,[162240384]=0.109198,[162252339]=1.28506,[162252674]=-6.16974,[162253056]=-52.0187,[162253058]=-3.80268,[162256896]=-16.347,[162256947]=-12.4472,[162257280]=-41.7897,[162257282]=-13.643,[162257283]=-28.9315,[162257664]=-17.1694,[162257688]=-3.70836,[162257689]=-10.0498,[162261504]=-4.23513,[162261528]=-17.4668,[162261888]=-26.6947,[162262272]=-17.8892,[162280344]=0.385609,[162284928]=-6.1664,[162286128]=1.62082,[162289924]=-23.0536,[162313011]=-13.0933,[162317568]=-5.54174,[162318720]=-10.2296,[162336048]=0.529152,[162340608]=0.309508,[162340656]=-6.65653,[162341808]=2.1243,[162350592]=0.252123,[162363288]=-4.7124,[162363648]=-17.9993,[162363653]=-29.947,[162367538]=15.8938,[162367923]=-9.48324,[162368256]=1.39102,[162369024]=20.864,[162369075]=-1.30577,[162372096]=-3.2421,[162372480]=-13.0319,[162372483]=-3.17829,[162372485]=-3.02187,[162373632]=1.20927,[162391296]=-1.75618,[162395136]=20.4643,[162395568]=-29.9995,[162395904]=9.89395,[162397061]=1.35255,[162418995]=4.20687,[162423552]=-1.51099,[162423553]=-4.08479,[162423556]=-6.62683,[162428160]=-12.583,[162451200]=-11.8202,[162451248]=-9.00676,[162461568]=1.93517,[162473856]=-12.4727,[162473907]=0.258714,[162474240]=-16.3807,[162478080]=-0.519327,[162479232]=5.77185,[162482688]=-0.277978,[162482690]=-0.334971,[162483072]=-35.5753,[162483456]=-5.72751,[162483480]=-3.34939,[162484224]=1.86932,[162484225]=0.529436,[162505728]=12.3072,[162505776]=-6.07477,[162506163]=-10.8594,[162506928]=1.0231,[162516864]=9.1655,[162556851]=0.16721,[162589056]=-10.9207,[162594048]=-19.4384,[162616320]=-2.95196,[162649347]=-0.212608,[162649348]=-2.85692,[162700804]=1.42457,[162704256]=-1.13651,[162704640]=-1.91199,[162726912]=-2.26689,[162731568]=-15.9755,[162756531]=5.3828,[162805632]=-12.1106,[162811392]=16.2624,[162811440]=3.03928,[162815232]=-1.97579,[162837552]=-1.74623,[162837888]=-15.0356,[162837889]=-0.509433,[162837936]=-11.4504,[162839088]=5.11698,[162839093]=3.93647,[162870528]=-1.525,[162916608]=-68.0955,[162916659]=-2.91344,[162925824]=-24.739,[162925826]=-1.47196,[162925828]=-0.0979188,[162926976]=0.252572,[162948528]=-1.15735,[162948869]=0.216101,[162949248]=-3.6029,[162981120]=-4.30797,[162981124]=-0.0978183,[162982272]=0.172081,[162982274]=-2.46567,[163004160]=-4.70987,[163014144]=0.171534,[163026867]=-32.8548,[163032194]=-23.9182,[163035648]=-2.48739,[163036416]=-2.81358,[163037184]=0.356552,[163054464]=0.188812,[163054488]=0.274623,[163058688]=-22.6744,[163091712]=-2.18284,[163124741]=3.3017,[163125120]=2.53132,[163142784]=-18.2012,[163143173]=7.48722,[163169328]=-17.4909,[163170096]=-0.902984,[163170432]=-4.62971,[163170480]=-15.0305,[163234176]=-109.915,[163234227]=-5.73388,[163234560]=37.7796,[163234565]=-204.757,[163234611]=-16.4719,[163234995]=-5.75845,[163235328]=0.114119,[163235378]=0.177815,[163235403]=-0.200883,[163238784]=-15.2566,[163261896]=-26.6196,[163262208]=-3.40615,[163262232]=-16.7766,[163262256]=13.1212,[163266432]=-0.338253,[163291011]=-7.54611,[163294464]=1.25908,[163317552]=16.9809,[163344768]=6.14232,[163344770]=7.59849,[163344796]=-9.76857,[163344819]=-209.271,[163344843]=2.75871,[163345156]=-7.80787,[163345157]=16.8857,[163345203]=-9.15934,[163345227]=14.8894,[163345587]=-4.39982,[163349043]=-21.2587,[163349376]=19.888,[163349427]=-11.6952,[163349451]=-6.57174,[163349760]=-2.71811,[163349784]=-9.36188,[163349788]=-23.4784,[163349811]=-11.301,[163349836]=12.1725,[163350914]=-0.507071,[163350936]=-0.0187737,[163354008]=-5.66016,[163354419]=-4.32512,[163355210]=0.40313,[163372416]=-10.2427,[163372824]=-0.441467,[163377024]=-13.9102,[163377411]=-10.5951,[163400450]=18.8575,[163400452]=3.02523,[163400472]=-14.2334,[163400523]=-10.8408,[163428100]=3.93926,[163432704]=-53.1584,[163432708]=-29.6089,[163455360]=30.5054,[163455362]=-2.38133,[163455363]=3.7122,[163455411]=14.9739,[163455744]=14.7466,[163455749]=9.66746,[163455794]=8.61432,[163456517]=-1.56446,[163456587]=-21.5159,[163456896]=1.75461,[163460019]=-18.475,[163460357]=-4.31541,[163461122]=-11.157,[163461504]=9.77227,[163482624]=-204.753,[163487232]=-2.79296,[163487616]=-7.58019,[163491840]=-16.771,[163565573]=3.60927,[163565952]=-178.342,[163565976]=12.7382,[163566336]=-22.6851,[163566365]=1.53417,[163566411]=-51.81,[163567152]=0.0648369,[163570560]=-20.0436,[163570995]=-17.867,[163571018]=26.873,[163593600]=-15.4167,[163593648]=-16.5476,[163593984]=-1.28215,[163593987]=-30.0054,[163594752]=1.06672,[163621634]=-101.526,[163621683]=-155.1,[163626245]=-2.72937,[163649280]=4.51225,[163649285]=-39.5346,[163650432]=0.543447,[163653888]=-0.41428,[163676164]=-25.8995,[163676184]=-12.8226,[163676211]=-7.54527,[163676544]=-68.1401,[163676549]=-3.15495,[163676568]=-67.2524,[163676595]=-33.3168,[163676597]=-5.10751,[163676620]=-46.9722,[163676928]=3.43962,[163676952]=29.6176,[163676979]=3.74092,[163676980]=-2.42116,[163677003]=-23.5802,[163677747]=-15.9855,[163678080]=5.65323,[163681155]=-4.43293,[163681176]=-1.09442,[163681203]=4.52205,[163681227]=15.7625,[163681536]=0.724439,[163681541]=20.8621,[163681560]=3.01884,[163681584]=-6.21337,[163681585]=-15.8387,[163681586]=18.5225,[163681587]=-0.889653,[163681611]=-2.43391,[163682689]=-28.2273,[163682691]=10.2706,[163682741]=15.8749,[163703858]=-204.793,[163704576]=6.1568,[163704624]=-0.693011,[163704625]=-0.550088,[163704965]=-19.317,[163709184]=18.1279,[163732224]=7.56196,[163732275]=5.8296,[163736832]=-2.03424,[163736835]=-2.93868,[163736836]=15.7544,[163764480]=-1.34687,[163786803]=-27.3354,[163787136]=62.2014,[163787140]=-15.6121,[163787187]=17.068,[163787211]=-5.9224,[163787520]=-14.6466,[163788288]=-4.42202,[163788291]=-1.67801,[163788672]=5.48204,[163788676]=-1.0104,[163788723]=-1.29868,[163791386]=-29.4806,[163791795]=-14.5035,[163792128]=-16.7611,[163792129]=-5.51364,[163792132]=-11.0461,[163792179]=-22.6057,[163793285]=12.655,[163815221]=12.5193,[163816320]=2.93674,[163897728]=-53.4907,[163897729]=-1.41171,[163897778]=5.47309,[163898112]=-36.2734,[163898880]=0.0267089,[163901957]=-6.91304,[163902027]=-16.18,[163902720]=-0.143893,[163903492]=-8.50271,[163908480]=1.17504,[163924992]=-24.836,[163925378]=-30.5068,[163929984]=-0.280472,[163930059]=-11.3452,[163953408]=-32.7436,[163953413]=18.1301,[163953459]=3.11547,[163958016]=-10.2843,[163958066]=-14.4631,[163963776]=0.886212,[164008320]=-16.1073,[164009472]=-22.424,[164009474]=-29.4745,[164012544]=-5.27731,[164018688]=0.288661,[164035968]=3.45841,[164040192]=-3.64416,[164040576]=-6.59417,[164040581]=-8.64575,[164118528]=-11.0065,[164120115]=-29.3059,[164150785]=-24.0114,[164151169]=-5.03497,[164151172]=-18.2721,[164229120]=-26.1769,[164229171]=-25.6897,[164229504]=-1.55798,[164229505]=-10.9886,[164229888]=-43.6026,[164229889]=1.16399,[164231042]=-24.5512,[164234112]=-3.39242,[164257200]=-14.9486,[164257584]=-11.7401,[164258304]=0.974386,[164258741]=-8.2994,[164261760]=-0.514316,[164285184]=2.04835,[164285232]=0.881325,[164286336]=-18.6823,[164289792]=0.245259,[164290944]=1.07662,[164290947]=0.157332,[164339713]=2.84774,[164339765]=-13.6125,[164340096]=-49.9166,[164340099]=17.3355,[164340120]=15.4804,[164341248]=-19.3685,[164341251]=-7.44676,[164341272]=15.7745,[164344704]=20.3955,[164344753]=12.5071,[164367744]=-27.7806,[164367792]=-5.20831,[164368512]=-14.5093,[164372352]=2.09903,[164372376]=-5.78435,[164372400]=-13.0238,[164400384]=2.31326,[164428032]=2.74206,[164450688]=-4.12046,[164455683]=3.73816,[164477952]=-155.636,[164478336]=-56.0548,[164482944]=-0.645942,[164561280]=-10.8993,[164561281]=-67.4266,[164561285]=-19.6428,[164561664]=2.1494,[164561688]=-14.952,[164561739]=-11.3869,[164562048]=-0.23353,[164562432]=-17.0657,[164562816]=-9.89831,[164562821]=-12.9933,[164565893]=-0.203185,[164566272]=-0.17782,[164566324]=-0.158543,[164567425]=-6.48546,[164588928]=14.0116,[164588976]=-39.678,[164589312]=-23.2086,[164593536]=-0.236559,[164616960]=22.5685,[164616965]=-0.714376,[164616985]=4.31464,[164618112]=-0.276487,[164618114]=-0.333009,[164622724]=-4.95235,[164644608]=-23.6386,[164644656]=-20.2365,[164671872]=-33.207,[164671873]=-25.815,[164699136]=-18.9199,[164699520]=-7.22211,[164699904]=7.76425,[164704514]=-31.5632,[164708352]=-9.72814,[164708353]=-12.7694,[164708739]=-7.41679,[164732160]=-1.24203,[164732165]=0.00765769,[164782080]=-14.4236,[164782464]=-15.4698,[164783616]=-0.00278893,[164784000]=-0.0255196,[164784051]=-0.0427949,[164810112]=10.823,[164810113]=8.35441,[164810496]=10.9022,[164892672]=3.70969,[164893107]=6.26169,[164893440]=-16.8693,[164893875]=5.76651,[164894208]=23.4283,[164894259]=4.43961,[164894592]=7.48069,[164898048]=-1.62664,[164920320]=-16.0873,[164920704]=-89.9363,[164921088]=-114.096,[164921904]=-10.585,[164948736]=-44.2982,[164948784]=4.82322,[164953344]=-1.25965,[164976384]=-21.1367,[165003264]=-41.0387,[165003648]=28.6089,[165003699]=2.26382,[165004416]=-11.0505,[165004800]=2.51281,[165007872]=-2.55748,[165008256]=-16.7394,[165008257]=5.93121,[165008307]=-1.96709,[165008691]=-5.62582,[165009792]=7.9264,[165030912]=-12.2497,[165031680]=10.2903,[165032448]=-2.39574,[165035904]=3.43446,[165036288]=14.0091,[165060480]=3.28909,[165065088]=6.1117,[165088128]=1.71727,[165091588]=10.8205,[165113856]=-9.33319,[165114291]=10.5659,[165114624]=-1.12526,[165114627]=7.94104,[165115392]=-2.17711,[165118850]=7.69318,[165119233]=-3.33432,[165141892]=-118.306,[165143040]=-2.83383,[165143424]=2.24932,[165146112]=-1.04702,[165146500]=-0.819134,[165169920]=-0.767855,[165238275]=-5.11237,[165238656]=-181.711,[165238706]=-66.3322,[165238707]=0.657027,[165238708]=-50.427,[165239040]=-37.364,[165239043]=-155.647,[165239091]=0.484875,[165239093]=-204.763,[165243264]=-10.0707,[165243268]=7.64481,[165243699]=5.89365,[165266304]=5.06839,[165266688]=-2.17601,[165266691]=-1.67716,[165271298]=2.66683,[165294336]=-5.60377,[165294387]=-171.873,[165298944]=19.4384,[165321603]=-1.29805,[165321984]=4.08423,[165348888]=0.79171,[165348912]=-12.4536,[165348915]=-19.8169,[165348939]=-31.567,[165349248]=18.312,[165349252]=0.295407,[165349272]=9.83507,[165349299]=-71.0128,[165349632]=-4.13605,[165349634]=-24.4401,[165349659]=1.81976,[165349683]=-13.38,[165349684]=-19.3416,[165349685]=-68.3809,[165350021]=17.3492,[165350400]=0.655067,[165350453]=5.3776,[165350787]=1.86825,[165353856]=0.915511,[165353907]=-0.148132,[165354240]=0.846724,[165354241]=0.172232,[165354264]=-0.628158,[165354268]=25.5216,[165354291]=-1.07515,[165376901]=16.3791,[165377352]=-30.0624,[165381888]=3.41796,[165404928]=-8.48749,[165404931]=-87.5909,[165404979]=-16.1363,[165432600]=0.920176,[165432648]=2.61717,[165432653]=2.05031,[165459456]=-16.0938,[165459461]=-8.77975,[165459480]=-41.5047,[165459506]=-10.2061,[165459840]=-58.0487,[165459868]=16.7681,[165459891]=2.06941,[165460224]=-29.9006,[165460274]=1.33822,[165460275]=1.06914,[165460656]=-8.49432,[165460992]=-7.32573,[165461043]=-6.47908,[165461427]=-14.6349,[165464448]=-27.6661,[165464499]=-7.42753,[165464832]=-3.70395,[165487106]=-19.6824,[165487488]=32.6494,[165487492]=-14.982,[165515520]=-380.682,[165515571]=-204.751,[165570048]=-49.0518,[165570099]=-0.301773,[165570432]=-22.7516,[165570480]=-118.307,[165570483]=-45.5325,[165570816]=-72.4914,[165570866]=-28.4006,[165571968]=-19.2257,[165575040]=-14.503,[165575429]=3.58741,[165598080]=2.16102,[165598084]=-3.9088,[165625395]=-16.4454,[165626112]=-16.8572,[165626163]=-0.189522,[165680640]=-43.4913,[165680688]=-27.9663,[165680691]=-120.989,[165680715]=3.40592,[165681024]=-57.3175,[165681072]=-0.301966,[165681075]=-62.3687,[165681076]=-58.6826,[165681408]=14.5471,[165681432]=-9.2369,[165681435]=1.05102,[165681437]=-18.5979,[165681458]=-34.8154,[165681459]=19.953,[165681843]=15.1621,[165682178]=6.80105,[165682227]=6.22215,[165685632]=-0.529132,[165685634]=0.187825,[165685681]=-2.15178,[165685683]=-14.2098,[165685707]=-0.869811,[165686016]=2.71094,[165686017]=3.53298,[165686020]=-10.8228,[165686091]=3.54302,[165708672]=13.4415,[165709056]=-39.5374,[165709060]=0.688614,[165736704]=-21.0848,[165736733]=-118.317,[165736752]=-155.649,[165736755]=-240.423,[165736779]=-76.5936,[165741360]=-0.326148,[165741363]=1.26242,[165741387]=0.953337,[165764400]=2.66472,[165764402]=3.47317,[165791283]=-7.61399,[165791616]=-47.7815,[165791619]=-7.22621,[165791621]=-118.315,[165791667]=-9.50758,[165792000]=-49.4494,[165792004]=-1.17916,[165792050]=-132.535,[165792051]=-103.645,[165792053]=-5.64641,[165792435]=-89.9363,[165792768]=-2.15786,[165792819]=-68.375,[165793152]=-8.00042,[165795840]=-12.3631,[165796228]=-5.93081,[165796229]=-4.7772,[165796275]=-1.50355,[165796608]=0.372959,[165796613]=-1.68318,[165796657]=-3.46682,[165796659]=-6.83104,[165902208]=-7.34259,[165902259]=0.741614,[165902261]=-7.23439,[165902592]=-4.54314,[165902643]=-11.4283,[165902667]=-3.47619,[165906483]=-39.9881,[165907200]=-7.57013,[165929856]=-0.705822,[165957888]=23.7261,[166012800]=-9.96691,[166012802]=18.096,[166012805]=13.9852,[166012851]=-3.71683,[166013184]=-17.4924,[166013952]=3.20217,[166014000]=4.13885,[166014341]=6.14363,[166017048]=0.112384,[166017075]=-30.4143,[166017408]=-29.0825,[166017432]=-0.618367,[166017840]=-5.7767,[166017843]=-3.8393,[166040448]=12.6234,[166040496]=-10.9461,[166040832]=12.616,[166045440]=1.21309,[166068096]=0.411841,[166068480]=-0.0301198,[166068481]=-29.6801,[166068482]=-25.0588,[166068531]=-57.4882,[166068532]=-0.00884189,[166069632]=1.84593,[166073090]=2.0361,[166123033]=0.589807,[166123392]=-64.7139,[166123827]=-27.8011,[166127616]=-17.6085,[166128000]=-22.1261,[166233600]=-28.8931,[166234368]=-7.03065,[166234418]=13.7025,[166235138]=-43.6721,[166238592]=-0.455442,[166239027]=-18.6663,[166261632]=-4.56149,[166261635]=-0.30713,[166261637]=-0.373328,[166262016]=1.2257,[166289664]=-4.42941,[166289715]=-48.0449,[166290816]=-25.2662,[166344192]=-36.5376,[166344197]=-21.1453,[166344240]=-12.5219,[166344245]=4.42981,[166344576]=-69.625,[166344626]=-77.1831,[166344627]=-2.16335,[166344629]=-204.751,[166344651]=-9.47738,[166344960]=-7.56653,[166345011]=-3.60801,[166345344]=11.9086,[166345395]=-204.753,[166345419]=9.19478,[166345779]=8.06882,[166349184]=-1.1137,[166349185]=-0.369536,[166349568]=-13.6995,[166371840]=-0.451492,[166400256]=15.9001,[166454784]=-27.7919,[166454835]=-0.00272347,[166455168]=-89.1613,[166455170]=-30.5121,[166455219]=-0.115995,[166456704]=4.03357,[166459392]=2.36492,[166459397]=-10.2119,[166459776]=-4.49599,[166459779]=2.31901,[166459781]=-1.01201,[166459827]=1.04144,[166460160]=5.99229,[166460212]=-2.8005,[166565760]=-24.337,[166565811]=-16.9825,[166566144]=-31.9916,[166566195]=0.270986,[166566913]=-1.27874,[166567296]=-0.99524,[166570008]=16.6036,[166570752]=-0.140225,[166622592]=-0.779782,[166626051]=-0.129971,[166676019]=-15.7499,[166676020]=-16.3556,[166676352]=-24.418,[166676356]=-12.7889,[166676403]=-11.0183,[166676736]=-27.1569,[166676738]=-0.123763,[166676787]=-6.36365,[166676789]=-21.4897,[166676811]=9.74235,[166680627]=12.8291,[166680961]=-0.782852,[166681035]=9.90695,[166681344]=0.632053,[166681395]=-1.28405,[166732032]=-0.11746,[166736640]=-0.471294,[166786944]=-8.39732,[166786995]=-47.9965,[166787328]=-36.5219,[166787379]=-8.34243,[166791168]=-23.1383,[166897152]=-192.692,[166897536]=-2.34362,[166897920]=0.689449,[166897971]=-0.450382,[166924800]=-0.903903,[166925184]=-1.49363,[166953267]=2.64797,[166953268]=2.02539,[166954368]=-33.2142,[166980864]=-1.15856,[167007744]=-21.9822,[167007745]=-3.98621,[167007795]=-248.532,[167008131]=-3.05292,[167008152]=10.3806,[167008179]=16.6812,[167008512]=3.45252,[167008563]=-9.21732,[167013120]=-1.4346,[167035416]=-1.20767,[167035776]=-1.93451,[167063808]=-7.22106,[167063859]=-2.47408,[167063861]=-3.22457,[167068416]=-0.568476,[167118336]=-45.4781,[167118724]=-23.3708,[167118725]=-17.7852,[167118795]=-12.7381,[167119155]=6.96873,[167119488]=-155.636,[167119539]=-118.306,[167119875]=5.24119,[167122944]=1.80733,[167123331]=-7.77291,[167123379]=1.37564,[167229312]=-144.013,[167229363]=-216.44,[167229698]=-202.687,[167234304]=2.86394,[167234306]=3.72981,[167284992]=-617.54,[167339904]=-122.106,[167339928]=-2.63073,[167339954]=21.0269,[167339955]=-58.8818,[167340288]=-104.888,[167340291]=-1.69172,[167340312]=-10.5369,[167340339]=-88.7942,[167340363]=-4.35241,[167341107]=-50.5646,[167341442]=-10.6453,[167341468]=-38.4525,[167344947]=1.0794,[167450500]=-204.754,[167450547]=16.2541,[167450880]=-21.042,[167452035]=-8.11384,[167455104]=-16.3011,[167560704]=-109.208,[167560755]=-56.0313,[167561088]=-76.8658,[167561472]=-23.9592,[167561501]=-9.85321,[167561525]=-154.065,[167562240]=-210.7,[167616768]=-7.51184,[167617920]=-29.2473,[167671296]=-5.95612,[167671347]=-67.3775,[167671680]=-205.885,[167671684]=-52.017,[167671731]=-274.176,[167672064]=-90.2199,[167672088]=-18.107,[167672092]=-11.3499,[167672114]=-36.3547,[167672115]=-132.804,[167672116]=-30.8388,[167676288]=-12.2172,[167676339]=-14.2774,[167676674]=1.42477,[167676723]=-9.87314,[167727360]=-30.789,[167727384]=-41.5074,[167727411]=-127.112,[167727412]=-45.4007,[167727435]=-56.4294,[167731636]=-9.70312,[167731970]=-20.779,[167732019]=-15.8154,[167782272]=-58.8333,[167782656]=-7.81445,[167782658]=-52.659,[167783808]=-6.18992,[167786882]=-2.96403,[167787266]=-7.07942,[167892480]=-6.38505,[167892528]=-42.6072,[167892864]=-53.9034,[167892915]=-32.4048,[167897857]=2.98588,[168003456]=-299.944,[168003457]=-204.767,[168003840]=-1.18334,[168003889]=-27.0297,[168059136]=-0.922741,[168224256]=-73.6946,[168224258]=-22.8075,[168224307]=-89.0294,[168224640]=-41.0208,[168225024]=-33.8255,[168225794]=-116.346,[168225842]=-133.52,[168226224]=-87.4713,[168226225]=-66.5016,[168280320]=-37.3954,[168280324]=-25.7308,[168280370]=-53.32,[168280371]=-117.113,[168335232]=-151.032,[168335237]=-117.862,[168335283]=-155.647,[168335616]=-78.6655,[168335618]=-16.1463,[168335667]=-59.707,[168339843]=-18.7553,[168340227]=0.812044,[168390912]=-88.185,[168390960]=-67.507,[168390963]=-204.769,[168395525]=0.605087,[168445824]=-34.4505,[168445875]=-7.05559,[168446208]=-228.331,[168446259]=-93.4462,[168450436]=-7.39777,[168450816]=-5.40376,[168556037]=-4.87604,[168556420]=-3.72919,[168556800]=-41.0111,[168561408]=2.28791,[168667392]=-0.38375,[168667396]=-1.30911,[168668544]=-4.72774,[168722688]=-1.25122,[168723841]=-3.61648,[168888576]=-13.2276,[168943872]=-9.38557,[168943877]=-1.20953,[168999219]=-97.625};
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
