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
local wait_for=1531;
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
local AE_SEED=2218090;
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
local AE_CHECKPOINT={["stage"]=6.0,["phase"]=3.0,["ehp"]=1.0,["emax"]=1.0,["hp"]=30.0,["shield"]=4.0,["water"]=225.0,["water_max"]=1000.0,["stock"]=0.0,["energy"]=0.0,["enabled"]=0.0,["event"]="murasa_stage6_win",["continues"]=0.0,["px"]=430.68,["py"]=319.526,["ex"]=283.802,["ey"]=319.0,["com"]=0.0,["attack"]=24.0,["frame"]=66660};
local AE_EVALUATION=false;
local AE_Q={[222962688]=22.619,[222963072]=97.8129,[222963456]=94.1005,[222963840]=85.0101,[222963841]=25.0041,[222963843]=35.6569,[222963845]=27.6056,[222964224]=162.556,[222964229]=7.79215,[222964299]=94.0545,[222964608]=147.579,[222964609]=57.5632,[222964611]=145,[222964612]=8.23145,[222964636]=77.2098,[222964637]=106.92,[222964657]=15.3457,[222964661]=127.881,[222964682]=164.449,[222964683]=6.97282,[222973824]=6.08383,[222976512]=62.4461,[222976560]=42.2603,[222976564]=-14.3851,[222976896]=-8.74912,[222976898]=-0.618319,[222976944]=50.0055,[222976947]=-23.1608,[222976949]=32.0341,[222976970]=30.036,[222976971]=49.6008,[222976972]=5.28831,[222977281]=16.7116,[222977304]=3.58786,[222977330]=6.38332,[222977331]=21.6214,[222977355]=25.1669,[222977356]=21.5408,[222977667]=10.4882,[222977712]=33.8509,[222977715]=75.7373,[222977716]=31.5204,[222977739]=-20.8756,[222978050]=-8.09192,[222978098]=0.374331,[222978100]=-17.3503,[222978122]=52.6808,[222978123]=5.8026,[222978432]=80.3481,[222978456]=71.6721,[222978480]=10.181,[222978506]=-3.66817,[222978507]=16.2171,[222978508]=21.2738,[223006080]=26.1799,[223006106]=16.3371,[223015298]=15.4699,[223015300]=73.6192,[223018752]=70.3256,[223019904]=178.458,[223019905]=112.483,[223019906]=148.962,[223019908]=112.332,[223019909]=122.444,[223019978]=7.7945,[223019979]=58.0328,[223029120]=6.29668,[223032576]=20.1306,[223032624]=-5.92844,[223032625]=-3.37217,[223032627]=63.8046,[223032650]=77.2482,[223032651]=-9.41296,[223033728]=77.909,[223033730]=12.6531,[223033731]=31.9606,[223033733]=47.3506,[223033752]=15.5318,[223033776]=8.74236,[223033777]=-6.70915,[223033778]=-14.2339,[223033781]=18.7827,[223061380]=60.8877,[223061381]=51.5729,[223069131]=53.8653,[223069440]=71.3224,[223069515]=205.381,[223070643]=21.0503,[223073280]=63.0091,[223073355]=32.1317,[223073664]=85.2079,[223073688]=99.9285,[223073739]=75.6465,[223074048]=141.451,[223074053]=46.713,[223074122]=15.1189,[223074123]=86.1202,[223074432]=65.4846,[223074507]=61.4094,[223074508]=77.8412,[223074816]=109.809,[223074818]=148.43,[223074821]=63.4362,[223074840]=11.3838,[223074865]=63.7438,[223074867]=71.5755,[223074890]=77.6436,[223074891]=59.7598,[223074892]=127.006,[223075200]=212.29,[223075201]=132.177,[223075202]=69.129,[223075203]=94.1387,[223075204]=91.2629,[223075205]=142.205,[223075224]=204.573,[223075228]=141.43,[223075249]=76.7338,[223075251]=161.862,[223075252]=89.6757,[223075274]=165.578,[223075275]=144.213,[223075276]=137.894,[223083338]=6.95218,[223084037]=2.28025,[223084083]=17.6601,[223084107]=9.60786,[223084419]=5.95826,[223084421]=50.9891,[223084440]=13.1114,[223084490]=0.87584,[223084491]=66.5846,[223084492]=11.6157,[223087106]=9.83259,[223087155]=1.76734,[223087178]=50.9167,[223087179]=-66.955,[223087180]=-7.93294,[223087490]=58.1732,[223087513]=53.3187,[223087539]=21.5673,[223087562]=28.4494,[223087563]=44.2849,[223087872]=20.8653,[223087873]=102.145,[223087874]=42.7868,[223087896]=73.8665,[223087897]=2.70294,[223087921]=38.0908,[223087922]=5.54442,[223087923]=77.2807,[223087925]=25.3837,[223087946]=59.2113,[223087947]=50.5301,[223087948]=64.5805,[223088260]=80.4035,[223088261]=30.3703,[223088307]=36.1983,[223088330]=54.781,[223088331]=-8.76499,[223088640]=30.5196,[223088644]=70.3592,[223088688]=94.768,[223088691]=54.6189,[223088714]=27.9589,[223088715]=53.0291,[223088716]=78.1926,[223089025]=9.84207,[223089026]=97.2496,[223089027]=66.408,[223089028]=60.8497,[223089029]=9.18563,[223089048]=28.0652,[223089051]=104.639,[223089053]=32.2024,[223089072]=63.582,[223089074]=35.7703,[223089075]=60.7627,[223089076]=1.16593,[223089077]=76.7765,[223089098]=77.3863,[223089099]=54.9162,[223110600]=16.1581,[223110912]=95.4647,[223110936]=21.4115,[223110988]=16.8284,[223111682]=1.51264,[223112064]=10.1419,[223112065]=10.8654,[223112136]=10.2215,[223112140]=5.15802,[223114824]=74.4808,[223115136]=57.2484,[223115213]=3.09058,[223115520]=199.596,[223115524]=23.3989,[223115546]=11.867,[223115572]=2.73232,[223115596]=22.2208,[223115904]=44.9679,[223115907]=15.7241,[223115956]=43.824,[223116288]=10.332,[223116360]=68.7527,[223116673]=117.086,[223116674]=66.7133,[223116676]=40.4753,[223116698]=50.9358,[223116720]=73.2396,[223116746]=8.89707,[223116748]=106.517,[223125892]=40.8881,[223129344]=92.3377,[223129419]=56.6741,[223130496]=153.778,[223130497]=147.943,[223130498]=100.318,[223130499]=88.0836,[223130501]=132.864,[223130520]=130.911,[223130549]=42.1559,[223130570]=89.5961,[223130571]=134.167,[223139712]=50.3618,[223139736]=21.6259,[223139763]=21.4094,[223139788]=1.90175,[223143169]=70.3142,[223143171]=2.29747,[223143172]=12.5136,[223143173]=75.7836,[223143193]=16.0694,[223143194]=6.62436,[223143197]=104.164,[223143219]=-0.90007,[223143220]=-49.152,[223143221]=-0.0780333,[223143242]=12.6358,[223143243]=76.4141,[223143244]=59.6635,[223143603]=39.3892,[223144320]=98.0175,[223144321]=66.6324,[223144322]=94.8542,[223144323]=79.0109,[223144324]=76.8566,[223144325]=52.8332,[223144347]=63.1408,[223144368]=36.1509,[223144369]=58.2078,[223144370]=19.4837,[223144371]=40.962,[223144372]=66.6967,[223144373]=59.8852,[223144394]=41.0199,[223144395]=35.1344,[223144396]=47.9944,[223167364]=42.3424,[223167365]=53.0793,[223167412]=29.5674,[223167435]=37.1534,[223170817]=22.633,[223170888]=79.572,[223170891]=6.83859,[223171968]=120.23,[223171972]=74.7519,[223171992]=40.1684,[223172016]=47.7025,[223172042]=40.4594,[223172044]=-2.31606,[223179648]=63.5081,[223180032]=47.9188,[223181184]=140.069,[223181186]=92.6536,[223183872]=83.1785,[223183896]=20.6274,[223183947]=42.3426,[223184256]=93.2259,[223184259]=29.4541,[223184260]=84.2181,[223184261]=36.0947,[223184283]=8.13706,[223184307]=35.7771,[223184330]=120.507,[223184331]=30.6029,[223184641]=84.3786,[223184645]=35.5585,[223185025]=51.3526,[223185027]=29.3598,[223185028]=18.2698,[223185029]=7.16546,[223185072]=33.9646,[223185073]=27.2871,[223185099]=102.868,[223185408]=102.098,[223185409]=47.8425,[223185410]=49.1314,[223185411]=21.6096,[223185412]=77.0221,[223185413]=106.82,[223185433]=103.467,[223185459]=64.7992,[223185483]=69.3092,[223185792]=115.05,[223185793]=75.3111,[223185794]=51.2756,[223185795]=8.62971,[223185796]=35.6918,[223185866]=167.307,[223194627]=34.1824,[223194674]=2.36166,[223195011]=7.67119,[223195059]=4.82937,[223197696]=42.5161,[223197697]=20.2708,[223197698]=84.7032,[223197699]=8.19672,[223197744]=63.1929,[223197745]=20.502,[223197746]=1.1672,[223197747]=29.2767,[223197749]=8.15848,[223197770]=75.3349,[223197771]=56.0798,[223197772]=36.5119,[223198080]=71.7514,[223198083]=50.0163,[223198085]=59.5452,[223198104]=73.8293,[223198131]=44.6597,[223198154]=66.208,[223198155]=76.4563,[223198156]=69.4066,[223198464]=72.1114,[223198488]=68.934,[223198489]=44.4685,[223198490]=16.1712,[223198491]=6.83174,[223198492]=73.5818,[223198493]=46.9617,[223198538]=68.4521,[223198539]=70.7742,[223198540]=42.1055,[223198848]=55.4116,[223198850]=39.1439,[223198851]=71.3635,[223198852]=25.2996,[223198853]=53.7906,[223198872]=25.791,[223198897]=42.9831,[223198898]=77.3286,[223198899]=15.8131,[223198900]=32.6637,[223198901]=32.6817,[223198923]=28.129,[223198924]=50.2787,[223199232]=50.4176,[223199233]=37.8925,[223199234]=-14.5416,[223199235]=3.47296,[223199236]=81.9692,[223199237]=0.161676,[223199256]=72.2335,[223199259]=9.7561,[223199281]=78.5348,[223199282]=57.767,[223199283]=22.2017,[223199285]=5.98082,[223199307]=88.1628,[223199308]=56.0551,[223199616]=29.9591,[223199617]=25.7041,[223199618]=80.075,[223199620]=1.53914,[223199621]=11.8424,[223199640]=84.4632,[223199642]=39.4419,[223199667]=75.5963,[223199668]=-4.02297,[223199690]=71.2365,[223199691]=76.7735,[223199692]=9.42565,[223222274]=24.1654,[223222275]=17.7536,[223222277]=22.7642,[223225418]=10.8374,[223225421]=46.6801,[223225728]=57.3185,[223225731]=8.27043,[223225800]=27.4722,[223225803]=4.65186,[223226112]=34.1636,[223226186]=34.6993,[223226496]=48.9049,[223226497]=72.3773,[223226499]=16.3885,[223226546]=57.3333,[223226568]=52.2328,[223226880]=54.7184,[223226881]=36.2865,[223226883]=137.054,[223226885]=6.17341,[223226904]=33.3659,[223226905]=12.6112,[223226933]=35.2873,[223226952]=142.76,[223226953]=-32.6829,[223226956]=35.9614,[223226957]=20.56,[223227266]=52.9658,[223227288]=84.3095,[223227312]=62.9498,[223227336]=127.419,[223291776]=40.5806,[223291850]=18.6329,[223295232]=184.703,[223295616]=13.5877,[223295618]=14.3847,[223295621]=11.1118,[223295691]=48.2145,[223296002]=74.1348,[223296004]=68.2838,[223296005]=143.378,[223296049]=10.0963,[223296074]=51.4109,[223296384]=148.927,[223296385]=131.302,[223296386]=28.0335,[223296387]=95.2353,[223296388]=75.5713,[223296389]=18.3755,[223296408]=88.5069,[223296412]=62.9024,[223296458]=73.3713,[223305266]=4.01679,[223305267]=8.46814,[223305604]=6.67518,[223305651]=3.17626,[223308312]=68.8638,[223308362]=78.2495,[223308673]=-6.70481,[223308720]=33.786,[223308721]=53.4901,[223308724]=23.9634,[223308747]=-14.2637,[223309080]=50.8566,[223309105]=7.27122,[223309107]=55.0884,[223309131]=21.4589,[223309132]=-2.8051,[223309491]=2.45775,[223309492]=4.157,[223309825]=0.757155,[223309898]=30.469,[223309899]=56.0266,[223310210]=120.243,[223310211]=24.06,[223310232]=64.2989,[223310257]=0.307627,[223310283]=4.65666,[223310284]=49.4773,[223337473]=64.708,[223337477]=10.4255,[223337857]=67.8075,[223337860]=37.2138,[223337928]=7.95035,[223347076]=67.3036,[223350528]=168.691,[223350532]=41.9338,[223351680]=148.765,[223351681]=8.2272,[223351682]=13.9243,[223351683]=87.543,[223351684]=68.0986,[223351685]=100.442,[223360897]=3.40986,[223364352]=18.3748,[223364381]=5.49023,[223364403]=13.9133,[223365504]=67.4024,[223365505]=38.2603,[223365506]=44.7933,[223365528]=-15.2352,[223365552]=2.98534,[223365555]=8.11712,[223365556]=-4.29452,[223365557]=-22.3891,[223365580]=-8.52114,[223392072]=66.8914,[223393152]=159.576,[223393157]=49.823,[223393225]=82.0308,[223400832]=34.3262,[223401240]=185.125,[223401291]=150.549,[223402368]=105.389,[223402369]=24.416,[223402370]=1.22425,[223402371]=20.044,[223402372]=95.1744,[223402395]=109.067,[223402442]=24.0591,[223402443]=52.4028,[223405131]=14.0009,[223405440]=91.6555,[223405824]=124.801,[223405825]=22.8729,[223405828]=5.53389,[223405829]=132.357,[223405848]=104.198,[223405875]=58.7008,[223405877]=30.2209,[223405899]=209.125,[223406208]=45.8642,[223406209]=75.5065,[223406210]=52.0446,[223406211]=31.7787,[223406212]=43.5614,[223406282]=61.4738,[223406283]=38.4681,[223406594]=162.217,[223406595]=18.9511,[223406596]=59.5638,[223406619]=50.3589,[223406621]=62.1931,[223406643]=134.821,[223406667]=113.712,[223406668]=15.727,[223406976]=168.02,[223406977]=147.896,[223406978]=184.634,[223406979]=136.107,[223406980]=172.179,[223406981]=121.522,[223407000]=223.816,[223407003]=129.409,[223407005]=149.077,[223407027]=160.342,[223407050]=139.735,[223407051]=57.8972,[223407052]=146.091,[223415064]=90.1257,[223415091]=60.336,[223415114]=75.2558,[223415115]=67.5436,[223416192]=6.09984,[223416195]=7.57759,[223416197]=7.32814,[223416216]=2.66496,[223416245]=22.1949,[223416267]=23.5379,[223418880]=47.7866,[223418931]=2.31335,[223418955]=73.0534,[223419264]=16.9505,[223419266]=-45.3042,[223419267]=37.5911,[223419269]=44.0432,[223419317]=88.6028,[223419338]=34.395,[223419339]=24.3675,[223419340]=31.7348,[223419648]=81.1096,[223419650]=-6.16454,[223419651]=22.2436,[223419652]=37.724,[223419672]=88.3361,[223419674]=24.1767,[223419675]=5.65769,[223419697]=84.0072,[223419698]=10.654,[223419699]=73.5943,[223419700]=19.1384,[223419723]=50.2732,[223419724]=56.4408,[223420034]=45.9818,[223420035]=4.34929,[223420036]=47.5064,[223420083]=42.6109,[223420108]=-0.358571,[223420416]=86.212,[223420417]=39.3493,[223420418]=70.8866,[223420420]=-8.97152,[223420421]=14.4222,[223420440]=60.949,[223420466]=-28.0187,[223420467]=61.5204,[223420469]=36.7576,[223420491]=59.2329,[223420492]=44.0129,[223420800]=71.6934,[223420801]=55.4883,[223420802]=68.7086,[223420803]=24.6845,[223420804]=49.389,[223420805]=67.7001,[223420824]=23.4674,[223420825]=13.5849,[223420828]=88.7214,[223420829]=0.943306,[223420848]=55.6564,[223420849]=59.8716,[223420850]=105.328,[223420851]=77.4637,[223420852]=76.5729,[223420853]=25.5967,[223420874]=27.8892,[223420875]=72.7535,[223420876]=76.5278,[223442689]=19.026,[223443485]=14.4026,[223443840]=5.24169,[223443843]=9.00714,[223443912]=48.3918,[223446912]=46.955,[223447296]=5.49719,[223447300]=47.4961,[223447344]=211.673,[223447368]=203.325,[223447752]=54.906,[223448064]=50.4803,[223448112]=19.11,[223448449]=120.654,[223448453]=175.318,[223448496]=59.7795,[223448521]=28.1091,[223448523]=-0.00445201,[223456512]=11.8788,[223457664]=67.0369,[223457666]=22.191,[223457667]=4.7453,[223457668]=42.3648,[223457715]=10.7108,[223460736]=57.7485,[223461120]=178.412,[223461121]=110.259,[223461122]=95.2273,[223461123]=54.9285,[223461124]=11.9168,[223461125]=117.193,[223461169]=55.4923,[223461195]=47.1895,[223461196]=35.654,[223461504]=60.369,[223461939]=57.0964,[223461963]=117.431,[223462272]=163.506,[223462273]=54.8087,[223462274]=63.2306,[223462275]=123.057,[223462276]=115.83,[223462277]=132.806,[223462296]=10.6583,[223462321]=93.9344,[223462347]=106.77,[223462348]=40.5693,[223470337]=14.9855,[223470360]=18.8683,[223470385]=9.36441,[223470387]=50.4341,[223470411]=64.6492,[223471488]=34.2578,[223471489]=38.2608,[223471493]=4.48645,[223471514]=8.35198,[223471515]=1.90432,[223471536]=1.98708,[223471539]=1.98604,[223471564]=1.4489,[223474635]=31.7569,[223474944]=75.9314,[223474945]=95.9945,[223474946]=71.6993,[223474947]=77.3214,[223474948]=17.698,[223474949]=88.962,[223474968]=54.1364,[223474969]=-1.71117,[223474993]=53.0064,[223474997]=110.866,[223475019]=59.1978,[223475020]=40.391,[223476096]=79.5808,[223476097]=65.0339,[223476098]=31.5267,[223476099]=69.7141,[223476100]=66.7898,[223476101]=75.8641,[223476120]=105.895,[223476122]=11.2863,[223476125]=21.6787,[223476144]=83.4111,[223476145]=92.4614,[223476146]=107.68,[223476147]=76.3235,[223476148]=102.277,[223476149]=115.568,[223476170]=29.7426,[223476171]=72.6575,[223476172]=49.9278,[223502592]=121.992,[223502594]=-6.30971,[223502596]=26.9473,[223502597]=74.9116,[223502616]=90.8332,[223502664]=34.0949,[223503744]=128.235,[223503746]=91.1773,[223503747]=24.5044,[223503768]=122.645,[223503771]=-2.95317,[223503797]=151.21,[223503816]=13.0162,[223503819]=20.1154,[223503821]=83.3719,[223511040]=179.496,[223511424]=142.463,[223511808]=57.455,[223512576]=168.041,[223512578]=20.377,[223515648]=124.145,[223515650]=21.2693,[223516032]=127.596,[223516036]=19.1417,[223516037]=15.3624,[223516416]=2.13491,[223516800]=132.28,[223516801]=38.7956,[223516804]=24.2964,[223517184]=168.759,[223517185]=126.089,[223517186]=7.9707,[223517189]=7.54334,[223517235]=69.9809,[223517259]=114.941,[223517260]=49.6842,[223517568]=128.718,[223517569]=57.948,[223517572]=8.5101,[223517621]=55.6185,[223524864]=33.0331,[223525252]=7.53321,[223526400]=58.4255,[223526405]=3.49366,[223526449]=2.30911,[223526451]=14.0025,[223526452]=27.2061,[223526784]=22.8186,[223526859]=59.9086,[223529475]=40.2741,[223529476]=20.1838,[223529521]=1.69119,[223529522]=80.4617,[223529523]=10.7929,[223529546]=89.2533,[223529856]=66.0994,[223529858]=55.9573,[223529859]=33.0326,[223529860]=43.3158,[223529861]=76.9625,[223529909]=41.3418,[223529931]=66.3578,[223530291]=54.5768,[223530315]=92.179,[223530624]=63.8853,[223530626]=69.5413,[223530627]=32.081,[223530628]=36.1829,[223530629]=-21.9214,[223530648]=55.7541,[223530673]=40.3557,[223530675]=13.6912,[223530676]=56.7199,[223530698]=27.4077,[223531008]=68.2892,[223531009]=58.5714,[223531010]=45.4966,[223531011]=14.963,[223531012]=22.9917,[223531013]=44.914,[223531032]=43.3943,[223531056]=74.0072,[223531057]=11.8027,[223531059]=39.2505,[223531061]=82.0174,[223531082]=29.7609,[223531083]=68.5902,[223531084]=-2.56435,[223531392]=95.4743,[223531393]=20.4959,[223531394]=101.951,[223531416]=9.01282,[223531441]=75.3291,[223531443]=55.0304,[223531444]=42.5114,[223531466]=13.2469,[223531467]=11.2307,[223531468]=71.9004,[223552512]=190.085,[223552536]=155.383,[223552896]=132.35,[223552900]=6.33174,[223552973]=20.3778,[223553664]=1.16931,[223554048]=156.212,[223554051]=0.881429,[223554432]=7.0351,[223557120]=27.9668,[223557121]=5.97597,[223557194]=4.24014,[223557504]=31.1332,[223557505]=18.4642,[223557552]=11.6432,[223557557]=-31.6617,[223557578]=17.6561,[223557579]=3.25891,[223557888]=28.4037,[223557889]=28.1067,[223557890]=8.78225,[223557891]=20.4468,[223558272]=40.7657,[223558273]=65.7504,[223558275]=69.4514,[223558276]=50.035,[223558298]=-10.26,[223558656]=94.1585,[223558657]=3.5082,[223558660]=5.20799,[223558680]=44.9959,[223558709]=43.3964,[223558729]=113.663,[223558731]=33.8033,[223558732]=1.47894,[223559040]=87.2649,[223559041]=141.095,[223559088]=12.3548,[223559112]=75.0493,[223622016]=46.1376,[223626624]=87.9887,[223627083]=82.5731,[223627396]=66.5893,[223627781]=177.026,[223627851]=21.1719,[223628164]=119.047,[223640523]=20.9333,[223640834]=55.4232,[223641291]=18.429,[223641650]=2.67608,[223641675]=14.6372,[223641984]=79.3254,[223642035]=10.9985,[223642059]=3.34158,[223669248]=36.6202,[223669632]=53.6917,[223669680]=38.587,[223669682]=46.8344,[223669685]=15.4929,[223678848]=106.571,[223683456]=162.307,[223683458]=131.602,[223683459]=129.347,[223692672]=1.36897,[223697280]=68.773,[223697356]=14.9328,[223724928]=8.06384,[223724952]=12.197,[223732608]=58.0533,[223734172]=50.4709,[223736832]=70.7022,[223737604]=65.568,[223738368]=116.925,[223738369]=93.9608,[223738442]=72.7071,[223738443]=143.319,[223738752]=126.547,[223738753]=117.713,[223738754]=7.91591,[223738756]=48.4216,[223738803]=38.2248,[223738827]=122.816,[223746816]=12.3159,[223747584]=6.1941,[223747968]=17.4177,[223747994]=7.8898,[223748043]=9.98564,[223750656]=22.4216,[223750707]=34.7129,[223750730]=-30.8977,[223750731]=-20.3816,[223750732]=24.4155,[223751040]=92.1226,[223751091]=2.31962,[223751424]=85.4927,[223751428]=0.821305,[223751808]=89.338,[223751882]=20.8295,[223751883]=57.843,[223752192]=43.9349,[223752194]=42.6453,[223752195]=72.4849,[223752196]=33.2576,[223752197]=31.6437,[223752240]=4.07944,[223752243]=-26.8616,[223752266]=6.16207,[223752267]=57.852,[223752576]=45.1889,[223752579]=30.4049,[223752581]=78.9594,[223752624]=9.50501,[223752625]=7.24356,[223752650]=29.0764,[223752651]=24.6676,[223752652]=32.1999,[223779072]=97.3293,[223779075]=30.3651,[223779096]=37.8458,[223779456]=36.4255,[223779842]=39.8472,[223779912]=65.1064,[223780224]=52.9999,[223780227]=30.7101,[223789440]=167.802,[223789442]=47.0318,[223789515]=7.86838,[223792896]=117.44,[223792897]=130.318,[223792900]=54.3965,[223792901]=14.1841,[223794048]=200.558,[223794049]=135.127,[223794050]=84.5678,[223794051]=142.478,[223794052]=133.05,[223794053]=131.097,[223794122]=203.7,[223794123]=144.452,[223803264]=76.4777,[223803266]=13.1707,[223803268]=4.08407,[223806720]=66.9306,[223806721]=5.30519,[223806722]=40.6018,[223806723]=69.0718,[223806795]=23.2233,[223807872]=79.365,[223807873]=22.4079,[223807874]=78.9626,[223807875]=54.802,[223807877]=91.858,[223807896]=13.9236,[223807900]=37.7431,[223807921]=77.2026,[223807946]=57.1239,[223807947]=27.8511,[223807948]=62.5382,[223830914]=12.4215,[223830917]=76.9742,[223835523]=75.2789,[223835525]=60.8745,[223844356]=94.0889,[223844427]=24.9552,[223844811]=19.8698,[223847808]=26.1085,[223847883]=11.7046,[223848576]=132.124,[223848578]=14.7114,[223848580]=52.6896,[223848600]=56.7353,[223848651]=41.6461,[223848960]=113.103,[223848961]=39.2959,[223848964]=93.9585,[223848965]=111.789,[223849034]=40.4958,[223849344]=116.88,[223849346]=16.8549,[223849418]=122.993,[223858176]=4.51699,[223858635]=3.71456,[223861248]=57.8087,[223861322]=-83.5061,[223861324]=31.9954,[223861632]=65.4961,[223861680]=26.1152,[223861682]=1.96589,[223861683]=136.087,[223861684]=39.6513,[223861685]=10.8195,[223861708]=30.5149,[223862016]=39.8233,[223862067]=26.0907,[223862091]=-11.0431,[223862400]=37.3826,[223862401]=11.0879,[223862404]=9.07926,[223862426]=-8.22307,[223862448]=29.8262,[223862450]=29.7049,[223862452]=120.484,[223862475]=15.8658,[223862784]=81.6078,[223862786]=78.6952,[223862787]=53.3084,[223862788]=58.7689,[223862812]=5.73507,[223862833]=49.6857,[223862834]=65.5334,[223862837]=8.93261,[223862858]=8.74318,[223862859]=27.1386,[223862860]=44.4107,[223863168]=22.1096,[223863171]=27.899,[223863173]=36.102,[223863192]=-18.7274,[223863219]=49.6254,[223863242]=84.318,[223863243]=-72.7765,[223863244]=4.41622,[223885825]=4.77071,[223888899]=81.4489,[223889280]=58.4521,[223890120]=-7.82096,[223890432]=8.9274,[223890434]=80.8415,[223890435]=-0.563069,[223890480]=19.5954,[223890843]=-3.01666,[223890890]=-8.73231,[223953792]=40.0658,[223959552]=142.886,[223959627]=102.624,[223959939]=97.2296,[223959941]=33.9134,[223960012]=92.8154,[223972224]=30.2071,[223972226]=-27.8646,[223972228]=6.74051,[223972229]=6.14246,[223972272]=20.5359,[223972275]=14.943,[223972299]=51.9402,[223972300]=26.7817,[223972611]=-5.61223,[223972658]=4.66514,[223972683]=2.41598,[223973376]=46.9842,[223973451]=31.3287,[223973760]=-1.67665,[223973761]=5.62487,[223973762]=78.3823,[223973834]=35.529,[224001049]=9.05091,[224001408]=56.5914,[224001482]=10.301,[224014081]=13.9137,[224014084]=5.3895,[224015232]=182.616,[224015233]=38.066,[224015236]=55.3756,[224015237]=19.8602,[224015307]=92.4898,[224027909]=27.5638,[224027955]=7.7629,[224027956]=15.0192,[224029057]=1.27532,[224029058]=1.23499,[224029061]=44.0955,[224029130]=-20.6832,[224052168]=3.92243,[224064384]=134.534,[224065537]=35.1795,[224065920]=6.35812,[224065922]=3.747,[224068613]=10.9593,[224068995]=10.4091,[224069760]=141.519,[224069835]=54.1469,[224070146]=130.084,[224070147]=129.708,[224070149]=126.549,[224070528]=167.546,[224070529]=112.066,[224070530]=18.7445,[224070533]=57.6786,[224070603]=4.34092,[224078208]=81.9475,[224078283]=5.66078,[224078617]=48.8226,[224079365]=26.4221,[224079436]=13.511,[224079744]=9.82042,[224079749]=2.56919,[224079820]=15.1348,[224082432]=129.018,[224082435]=79.6615,[224082482]=5.87594,[224082816]=76.7629,[224082820]=24.8311,[224082840]=0.595512,[224082841]=4.56536,[224082867]=45.0764,[224082892]=56.81,[224083200]=67.9732,[224083201]=70.8106,[224083202]=52.8925,[224083203]=43.5548,[224083204]=57.8193,[224083205]=65.6459,[224083224]=3.74361,[224083249]=8.35574,[224083251]=79.0984,[224083584]=25.5316,[224083586]=66.4898,[224083635]=46.0998,[224083968]=77.7431,[224083969]=73.848,[224083970]=17.065,[224083973]=73.5341,[224084020]=-0.65044,[224084021]=46.7107,[224084042]=26.8206,[224084043]=29.2123,[224084352]=67.2334,[224084353]=58.8395,[224084354]=36.6855,[224084355]=64.0779,[224084356]=69.0261,[224084357]=74.2993,[224084402]=77.0034,[224084403]=82.8302,[224084427]=59.6376,[224107392]=22.8218,[224107393]=23.1962,[224107464]=5.01187,[224110080]=35.5311,[224110085]=17.9491,[224110848]=78.8053,[224110853]=27.9311,[224111616]=83.3672,[224111617]=40.0317,[224111618]=134.316,[224111619]=62.0065,[224111620]=23.0698,[224111664]=45.1062,[224112000]=115.722,[224112002]=32.4612,[224112003]=64.5444,[224112005]=136.944,[224112072]=83.2684,[224120068]=91.1721,[224121216]=23.1634,[224121218]=94.5939,[224121219]=18.0422,[224124672]=172.526,[224124674]=20.0568,[224124675]=17.1433,[224124676]=66.0225,[224125056]=124.026,[224125824]=176.614,[224125825]=181.553,[224125826]=180.634,[224125827]=176.527,[224125828]=114.303,[224125829]=102.092,[224125875]=15.1793,[224133888]=97.1945,[224135040]=15.1151,[224135045]=15.9796,[224138496]=90.9249,[224138497]=59.4835,[224138499]=51.8414,[224138500]=62.2071,[224138501]=61.6503,[224138544]=49.3071,[224138545]=120.966,[224138546]=103.209,[224138547]=50.7356,[224138549]=54.441,[224138882]=83.0619,[224139264]=36.0104,[224139314]=40.5583,[224139648]=97.4588,[224139649]=95.5843,[224139650]=83.6912,[224139651]=63.533,[224139652]=63.9586,[224139653]=72.0499,[224139672]=21.7707,[224139676]=3.86429,[224139698]=105.409,[224139699]=37.7056,[224139723]=53.8034,[224166146]=33.4845,[224166147]=60.3216,[224166148]=6.44394,[224166149]=35.9973,[224167296]=158.295,[224167297]=70.6353,[224167298]=71.9197,[224167299]=137.218,[224167301]=68.8087,[224174592]=208.548,[224176128]=149.496,[224176202]=11.8538,[224176203]=9.15291,[224176512]=9.49792,[224176514]=13.1572,[224179200]=114.485,[224179275]=154.258,[224179584]=101.77,[224179586]=24.5544,[224179587]=12.0796,[224179589]=16.7206,[224179659]=13.0928,[224179660]=35.9996,[224179968]=40.6919,[224179969]=30.4533,[224180352]=152.982,[224180357]=71.8668,[224180427]=67.2218,[224180736]=128.124,[224180737]=49.3616,[224180738]=16.7132,[224180740]=56.0031,[224180741]=99.6095,[224180812]=44.9612,[224181120]=154.351,[224181125]=107.638,[224181196]=7.61589,[224188491]=11.2436,[224188802]=0.611671,[224189235]=58.8896,[224189952]=7.89728,[224190027]=10.7099,[224190336]=3.41621,[224190410]=9.94015,[224193024]=53.7831,[224193026]=9.48485,[224193072]=18.9279,[224193075]=50.3373,[224193408]=88.0134,[224193409]=71.3108,[224193410]=77.702,[224193411]=54.9244,[224193412]=28.8306,[224193413]=8.44157,[224193457]=5.14443,[224193458]=46.7092,[224193460]=35.6484,[224193482]=11.4958,[224193483]=64.9998,[224193792]=117.271,[224193793]=31.5062,[224193796]=13.8036,[224193842]=54.659,[224193843]=-5.15901,[224193867]=35.6783,[224194176]=79.7496,[224194178]=31.1698,[224194180]=2.61158,[224194181]=67.2521,[224194203]=5.17109,[224194205]=25.2934,[224194224]=-23.393,[224194228]=60.0891,[224194229]=75.62,[224194251]=-38.3056,[224194252]=27.3862,[224194560]=62.0828,[224194563]=79.6938,[224194565]=44.7493,[224194608]=21.0274,[224194611]=5.697,[224194612]=61.0511,[224194613]=1.33443,[224194636]=1.67582,[224194946]=69.198,[224194947]=60.2465,[224194949]=17.4615,[224194968]=47.7223,[224194992]=0.0403823,[224194993]=107.711,[224216112]=138.006,[224216448]=51.681,[224217600]=50.9653,[224217605]=5.74508,[224217672]=9.11864,[224220675]=22.9368,[224220744]=69.7843,[224221056]=70.2786,[224221057]=4.03031,[224221058]=42.4625,[224221132]=58.9472,[224221440]=57.029,[224221488]=12.3332,[224221824]=77.3566,[224221825]=12.2018,[224221826]=40.4737,[224221827]=68.3165,[224221829]=69.2802,[224221852]=36.3739,[224221872]=59.2653,[224221898]=-1.68968,[224222208]=113.867,[224222209]=77.4132,[224222210]=161.305,[224222211]=41.1786,[224222212]=60.9361,[224222213]=90.3069,[224222256]=51.5821,[224222280]=132.37,[224222593]=65.0203,[224222594]=11.8814,[224222597]=181.86,[224291328]=13.9332,[224305203]=2.04789,[224305536]=-3.7133,[224305539]=42.8701,[224332416]=39.1473,[224332803]=3.25493,[224360832]=6.6811,[224360835]=6.2417,[224400771]=58.9033,[224401920]=34.4082,[224401922]=41.7406,[224402304]=115.088,[224402308]=9.77159,[224411525]=4.1543,[224414213]=8.30999,[224414592]=5.87134,[224414666]=15.8659,[224414978]=12.0037,[224414981]=4.52165,[224415027]=1.09132,[224415050]=2.6698,[224415434]=36.6835,[224415744]=62.3074,[224415748]=1.91886,[224415792]=0.432119,[224415796]=58.4258,[224415819]=20.004,[224416128]=8.57267,[224416130]=57.36,[224416132]=29.1592,[224416152]=28.5838,[224416153]=31.2969,[224416176]=10.549,[224416177]=-5.11362,[224416202]=58.2352,[224416203]=-12.3054,[224416204]=-8.27663,[224442240]=82.3473,[224442264]=38.1799,[224442312]=-14.9934,[224443392]=6.41526,[224443464]=21.3212,[224443777]=57.0491,[224443779]=42.4309,[224443780]=21.8982,[224443824]=13.4719,[224443828]=13.0865,[224443848]=16.9633,[224443851]=16.4562,[224443853]=-11.4757,[224456448]=105.59,[224456449]=13.5676,[224457600]=115.46,[224457603]=88.8063,[224457605]=9.50562,[224466820]=14.4576,[224470272]=199.398,[224470273]=28.1514,[224470275]=18.0419,[224471426]=105.243,[224471427]=15.971,[224471429]=86.963,[224471473]=22.4205,[224471475]=42.5673,[224471476]=-3.72857,[224471477]=-11.201,[224471498]=-0.206929,[224471499]=20.4523,[224471500]=15.8408,[224497920]=9.16336,[224497924]=75.7926,[224499072]=76.1245,[224507979]=76.5588,[224508363]=62.2062,[224510976]=96.852,[224511051]=55.24,[224511363]=84.2777,[224512128]=68.0596,[224512129]=7.85238,[224512203]=33.6773,[224512512]=22.3486,[224512587]=53.4097,[224512896]=68.6225,[224520578]=3.82955,[224524801]=43.2093,[224525184]=170.221,[224525185]=33.382,[224525954]=23.4416,[224525956]=10.7243,[224525957]=65.3172,[224526002]=24.7228,[224526026]=9.16277,[224526336]=5.9327,[224526338]=56.5183,[224526341]=10.2954,[224526384]=73.1718,[224526385]=3.78056,[224526411]=9.18716,[224526412]=47.7613,[224526720]=4.15794,[224526722]=9.01939,[224526771]=8.66205,[224549378]=2.51272,[224549381]=7.7286,[224549448]=6.08468,[224552880]=41.7072,[224553601]=56.6898,[224553604]=4.83482,[224553986]=73.5616,[224553987]=-3.43784,[224554036]=24.6179,[224554037]=-1.27772,[224554056]=18.2008,[224554416]=-3.9385,[224635395]=2.4911,[224635443]=28.278,[224635780]=-7.27822,[224635824]=-10.8893,[224635825]=7.55637,[224635828]=22.8805,[224636160]=3.6436,[224636211]=61.487,[224636619]=-6.60103,[224636928]=41.7621,[224636933]=1.96355,[224636979]=36.093,[224636980]=20.1005,[224637312]=40.2368,[224637317]=3.81157,[224664960]=109.979,[224691456]=64.8676,[224691457]=50.3452,[224691458]=38.293,[224691459]=51.8604,[224691460]=57.0676,[224691461]=57.7619,[224692608]=9.26847,[224692610]=-8.85252,[224720328]=96.1538,[224729473]=4.89841,[224732549]=27.728,[224733698]=71.213,[224733699]=171.595,[224733700]=31.4669,[224733771]=91.2858,[224734080]=103.34,[224734081]=15.4389,[224734082]=39.484,[224734085]=103.206,[224734156]=63.1216,[224741811]=4.35814,[224743296]=3.34976,[224745984]=47.5949,[224746368]=37.9491,[224746369]=57.9829,[224746370]=72.1966,[224746373]=57.4174,[224746392]=59.9612,[224746752]=58.1533,[224746753]=12.4084,[224746754]=32.7235,[224746757]=37.5508,[224746776]=22.2549,[224747136]=-1.39618,[224747210]=76.4563,[224747520]=46.7731,[224747521]=41.6971,[224747522]=93.0858,[224747525]=35.4973,[224747569]=7.51515,[224747572]=37.0248,[224747594]=125.342,[224747595]=33.2815,[224747596]=32.7905,[224747904]=78.7271,[224747905]=22.7449,[224747906]=34.5562,[224747907]=27.0284,[224747952]=31.6902,[224747955]=25.5882,[224747957]=43.9486,[224747978]=29.582,[224747979]=105.92,[224747980]=8.93364,[224770565]=14.3964,[224770944]=3.91698,[224773680]=4.1106,[224774016]=2.3956,[224774017]=1.61744,[224774018]=63.5558,[224774400]=2.987,[224774404]=20.8925,[224774451]=16.9245,[224774784]=56.9844,[224774786]=-0.916256,[224774789]=60.9276,[224775168]=95.56,[224775169]=39.0315,[224775172]=10.6086,[224775173]=30.4,[224775216]=88.1539,[224775244]=53.6211,[224775552]=81.7141,[224775553]=129.904,[224775554]=18.0257,[224775556]=50.2233,[224784768]=90.1327,[224788224]=54.899,[224789376]=47.3423,[224789378]=116.036,[224789450]=17.6017,[224797440]=25.9703,[224798596]=26.4255,[224802048]=57.9677,[224802049]=53.6207,[224802050]=41.8711,[224802051]=50.7635,[224802052]=5.7219,[224802053]=59.7127,[224802099]=19.737,[224802123]=15.7822,[224803200]=9.11736,[224803202]=44.5145,[224803205]=77.9775,[224803251]=102.303,[224803275]=48.1623,[224826244]=19.4591,[224829696]=5.3419,[224830848]=51.3291,[224830849]=69.0563,[224830850]=7.57866,[224830851]=59.4265,[224830853]=126.385,[224830920]=15.6617,[224839680]=11.1039,[224839685]=13.217,[224842752]=44.4134,[224843136]=53.4613,[224843141]=22.4793,[224843525]=8.27051,[224843904]=83.3891,[224843905]=33.4131,[224843909]=23.4259,[224843979]=35.3114,[224844289]=56.1297,[224851969]=11.87,[224851971]=123.128,[224852352]=95.2031,[224852403]=108.07,[224852427]=95.0156,[224852736]=10.1585,[224852737]=12.8475,[224852787]=76.9743,[224853504]=58.2599,[224856576]=6.78907,[224856577]=30.0713,[224856578]=60.9893,[224856579]=43.1106,[224856651]=57.3451,[224856960]=66.571,[224856961]=62.6848,[224856962]=90.5414,[224856963]=6.09232,[224856964]=37.0548,[224856965]=24.6761,[224857011]=79.8921,[224857346]=45.2352,[224857728]=46.3842,[224857731]=91.8228,[224857733]=4.59125,[224857778]=31.5149,[224857803]=8.3685,[224858112]=97.0721,[224858115]=4.71786,[224858116]=7.12473,[224858136]=70.9206,[224858163]=109.659,[224858186]=50.1208,[224858496]=46.4182,[224858500]=-1.36782,[224858501]=61.3846,[224858572]=9.36577,[224879618]=15.3638,[224880000]=30.4357,[224880768]=2.59585,[224880769]=1.98559,[224880771]=1.5218,[224884224]=28.6578,[224884225]=24.0429,[224884296]=19.5493,[224884613]=6.93273,[224884636]=8.988,[224885376]=84.1412,[224885379]=53.4503,[224885451]=-8.82712,[224885760]=106.611,[224885762]=59.3509,[224885763]=-3.15513,[224885765]=8.14226,[224885808]=80.8071,[224886144]=6.25346,[224886149]=8.1087,[224944517]=2.6687,[224944896]=3.45033,[224944900]=2.042,[224945664]=43.1759,[224945666]=81.7375,[224945739]=0.189523,[224946048]=113.432,[224946052]=11.4697,[224946053]=16.1821,[224946077]=31.109,[224947200]=13.2135,[224948736]=16.3519,[224949121]=88.7927,[224949122]=47.3426,[224949123]=12.7447,[224949124]=45.0023,[224949125]=27.8507,[224949195]=28.8605,[224949504]=71.6119,[224949579]=23.2123,[224950272]=97.1088,[224950274]=10.0542,[224950346]=18.6005,[224950347]=85.5335,[224950731]=36.2725,[224953803]=70.7901,[224954885]=36.1606,[224957952]=-5.10237,[224957955]=57.3319,[224957981]=0.626639,[224958336]=-12.7165,[224958338]=-7.84051,[224958339]=-66.0513,[224958341]=-3.25027,[224958363]=0.461389,[224958720]=-6.1793,[224958723]=-55.3119,[224958724]=-38.3042,[224958744]=4.25765,[224958771]=14.874,[224958794]=5.15059,[224958795]=-18.478,[224959104]=8.02581,[224959109]=-30.0297,[224959488]=-0.457343,[224959492]=-58.5938,[224959493]=-129.848,[224959512]=1.99509,[224959538]=-25.5941,[224959539]=-15.7188,[224959872]=13.3109,[224959874]=3.51427,[224959875]=37.4351,[224959898]=2.76721,[224959899]=21.7836,[224959923]=2.68152,[224959946]=15.641,[224959947]=-151.573,[224960642]=-1.87405,[224961024]=5.13359,[224961029]=3.71134,[224962560]=5.80022,[224962564]=-30.3022,[224962565]=-3.3968,[224962589]=10.7575,[224962611]=-2.21636,[224962635]=-37.3515,[224962944]=0.862541,[224962945]=39.0047,[224962947]=5.7835,[224962948]=24.4803,[224962969]=-10.3732,[224962972]=46.4677,[224962973]=3.51258,[224962992]=-34.3375,[224962993]=25.1865,[224962995]=3.34026,[224963018]=13.2986,[224963019]=16.9322,[224963020]=-0.772071,[224963328]=22.8731,[224963329]=0.27308,[224963330]=8.78946,[224963332]=35.8638,[224963333]=6.73695,[224963352]=18.8184,[224963354]=36.4215,[224963355]=-0.0333142,[224963376]=6.31354,[224963377]=28.1038,[224963380]=0.87419,[224963403]=-7.71982,[224963404]=14.7012,[224963712]=0.452838,[224963713]=25.3512,[224963714]=15.0519,[224963716]=7.18402,[224963741]=-68.0162,[224964096]=90.1796,[224964097]=-45.4809,[224964098]=14.0542,[224964099]=2.1537,[224964120]=57.8993,[224964121]=16.5918,[224964122]=-50.6364,[224964123]=-29.7756,[224964125]=1.39709,[224964144]=-5.42674,[224964145]=-7.713,[224964147]=-10.0459,[224964148]=-18.2316,[224964149]=-7.3783,[224964171]=26.5241,[224964172]=20.3401,[224964480]=22.7135,[224964481]=-9.03475,[224964482]=7.3239,[224964483]=-8.13364,[224964484]=20.6779,[224964485]=19.7224,[224964505]=23.6052,[224964508]=4.44015,[224964509]=0.807414,[224964528]=3.09382,[224964529]=8.21488,[224964554]=46.4731,[224964555]=-102.078,[224964556]=6.09465,[224964864]=1.66325,[224965248]=-55.4837,[224965249]=14.2249,[224965272]=-14.3655,[224965296]=12.0853,[224965299]=-15.5942,[224965633]=11.2898,[224965637]=-8.54349,[224965656]=-23.8448,[224965658]=-9.40882,[224965661]=27.8604,[224965707]=-10.9986,[224965708]=1.84274,[224967168]=-40.8757,[224967173]=32.559,[224967192]=-102.359,[224967193]=7.07335,[224967553]=3.45369,[224967555]=-17.6437,[224967556]=-10.3666,[224967576]=21.982,[224967581]=-14.7381,[224967600]=7.29098,[224967605]=13.3316,[224967627]=-0.231653,[224967628]=6.62963,[224967936]=35.2533,[224967937]=7.70084,[224967939]=-21.0145,[224967940]=14.2262,[224967960]=-55.2807,[224967963]=7.61634,[224967965]=33.6362,[224967984]=18.5611,[224968010]=25.8809,[224968320]=2.54881,[224968321]=4.32962,[224968324]=-44.0253,[224968345]=13.7581,[224968704]=-0.523171,[224968705]=-5.24977,[224968706]=-30.2737,[224968707]=-20.6104,[224968708]=0.320475,[224968728]=-33.2192,[224968729]=0.273947,[224968730]=-4.79923,[224968732]=7.13798,[224968752]=-3.28733,[224968753]=8.3153,[224968757]=-9.19816,[224968778]=0.49599,[224968779]=-31.5032,[224969088]=0.179492,[224969089]=-21.9172,[224969090]=-15.7225,[224969091]=20.1672,[224969092]=-25.0491,[224969093]=-8.71092,[224969113]=-26.7363,[224969136]=-20.6328,[224969137]=11.3659,[224969139]=-20.5394,[224969141]=-12.5806,[224969162]=-6.167,[224969163]=0.0103167,[224969164]=-17.0296,[224969858]=57.12,[224969861]=4.43186,[224969931]=2.31051,[224970240]=21.3982,[224986056]=1.81606,[224986824]=-114.664,[224987160]=65.0006,[224987520]=28.6485,[224990208]=3.60412,[224990592]=16.5747,[224990596]=20.4314,[224990597]=30.4148,[224990616]=1.55967,[224990617]=-3.85035,[224990640]=40.7455,[224990976]=15.5764,[224991024]=5.91811,[224991744]=32.0083,[224991746]=-2.68536,[224991768]=-17.0075,[224991795]=-44.1819,[224991818]=-0.369779,[224992128]=23.113,[224992133]=5.11845,[224992200]=17.9568,[224993284]=18.6062,[224995200]=22.0194,[224995272]=8.32627,[224995584]=28.7262,[224995608]=16.5869,[224995656]=8.98455,[224995968]=3.65193,[224996354]=-25.0522,[224996355]=1.30455,[224996760]=0.976826,[224996808]=-0.465513,[224996809]=9.93148,[224996810]=22.6756,[225001347]=54.4257,[225004800]=98.3934,[225004801]=40.4929,[225005952]=34.248,[225010564]=0.675064,[225014020]=2.28171,[225014021]=1.89482,[225014067]=1.24784,[225015168]=-16.9892,[225015170]=14.8192,[225015172]=15.075,[225015173]=63.4305,[225015192]=-14.3694,[225015219]=-10.9441,[225015243]=-137.155,[225016320]=40.0605,[225016322]=1.92575,[225018624]=30.5067,[225018626]=-1.7458,[225018627]=21.6102,[225018628]=17.707,[225018629]=89.9159,[225018648]=17.7773,[225018651]=-13.2993,[225018672]=39.5684,[225018699]=11.2705,[225019776]=40.3484,[225019777]=27.5769,[225019778]=17.7156,[225019779]=-68.7525,[225019780]=8.14513,[225019781]=25.0969,[225019800]=0.687863,[225019801]=-58.9319,[225019802]=12.4631,[225019803]=46.9321,[225019805]=2.5097,[225019824]=-87.8122,[225019825]=5.49394,[225019850]=-111.986,[225019851]=12.6313,[225020928]=35.2339,[225020931]=6.63785,[225020932]=4.79856,[225020933]=14.3753,[225020954]=3.86198,[225021003]=-5.79404,[225022848]=20.7925,[225023232]=44.539,[225023233]=25.9773,[225023235]=58.3151,[225023236]=54.2614,[225023237]=48.9829,[225023256]=86.1214,[225023259]=8.75059,[225024000]=-3.13999,[225024384]=-14.2914,[225024385]=16.0422,[225024386]=2.25429,[225024387]=-10.1582,[225024388]=-11.0164,[225024389]=13.1856,[225024408]=6.74923,[225024433]=17.6493,[225024436]=-2.88343,[225024458]=33.5333,[225024459]=-2.77803,[225025539]=17.8053,[225041666]=-706.915,[225042818]=22.1153,[225042840]=19.5149,[225046276]=10.5287,[225046296]=7.31678,[225047424]=62.4987,[225047425]=2.9082,[225048576]=10.1048,[225048580]=15.0734,[225050880]=1.51167,[225050883]=1.98826,[225052032]=20.9345,[225052037]=-1.69607,[225052056]=-1.73852,[225052057]=6.96614,[225055104]=0.139973,[225055106]=4.46182,[225055488]=1.4567,[225055491]=8.05012,[225055515]=7.40692,[225055536]=3.9841,[225055539]=0.0485578,[225055564]=3.42996,[225056258]=75.1337,[225056282]=32.0662,[225056307]=102.767,[225056640]=158.624,[225056643]=19.6002,[225056644]=36.5784,[225056645]=17.3453,[225056664]=99.9741,[225056691]=69.0221,[225056715]=2.46324,[225056716]=53.5362,[225057845]=10.9856,[225059787]=45.8554,[225059788]=6.7007,[225060096]=100.853,[225060101]=28.474,[225060120]=24.712,[225060147]=49.1382,[225060171]=63.8249,[225060864]=92.7773,[225060869]=6.25053,[225060891]=15.5718,[225060915]=80.6047,[225061248]=106.909,[225061249]=101.136,[225061272]=134.161,[225061299]=133.964,[225061323]=132.956,[225061324]=1.58587,[225064011]=81.3862,[225064395]=86.9465,[225065472]=45.7897,[225068544]=-5.18706,[225068549]=-0.240775,[225068928]=14.3404,[225068930]=-7.22486,[225068931]=-16.6136,[225068933]=-53.428,[225068956]=1.38206,[225068976]=-2.38017,[225068979]=-4.02294,[225069003]=1.58996,[225069312]=57.0278,[225069317]=28.6658,[225069336]=1.69267,[225069341]=2.21519,[225069360]=-11.2937,[225069362]=1.6434,[225069363]=-20.5062,[225069364]=1.74257,[225069386]=25.7961,[225069699]=-44.2709,[225070080]=4.16439,[225070082]=-44.8815,[225070083]=-47.104,[225070084]=3.35864,[225070085]=-6.72997,[225070104]=-16.0373,[225070130]=-26.0507,[225070131]=-62.193,[225070154]=39.7086,[225070155]=44.1508,[225070464]=19.0018,[225070466]=-85.8145,[225070467]=28.7339,[225070468]=-27.662,[225070469]=10.01,[225070488]=38.432,[225070492]=14.4797,[225070512]=-87.6316,[225070515]=-25.104,[225070538]=5.92606,[225070539]=5.65288,[225071232]=61.0615,[225071256]=-19.6095,[225071258]=7.82963,[225071616]=-13.2838,[225071667]=6.03768,[225071691]=-17.4343,[225071692]=3.11312,[225073153]=37.6135,[225073154]=74.5819,[225073178]=-23.613,[225073201]=22.2252,[225073227]=-3.97521,[225073536]=40.1847,[225073537]=26.985,[225073539]=22.3101,[225073563]=6.28226,[225073586]=1.72955,[225073587]=19.9542,[225073589]=5.01139,[225073610]=36.4481,[225073611]=2.2025,[225073612]=-17.6955,[225073920]=47.118,[225073921]=31.5553,[225073946]=0.0301942,[225073969]=33.0122,[225073971]=33.4644,[225073994]=8.77981,[225073995]=11.4136,[225073996]=38.4329,[225074304]=40.5714,[225074305]=-28.736,[225074306]=-19.1178,[225074307]=45.8584,[225074309]=-2.28805,[225074329]=70.9705,[225074352]=20.8629,[225074355]=45.8846,[225074380]=-52.5197,[225074688]=25.8797,[225074689]=20.1951,[225074691]=-1.34063,[225074692]=0.740385,[225074693]=62.3013,[225074712]=19.6893,[225074713]=-0.495709,[225074714]=-6.46729,[225074717]=0.719335,[225074736]=-21.8443,[225074737]=0.495359,[225074738]=29.2645,[225074739]=-32.4919,[225074762]=33.8625,[225074763]=11.2885,[225074764]=3.9064,[225075072]=32.3223,[225075073]=43.9165,[225075074]=-17.9559,[225075075]=9.98943,[225075076]=57.7506,[225075077]=37.9976,[225075096]=35.392,[225075097]=6.98222,[225075098]=9.82593,[225075099]=9.83527,[225075100]=-11.3101,[225075120]=-6.01381,[225075121]=14.3399,[225075122]=0.164369,[225075123]=42.088,[225075124]=1.48284,[225075125]=-14.7785,[225075146]=-9.92344,[225075147]=-28.6715,[225075148]=-5.27729,[225075456]=-58.2617,[225075840]=32.3439,[225075864]=19.6617,[225075891]=64.2786,[225075915]=7.41291,[225076224]=0.485484,[225076248]=18.5803,[225076299]=13.5963,[225077760]=-58.2578,[225077765]=6.68071,[225077784]=-13.6913,[225077785]=19.7854,[225077787]=-49.7505,[225077809]=1.92074,[225077811]=-13.4822,[225078144]=-14.9499,[225078145]=126.883,[225078146]=8.657,[225078148]=93.8185,[225078149]=1.13665,[225078169]=6.37613,[225078170]=3.78761,[225078173]=-0.906984,[225078193]=32.2344,[225078195]=-61.9631,[225078196]=-7.56218,[225078218]=-30.5993,[225078219]=38.294,[225078528]=33.3739,[225078529]=42.5724,[225078530]=-8.04564,[225078532]=-6.37474,[225078552]=50.3261,[225078553]=19.3442,[225078554]=33.4327,[225078576]=36.4154,[225078581]=-8.26126,[225078604]=19.6697,[225078912]=-0.499971,[225078913]=-9.09258,[225078914]=-67.2221,[225078917]=-9.94192,[225078937]=-24.8718,[225078940]=-20.6434,[225078961]=-0.89694,[225078962]=-0.731804,[225078963]=7.70376,[225078986]=-27.9244,[225078987]=-9.84447,[225079296]=7.66366,[225079297]=-14.7497,[225079298]=-12.3946,[225079299]=-7.33253,[225079300]=-25.4428,[225079301]=4.08481,[225079320]=32.9841,[225079321]=-16.9837,[225079344]=3.04638,[225079345]=-17.5263,[225079346]=12.2714,[225079347]=6.17503,[225079348]=10.2333,[225079349]=19.6543,[225079370]=-2.45545,[225079371]=-32.318,[225079372]=-24.7361,[225079680]=-27.0239,[225079681]=13.1824,[225079682]=-18.214,[225079683]=6.80146,[225079684]=11.4302,[225079685]=15.8229,[225079705]=10.8414,[225079706]=83.1693,[225079728]=-17.8494,[225079731]=-9.40822,[225079732]=-14.7889,[225079733]=27.7079,[225079754]=6.52217,[225079755]=-31.5664,[225079756]=15.5833,[225080449]=11.193,[225080472]=31.567,[225080883]=25.1063,[225080906]=1.84548,[225080907]=-9.39659,[225096192]=-44.7098,[225096652]=-34.0602,[225097418]=12.2195,[225097728]=41.13,[225101184]=48.0371,[225101568]=197.603,[225101592]=132.881,[225101952]=-8.57933,[225102336]=39.4643,[225102408]=38.274,[225102410]=12.3815,[225102411]=10.2437,[225102720]=36.5961,[225102770]=62.2024,[225102792]=12.5812,[225103488]=8.20152,[225103512]=38.4269,[225103896]=33.4445,[225105792]=79.2786,[225105864]=5.46951,[225106181]=15.0359,[225106560]=-28.1866,[225106563]=1.78394,[225106946]=37.068,[225106968]=50.2258,[225106971]=1.34252,[225107017]=-44.9878,[225107019]=28.2166,[225107328]=21.9325,[225107376]=20.5041,[225111936]=88.0572,[225111938]=59.7991,[225111960]=19.8297,[225116544]=97.963,[225116619]=4.37142,[225116620]=9.70485,[225120024]=91.4028,[225120075]=101.659,[225124608]=57.4654,[225124611]=-21.9374,[225124612]=20.0634,[225125760]=59.3237,[225125786]=-68.6684,[225126912]=30.0083,[225126963]=4.44716,[225129216]=65.1566,[225129220]=7.45815,[225129240]=13.1514,[225129264]=-19.1265,[225129265]=4.25344,[225129267]=-25.1114,[225129291]=13.3428,[225129292]=3.28591,[225130368]=48.1687,[225130369]=-65.559,[225130392]=20.8003,[225130396]=13.8284,[225130416]=-13.879,[225130418]=-2.58931,[225130419]=19.6168,[225130420]=18.2486,[225130442]=29.9741,[225130443]=5.94895,[225130444]=-9.41364,[225131521]=99.0313,[225131571]=4.75492,[225133825]=56.547,[225133827]=23.6341,[225133872]=13.9329,[225133876]=82.7287,[225133899]=25.1987,[225134976]=-10.8434,[225134977]=11.0978,[225134978]=-42.796,[225134979]=4.22611,[225135000]=-7.13475,[225135024]=14.0484,[225135025]=10.5934,[225135027]=29.5913,[225135028]=-4.67144,[225135029]=13.7647,[225135050]=19.7888,[225135051]=19.1835,[225135052]=-2.17217,[225136128]=-13.7787,[225136177]=-26.9578,[225136178]=-23.2478,[225153408]=102.312,[225153457]=35.2612,[225158018]=-11.5064,[225158019]=6.84545,[225162624]=0.587031,[225166466]=40.7505,[225166848]=118.926,[225166850]=47.2145,[225168384]=78.4995,[225169920]=20.055,[225169924]=7.50509,[225169994]=22.4808,[225170304]=121.753,[225170309]=14.4043,[225170355]=18.0996,[225171457]=101.19,[225171844]=20.0581,[225172608]=129.339,[225176064]=109.878,[225176453]=96.7375,[225179140]=11.842,[225179141]=2.63241,[225179520]=-6.96111,[225179522]=-5.19517,[225179523]=-51.8469,[225179525]=24.5179,[225180292]=4.18735,[225180672]=9.41808,[225180675]=14.1141,[225180746]=-17.5276,[225181130]=56.717,[225181824]=57.5595,[225181826]=80.3691,[225181829]=54.6024,[225181875]=9.02247,[225181900]=19.9052,[225183744]=-14.0121,[225183745]=-15.3446,[225183746]=-9.94422,[225183795]=-42.9981,[225183818]=12.3388,[225183819]=20.3113,[225183820]=17.0989,[225184129]=24.0242,[225184130]=3.1021,[225184131]=7.82726,[225184132]=18.8985,[225184155]=33.0697,[225184179]=-1.19224,[225184202]=-4.06014,[225184203]=26.1398,[225184204]=43.9948,[225184515]=-4.36388,[225184517]=65.6885,[225184563]=17.1276,[225184586]=-11.3704,[225184587]=18.7435,[225184588]=18.9629,[225184896]=26.8516,[225184899]=35.154,[225184900]=-59.134,[225184921]=12.5524,[225184944]=-51.0036,[225184945]=-28.8022,[225184970]=54.7386,[225184971]=-109.781,[225184972]=-11.2986,[225185280]=17.5305,[225185282]=4.0939,[225185283]=-6.38452,[225185284]=-35.6843,[225185285]=11.66,[225185304]=20.1649,[225185305]=16.6851,[225185306]=25.5089,[225185328]=-141.73,[225185354]=0.241124,[225185355]=44.8712,[225185356]=-30.397,[225185664]=-12.1088,[225185665]=17.9542,[225185667]=-24.8147,[225185668]=11.0992,[225185669]=13.4289,[225185689]=37.4725,[225185738]=49.2747,[225185740]=-14.3958,[225186049]=-72.1955,[225186123]=-79.2145,[225186432]=-16.27,[225186434]=30.9274,[225186436]=-54.9494,[225186483]=-44.3406,[225186818]=25.3121,[225188352]=4.05393,[225188353]=1.61245,[225188354]=-0.386719,[225188355]=4.02487,[225188356]=-3.29462,[225188357]=20.8583,[225188400]=-19.2469,[225188426]=-21.341,[225188427]=24.6514,[225188428]=-4.82518,[225188737]=25.9762,[225188739]=32.3519,[225188761]=14.2884,[225188787]=19.1646,[225188810]=-3.96155,[225188811]=0.832081,[225188812]=15.8768,[225189121]=-23.5579,[225189122]=-4.40563,[225189124]=-3.95028,[225189144]=-16.9522,[225189195]=52.5107,[225189196]=54.7335,[225189505]=6.45081,[225189506]=-3.1444,[225189507]=18.2313,[225189528]=3.46983,[225189552]=-0.647209,[225189553]=16.2998,[225189578]=-6.84897,[225189579]=-37.3528,[225189888]=-5.9176,[225189889]=-7.16855,[225189890]=-9.67122,[225189891]=-12.1804,[225189893]=-11.3202,[225189912]=11.5554,[225189914]=-3.99837,[225189916]=7.4218,[225189936]=21.3454,[225189939]=10.4234,[225189962]=-38.8413,[225189963]=-9.38472,[225189964]=-5.05412,[225190272]=11.055,[225190346]=19.8402,[225190348]=14.0901,[225207987]=9.81119,[225208320]=25.6937,[225208321]=-46.6417,[225208322]=-45.1859,[225208344]=23.7526,[225208706]=20.0467,[225208752]=3.32642,[225208776]=41.3088,[225209472]=3.10259,[225209904]=7.06554,[225211392]=10.2577,[225211776]=-10.6343,[225211780]=8.18881,[225211800]=11.0595,[225211848]=38.7718,[225212160]=39.0888,[225212546]=-24.7192,[225212620]=3.04645,[225212928]=2.2884,[225212976]=30.1468,[225213001]=-14.8234,[225213002]=27.7432,[225213005]=31.3336,[225213384]=-41.3108,[225213386]=-29.0569,[225213696]=2.8323,[225214080]=83.6914,[225214081]=10.6305,[225214157]=22.5969,[225216385]=8.98467,[225216387]=-2.04269,[225216389]=6.98742,[225216432]=3.60146,[225216840]=0.236352,[225217156]=1.43489,[225217176]=-10.1171,[225217224]=24.8381,[225217536]=-3.33426,[225217537]=-9.03971,[225217565]=-2.66648,[225217608]=7.13314,[225239808]=-13.7798,[225239809]=17.0741,[225239813]=9.26238,[225239832]=23.388,[225240961]=-5.31569,[225240963]=12.1158,[225240985]=19.2417,[225242112]=-2.57591,[225242113]=-3.39997,[225242114]=6.26353,[225242115]=-4.48425,[225245568]=-0.0557275,[225245571]=-4.06278,[225245620]=1.86428,[225264005]=79.4919,[225272064]=11.5347,[225277442]=89.5595,[225277515]=27.4988,[225277824]=111.649,[225280512]=20.0641,[225280514]=23.8932,[225280516]=19.0497,[225280896]=22.4808,[225280897]=65.1761,[225280899]=16.4863,[225280900]=16.0349,[225280901]=30.5944,[225281280]=120.425,[225282048]=169.883,[225282122]=29.6847,[225282432]=53.9822,[225282433]=31.9771,[225285888]=80.6892,[225289728]=65.0899,[225289779]=-86.4643,[225290116]=59.5589,[225290139]=-9.03471,[225290187]=16.8697,[225290496]=-5.60365,[225290499]=17.0411,[225290501]=9.01109,[225290880]=56.7514,[225291264]=7.9441,[225291268]=-248.48,[225291269]=31.7502,[225291288]=16.7127,[225291314]=29.6679,[225291315]=-0.832011,[225291339]=-51.1189,[225291648]=8.0951,[225291651]=-47.5783,[225291652]=17.9592,[225291653]=17.577,[225291674]=28.099,[225291699]=6.85678,[225291724]=5.86739,[225292824]=-99.3773,[225292875]=9.7467,[225294337]=20.4395,[225294338]=10.6054,[225294339]=21.1209,[225294360]=-33.7532,[225294361]=4.4085,[225294387]=75.7067,[225294720]=39.2012,[225294721]=-54.5411,[225294723]=5.20294,[225294724]=9.48351,[225294725]=34.7553,[225294744]=48.9331,[225294747]=-23.274,[225294748]=0.572792,[225294749]=30.5469,[225294768]=22.3739,[225294772]=45.0782,[225294794]=18.4759,[225294795]=23.3293,[225294796]=18.4576,[225295104]=28.6384,[225295106]=3.90118,[225295108]=54.0961,[225295128]=76.9231,[225295129]=1.80287,[225295133]=22.2203,[225295152]=-8.30465,[225295157]=-0.620123,[225295178]=10.2508,[225295179]=-13.6943,[225295180]=-30.8525,[225295491]=6.70958,[225295492]=20.8171,[225295515]=1.59894,[225295516]=1.32516,[225295540]=6.82629,[225295541]=5.18664,[225295872]=-12.4758,[225295874]=0.483828,[225295875]=-27.1268,[225295877]=15.285,[225295897]=29.2835,[225295900]=-24.9353,[225295920]=7.68616,[225295921]=-15.5794,[225295922]=-6.32694,[225295924]=9.21653,[225295946]=-1.47411,[225295947]=-6.71411,[225296256]=-3.14863,[225296257]=9.41979,[225296258]=-17.2401,[225296259]=-53.8451,[225296260]=20.929,[225296261]=28.7875,[225296280]=-2.62315,[225296283]=-28.3484,[225296285]=0.216659,[225296304]=-32.6658,[225296305]=-11.6307,[225296309]=3.83422,[225296330]=-26.6593,[225296331]=-45.3403,[225296332]=-30.02,[225296668]=2.18435,[225296691]=8.83018,[225297025]=7.36185,[225297075]=4.3005,[225297410]=14.166,[225297411]=-7.34729,[225297412]=25.5152,[225297482]=1.01778,[225297483]=1.92532,[225298945]=1.24052,[225298968]=-27.3899,[225298969]=-0.94387,[225298995]=43.392,[225298997]=8.95029,[225299328]=26.6598,[225299329]=-12.5654,[225299332]=15.3778,[225299333]=-25.3839,[225299352]=22.7326,[225299378]=3.91462,[225299402]=1.72859,[225299403]=16.2785,[225299404]=-17.6147,[225299712]=13.681,[225299713]=32.7339,[225299714]=1.58075,[225299716]=14.7112,[225299717]=17.9149,[225299737]=15.122,[225299738]=76.6861,[225299739]=-10.4954,[225299762]=26.13,[225299764]=1.64281,[225300096]=-9.85564,[225300097]=12.592,[225300099]=-64.1993,[225300120]=15.1115,[225300124]=-57.796,[225300144]=4.7937,[225300147]=-0.813899,[225300480]=0.587728,[225300481]=-13.7926,[225300482]=-5.08546,[225300483]=2.09555,[225300484]=0.389055,[225300485]=-1.77655,[225300504]=5.66043,[225300506]=-12.4092,[225300509]=4.41068,[225300528]=-7.81356,[225300529]=-12.8131,[225300533]=-29.4412,[225300554]=-110.873,[225300555]=4.75716,[225300556]=-11.292,[225300864]=7.38455,[225300865]=9.25583,[225300866]=-11.6703,[225300867]=-16.1068,[225300868]=6.27273,[225300869]=-17.2343,[225300888]=14.5136,[225300889]=-28.2128,[225300891]=6.76151,[225300912]=-17.9136,[225300913]=11.0069,[225300915]=-3.74695,[225300938]=24.5917,[225300939]=10.1091,[225300940]=-3.59115,[225301249]=0.0258764,[225301633]=24.561,[225301635]=-0.0762075,[225301656]=-3.34982,[225301706]=11.0495,[225302016]=17.9528,[225302065]=0.140777,[225302067]=-20.4468,[225302091]=-13.7698,[225318984]=26.7213,[225320115]=3.37987,[225320448]=1.97027,[225322369]=42.0012,[225322753]=24.3298,[225322800]=19.8936,[225322824]=-0.923768,[225323524]=-13.5426,[225323592]=31.3801,[225323904]=-13.1349,[225323908]=0.742076,[225323928]=-35.4729,[225323929]=18.0207,[225323930]=-9.2894,[225323955]=-13.5316,[225323976]=63.4584,[225325080]=-0.217142,[225326593]=4.936,[225326597]=2.51945,[225326616]=5.97176,[225327360]=3.90878,[225327433]=17.1702,[225327436]=1.98111,[225328129]=10.8593,[225328131]=0.112264,[225328152]=0.406804,[225328176]=0.67797,[225328512]=-0.0626593,[225328515]=-0.343518,[225328540]=-0.325283,[225328584]=33.3035,[225331972]=75.1718,[225334272]=2.53949,[225341184]=10.9072,[225345792]=8.67487,[225345794]=33.7172,[225345795]=132.888,[225345796]=32.3604,[225345797]=29.4742,[225345816]=98.1934,[225346944]=-0.341837,[225346947]=32.7158,[225346948]=43.7526,[225346971]=14.9313,[225348098]=25.0958,[225350016]=65.0607,[225350400]=82.2568,[225350401]=37.4582,[225350402]=-81.1004,[225350403]=63.9801,[225350405]=115.038,[225350424]=30.238,[225350429]=39.8926,[225350451]=-0.084831,[225351552]=35.5084,[225351553]=11.4252,[225351554]=-5.59625,[225351555]=3.35555,[225351556]=-4.96636,[225351557]=1.29984,[225351576]=28.0142,[225351577]=-6.0484,[225351580]=3.70154,[225351603]=26.764,[225351604]=9.65839,[225351626]=4.76205,[225352704]=28.9608,[225352728]=2.05662,[225352731]=-9.45732,[225355008]=-36.3915,[225355009]=25.5359,[225355010]=-24.6019,[225355011]=-52.0225,[225355012]=15.9253,[225355013]=29.0749,[225355776]=12.2859,[225356160]=20.5795,[225356161]=-25.0955,[225356162]=3.72103,[225356163]=11.4892,[225356164]=4.0594,[225356165]=-27.1226,[225356184]=-43.8452,[225356185]=33.8696,[225356188]=0.469241,[225356208]=10.4923,[225356209]=-19.9107,[225356210]=-78.5868,[225357312]=0.0643229,[225357314]=-33.832,[225357363]=0.00505206,[225375744]=2.59876,[225378048]=125.84,[225379200]=-11.1194,[225379202]=3.68584,[225379204]=-6.59874,[225380355]=4.52549,[225382659]=8.9921,[225383810]=0.200308,[225383832]=-0.271706,[225386880]=8.94728,[225386904]=95.2255,[225387264]=6.81223,[225387266]=31.2795,[225387269]=9.27771,[225387315]=4.66069,[225388032]=137.275,[225388416]=141.111,[225388440]=41.8477,[225388467]=154.557,[225388491]=54.5832,[225391104]=25.6586,[225391488]=100.158,[225391493]=88.9233,[225391514]=92.2664,[225391563]=20.5791,[225391872]=88.7768,[225391873]=101.725,[225391896]=118.552,[225391923]=145.941,[225391947]=52.6997,[225392261]=70.4787,[225392280]=94.5648,[225392640]=206.731,[225392664]=29.8338,[225392667]=43.083,[225392691]=107.914,[225393024]=83.9692,[225393028]=37.0328,[225393029]=185.729,[225393048]=134.67,[225393050]=38.95,[225393052]=47.7233,[225393073]=56.8208,[225393075]=163.574,[225393099]=133.421,[225394176]=111.268,[225394177]=27.1168,[225394250]=29.8464,[225395712]=58.0787,[225396096]=66.9813,[225396147]=79.0052,[225396480]=93.5548,[225400322]=-64.8476,[225400706]=-6.28017,[225400707]=-30.2385,[225400708]=-25.942,[225400752]=8.43634,[225400756]=121.753,[225400778]=56.4323,[225400779]=6.29056,[225400780]=-7.66706,[225401112]=15.5987,[225401163]=18.8646,[225401523]=-32.9094,[225401546]=-55.3672,[225401856]=4.73092,[225401859]=-37.9305,[225401861]=-3.138,[225401880]=-17.9597,[225401882]=-12.0286,[225401884]=-118.227,[225401909]=-76.4887,[225401930]=8.64414,[225401931]=-90.6884,[225401932]=-88.3265,[225402240]=19.1012,[225402242]=31.8113,[225402245]=50.9914,[225402264]=33.0042,[225402269]=8.75679,[225402288]=81.1837,[225402293]=47.4771,[225402314]=116.659,[225402316]=10.2824,[225402698]=6.43107,[225403008]=39.6706,[225403416]=17.8626,[225403467]=10.4427,[225404928]=29.6585,[225404929]=55.6239,[225404930]=-29.1081,[225404954]=-0.469481,[225405003]=35.169,[225405312]=65.1721,[225405316]=0.81189,[225405317]=-13.9103,[225405336]=52.6441,[225405338]=1.41203,[225405360]=-11.4136,[225405363]=-36.3776,[225405365]=20.1287,[225405386]=25.9167,[225405387]=-7.12182,[225405388]=30.9539,[225405696]=38.1886,[225405697]=55.8754,[225405699]=10.4818,[225405700]=57.5141,[225405720]=40.1445,[225405745]=97.7031,[225405747]=23.6456,[225405748]=9.50011,[225405771]=57.9735,[225405772]=53.7513,[225406081]=32.1549,[225406083]=3.27311,[225406084]=-63.5692,[225406085]=10.7264,[225406105]=26.9798,[225406106]=-0.585461,[225406130]=16.9709,[225406154]=-84.9688,[225406156]=-13.9524,[225406465]=9.26022,[225406466]=93.6654,[225406467]=3.13987,[225406468]=78.1879,[225406469]=40.9532,[225406488]=5.21892,[225406489]=44.382,[225406490]=-79.0568,[225406512]=15.2774,[225406513]=23.7368,[225406517]=49.7127,[225406538]=24.7791,[225406539]=-12.0143,[225406848]=28.0693,[225406849]=25.0763,[225406850]=-40.4621,[225406851]=1.85579,[225406852]=4.07041,[225406853]=62.2049,[225406872]=56.6823,[225406875]=-2.17361,[225406876]=17.5564,[225406877]=17.3291,[225406899]=16.9893,[225406900]=-30.973,[225406901]=75.6594,[225406922]=50.0358,[225406923]=-67.2493,[225406924]=27.379,[225407236]=10.3041,[225407256]=-1.94798,[225407280]=-1.54404,[225407618]=67.5757,[225407643]=1.25561,[225407691]=19.6433,[225408000]=28.0152,[225409537]=9.20219,[225409539]=-28.291,[225409540]=-2.00178,[225409541]=-25.0963,[225409560]=20.9136,[225409587]=-8.13755,[225409611]=1.52634,[225409920]=32.1906,[225409921]=-30.215,[225409923]=10.9786,[225409925]=7.52864,[225409945]=14.6792,[225409968]=-33.6442,[225409971]=22.9985,[225409994]=-4.23501,[225409995]=1.43289,[225409996]=5.08098,[225410304]=55.1935,[225410305]=38.3181,[225410308]=0.401016,[225410329]=20.9396,[225410330]=38.8614,[225410331]=2.33559,[225410356]=6.34232,[225410357]=44.7759,[225410378]=-39.9569,[225410379]=-6.14223,[225410380]=18.1231,[225410688]=3.47191,[225410692]=-38.0369,[225410713]=-1.71015,[225410737]=-21.7884,[225410762]=-4.94011,[225410764]=-2.16468,[225411072]=3.43882,[225411073]=-12.7444,[225411074]=-19.4454,[225411075]=-0.536718,[225411076]=-23.5398,[225411077]=-11.5379,[225411096]=4.49955,[225411097]=-3.11226,[225411123]=3.79801,[225411125]=1.0407,[225411146]=7.79658,[225411147]=-11.7225,[225411148]=-46.1686,[225411456]=29.8237,[225411457]=18.7632,[225411460]=0.0602598,[225411461]=2.90922,[225411480]=6.84256,[225411504]=41.9546,[225411505]=15.2057,[225411507]=8.31776,[225411508]=18.1351,[225411509]=16.9279,[225411530]=17.3087,[225411531]=-21.1091,[225411532]=-10.5861,[225412224]=-23.6574,[225412683]=0.328506,[225429504]=-20.7945,[225429576]=10.0882,[225432960]=77.7818,[225433344]=137.538,[225433368]=23.1932,[225433392]=133.92,[225434112]=57.3521,[225434136]=81.0567,[225434160]=-17.7461,[225434189]=19.4197,[225434496]=83.7,[225434520]=42.3292,[225434547]=12.0278,[225435268]=4.51185,[225435336]=21.9079,[225437640]=23.3025,[225437952]=79.4208,[225438720]=-44.4611,[225438749]=1.72286,[225438792]=39.6103,[225439104]=14.5879,[225439105]=3.22119,[225439107]=-0.359761,[225439108]=-4.45206,[225439133]=8.64858,[225439176]=8.10713,[225439877]=-4.57434,[225443715]=5.20392,[225443717]=6.7214,[225444864]=4.67068,[225444869]=8.92959,[225447172]=16.156,[225448323]=24.5708,[225448345]=31.3304,[225448369]=40.0629,[225451776]=30.0218,[225451780]=5.32434,[225456388]=20.4049,[225456792]=-5.13546,[225457536]=-39.2109,[225457541]=-6.6986,[225460992]=100.212,[225460995]=-3.05879,[225460997]=122.289,[225461016]=38.5844,[225461043]=16.4376,[225461067]=-6.46208,[225461068]=18.0268,[225462144]=16.0474,[225462145]=-11.9208,[225462147]=-10.5945,[225462148]=10.5185,[225462149]=10.8753,[225462168]=20.5418,[225462195]=-0.75306,[225462197]=22.9241,[225462218]=-44.2775,[225462219]=31.022,[225462220]=10.9829,[225463299]=1.09831,[225463371]=12.2963,[225465600]=43.0049,[225465601]=20.3361,[225465603]=-2.42062,[225465624]=70.0489,[225465625]=8.3933,[225465648]=-31.8843,[225465649]=-8.80694,[225465650]=-22.6731,[225465651]=-88.6709,[225465652]=-92.2292,[225465653]=-13.7906,[225465674]=-22.3363,[225465675]=20.3356,[225466371]=35.9487,[225466752]=13.6633,[225466753]=-5.53793,[225466754]=-16.2078,[225466755]=8.58896,[225466756]=8.10527,[225466757]=8.92337,[225466776]=6.76458,[225466778]=-5.01026,[225466800]=-28.5997,[225466801]=-19.5091,[225466802]=18.9365,[225466803]=-7.23007,[225466804]=-1.00548,[225466805]=8.14039,[225466826]=17.1846,[225466827]=13.664,[225466828]=18.579,[225467904]=4.29063,[225467929]=-2.43803,[225484104]=-9.94309,[225488645]=18.0464,[225488688]=-3.63037,[225488693]=2.25894,[225489797]=22.9043,[225492866]=12.4141,[225497088]=46.9751,[225497093]=41.9621,[225497472]=25.874,[225497476]=9.33928,[225497477]=8.02772,[225497907]=1.11235,[225498243]=48.678,[225498315]=22.9627,[225498627]=77.6703,[225498653]=14.4917,[225499013]=113.8,[225501696]=88.1246,[225501699]=40.0555,[225502080]=61.5127,[225502083]=15.2953,[225502085]=14.6323,[225503232]=103.263,[225503233]=34.527,[225503616]=23.8108,[225503618]=60.5231,[225503620]=6.66716,[225503621]=42.6413,[225504384]=105.131,[225506688]=68.2682,[225510915]=-50.2493,[225510916]=4.9679,[225511296]=9.87339,[225511322]=15.2327,[225511370]=-7.28063,[225511371]=6.20484,[225511372]=-1.31035,[225511680]=6.0812,[225511683]=-8.79126,[225511684]=-17.3024,[225511704]=-1.55254,[225511756]=-5.4361,[225512069]=36.2257,[225512448]=-12.4198,[225512450]=-8.41197,[225512451]=9.73055,[225512453]=23.2737,[225512499]=12.5355,[225512522]=11.1457,[225512523]=1.41544,[225512834]=59.0041,[225512860]=19.5804,[225513600]=-3.94812,[225513676]=3.63531,[225513984]=5.25333,[225515521]=0.157124,[225515523]=2.70548,[225515594]=7.3186,[225515595]=-38.3596,[225515596]=-21.5623,[225515904]=59.7378,[225515905]=24.68,[225515907]=41.859,[225515908]=55.7187,[225515909]=2.43666,[225515929]=5.4102,[225515933]=30.4028,[225515957]=2.01875,[225515978]=10.8433,[225515979]=-45.6538,[225515980]=23.6925,[225516288]=90.6045,[225516312]=47.3118,[225516339]=1.98028,[225516362]=17.6553,[225516363]=-1.2385,[225516672]=22.2134,[225516673]=-17.2517,[225516677]=8.18,[225516696]=-6.853,[225516697]=-50.2086,[225516701]=-3.8495,[225516720]=-59.5607,[225516721]=10.1416,[225516746]=-2.49476,[225516747]=-62.3448,[225517056]=21.4616,[225517057]=-5.3039,[225517058]=38.5661,[225517059]=19.8318,[225517060]=-13.5084,[225517061]=0.955088,[225517080]=24.1986,[225517108]=-55.7197,[225517109]=33.9398,[225517130]=38.6118,[225517131]=-4.25346,[225517442]=-7.52926,[225517445]=18.3704,[225517464]=13.7577,[225517465]=-6.8048,[225517516]=21.2373,[225517848]=3.77029,[225517899]=-107.476,[225518213]=20.1827,[225518282]=36.4527,[225518284]=9.19384,[225518592]=16.9483,[225518594]=26.7711,[225520128]=24.17,[225520129]=12.9601,[225520131]=-5.19552,[225520133]=42.332,[225520177]=9.95265,[225520179]=30.1603,[225520202]=-24.8296,[225520203]=-81.3004,[225520204]=6.75418,[225520512]=18.9662,[225520514]=36.7857,[225520516]=15.6062,[225520538]=7.64412,[225520588]=13.379,[225520896]=46.6307,[225520920]=8.34831,[225520971]=35.6992,[225520972]=8.88798,[225521280]=-26.4027,[225521281]=8.79859,[225521284]=-15.0896,[225521285]=-10.3542,[225521331]=-25.9219,[225521354]=3.24807,[225521355]=-2.34432,[225521356]=-20.7031,[225521664]=2.02945,[225521665]=24.1954,[225521666]=-11.4326,[225521667]=8.83698,[225521668]=-24.3356,[225521669]=16.1494,[225521712]=6.73413,[225521715]=13.7812,[225521716]=0.19897,[225521738]=-42.7978,[225521739]=-21.8522,[225521740]=3.20193,[225522048]=-20.4108,[225522049]=9.86124,[225522050]=17.1984,[225522051]=-9.6376,[225522052]=7.72983,[225522053]=-2.05909,[225522096]=1.46074,[225522097]=1.78185,[225522122]=-30.9742,[225522123]=-26.1883,[225522817]=3.11452,[225522845]=1.66618,[225523200]=0.239139,[225523251]=2.18529,[225539354]=-28.9587,[225541248]=3.14398,[225541250]=23.96,[225541252]=3.50882,[225543168]=-34.0911,[225543552]=13.2365,[225543555]=-25.9537,[225543600]=10.7087,[225543936]=36.1612,[225544705]=43.1802,[225544707]=3.22887,[225544728]=11.3565,[225544729]=46.7128,[225544753]=40.5918,[225544776]=-14.9155,[225544777]=40.0773,[225545089]=26.93,[225545859]=2.17256,[225545904]=13.2901,[225545928]=1.65584,[225546240]=29.4755,[225546312]=30.1544,[225547776]=11.3909,[225547777]=14.0493,[225548161]=8.64851,[225548163]=4.25264,[225548164]=22.6247,[225548165]=-3.98231,[225548208]=41.446,[225548928]=5.27156,[225548929]=2.70328,[225548930]=-13.4558,[225549000]=3.51099,[225549312]=21.8795,[225549313]=-4.79988,[225549314]=-1.36313,[225549384]=11.8734,[225549388]=1.35854,[225549696]=5.09311,[225566976]=89.1472,[225566980]=1.14554,[225567000]=79.915,[225567052]=94.6947,[225569280]=4.67894,[225569283]=4.13266,[225571635]=6.01177,[225571970]=23.1235,[225572736]=12.379,[225576192]=34.8957,[225577418]=-20.3942,[225577420]=2.63787,[225595780]=-25.4577,[225595781]=3.90196,[225596928]=4.01605,[225599232]=-20.3572,[225600387]=3.29101,[225603840]=-5.09474,[225609216]=101.028,[225609291]=45.3303,[225609292]=21.3368,[225609600]=116.956,[225612364]=13.1038,[225612676]=30.6474,[225612747]=117.899,[225613056]=16.7648,[225613131]=99.2806,[225613824]=137.633,[225614208]=119.067,[225618432]=22.4945,[225621890]=92.2276,[225621962]=13.842,[225622277]=66.2426,[225622298]=81.6458,[225622347]=27.5372,[225622658]=23.336,[225622680]=-131.807,[225623040]=25.4927,[225623042]=35.2614,[225623064]=-4.00144,[225623091]=9.46141,[225623424]=-76.6939,[225623451]=-62.4357,[225623475]=21.611,[225623499]=24.1246,[225626136]=28.7198,[225626497]=-5.30471,[225626498]=-0.588732,[225626501]=15.1202,[225626520]=4.11351,[225626545]=16.9981,[225626547]=5.02166,[225626571]=25.3759,[225626572]=-27.7485,[225626880]=-13.0592,[225626884]=10.0003,[225626904]=28.6441,[225626931]=11.9547,[225626955]=10.3706,[225626956]=8.82922,[225627266]=7.22558,[225627292]=-9.90122,[225627316]=-42.0471,[225627338]=59.0841,[225627648]=10.92,[225627649]=53.4064,[225627650]=-73.7278,[225627651]=22.974,[225627652]=33.9102,[225627653]=3.90691,[225627672]=-48.1941,[225627673]=-20.9857,[225627674]=-10.5988,[225627697]=16.5532,[225627698]=0.283098,[225627699]=7.21216,[225627722]=12.0633,[225627723]=-19.57,[225627724]=-30.3645,[225628032]=32.0023,[225628057]=31.3463,[225628083]=96.2486,[225628106]=60.7584,[225628107]=-2.80946,[225628108]=13.1503,[225628875]=4.63008,[225629184]=45.4567,[225629259]=3.96991,[225630720]=10.6009,[225630744]=7.21587,[225631104]=-9.03012,[225631108]=-6.00059,[225631152]=-27.5494,[225631491]=19.5969,[225631493]=28.0487,[225631512]=-20.4947,[225631539]=23.5618,[225631563]=13.1763,[225631873]=-55.366,[225632256]=-22.6065,[225632257]=-21.0215,[225632258]=-39.0443,[225632259]=-15.7153,[225632260]=-13.6213,[225632281]=5.86497,[225632305]=3.53624,[225632331]=-7.38168,[225632332]=2.06331,[225632640]=6.16018,[225632641]=-0.919102,[225632642]=-8.72287,[225632643]=-17.8071,[225632644]=-3.00466,[225632664]=-18.8225,[225632665]=-8.38242,[225632691]=-4.80439,[225632692]=-45.658,[225632715]=-6.42531,[225633409]=19.6727,[225649152]=-116.764,[225650739]=47.3762,[225651840]=1.05425,[225654912]=16.4601,[225655297]=-28.2298,[225655320]=17.8973,[225655368]=-29.5976,[225655680]=-88.7976,[225655709]=-67.1257,[225655754]=81.9744,[225656880]=-137.159,[225659905]=10.9574,[225663819]=5.65327,[225664896]=83.164,[225668427]=76.8473,[225669504]=11.7017,[225677569]=60.0964,[225677571]=-11.3406,[225677573]=30.5663,[225677643]=4.41965,[225678720]=-34.5019,[225678721]=-17.3307,[225678723]=-9.45128,[225678725]=62.5227,[225678744]=11.8584,[225678768]=10.4294,[225678794]=-71.8774,[225678795]=15.1855,[225679872]=6.0554,[225682176]=34.9319,[225682177]=17.2463,[225682179]=30.2157,[225682180]=1.03704,[225682181]=45.1089,[225682227]=31.4233,[225682251]=30.325,[225682560]=51.8224,[225683328]=19.9213,[225683329]=24.1943,[225683330]=34.5828,[225683331]=23.1844,[225683332]=-5.59593,[225683333]=12.9181,[225683376]=28.5939,[225683402]=25.1601,[225683403]=21.5269,[225683404]=49.275,[225684480]=21.8785,[225684483]=14.759,[225684504]=25.388,[225684556]=31.0819,[225686400]=20.8572,[225686785]=43.4757,[225686787]=19.0822,[225686788]=14.6102,[225686789]=25.1644,[225686859]=24.1978,[225687552]=20.3021,[225687936]=13.1568,[225687937]=18.2934,[225687938]=8.2724,[225687939]=17.295,[225687940]=22.0369,[225687941]=12.4856,[225687960]=16.5143,[225688012]=18.6675,[225689093]=41.8776,[225709824]=65.8569,[225709825]=8.75749,[225709896]=68.9588,[225710981]=38.5706,[225711000]=18.7354,[225711048]=70.3428,[225714432]=63.1058,[225715585]=29.9535,[225715586]=-30.9086,[225715588]=-0.987356,[225715632]=27.2367,[225719808]=118.339,[225720192]=91.5494,[225723264]=140.267,[225723648]=106.035,[225724416]=177.137,[225724491]=135.748,[225732485]=-9.81383,[225732864]=59.5312,[225733248]=5.02782,[225733632]=-27.1935,[225733635]=-6.46084,[225734018]=-6.05078,[225734021]=-13.9077,[225736709]=29.168,[225737088]=25.9873,[225737089]=57.7988,[225737091]=21.3122,[225737093]=7.74651,[225737139]=9.51238,[225737163]=24.8344,[225737472]=-42.6496,[225737547]=52.1839,[225737856]=19.9726,[225737859]=-58.4597,[225737860]=14.4246,[225737930]=60.6527,[225737931]=58.8626,[225738240]=-15.4344,[225738241]=10.1098,[225738242]=14.9393,[225738243]=10.4584,[225738245]=6.70842,[225738266]=-70.149,[225738268]=11.2776,[225738291]=-52.3226,[225738314]=-35.2309,[225738315]=14.9514,[225738316]=-1.61105,[225738625]=36.0133,[225738629]=6.99192,[225738699]=-115.994,[225738700]=-22.6529,[225739394]=-4.78634,[225739416]=-16.8379,[225741312]=-4.39394,[225741315]=-16.3184,[225741365]=-33.598,[225741700]=12.8241,[225741701]=-39.9696,[225741771]=-18.5167,[225742080]=176.033,[225742131]=6.85388,[225742464]=-20.0389,[225742465]=15.4253,[225742539]=-20.6529,[225742848]=3.26374,[225742849]=-0.567279,[225742851]=0.801448,[225742852]=1.44051,[225742853]=-19.0305,[225742875]=-37.1563,[225742896]=-14.0087,[225742899]=-11.1683,[225742923]=-4.38132,[225742924]=-10.0832,[225743232]=-22.3691,[225743233]=-11.682,[225743234]=-13.5199,[225743235]=-0.224204,[225743236]=-11.2561,[225743237]=11.0337,[225743307]=-9.92002,[225760944]=-87.2548,[225762437]=2.38494,[225764355]=9.33432,[225765888]=-25.6739,[225765960]=42.1298,[225766272]=16.6161,[225766347]=28.1578,[225767448]=-0.140564,[225768984]=30.6303,[225769348]=4.59925,[225769416]=-6.21441,[225769728]=10.9392,[225770112]=21.3559,[225770113]=17.9205,[225770544]=22.312,[225770568]=29.9261,[225774336]=12.3564,[225775488]=100.462,[225778944]=53.5991,[225778948]=19.4928,[225780096]=118.008,[225780099]=59.4975,[225788160]=2.60977,[225788163]=-6.17295,[225789312]=-4.01915,[225789313]=16.9543,[225789336]=36.0742,[225792768]=51.519,[225793536]=22.988,[225793920]=27.6177,[225793922]=-16.3241,[225793924]=59.6037,[225793944]=26.5767,[225795072]=10.3694,[225797377]=47.4535,[225797400]=36.5849,[225798528]=6.80839,[225798529]=31.3437,[225798530]=19.6332,[225798533]=6.62292,[225798553]=6.98414,[225798603]=36.5076,[225798604]=16.7144,[225799680]=4.51775,[225825024]=74.7989,[225825025]=-0.921414,[225826176]=7.82904,[225830016]=43.005,[225830400]=8.74272,[225830403]=27.4406,[225833472]=58.5309,[225833547]=84.1931,[225835008]=51.9424,[225835013]=24.5719,[225836160]=159.309,[225843072]=11.3564,[225843073]=41.6394,[225844225]=11.7098,[225844228]=-45.2225,[225845376]=6.76139,[225845761]=6.80963,[225847297]=0.32325,[225847298]=-10.9861,[225847299]=-16.1256,[225847301]=20.6235,[225847371]=27.7025,[225847680]=10.8947,[225847681]=50.6619,[225847682]=8.41815,[225847705]=-0.679749,[225847731]=-25.2996,[225847754]=2.21832,[225847755]=-30.5942,[225847756]=12.5102,[225848064]=5.66849,[225848140]=-9.21656,[225848448]=-37.544,[225848449]=20.1511,[225848451]=-32.9785,[225848452]=-44.6393,[225848453]=3.47525,[225848472]=-27.9444,[225848522]=19.8143,[225848523]=28.0606,[225848832]=-18.9746,[225848833]=8.22319,[225848836]=-47.727,[225848837]=-20.2916,[225848859]=0.738154,[225848880]=16.5854,[225848883]=-7.16391,[225848907]=102.648,[225849290]=-13.3908,[225849291]=56.97,[225849989]=-27.525,[225850059]=-27.6312,[225851904]=-105.626,[225851905]=-6.51899,[225851909]=-5.42224,[225851978]=1.27762,[225851979]=-16.2381,[225852288]=4.04409,[225852291]=-12.1803,[225852673]=22.2714,[225853056]=3.76783,[225853058]=-27.0098,[225853059]=14.5892,[225853080]=13.363,[225853440]=-47.6695,[225853441]=-29.8492,[225853442]=-40.0586,[225853443]=-39.0411,[225853444]=15.6685,[225853445]=-24.6794,[225853464]=-16.2902,[225853465]=4.44406,[225853516]=12.2987,[225853824]=14.5553,[225853826]=3.9575,[225853827]=0.387753,[225853898]=-82.1805,[225871899]=-66.4239,[225872305]=18.1662,[225875016]=-24.8401,[225875332]=10.6766,[225876120]=-57.9889,[225876480]=-17.2366,[225876483]=1.14751,[225876936]=34.8208,[225879984]=-4.8853,[225880008]=17.2841,[225880320]=16.8411,[225880392]=-6.55845,[225880704]=-18.6313,[225880705]=5.07212,[225903364]=17.828,[225904512]=11.4745,[225904587]=51.5095,[225907968]=69.4092,[225909123]=-0.677718,[225939840]=20.2544,[225944448]=128.811,[225945600]=136.662,[225945984]=77.7475,[225948672]=53.3509,[225953281]=-106.649,[225953284]=42.7631,[225953333]=14.5451,[225953664]=3.91191,[225953665]=24.5293,[225953668]=7.96541,[225953688]=42.3239,[225954049]=31.0892,[225954508]=3.49257,[225954818]=3.44468,[225954819]=-37.0959,[225954840]=12.3897,[225954865]=20.3143,[225954892]=5.78493,[225955202]=24.4199,[225955224]=-32.7144,[225955274]=8.62612,[225955275]=42.9171,[225955968]=11.2846,[225957888]=-40.0826,[225957889]=42.3675,[225957893]=32.6337,[225957936]=47.0209,[225958273]=-6.74107,[225958274]=28.2391,[225958276]=-14.9411,[225958277]=-4.18013,[225958299]=-31.4873,[225958320]=31.374,[225958321]=19.132,[225958325]=22.3209,[225958347]=15.0986,[225958657]=41.6191,[225958658]=21.9512,[225958681]=25.4073,[225958730]=2.75554,[225959040]=6.97767,[225959064]=2.47334,[225959115]=-97.1312,[225959424]=7.08557,[225959425]=33.2611,[225959426]=12.0819,[225959427]=2.31112,[225959428]=-14.8188,[225959429]=23.6266,[225959448]=5.50828,[225959450]=-35.1426,[225959451]=-36.1553,[225959453]=-47.451,[225959472]=26.2455,[225959498]=26.6471,[225959500]=-4.97543,[225959808]=-24.8305,[225959809]=-3.19593,[225959811]=3.80747,[225959812]=-12.4448,[225959813]=-15.0379,[225959832]=8.61719,[225959857]=27.9477,[225959859]=-31.8834,[225959882]=12.6252,[225959883]=16.2622,[225959884]=-34.1064,[225960192]=-141.341,[225960576]=4.30861,[225960627]=64.886,[225960960]=11.7824,[225962496]=-8.7673,[225962497]=39.1425,[225962499]=1.66856,[225962501]=9.62138,[225962547]=6.02056,[225962572]=-21.643,[225962880]=11.8161,[225962881]=-79.4426,[225962931]=8.22477,[225962955]=5.41188,[225962956]=7.33932,[225963264]=37.1695,[225963268]=5.10994,[225963269]=9.87497,[225963312]=-63.0311,[225963314]=-46.5972,[225963315]=-50.6361,[225963317]=-33.4761,[225963339]=5.0069,[225963648]=28.5505,[225963676]=-79.742,[225963723]=-8.60435,[225964032]=8.63663,[225964033]=-15.0754,[225964036]=-41.2896,[225964037]=-21.9855,[225964056]=7.28292,[225964083]=58.3795,[225964106]=-15.6877,[225964107]=-120.445,[225964416]=35.2539,[225964417]=12.5662,[225964442]=-4.89503,[225964467]=-13.6548,[225964490]=-23.9929,[225964491]=-3.22668,[225981696]=19.3245,[225982490]=57.1898,[225985922]=1.36181,[225985968]=-6.10113,[225986305]=14.9188,[225987528]=28.9524,[225988608]=-104.351,[225991296]=2.73995,[225991680]=-8.01962,[225991704]=11.9882,[226000128]=176.299,[226001280]=98.9945,[226009344]=7.24287,[226009345]=-3.63506,[226009347]=12.0262,[226009395]=25.3621,[226010496]=-123.009,[226010498]=5.96518,[226010499]=49.5723,[226010547]=-5.32429,[226010571]=22.2222,[226010572]=12.0871,[226011648]=-0.674152,[226013952]=44.3425,[226013953]=31.6959,[226013955]=37.7709,[226013956]=47.1484,[226013957]=79.6241,[226013976]=59.3014,[226013979]=-4.08573,[226014001]=27.3304,[226014027]=-9.47984,[226014028]=61.125,[226015104]=22.7206,[226015105]=-12.8817,[226015106]=-62.7651,[226015108]=-10.472,[226015109]=42.9899,[226015128]=34.561,[226015129]=10.0064,[226015178]=15.1342,[226015179]=-11.8558,[226015180]=9.24873,[226016256]=3.61405,[226016280]=16.5147,[226016331]=-83.8725,[226016332]=9.11614,[226018560]=42.9879,[226018561]=4.70335,[226018563]=54.8604,[226018564]=42.6054,[226018565]=11.8026,[226018635]=-18.2228,[226019712]=0.559652,[226019713]=-0.70665,[226019714]=-11.2793,[226019716]=-12.4864,[226019736]=2.32337,[226019740]=4.10588,[226019764]=42.3787,[226019787]=24.0969,[226036992]=87.7426,[226038144]=80.1999,[226041600]=129.055,[226042755]=90.7043,[226042824]=-48.4197,[226043906]=67.0921,[226046211]=7.7835,[226051584]=71.8238,[226051968]=170.462,[226055040]=212.438,[226055424]=136.847,[226055425]=63.0165,[226055429]=66.2272,[226055808]=113.132,[226056192]=170.848,[226056576]=92.5859,[226056581]=40.5733,[226057728]=51.1017,[226059648]=68.2704,[226060032]=69.1748,[226064256]=98.7146,[226064307]=-69.5653,[226064331]=-5.83785,[226064643]=0.632831,[226065026]=-43.0296,[226065408]=-53.1043,[226065409]=-757.317,[226065411]=-42.1431,[226065794]=83.9101,[226068480]=-5.55491,[226068482]=-12.0301,[226068555]=40.4683,[226068864]=37.4706,[226068867]=18.6703,[226068869]=-13.8761,[226068888]=-1.44522,[226068938]=-5.71729,[226068939]=-37.0004,[226069248]=38.0799,[226069323]=-0.604973,[226069635]=14.9015,[226069656]=9.61925,[226069706]=19.8615,[226069708]=10.8251,[226070016]=34.7424,[226070017]=19.9148,[226070018]=-12.3953,[226070019]=10.4477,[226070021]=-17.8353,[226070040]=-26.623,[226070090]=-27.136,[226070091]=-25.8813,[226070400]=36.4638,[226070404]=14.7068,[226070424]=8.14002,[226070474]=2.65634,[226070475]=13.6089,[226071168]=20.6859,[226073089]=31.5072,[226073112]=-13.9478,[226073163]=4.6302,[226073472]=-19.2269,[226073473]=-19.2536,[226073475]=-2.864,[226073477]=15.5179,[226073523]=34.2545,[226073547]=8.9542,[226073859]=28.851,[226073860]=28.4355,[226073932]=11.7242,[226074240]=-26.1445,[226074243]=-25.1216,[226074264]=-95.9411,[226074315]=-27.9359,[226074624]=18.4868,[226074625]=-0.709114,[226074628]=-13.2461,[226074629]=-14.4993,[226074699]=-14.9232,[226075008]=35.8809,[226075009]=4.23506,[226075011]=-5.53365,[226075059]=-50.294,[226075083]=-60.979,[226075084]=1.2097,[226091522]=43.6854,[226092292]=-12.9379,[226093488]=55.1966,[226096512]=-28.092,[226097664]=-22.0809,[226097736]=-9.21244,[226098120]=40.8442,[226101504]=2.13917,[226102272]=1.57397,[226106112]=86.3833,[226107267]=169.089,[226108416]=74.3312,[226110722]=164.481,[226110724]=39.1376,[226111872]=149.57,[226111873]=85.3279,[226113024]=86.8993,[226115328]=58.0586,[226119940]=-18.6077,[226121088]=42.3092,[226122240]=29.4019,[226124544]=56.1694,[226124548]=49.6592,[226124549]=49.1591,[226124568]=30.7254,[226125696]=56.7684,[226125697]=-35.9612,[226125772]=28.1919,[226129152]=53.2367,[226130304]=50.7728,[226130307]=36.8674,[226130308]=10.0614,[226130309]=12.914,[226130379]=10.0626,[226148736]=22.5236,[226160640]=29.5093,[226162176]=19.295,[226165248]=65.5937,[226165632]=74.0746,[226166784]=159.244,[226167168]=12.1654,[226167936]=89.0018,[226174468]=-43.1022,[226174852]=18.3388,[226174873]=11.3204,[226176000]=44.8721,[226176002]=-351.86,[226176003]=0.437836,[226176005]=-8.21718,[226176024]=-20.9474,[226179072]=-42.2775,[226179073]=-20.5805,[226179076]=-25.4392,[226179096]=-38.9967,[226179456]=28.7324,[226179458]=-42.2387,[226179461]=29.5675,[226179532]=27.7704,[226179843]=2.29704,[226179844]=16.086,[226179845]=11.874,[226179915]=-2.95119,[226179916]=8.42072,[226180224]=-15.6024,[226180225]=-16.7115,[226180226]=-32.0529,[226180228]=9.11711,[226180229]=-2.85816,[226180248]=-49.1692,[226180275]=9.27912,[226180608]=-56.8841,[226180609]=15.2783,[226180610]=-1.69102,[226180611]=8.2615,[226180612]=-7.22302,[226180613]=-7.9735,[226180682]=-9.29616,[226180683]=11.6091,[226180684]=3.85284,[226180993]=-0.527726,[226180995]=14.5564,[226181043]=7.16212,[226181067]=-0.206161,[226181760]=14.3886,[226182148]=9.49899,[226183683]=-24.0658,[226183704]=2.31023,[226183755]=-25.7839,[226183756]=3.90663,[226184064]=-8.3184,[226184065]=23.4215,[226184067]=10.2616,[226184113]=9.90761,[226184115]=1.76389,[226184139]=40.302,[226184448]=-11.0096,[226184523]=23.8759,[226184832]=-19.7417,[226184833]=-29.7349,[226184907]=-11.5675,[226185216]=-21.5602,[226185218]=-18.4367,[226185219]=-32.6758,[226185220]=-3.76016,[226185221]=-12.1339,[226185241]=-30.1956,[226185264]=12.7778,[226185290]=-14.9084,[226185291]=-33.1337,[226185601]=5.14719,[226185603]=-1.22749,[226185605]=5.87444,[226185675]=-51.3752,[226186059]=6.05029,[226203264]=24.6947,[226207104]=1.82962,[226207105]=7.8277,[226208256]=16.6467,[226208328]=23.1647,[226208329]=9.90401,[226208712]=55.4299,[226211712]=2.79327,[226211736]=26.7275,[226211784]=21.0719,[226212864]=-58.5143,[226235137]=124.348,[226235138]=11.6043,[226237440]=22.1551,[226240896]=13.0686,[226285824]=-89.4792,[226285899]=-32.8973,[226286259]=7.60238,[226286283]=-31.211,[226286666]=37.6448,[226286667]=2.70885,[226290048]=11.6435,[226290051]=18.296,[226290053]=6.31653,[226290072]=15.4645,[226290077]=8.14872,[226290122]=10.8577,[226290437]=14.0514,[226290816]=18.627,[226290817]=32.155,[226290820]=-43.8981,[226290864]=32.7494,[226290867]=-33.306,[226290891]=55.6135,[226291200]=-51.1647,[226291201]=25.9015,[226291203]=-12.6743,[226291224]=16.8407,[226291225]=28.582,[226291251]=-9.05668,[226291274]=-7.18884,[226291275]=-20.1506,[226291584]=0.701169,[226291585]=17.4151,[226291586]=51.6155,[226291608]=5.73557,[226291611]=27.025,[226291635]=11.5209,[226291660]=22.0014,[226294272]=17.091,[226294323]=-1.21154,[226294347]=4.83304,[226294656]=-11.0257,[226294659]=16.9727,[226294730]=31.3638,[226295114]=6.11667,[226295424]=-27.3262,[226295426]=-55.5122,[226295499]=-7.02524,[226295813]=3.76879,[226295859]=15.5789,[226295883]=-7.17979,[226296194]=-8.5559,[226296195]=-17.7934,[226296196]=-2.18689,[226296240]=4.54242,[226296267]=5.47134,[226296268]=5.25751,[226296651]=-38.3078,[226296960]=23.0269,[226313856]=-0.43429,[226313928]=7.84795,[226314240]=-25.1912,[226314292]=6.24932,[226314624]=-37.8543,[226315440]=1.45194,[226317314]=6.00071,[226317720]=-2.40581,[226318152]=4.60371,[226318848]=-64.1403,[226318849]=-15.0898,[226318852]=-0.717723,[226322352]=-3.86839,[226323145]=7.33042,[226323528]=15.6375,[226323840]=13.2133,[226342274]=28.2914,[226342296]=-29.385,[226345728]=41.0701,[226345729]=7.9357,[226345732]=10.5863,[226345733]=1.89362,[226345779]=20.9409,[226346881]=28.4485,[226346882]=27.3548,[226346955]=10.1673,[226348033]=26.3626,[226350336]=-10.4625,[226350338]=-29.5932,[226351488]=2.98133,[226351489]=-10.6942,[226351490]=-28.0296,[226351491]=9.21151,[226351492]=-19.2344,[226351562]=4.31847,[226351563]=3.45764,[226351564]=5.21183,[226369920]=-0.888994,[226371072]=2.8488,[226373426]=10.9078,[226374528]=11.5887,[226374552]=5.86698,[226379136]=21.5761,[226379210]=9.11845,[226396107]=-42.4984,[226396108]=-10.1963,[226396800]=42.164,[226396802]=-19.5887,[226396805]=-100.284,[226396851]=4.86592,[226397184]=-49.2282,[226397185]=-6.13027,[226400640]=-27.176,[226400715]=24.253,[226401024]=5.58109,[226401025]=32.2103,[226401099]=12.1984,[226401100]=9.04841,[226401408]=-44.2012,[226401409]=-36.2786,[226401410]=3.46094,[226401411]=-34.0517,[226401792]=66.2811,[226401794]=-5.97238,[226401816]=12.151,[226401843]=0.332375,[226401867]=7.88281,[226402176]=4.74806,[226402177]=18.6519,[226402178]=12.5634,[226402250]=26.8583,[226402251]=-7.12212,[226402564]=-110.678,[226402944]=-7.78229,[226404864]=-24.5051,[226404865]=11.8302,[226404866]=-18.8817,[226405248]=37.6794,[226405252]=3.22295,[226405632]=31.2091,[226405707]=11.3746,[226406016]=6.53334,[226406091]=-13.8493,[226406092]=7.78853,[226406400]=-27.8685,[226406401]=-0.923827,[226406402]=-4.9737,[226406425]=-3.52229,[226406451]=-14.1597,[226406474]=6.26941,[226406475]=-27.3264,[226406476]=12.7574,[226406784]=1.908,[226406859]=-11.518,[226407552]=70.4112,[226424904]=28.738,[226429824]=-11.4922,[226434120]=-14.9675,[226439040]=73.4066,[226452867]=33.8246,[226456320]=0.875938,[226456321]=10.2358,[226457472]=-9.0936,[226457475]=29.7303,[226457476]=1.72293,[226457477]=9.28564,[226460928]=86.9406,[226460952]=28.3344,[226461003]=23.3687,[226462080]=15.6419,[226462082]=-6.02481,[226462084]=3.86117,[226462085]=0.669424,[226462155]=17.7517,[226485120]=17.0394,[226492800]=0.813459,[226506628]=6.15366,[226507392]=-7.19079,[226507467]=19.4857,[226507850]=1.49346,[226507851]=-48.5803,[226510848]=1.12193,[226511232]=-14.2777,[226511233]=-23.3293,[226511234]=-21.3572,[226511235]=-5.97194,[226511306]=8.50452,[226511307]=-9.16501,[226511616]=-14.4085,[226512000]=-15.3281,[226512001]=-61.5618,[226512002]=-102.703,[226512004]=14.4885,[226512074]=1.86883,[226512384]=2.04375,[226512385]=-17.9845,[226512386]=-23.0459,[226512387]=-0.372365,[226512408]=16.6478,[226512459]=-4.23337,[226512842]=-166.134,[226515456]=1.07458,[226515459]=-26.5531,[226515530]=-33.2652,[226515531]=-22.7124,[226515840]=-21.3689,[226515841]=-0.417079,[226515842]=5.64593,[226515915]=-16.5298,[226516224]=-13.5701,[226516248]=17.2138,[226516608]=6.59627,[226516609]=0.295888,[226516610]=-36.7391,[226516682]=10.8349,[226516683]=-16.2616,[226516684]=-0.810144,[226516992]=-32.5617,[226516996]=-36.8888,[226517043]=-23.4333,[226517066]=-41.0245,[226517067]=1.98979,[226517068]=-1.20852,[226517376]=12.2027,[226517451]=-0.305219,[226535498]=-104.892,[226539648]=-134.964,[226540032]=-23.781,[226540104]=-14.5318,[226543488]=7.05151,[226568064]=14.8646,[226572747]=-13.5314,[226616832]=2.35841,[226616856]=5.32524,[226617217]=11.8762,[226617624]=6.9851,[226617651]=16.8253,[226617984]=-74.7419,[226618060]=10.7613,[226618752]=-188.182,[226621440]=-6.08842,[226621491]=8.34967,[226621824]=-40.7126,[226621825]=-4.25578,[226621826]=-57.8743,[226622208]=31.4702,[226622209]=14.7032,[226622210]=48.7352,[226622211]=79.6359,[226622232]=19.7534,[226622283]=19.7813,[226622592]=31.1267,[226622617]=21.464,[226622667]=-0.0176829,[226622976]=54.6679,[226622977]=18.5287,[226622978]=15.2259,[226622981]=-15.2685,[226623000]=-38.674,[226623024]=32.4003,[226623050]=34.3047,[226623360]=-14.561,[226623361]=21.2788,[226623364]=14.6053,[226623384]=-11.1333,[226623434]=-46.6829,[226623435]=-51.0634,[226623436]=2.66288,[226623744]=68.5994,[226624131]=17.7139,[226624513]=2.0616,[226626507]=-14.3841,[226626816]=30.929,[226626891]=-94.1237,[226626892]=-39.5153,[226627585]=-11.0894,[226627968]=20.8941,[226627969]=-0.464151,[226628042]=-63.4071,[226649088]=-13.3638,[226649136]=10.5389,[226650624]=50.2639,[226651776]=1.56311,[226654152]=12.6381,[226655232]=16.0243,[226655256]=19.0845,[226655616]=47.304,[226655688]=0.606603,[226672896]=38.548,[226674048]=-0.437871,[226674052]=6.36237,[226674053]=28.8684,[226674123]=-34.0511,[226677505]=11.0662,[226677509]=0.336655,[226677579]=50.7997,[226677580]=25.0901,[226678656]=30.2579,[226678657]=1.23626,[226678658]=14.5735,[226678660]=-27.0132,[226678680]=-18.1047,[226678681]=9.02935,[226678731]=9.47005,[226679808]=32.4326,[226682112]=17.6967,[226682114]=15.6289,[226683267]=-0.250454,[226683269]=-10.7907,[226683338]=1.10511,[226701698]=11.3723,[226710912]=45.1218,[226710984]=-9.27782,[226710985]=0.426735,[226719748]=85.6338,[226727499]=-94.0356,[226727809]=4.97753,[226727813]=9.68171,[226727859]=11.2233,[226728192]=24.6306,[226728267]=5.6447,[226728576]=-106.889,[226728960]=-8.55822,[226729034]=61.9923,[226729345]=37.7017,[226729419]=35.4019,[226730496]=-7.50348,[226732032]=6.8478,[226732036]=14.8815,[226732440]=1.02525,[226732467]=22.6448,[226732490]=-20.7394,[226732804]=-0.124374,[226732851]=10.487,[226732875]=2.17505,[226733184]=1.26888,[226733185]=-21.0595,[226733259]=26.9798,[226733569]=-26.8862,[226733570]=-20.347,[226733642]=-6.59672,[226733643]=-1.84592,[226733952]=-0.139338,[226733953]=5.20995,[226733955]=11.3939,[226734000]=12.9068,[226734028]=-5.79571,[226734336]=-24.4066,[226736640]=-86.9557,[226736641]=6.66809,[226736714]=-1.13911,[226736715]=-24.006,[226736716]=8.11978,[226737024]=-12.1253,[226737025]=13.9912,[226737098]=6.50336,[226737099]=-47.0446,[226737100]=-6.08305,[226737411]=17.8439,[226737482]=37.1628,[226737483]=12.0979,[226737484]=9.08073,[226737792]=-37.3423,[226737866]=-6.32683,[226737867]=-15.0312,[226738176]=-8.02022,[226738178]=37.4725,[226738227]=6.27332,[226738251]=13.2162,[226738560]=24.4392,[226738561]=26.3191,[226761675]=38.3299,[226769664]=37.8585,[226770816]=3.19454,[226774274]=63.7006,[226775424]=62.2204,[226783489]=38.0526,[226784640]=3.22987,[226785792]=18.2499,[226788096]=66.4851,[226788097]=42.0776,[226788100]=54.6076,[226788120]=19.2762,[226788171]=28.6189,[226789248]=44.6245,[226789249]=-37.0375,[226789253]=-22.7538,[226789322]=-35.5359,[226789323]=-23.9421,[226792704]=38.3641,[226792728]=4.84909,[226793907]=-62.6008,[226793930]=30.8772,[226793931]=-17.719,[226816896]=17.7614,[226816968]=56.6428,[226824193]=47.2734,[226828803]=66.3892,[226829184]=12.2753,[226829952]=151.724,[226829957]=66.9357,[226830336]=71.4293,[226838016]=-93.8241,[226838020]=-52.0557,[226838400]=4.44357,[226838475]=-79.8356,[226838859]=-45.0798,[226839626]=43.8555,[226839627]=15.5633,[226840320]=-4.8394,[226841088]=25.7436,[226842625]=4.94796,[226842627]=-53.6183,[226842629]=-10.3161,[226842648]=16.0785,[226842675]=-54.0497,[226842698]=-70.7669,[226842699]=40.2386,[226842700]=-0.394341,[226843008]=2.86324,[226843009]=30.5992,[226843032]=42.7434,[226843083]=51.4416,[226843393]=21.235,[226843776]=-4.81234,[226843777]=-2.76073,[226843778]=9.31392,[226843800]=11.7435,[226843851]=-23.3243,[226843852]=5.76755,[226844160]=-4.72281,[226844161]=-12.4769,[226844163]=-3.5026,[226844165]=-14.1513,[226844234]=-112.049,[226844236]=8.93986,[226844544]=7.16692,[226844546]=-0.0955517,[226845312]=-56.2977,[226845313]=2.19362,[226845387]=-52.1985,[226847235]=-13.4139,[226847306]=-41.7252,[226847307]=-37.6684,[226847616]=22.6112,[226847617]=49.8093,[226847690]=19.222,[226848000]=30.4066,[226848051]=31.8509,[226848768]=-12.003,[226848769]=-10.5076,[226848770]=-22.1399,[226848771]=-6.80397,[226848843]=-58.5611,[226848844]=-15.0267,[226849152]=5.02295,[226849203]=-24.7369,[226871496]=6.21641,[226871808]=-1.30447,[226898688]=-0.315991,[226904448]=5.78748,[226932096]=-22.2732,[226950528]=99.8474,[226950530]=28.6313,[226953987]=112.972,[226954059]=94.25,[226955137]=51.7139,[226955139]=142.312,[226958592]=153.075,[226959744]=76.6201,[227009280]=115.565,[227010432]=78.4617,[227064627]=123.78,[227064651]=97.5262,[227116416]=39.724,[227119874]=179.359,[227121026]=137.763,[227121075]=39.4149,[227175243]=173.631,[227175936]=54.1066,[227176395]=46.8573,[227281152]=73.921,[227285760]=123.092,[227286912]=116.961,[227286914]=62.1354,[227337600]=115.72,[227341056]=148.62,[227341058]=62.2161,[227342208]=143.706,[227342212]=27.8174,[227396352]=31.392,[227397504]=31.1957,[227397555]=37.0271,[227447115]=80.6889,[227448192]=85.1928,[227448243]=77.9696,[227448267]=29.2332,[227451648]=135.233,[227451699]=65.1179,[227452800]=121.176,[227452851]=138.904,[227452875]=110.127,[227501952]=127.28,[227503104]=66.2213,[227507713]=160.041,[227617536]=38.7639,[227618688]=109.266,[227778816]=77.8007,[227779970]=126.299,[227783424]=118.121,[227784576]=135.784,[227784652]=93.3299,[227788032]=128.794,[227789184]=32.9368,[227944704]=87.9725,[227945856]=90.8281,[227949312]=137.819,[227950464]=114.71,[228000000]=98.5501,[228000005]=38.5668,[228001152]=100.981,[228004608]=115.326,[228005760]=142.249,[228054912]=110.371,[228055296]=131.584,[228110592]=94.2309,[228111744]=97.0466,[228115200]=129.684,[228116352]=130.248,[228165504]=108.208,[228166656]=96.2015,[228170112]=121.265,[228171264]=158.855,[228171267]=45.8394,[228171648]=103.036,[228446976]=30.9356,[228451584]=80.0831,[228608256]=108.145,[228612864]=116.176,[228614017]=84.7833,[228614020]=20.5664,[228718464]=138.644,[228719616]=119.504,[228720000]=90.7593,[228723072]=80.7916,[228723073]=122.899,[228723147]=133.474,[228723456]=139.122,[228724224]=118.572,[228724610]=170.871,[228727680]=203.567,[228728064]=162.176,[228775296]=25.058,[228778752]=76.361,[228779904]=113.852,[228940467]=-712.885,[228940848]=-589.597,[228940850]=-225.511,[228940851]=-37.9945,[228940874]=-612.476,[228940875]=-278.817,[228940876]=-337.113,[228941232]=-63.081,[228941234]=-228.734,[228941235]=-137.98,[228941236]=-51.5844,[228941237]=-148.866,[228941258]=-713.178,[228941259]=-690.354,[228941260]=-502.281,[228943923]=-121.69,[228944257]=0.909478,[228945456]=-45.0541,[228945841]=-139.058,[228945843]=-71.8168,[228945866]=8.50876,[228945867]=-128.618,[228950400]=2.41635,[228995328]=-3.91291,[228996480]=-30.3281,[228996482]=-67.2529,[228996528]=-120.993,[228996531]=-1708.51,[228996554]=-406.329,[228996555]=-322.07,[228996556]=-339.159,[228999936]=22.0392,[229001088]=-5.40547,[229001089]=-16.7486,[229001090]=-28.9014,[229001137]=-55.1007,[229001139]=-45.2988,[229001162]=-71.7842,[229001164]=-10.9652,[229004544]=11.0101,[229049906]=-318.868,[229049907]=-100.982,[229049909]=-102.945,[229049930]=-184.114,[229049931]=-47.7681,[229050240]=-46.3482,[229050288]=-283.582,[229050314]=-532.707,[229050316]=-95.0917,[229050624]=-57.8237,[229050626]=-227.418,[229050627]=-152.058,[229050628]=-95.8648,[229050629]=-59.2821,[229050650]=-70.7186,[229050653]=-39.1988,[229050672]=-142.955,[229050675]=-226.669,[229050677]=-517.99,[229050698]=-632.607,[229050699]=-397.667,[229050700]=-210.153,[229051008]=-60.6048,[229051059]=-430.743,[229051083]=-164.805,[229051084]=-259.939,[229051392]=-55.3133,[229051394]=-195.579,[229051395]=-87.4231,[229051396]=-109.448,[229051397]=-77.3264,[229051440]=-585.038,[229051442]=-285.446,[229051443]=-487.321,[229051444]=-476.176,[229051445]=-213.936,[229051466]=-571.761,[229051467]=-282.98,[229051468]=-351.664,[229051776]=-244.942,[229051778]=-218.325,[229051779]=-160.946,[229051780]=-311.531,[229051781]=-198.364,[229051800]=-139.789,[229051802]=-205.229,[229051803]=-136.239,[229051804]=-108.65,[229051805]=-170.33,[229051824]=-496.493,[229051826]=-378.836,[229051827]=-358.318,[229051828]=-336.953,[229051829]=-292.083,[229051850]=-638.887,[229051851]=-532.719,[229051852]=-352.654,[229052928]=36.0782,[229054539]=-24.5105,[229054848]=1.99094,[229054896]=-7.73954,[229054899]=-43.2395,[229054923]=-43.7853,[229054924]=-14.0793,[229055237]=5.04432,[229055256]=17.4644,[229055257]=-26.7416,[229055280]=-18.1573,[229055283]=-7.80591,[229055284]=-103.375,[229055307]=-60.3072,[229055690]=-77.531,[229055692]=-8.67001,[229056002]=-21.6767,[229056048]=-111.031,[229056049]=-3.74648,[229056050]=-48.6542,[229056051]=-60.2791,[229056074]=-101.979,[229056075]=-44.637,[229056076]=-92.525,[229056384]=-15.6838,[229056385]=-108.163,[229056386]=-20.248,[229056387]=-41.7363,[229056388]=-39.096,[229056389]=-62.8747,[229056408]=15.3241,[229056409]=-18.053,[229056432]=-110.376,[229056433]=-42.504,[229056434]=-230.404,[229056435]=-1.92363,[229056436]=-80.0028,[229056437]=-44.5413,[229056458]=-220.097,[229056460]=-70.5683,[229059840]=4.85824,[229059891]=5.3988,[229061043]=4.88351,[229078704]=-37.9582,[229079088]=-58.3616,[229079496]=-27.676,[229079498]=8.0804,[229105920]=-113.487,[229105923]=-96.3649,[229105924]=-24.8773,[229105994]=-77.0538,[229105995]=-306.544,[229105996]=-161.881,[229107072]=-56.0323,[229107074]=-235.715,[229107075]=-146.622,[229107076]=-197.111,[229107077]=-103.435,[229107096]=-132.307,[229107098]=-46.8334,[229107099]=-24.6653,[229107120]=-101.248,[229107122]=-315.464,[229107123]=-435.99,[229107124]=-292.919,[229107125]=-133.596,[229107146]=-266.857,[229107147]=-217.624,[229107148]=-222.386,[229110528]=20.1686,[229110576]=-42.1453,[229110579]=2.91357,[229110603]=-20.3033,[229111680]=-12.292,[229111683]=-45.2797,[229111685]=9.96494,[229111728]=-120.968,[229111729]=-65.2924,[229111730]=-75.8859,[229111731]=-32.5234,[229111754]=-32.3886,[229111755]=-35.887,[229111756]=-41.8969,[229134768]=3.54824,[229134792]=-49.1207,[229139376]=33.127,[229160450]=-63.8389,[229160451]=-75.1964,[229160452]=-104.044,[229160453]=-39.1661,[229160496]=-321.378,[229160500]=-181.811,[229160501]=-291.986,[229160523]=-109.136,[229160524]=-271.905,[229160834]=-135.947,[229160835]=-30.1629,[229160858]=-47.263,[229160880]=-23.4701,[229160882]=-407.379,[229160884]=-101.077,[229160885]=-84.9833,[229160906]=-247.45,[229160907]=-161.953,[229160908]=-57.0897,[229161264]=-73.6402,[229161266]=-66.1807,[229161267]=-68.2128,[229161600]=-72.8253,[229161602]=-588.594,[229161603]=-170.854,[229161604]=-260.484,[229161605]=-171.821,[229161624]=-110.617,[229161648]=-256.463,[229161650]=-591.933,[229161651]=-353.496,[229161652]=-531.886,[229161653]=-374.107,[229161674]=-498.946,[229161675]=-173.289,[229161676]=-266.601,[229161984]=-72.6547,[229161986]=-269.821,[229161987]=-334.777,[229161988]=-156.286,[229161989]=-190.232,[229162010]=-283.072,[229162032]=-216.485,[229162034]=-365.913,[229162035]=-382.612,[229162036]=-327.417,[229162037]=-516.803,[229162058]=-218.851,[229162059]=-433.525,[229162060]=-239.607,[229162370]=-110.644,[229162371]=-70.8,[229162372]=-28.2472,[229162373]=-296.392,[229162416]=-436.07,[229162418]=-317.587,[229162419]=-198.845,[229162420]=-398.106,[229162421]=-189.289,[229162443]=-340.297,[229162444]=-199.481,[229165056]=-16.952,[229165104]=-95.7068,[229165105]=-4.91595,[229165106]=-45.5504,[229165130]=-10.7065,[229165131]=-67.5701,[229165440]=-28.6076,[229165441]=-31.1747,[229165444]=-83.0183,[229165488]=0.223518,[229165491]=-1.02092,[229165514]=7.224,[229165515]=-6.20783,[229166209]=-41.8289,[229166210]=-101.016,[229166211]=-26.2174,[229166212]=-114.835,[229166213]=-73.8946,[229166256]=-34.7616,[229166258]=-141.129,[229166259]=-122.376,[229166261]=-77.6649,[229166282]=-50.8355,[229166283]=-37.8531,[229166284]=-9.86246,[229166592]=-3.51474,[229166594]=-32.4601,[229166595]=-10.734,[229166596]=-7.64147,[229166597]=-45.9345,[229166640]=-34.7594,[229166641]=-150.11,[229166642]=-18.7844,[229166643]=-70.0278,[229166645]=-34.6203,[229166666]=-102.195,[229166667]=-38.8087,[229166668]=-34.6194,[229166976]=3.32195,[229167025]=-3.30947,[229167028]=-33.3009,[229167029]=-54.0469,[229167050]=-74.9036,[229167051]=-8.3243,[229167052]=-155.057,[229169715]=-103.084,[229169739]=-90.6448,[229170048]=1.76794,[229171200]=6.31098,[229188144]=13.7699,[229189248]=-10.4688,[229189296]=-20.5958,[229189297]=-9.6799,[229189321]=-8.98211,[229189633]=-28.2551,[229189680]=-27.3632,[229189681]=-326.56,[229189682]=-12.6264,[229189683]=-11.6853,[229189704]=-36.6929,[229271499]=-361.141,[229272576]=-76.3559,[229272624]=-725.756,[229272626]=-18.8299,[229272627]=-284.698,[229272650]=-287.797,[229272651]=-108.145,[229272652]=-314.97,[229273008]=-221.111,[229273010]=-408.079,[229273011]=-89.8709,[229273034]=-615.957,[229273035]=-357.079,[229273036]=-465.453,[229276467]=-166.262,[229277235]=-30.9442,[229277259]=-191.521,[229277616]=-48.6914,[229277642]=-113.511,[229277643]=-265.055,[229280640]=21.9145,[229328256]=-125.709,[229328258]=-89.4942,[229328259]=-51.6067,[229328330]=-843.566,[229328331]=-394.825,[229328332]=-375.561,[229332938]=-112.341,[229332939]=4.76573,[229382016]=-15.8322,[229382018]=-26.2774,[229382019]=-31.0021,[229382090]=-118.208,[229382091]=-287.817,[229382092]=-15.0076,[229382400]=-82.2238,[229382402]=-281.865,[229382403]=-200.38,[229382404]=-29.5684,[229382405]=-20.5413,[229382448]=-120.487,[229382451]=-53.2733,[229382452]=-9.97441,[229382453]=-27.2849,[229382474]=-339.103,[229382475]=-232.483,[229382476]=-157.856,[229382784]=-103.651,[229382786]=-31.3588,[229382787]=-421.424,[229382832]=-128.078,[229382834]=-194.171,[229382835]=-157.529,[229382836]=-919.16,[229382858]=-235.533,[229382859]=-601.437,[229382860]=-392.6,[229383168]=-114.383,[229383170]=-145.196,[229383171]=-47.5656,[229383172]=-131.984,[229383173]=-154.817,[229383192]=-93.9008,[229383194]=-82.4515,[229383216]=-710.682,[229383218]=-884.615,[229383219]=-174.592,[229383220]=-341.643,[229383221]=-263.174,[229383242]=-577.993,[229383243]=-490.148,[229383244]=-225.373,[229383552]=-147.091,[229383554]=-187.54,[229383555]=-193.778,[229383556]=-202.123,[229383557]=-193.243,[229383576]=-153.181,[229383578]=-226.641,[229383579]=-42.7578,[229383580]=-81.416,[229383581]=-16.797,[229383600]=-600.018,[229383602]=-562.046,[229383603]=-298.965,[229383604]=-361.391,[229383605]=-284.431,[229383626]=-407.355,[229383627]=-359.171,[229383628]=-303.515,[229386315]=-22.1435,[229386624]=11.8244,[229386672]=-6.05648,[229386675]=-97.3027,[229387008]=-0.596721,[229387012]=-26.2164,[229387033]=-44.9405,[229387056]=-174.971,[229387058]=-72.065,[229387082]=-151.532,[229387083]=-12.824,[229387084]=-33.9716,[229387466]=-58.1697,[229387467]=-72.1177,[229387468]=-108.668,[229387776]=-16.2658,[229387777]=-15.2083,[229387778]=-57.203,[229387850]=-174.82,[229387851]=-52.8547,[229387852]=-106.274,[229388160]=-44.4105,[229388161]=-10.0996,[229388162]=2.65248,[229388164]=-58.5493,[229388184]=-41.2321,[229388208]=-105.856,[229388209]=1.01917,[229388210]=-191.755,[229388211]=-36.3355,[229388212]=-8.36372,[229388213]=-8.29348,[229388234]=-137.883,[229388235]=-64.4665,[229388236]=-92.1303,[229391283]=-29.2969,[229391307]=-42.4739,[229391667]=4.9975,[229392385]=-0.723228,[229392819]=-6.48604,[229410120]=-7.20734,[229411248]=-59.3024,[229411249]=-35.3183,[229411250]=-8.00436,[229411272]=-21.0124,[229411274]=-326.39,[229437699]=-14.9488,[229437771]=-471.423,[229437772]=-421.513,[229438539]=-38.856,[229438848]=-104.031,[229438850]=-229.853,[229438851]=-202.396,[229438852]=-92.6172,[229438853]=-87.2019,[229438872]=-116.83,[229438896]=-624.961,[229438898]=-194.309,[229438899]=-253.054,[229438900]=-127.059,[229438901]=-252.207,[229438922]=-216.166,[229438923]=-287.508,[229438924]=-298.723,[229442304]=35.1978,[229442352]=-17.246,[229442378]=-31.2578,[229442379]=-18.398,[229443456]=-7.5411,[229443457]=13.899,[229443459]=-1.69061,[229443460]=1.71685,[229443504]=5.1383,[229443505]=-54.3171,[229443506]=-23.2992,[229443507]=-32.9505,[229443508]=-0.320377,[229443509]=0.438427,[229443530]=-27.1763,[229443531]=-27.8854,[229443532]=-21.0397,[229465417]=-13.6923,[229466568]=-30.7771,[229466569]=-40.8471,[229466571]=-38.8468,[229466572]=-8.2452,[229492224]=-19.9298,[229492227]=-33.5501,[229492228]=-71.8413,[229492229]=-260.281,[229492272]=-343.697,[229492274]=-94.063,[229492298]=-564.31,[229492300]=-347.508,[229492608]=-82.636,[229492658]=-431.452,[229492659]=-351.271,[229492660]=-173.959,[229492661]=-236.616,[229492682]=-224.218,[229492683]=-452.632,[229492684]=-253.127,[229492992]=-35.972,[229493040]=-73.1621,[229493043]=-50.7651,[229493066]=-249.015,[229493376]=-146.78,[229493378]=-347.574,[229493379]=-197.826,[229493380]=-470.075,[229493381]=-209.503,[229493400]=-86.6443,[229493424]=-365.37,[229493426]=-183.787,[229493427]=-231.723,[229493428]=-225.901,[229493429]=-591.092,[229493450]=-926.559,[229493451]=-518.36,[229493452]=-281.327,[229493760]=-185.564,[229493762]=-156.849,[229493763]=-232.113,[229493764]=-214.584,[229493765]=-156.964,[229493784]=-44.966,[229493808]=-427.484,[229493810]=-565.499,[229493811]=-345.217,[229493812]=-661.778,[229493813]=-371.631,[229493834]=-243.66,[229493835]=-188.481,[229493836]=-597.895,[229494144]=-63.0278,[229494147]=-168.811,[229494192]=-234.491,[229494194]=-244.571,[229494195]=-257.551,[229494196]=-280.292,[229494218]=-222.377,[229494219]=-293.456,[229494220]=-83.5261,[229496833]=-10.6455,[229496834]=-14.9227,[229496835]=-42.5528,[229496880]=-109.385,[229496881]=-117.748,[229496882]=-63.5732,[229496883]=-61.0628,[229496906]=-56.0808,[229496907]=-50.295,[229496908]=-45.1905,[229497216]=16.5435,[229497217]=-27.724,[229497218]=2.19172,[229497219]=-2.84542,[229497240]=-34.2601,[229497264]=-15.7643,[229497267]=-35.056,[229497290]=-106.907,[229497291]=-117.973,[229497292]=-80.4911,[229497984]=-98.2765,[229497985]=-132.649,[229497986]=-23.9418,[229498008]=-7.18136,[229498032]=-44.0605,[229498033]=-104.399,[229498034]=-42.4755,[229498035]=-75.1105,[229498037]=-40.0005,[229498058]=-71.7483,[229498059]=-149.851,[229498060]=-88.4725,[229498368]=-84.4717,[229498369]=-31.0803,[229498371]=-5.96493,[229498373]=-10.2743,[229498392]=-130.239,[229498417]=-5.24866,[229498418]=-50.0472,[229498442]=-164.494,[229498443]=-76.1513,[229498444]=-128.034,[229498752]=-1.98156,[229498753]=-5.0955,[229498800]=-26.9192,[229498803]=-93.1281,[229498826]=-37.0856,[229498827]=-69.33,[229498828]=-83.4629,[229501824]=25.3637,[229501899]=3.91567,[229502283]=4.86714,[229521024]=-33.2917,[229521029]=-48.2729,[229521097]=-24.2779,[229521098]=-22.4829,[229521456]=-9.88082,[229521480]=-23.4894,[229521484]=-19.996,[229521840]=-25.6387,[229521864]=-25.8588,[229524912]=-53.6477,[229526088]=-45.2903,[229526089]=4.32571,[229604352]=-46.3897,[229604400]=-147.668,[229604401]=-508.804,[229604403]=-304.929,[229604404]=-82.7783,[229604426]=-65.0371,[229604427]=-89.3606,[229604428]=-239.767,[229604784]=-94.7775,[229604786]=-320.904,[229604787]=-238.068,[229604810]=-815.236,[229604811]=-363.876,[229604812]=-162.73,[229608243]=-227.363,[229609010]=-400.559,[229609395]=-47.6043,[229609419]=-86.341,[229612467]=-40.1881,[229658880]=-120.276,[229659723]=-90.2781,[229660081]=-1304.76,[229660083]=-125.497,[229660106]=-436.292,[229660107]=-776.785,[229660108]=-360.672,[229663562]=-36.1411,[229663563]=-37.7025,[229664640]=-7.89225,[229664641]=-8.30859,[229664691]=-38.9078,[229664714]=-53.511,[229664716]=-90.7931,[229713408]=-61.2378,[229713412]=-47.6757,[229713456]=-1133.2,[229713457]=-103.013,[229713483]=-157.662,[229713793]=-127.123,[229713796]=-43.1664,[229713840]=-229.774,[229713843]=-50.0821,[229713867]=-1067.56,[229714177]=-117.888,[229714178]=-69.3619,[229714180]=-29.7314,[229714561]=-324.226,[229714562]=-138.957,[229714608]=-163.582,[229714609]=-52.8561,[229714611]=-100.742,[229714634]=-82.0548,[229714636]=-106.872,[229714944]=-117.513,[229714945]=-158.532,[229714946]=-176.294,[229714947]=-204.611,[229714948]=-339.684,[229714949]=-244.83,[229714992]=-186.896,[229714993]=-432.204,[229714994]=-169.658,[229714995]=-217.608,[229714997]=-221.328,[229715018]=-181.528,[229715019]=-293.786,[229715020]=-208.316,[229715328]=-137.961,[229715329]=-193.646,[229715330]=-143.555,[229715331]=-174.955,[229715332]=-174.844,[229715333]=-226.612,[229715352]=-124.396,[229715376]=-166.145,[229715377]=-483.09,[229715378]=-66.4803,[229715379]=-551.482,[229715380]=-226.645,[229715381]=-185.331,[229715402]=-589.168,[229715403]=-215.636,[229718016]=-67.1423,[229718400]=-53.5129,[229718451]=-42.9939,[229718784]=13.7229,[229719168]=30.7159,[229719217]=-82.065,[229719218]=-90.3161,[229719219]=-97.9961,[229719552]=-0.890359,[229719553]=-4.27375,[229719603]=-10.7722,[229719936]=-80.429,[229719937]=-0.683802,[229719939]=0.604419,[229719984]=-81.1381,[229719985]=-27.9031,[229719987]=-82.7427,[229720010]=-7.26988,[229720011]=-24.0896,[229723392]=11.7229,[229724544]=5.67499,[229741104]=1.20465,[229741128]=-4.1423,[229742280]=-26.7236,[229743024]=-20.1722,[229743048]=-26.4018,[229743049]=-13.6111,[229747248]=13.2518,[229769472]=-48.0944,[229769474]=-129.866,[229769475]=-30.89,[229769476]=-118.255,[229769520]=-83.7967,[229769547]=-483.565,[229770624]=-197.536,[229770625]=-184.263,[229770626]=-150.436,[229770627]=-166.013,[229770628]=-259.107,[229770629]=-211.032,[229770672]=-321.964,[229770673]=-507.749,[229770674]=-329.269,[229770675]=-125.215,[229770676]=-71.5076,[229770677]=-52.2603,[229770698]=-321.452,[229770699]=-434.003,[229770700]=-269.361,[229774080]=-19.9285,[229774081]=-19.6628,[229774083]=-5.61612,[229774128]=-28.0468,[229774154]=-95.1512,[229775232]=-12.6563,[229775233]=-32.425,[229775234]=-64.3641,[229775235]=-51.8886,[229775236]=-36.5177,[229775237]=-12.6644,[229775280]=-79.1373,[229775283]=-42.6729,[229775306]=-80.4386,[229775307]=-122.402,[229775308]=-30.6246,[229778688]=13.5358,[229798320]=-12.0951,[229798321]=-34.9424,[229798345]=-24.5418,[229798347]=-20.0379,[229824000]=-168.647,[229824001]=-108.284,[229824048]=-340.736,[229824049]=-334.317,[229824050]=-41.4886,[229824051]=-395.732,[229824052]=-20.633,[229824384]=-51.3985,[229824385]=-97.6613,[229824386]=-38.64,[229824387]=-53.9216,[229824388]=0.0317286,[229824432]=-624.625,[229824433]=-60.372,[229824436]=-57.1192,[229824819]=-90.6579,[229825153]=-326.247,[229825154]=-186.073,[229825155]=-362.917,[229825156]=-160.072,[229825157]=-152.771,[229825177]=-69.6142,[229825200]=-174.826,[229825201]=-723.971,[229825202]=-192.346,[229825203]=-391.771,[229825204]=-263.78,[229825205]=-165.665,[229825227]=-186.696,[229825536]=-193.945,[229825537]=-287.976,[229825538]=-165.842,[229825539]=-417.438,[229825540]=-261.971,[229825541]=-384.333,[229825584]=-216.524,[229825585]=-309.003,[229825586]=-597.377,[229825587]=-417.819,[229825588]=-396.948,[229825589]=-446.678,[229825612]=-392.922,[229825920]=-36.1629,[229825922]=-992.952,[229825923]=-107.129,[229825968]=-247.623,[229825969]=-197.357,[229825970]=-247.03,[229825971]=-188.633,[229825972]=-226.982,[229825973]=-342.066,[229825994]=-13.8992,[229825995]=-383.408,[229828608]=-32.7994,[229828658]=-93.094,[229828992]=-6.47708,[229828993]=-17.4923,[229828995]=-2.95902,[229828996]=-36.2425,[229829040]=10.5529,[229829042]=-104.253,[229829043]=-57.7272,[229829376]=-29.9902,[229829761]=13.0913,[229829762]=-85.367,[229829763]=-90.4475,[229829764]=-31.5713,[229829765]=-29.0315,[229829810]=-193.311,[229829811]=-101.618,[229830144]=-70.2782,[229830145]=-14.1603,[229830146]=-18.3843,[229830147]=-16.0279,[229830148]=-41.5413,[229830149]=-7.25063,[229830192]=-231.442,[229830193]=-34.9669,[229830194]=-35.2291,[229830195]=-70.573,[229830196]=-119.676,[229830197]=-103.941,[229830578]=-20.6501,[229830579]=-92.1951,[229830580]=-9.27975,[229834752]=-44.6686,[229834753]=2.66592,[229851696]=12.1842,[229852800]=-28.6822,[229852801]=-381.009,[229852848]=-28.7741,[229852852]=-25.6208,[229852853]=-20.5843,[229853232]=-14.3088,[229853233]=-185.258,[229853234]=-35.2529,[229853236]=-12.9463,[229857840]=38.0205,[229935051]=-86.2685,[229935435]=-105.586,[229936177]=-182.947,[229936179]=-544.873,[229936203]=-145.241,[229936512]=-17.1868,[229936560]=-164.423,[229936563]=-155.666,[229936586]=-443.958,[229936587]=-219.926,[229936588]=-572.23,[229991808]=-81.6576,[229991809]=-95.1923,[229991811]=-134.659,[229991812]=-13.7589,[229991857]=-94.7253,[229991859]=-207.419,[229991882]=-152.575,[229991883]=-273.984,[229991884]=-158.794,[230045232]=-700.119,[230045568]=-2.66114,[230045616]=-84.1589,[230045619]=-156.661,[230045643]=-77.0022,[230046336]=-83.1992,[230046338]=-59.2486,[230046339]=-22.5098,[230046384]=-239.657,[230046385]=-110.421,[230046386]=-158.37,[230046387]=-254.672,[230046388]=-387.814,[230046410]=-99.5988,[230046411]=-327.418,[230046412]=-384.83,[230046720]=-175.021,[230046721]=-162.934,[230046722]=-249.949,[230046723]=-125.991,[230046724]=-119.896,[230046725]=-267.169,[230046768]=-557.991,[230046769]=-194.616,[230046770]=-414.611,[230046771]=-467.454,[230046773]=-466.803,[230046794]=-248.928,[230046795]=-130.052,[230046796]=-200.586,[230047104]=-131.652,[230047105]=-127.089,[230047106]=-228.677,[230047107]=-158.55,[230047108]=-317.405,[230047109]=-151.221,[230047128]=-143.99,[230047152]=-239.129,[230047153]=-225.729,[230047154]=-289.328,[230047155]=-147.813,[230047156]=-148.929,[230047157]=-23.9138,[230047178]=-403.26,[230047179]=-177.85,[230047180]=-258.096,[230049843]=-25.2244,[230050176]=-4.43539,[230050177]=-5.21148,[230050227]=-70.8723,[230050992]=-88.1702,[230051019]=-36.4979,[230051328]=-60.9432,[230051329]=9.4316,[230051332]=-7.90102,[230051713]=1.94608,[230051714]=-29.7499,[230051715]=0.423083,[230051763]=-32.5075,[230054784]=31.3935,[230074752]=-8.23767,[230074800]=-13.4185,[230101248]=-244.537,[230101322]=-1137.5,[230101324]=-208.136,[230102400]=-325.804,[230102401]=-262.572,[230102402]=-443.94,[230102403]=-258.343,[230102404]=-223.634,[230102405]=-211.128,[230102448]=-134.949,[230102449]=-117.665,[230102451]=-160.646,[230102452]=-175.4,[230102453]=-180.551,[230102474]=-615.282,[230102475]=-315.014,[230102476]=-208.803,[230105856]=0.998032,[230107008]=9.70882,[230107009]=-20.986,[230107010]=-17.1901,[230107059]=-2.9499,[230130120]=-22.5002,[230155776]=-196.909,[230155777]=-68.2939,[230155824]=-163.318,[230155825]=-550.86,[230155826]=-57.3134,[230155827]=-196.694,[230156162]=-98.1601,[230156164]=-52.7207,[230156208]=-58.8142,[230156211]=-31.1818,[230156212]=49.1578,[230156213]=-433.536,[230156235]=-6.77462,[230156592]=-252.787,[230156594]=-985.066,[230156595]=-99.0865,[230156928]=-102.315,[230156929]=-457.738,[230156930]=-123.268,[230156931]=-10.2852,[230156932]=-144.295,[230156933]=-130.538,[230156976]=-355.111,[230156977]=-441.48,[230156978]=-378.157,[230156979]=-456.55,[230156980]=-730.278,[230156981]=-283.428,[230157002]=-14.7997,[230157004]=-269.814,[230157312]=-140.689,[230157313]=-119.744,[230157314]=-274.03,[230157315]=-100.014,[230157316]=-159.361,[230157317]=-104.129,[230157360]=-190.808,[230157361]=-345.905,[230157362]=-638.696,[230157363]=-253.902,[230157364]=-271.197,[230157365]=-445.499,[230157386]=-580.481,[230157387]=-138.834,[230157388]=-48.7364,[230157696]=-74.0464,[230157697]=-260.18,[230157699]=-32.6089,[230157744]=-240.025,[230157745]=-348.838,[230157746]=-386.835,[230157749]=-424.908,[230157771]=-117.494,[230160384]=-13.3642,[230160435]=-135.39,[230160768]=19.3602,[230160769]=2.36352,[230160771]=-1.21032,[230160772]=1.17465,[230160792]=4.27789,[230160819]=-88.8512,[230160843]=-7.92326,[230161203]=-41.8816,[230161537]=3.61558,[230161585]=-12.6057,[230161586]=-97.0856,[230161587]=-30.1057,[230161921]=16.3451,[230161922]=-26.8354,[230161923]=-3.19728,[230161924]=2.36921,[230161925]=-29.0967,[230161969]=-101.983,[230161971]=-3.27546,[230161972]=-115.994,[230161994]=-0.310099,[230161995]=-33.3791,[230165376]=23.8485,[230166531]=19.0085,[230183472]=-4.07754,[230184624]=-25.9369,[230184960]=0.109687,[230185008]=-180.254,[230185009]=-13.746,[230188080]=-214.518,[230266801]=-237.635,[230266803]=-17.8713,[230266827]=-15.0776,[230267186]=-148.744,[230267595]=-45.9842,[230267952]=-826.46,[230267953]=-213.334,[230267954]=-26.3868,[230267955]=-126.686,[230267978]=-194.313,[230267979]=-35.5052,[230268336]=-417.51,[230268337]=-176.637,[230268338]=-267.689,[230268341]=-65.7774,[230268362]=-617.506,[230268363]=-306.071,[230268364]=-1020.41,[230272179]=-106.681,[230272561]=0.998944,[230272944]=-32.0668,[230272947]=-62.6994,[230272971]=-68.738,[230276019]=-52.6555,[230322506]=-137.535,[230323635]=-66.4161,[230323636]=-34.5308,[230323637]=-58.4085,[230323658]=-217.528,[230323659]=-193.021,[230323660]=-391.123,[230328192]=-6.03103,[230328193]=-9.20633,[230328240]=-19.8798,[230328241]=-66.3794,[230328266]=-155.956,[230328267]=-49.7349,[230328268]=-57.8761,[230377344]=-20.8135,[230377345]=-18.7729,[230377419]=-574.662,[230377728]=-61.6094,[230377730]=-28.9074,[230377731]=-18.6968,[230377776]=-16.6996,[230377804]=-84.7772,[230378113]=-244.262,[230378114]=-57.6274,[230378160]=-120.889,[230378163]=-822.574,[230378186]=-764.442,[230378496]=-218.982,[230378497]=-59.7406,[230378500]=-85.1533,[230378501]=-11.5882,[230378520]=-205.659,[230378544]=-483.614,[230378545]=-386.898,[230378547]=-42.3552,[230378548]=-199.063,[230378549]=-183.563,[230378570]=-644.169,[230378571]=-628.408,[230378572]=-219.365,[230378880]=-360.715,[230378881]=-227.125,[230378882]=-118.955,[230378883]=-169.154,[230378884]=-176.358,[230378885]=-62.6551,[230378928]=-423.765,[230378929]=-214.998,[230378930]=-243.538,[230378931]=-349.036,[230378933]=-858.481,[230378954]=-921.685,[230378955]=-361.601,[230378956]=-285.045,[230381568]=-40.1883,[230381952]=-2.30772,[230382336]=-111.828,[230382410]=-32.4826,[230382411]=-76.5839,[230382720]=28.7937,[230382769]=-35.3934,[230382770]=-8.08478,[230382771]=-95.7377,[230382795]=-31.4052,[230382796]=10.9907,[230383104]=-83.3312,[230383106]=-76.2506,[230383155]=-56.2604,[230383178]=1.12737,[230383179]=-85.9541,[230383180]=-11.2897,[230383488]=1.71762,[230383489]=-61.9238,[230383491]=-49.0751,[230383492]=-33.5525,[230383493]=0.106611,[230383536]=-48.6203,[230383537]=-164.766,[230383538]=-62.7013,[230383539]=-59.2575,[230383540]=-1.46246,[230383541]=-21.9885,[230383562]=-11.8327,[230383563]=-127.571,[230383564]=-21.9334,[230388096]=5.16153,[230405760]=-22.3141,[230406192]=-6.31078,[230406216]=-8.56508,[230406601]=-9.21003,[230406602]=-21.6092,[230433024]=-17.6115,[230433025]=-20.7604,[230433026]=-67.66,[230433027]=-38.0257,[230433098]=-723.539,[230433099]=-68.5666,[230433100]=-26.4132,[230434176]=-152.969,[230434177]=-241.825,[230434179]=-218,[230434180]=-171.15,[230434181]=-157.871,[230434224]=-187.508,[230434225]=-821.767,[230434227]=-714.241,[230434228]=-27.6616,[230434250]=-197.584,[230434251]=-629.964,[230434252]=-316.377,[230437632]=-54.5845,[230437633]=-47.8323,[230437634]=-3.13266,[230437706]=-210.942,[230438784]=-29.43,[230438785]=-40.1547,[230438786]=-92.6994,[230438787]=-9.0654,[230438788]=-24.4829,[230438789]=-2.54333,[230438832]=-21.6449,[230438835]=-97.1125,[230438858]=-107.73,[230438859]=-134.352,[230438860]=-99.1819,[230442240]=10.8839,[230443392]=11.302,[230460744]=-26.4874,[230461824]=-63.366,[230461872]=-4.4502,[230461896]=-86.1324,[230461898]=-40.9082,[230461899]=-22.682,[230461900]=-22.8969,[230487552]=-183.592,[230487553]=-21.8222,[230487600]=-380.298,[230487601]=-267.431,[230487937]=-12.9671,[230487984]=-596.71,[230487986]=-136.747,[230487987]=-120.436,[230488010]=-29.0845,[230488320]=11.1215,[230488368]=-121.034,[230488369]=-80.453,[230488373]=-585.096,[230488395]=-2.57939,[230488704]=-213.135,[230488705]=-146.19,[230488706]=-432.296,[230488707]=-779.336,[230488708]=-139.688,[230488709]=-159.438,[230488752]=-569.401,[230488753]=-914.361,[230488754]=-187.376,[230488755]=-436.998,[230488756]=-296.142,[230488779]=-94.9693,[230488780]=-97.8485,[230489088]=-555.393,[230489089]=-228.384,[230489090]=-120.633,[230489091]=-418.226,[230489092]=-82.8262,[230489093]=-129.693,[230489136]=-200.467,[230489137]=-534.262,[230489138]=-553.135,[230489139]=-195.444,[230489140]=-203.993,[230489141]=-369.414,[230489162]=-495.719,[230489163]=-116.373,[230489164]=-103.117,[230489472]=-68.0096,[230489473]=-49.7613,[230489474]=-164.118,[230489520]=-354.138,[230489521]=-315.497,[230489522]=-432.535,[230489523]=-180.858,[230489524]=-233.351,[230489525]=-332.219,[230489546]=-958.77,[230489547]=-28.7288,[230489907]=20.7084,[230492160]=-13.0823,[230492210]=-203.655,[230492544]=-2.62539,[230492592]=-7.90832,[230492595]=11.9423,[230492976]=-24.1596,[230493312]=-0.34664,[230493313]=-13.8248,[230493315]=5.91239,[230493360]=-115.563,[230493362]=-36.543,[230493363]=-17.5813,[230493364]=-39.9015,[230493387]=-20.2459,[230493388]=-16.835,[230493696]=-14.3067,[230493697]=-33.2111,[230493698]=-33.9556,[230493699]=-23.9277,[230493700]=-35.8189,[230493701]=-29.8776,[230493744]=-47.3498,[230493745]=-55.9724,[230493746]=-168.786,[230493747]=-22.9295,[230493749]=-136.004,[230493771]=5.7508,[230494080]=-11.6159,[230494082]=-12.001,[230494083]=-13.4377,[230494128]=-5.32426,[230494129]=-118.477,[230494130]=-76.5175,[230494131]=-103.631,[230494132]=-38.1723,[230494155]=7.37426,[230496819]=-82.9307,[230497152]=9.0134,[230515248]=-13.1551,[230516352]=-19.7796,[230516400]=-214.559,[230516401]=-7.55779,[230516402]=-70.8894,[230516405]=-155.888,[230516784]=-5.85476,[230517168]=-13.9476,[230598963]=-60.9039,[230598987]=-43.8297,[230599370]=-59.8412,[230599371]=-308.482,[230599372]=-61.9755,[230599728]=-52.709,[230599731]=-48.8375,[230599754]=-696.685,[230599755]=-113.745,[230600064]=-43.0296,[230600065]=-20.9358,[230600067]=-17.0085,[230600112]=-118.796,[230600113]=-466.482,[230600114]=-167.517,[230600115]=-445.153,[230600116]=-129.895,[230600138]=-133.245,[230600139]=-256.453,[230600140]=-168.195,[230603571]=-26.613,[230604748]=-13.0265,[230654282]=-442.651,[230654283]=-381.076,[230655360]=-73.717,[230655361]=-87.8468,[230655408]=-105.847,[230655409]=-623.103,[230655410]=-508.473,[230655411]=-369.858,[230655412]=-67.901,[230655434]=-402.529,[230655435]=-305.69,[230655436]=-186.49,[230658816]=8.66241,[230658891]=-46.1251,[230660019]=-97.6454,[230660043]=-3.94284,[230708736]=-41.8855,[230708785]=-16.4991,[230708787]=-171.353,[230708811]=-17.0792,[230708812]=-74.6479,[230709120]=-46.2414,[230709121]=-61.5378,[230709122]=-3.51313,[230709123]=-11.5757,[230709173]=-172.894,[230709194]=-208.281,[230709505]=-23.2346,[230709506]=-164.334,[230709507]=-7.9813,[230709578]=-397.175,[230709888]=-403.311,[230709891]=-58.0137,[230709936]=-246.192,[230709937]=-203.512,[230709938]=-236.926,[230709939]=-98.442,[230709940]=-23.4889,[230709941]=-1390.58,[230709962]=-960.235,[230709963]=-165.047,[230709964]=-348.117,[230710272]=-65.7956,[230710273]=-168.617,[230710274]=-107.634,[230710275]=-95.307,[230710276]=-37.5633,[230710277]=-174.725,[230710320]=-602.735,[230710321]=-160.89,[230710323]=-128.106,[230710324]=-773.724,[230710325]=-356.994,[230710346]=-366.06,[230710347]=-382.037,[230710348]=-148.383,[230710656]=-261.884,[230710657]=-273.775,[230710658]=-89.6773,[230710659]=-132.42,[230710660]=-156.285,[230710661]=-136.648,[230710680]=-56.903,[230710681]=-41.8827,[230710682]=-76.7413,[230710704]=-218.548,[230710705]=-692.103,[230710706]=-945.432,[230710707]=-446.762,[230710708]=-343.124,[230710709]=-240.761,[230710730]=-323.928,[230710731]=-231.118,[230710732]=-359.937,[230713395]=-16.2815,[230713731]=8.70808,[230713779]=-55.6569,[230713802]=-31.1434,[230714112]=15.2425,[230714882]=13.6439,[230714928]=-5.92289,[230714931]=-105.027,[230714955]=-130.106,[230715264]=-6.64044,[230715265]=4.42085,[230715267]=-14.6834,[230715268]=-18.0283,[230715288]=8.10575,[230715315]=-44.5896,[230715339]=-3.65071,[230718336]=28.4798,[230719488]=11.6518,[230737608]=-22.1098,[230737968]=-62.2525,[230737969]=-46.0232,[230737992]=-27.1416,[230738352]=-20.9283,[230738353]=-8.67619,[230738377]=-62.2059,[230738380]=-18.9916,[230764800]=2.29103,[230764801]=-69.4458,[230764874]=-146.795,[230764875]=-721.51,[230764876]=-54.301,[230765952]=-341.924,[230765953]=-265.887,[230765954]=-404.282,[230765955]=-178.372,[230765956]=-163.016,[230765957]=-198.78,[230766000]=-516.171,[230766001]=-434.047,[230766002]=-149.459,[230766003]=-218.018,[230766004]=-44.4991,[230766005]=-374.478,[230766026]=-468.574,[230766027]=-329.956,[230766028]=-188.245,[230769408]=-22.4034,[230769459]=-17.1445,[230770561]=-0.402208,[230770563]=-25.5034,[230770565]=-70.6791,[230770608]=-23.2708,[230770634]=-6.0037,[230770635]=0.468137,[230770636]=-60.8678,[230792448]=-4.8405,[230792524]=-4.56717,[230793648]=-7.43465,[230793672]=-40.0697,[230793673]=-19.1918,[230793674]=-14.2977,[230793675]=-20.5903,[230793676]=-65.8053,[230793677]=-36.1308,[230819328]=-3.46771,[230819376]=-395.463,[230819377]=-485.244,[230819381]=-347.488,[230819714]=-65.8114,[230819762]=-624.47,[230820144]=-574.577,[230820146]=-404.281,[230820147]=-127.874,[230820481]=-290.043,[230820482]=-477.107,[230820483]=-693.471,[230820484]=-202.336,[230820485]=-921.811,[230820528]=-377.246,[230820529]=-835.501,[230820530]=-440.056,[230820531]=-569.246,[230820532]=-332.735,[230820533]=-489.37,[230820554]=-272.561,[230820555]=-77.1147,[230820556]=-76.7266,[230820864]=-215.724,[230820865]=-163.083,[230820866]=-131.436,[230820867]=-180.558,[230820868]=-351.198,[230820869]=-239.106,[230820912]=-487.367,[230820913]=-477.207,[230820914]=-510.294,[230820915]=-371.712,[230820916]=-750.966,[230820917]=-426.065,[230820938]=-224.881,[230820939]=-525.556,[230820940]=-411.076,[230821248]=-162.088,[230821249]=-151.902,[230821250]=-219.208,[230821251]=-88.1185,[230821252]=-104.58,[230821253]=-75.2687,[230821296]=-253.14,[230821297]=-354.309,[230821298]=-521.596,[230821299]=-230.769,[230821300]=-111.072,[230821301]=-577.817,[230821322]=-401.358,[230821323]=-132.038,[230821324]=-204.672,[230823987]=-140.852,[230824011]=-193.181,[230824320]=-13.2648,[230824321]=0.345019,[230824325]=2.79467,[230824371]=-89.4573,[230824395]=-55.5688,[230824755]=-68.9351,[230824779]=-34.5753,[230825136]=-66.2025,[230825138]=-304.716,[230825140]=-35.1973,[230825473]=5.23098,[230825474]=-47.4555,[230825520]=-12.6748,[230825521]=-22.2325,[230825523]=-107.37,[230825546]=-19.7267,[230825856]=-32.2622,[230825857]=-0.549634,[230825904]=-4.05876,[230825907]=-10.4129,[230847024]=-3.83108,[230847025]=-57.8339,[230847027]=-2.7499,[230848128]=-330.021,[230848129]=-16.241,[230848176]=-480.83,[230848177]=-25.1273,[230848179]=-99.156,[230848180]=-23.5111,[230848560]=-755.236,[230848945]=-41.3951,[230848946]=-8.05673,[230849328]=3.31981,[230851632]=-192.843,[230852788]=-1.48016};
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
