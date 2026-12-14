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
local wait_for=1473;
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
local AE_SEED=2230067;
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
local AE_CHECKPOINT={["stage"]=7.0,["phase"]=1.0,["ehp"]=109.0,["emax"]=260.0,["hp"]=70.0,["shield"]=0.0,["water"]=775.0,["water_max"]=1000.0,["stock"]=0.0,["energy"]=0.0,["enabled"]=1.0,["event"]="murasa_stage7",["continues"]=0.0,["px"]=624.0,["py"]=319.0,["ex"]=384.75,["ey"]=319.0,["com"]=0.0,["attack"]=23.0,["frame"]=73080};
local AE_EVALUATION=false;
local AE_Q={[222960000]=5.93939,[222960005]=4.68903,[222963072]=97.8129,[222963456]=94.1005,[222963531]=6.51331,[222963840]=85.0101,[222963841]=25.0041,[222963843]=35.6569,[222963845]=27.6056,[222964224]=154.103,[222964299]=94.0545,[222964608]=161.438,[222964609]=57.5632,[222964610]=10.7067,[222964611]=147.591,[222964636]=77.2098,[222964637]=106.92,[222964661]=127.881,[222964682]=164.449,[222976512]=62.4461,[222976560]=42.2603,[222976564]=-14.3851,[222976896]=-8.74912,[222976944]=50.0055,[222976947]=-23.1608,[222976949]=32.0341,[222976970]=30.036,[222976971]=49.6008,[222976972]=5.28831,[222977281]=16.7116,[222977331]=21.6214,[222977355]=25.1669,[222977356]=21.5408,[222977667]=10.4882,[222977712]=33.8509,[222977715]=75.7373,[222977716]=31.5204,[222977739]=-20.8756,[222978100]=-17.3503,[222978122]=53.5178,[222978123]=5.8026,[222978432]=69.15,[222978433]=13.0616,[222978456]=71.6721,[222978480]=10.181,[222978507]=16.1396,[222978508]=20.8338,[223006080]=26.1799,[223006106]=16.3371,[223015300]=70.0559,[223018752]=70.3256,[223019904]=178.945,[223019905]=112.483,[223019906]=148.962,[223019908]=120.14,[223019909]=122.444,[223019979]=58.0328,[223032576]=20.1306,[223032579]=6.74114,[223032627]=63.8046,[223032650]=75.8399,[223033419]=-2.34652,[223033728]=80.2224,[223033731]=31.9606,[223033733]=47.3506,[223033752]=15.5318,[223033776]=8.74236,[223033781]=18.7827,[223033803]=4.45707,[223061378]=16.1754,[223061380]=60.8877,[223061381]=51.5729,[223069131]=53.8653,[223069440]=89.9368,[223069464]=22.034,[223069515]=197.959,[223070208]=1.93685,[223070592]=9.47462,[223070596]=9.65089,[223073280]=63.0091,[223073664]=85.0173,[223073688]=99.9285,[223073739]=79.8394,[223074048]=141.451,[223074053]=46.713,[223074072]=13.2819,[223074073]=11.6057,[223074099]=26.6441,[223074122]=34.8905,[223074123]=84.7501,[223074432]=65.4846,[223074507]=61.4094,[223074508]=89.4074,[223074816]=109.809,[223074818]=148.746,[223074821]=63.4362,[223074865]=63.7438,[223074867]=83.1958,[223074890]=96.0805,[223074891]=59.7598,[223074892]=127.006,[223075200]=198.404,[223075201]=132.177,[223075202]=69.129,[223075203]=110.679,[223075204]=92.1533,[223075205]=142.205,[223075224]=204.879,[223075228]=141.43,[223075249]=76.7338,[223075251]=161.862,[223075252]=89.6757,[223075274]=157.433,[223075275]=144.213,[223075276]=137.894,[223083338]=6.95218,[223084083]=17.6601,[223084107]=9.60786,[223084421]=50.9891,[223084491]=66.5846,[223084492]=11.6157,[223087155]=7.77742,[223087178]=50.9167,[223087179]=-66.955,[223087180]=-0.303201,[223087490]=63.8801,[223087492]=9.43273,[223087513]=53.3187,[223087539]=21.5673,[223087562]=28.4494,[223087563]=39.8765,[223087564]=5.88767,[223087872]=20.8653,[223087873]=101.116,[223087874]=42.7868,[223087896]=73.8665,[223087899]=10.2482,[223087921]=38.0908,[223087923]=72.7889,[223087925]=25.3837,[223087946]=59.2113,[223087947]=50.5301,[223087948]=57.833,[223088260]=76.255,[223088261]=30.3703,[223088307]=36.1983,[223088330]=54.4392,[223088331]=-8.76499,[223088640]=30.5196,[223088644]=70.3592,[223088688]=94.768,[223088691]=54.6189,[223088714]=28.8787,[223088715]=53.0291,[223088716]=75.3551,[223089026]=108.573,[223089027]=56.5194,[223089028]=60.8497,[223089048]=28.0652,[223089051]=105.976,[223089053]=32.2024,[223089072]=63.582,[223089074]=35.7703,[223089075]=60.7627,[223089077]=70.7342,[223089098]=82.5666,[223089099]=54.9162,[223110600]=16.1581,[223110912]=95.4647,[223110936]=21.4115,[223110988]=16.8284,[223111682]=1.51264,[223112136]=10.2215,[223112140]=5.15802,[223114824]=74.4808,[223114828]=7.44234,[223115136]=57.2484,[223115209]=6.3149,[223115520]=185.943,[223115524]=23.3989,[223115596]=26.6419,[223115904]=47.0954,[223115907]=15.7241,[223115956]=43.824,[223115976]=17.8511,[223116340]=14.3063,[223116360]=70.068,[223116673]=111.51,[223116674]=66.7133,[223116676]=40.4753,[223116698]=50.9358,[223116720]=72.9663,[223116747]=9.50038,[223116748]=106.412,[223125892]=38.5284,[223129344]=92.3377,[223129419]=56.6741,[223130496]=165.652,[223130497]=147.943,[223130498]=100.318,[223130499]=96.6278,[223130500]=16.0347,[223130501]=132.864,[223130520]=130.911,[223130545]=9.81697,[223130549]=42.1559,[223130570]=89.5961,[223130571]=121.551,[223139712]=50.3618,[223139715]=0.943855,[223139736]=21.6259,[223139763]=21.4094,[223143169]=66.9231,[223143170]=12.2292,[223143173]=87.4945,[223143193]=16.0694,[223143197]=101.034,[223143216]=21.3228,[223143219]=7.63033,[223143220]=-49.152,[223143221]=-0.0780333,[223143242]=12.6358,[223143243]=73.8112,[223143244]=59.6635,[223143603]=39.3892,[223144320]=87.2809,[223144321]=70.1829,[223144322]=94.8542,[223144323]=83.7597,[223144324]=76.8566,[223144325]=52.8332,[223144347]=60.2483,[223144368]=36.1509,[223144369]=58.2078,[223144370]=19.4837,[223144371]=40.962,[223144372]=71.4638,[223144373]=59.8852,[223144394]=41.0199,[223144395]=35.1344,[223144396]=35.2869,[223167364]=42.3424,[223167365]=53.0793,[223167412]=29.5674,[223167435]=37.1534,[223170817]=22.633,[223170864]=11.8726,[223170888]=79.0089,[223170893]=6.76633,[223171968]=120.23,[223171972]=74.7519,[223171992]=40.1684,[223172016]=50.4366,[223172042]=40.4594,[223172044]=10.6893,[223172045]=23.5911,[223179648]=63.5081,[223180032]=47.9188,[223181184]=140.069,[223181186]=92.6536,[223183872]=83.1785,[223183896]=20.6274,[223183947]=42.3426,[223184256]=93.2259,[223184259]=29.4541,[223184260]=84.2181,[223184261]=36.0947,[223184307]=35.7771,[223184330]=108.137,[223184331]=30.6029,[223184641]=84.3786,[223184645]=35.5585,[223185025]=55.4483,[223185027]=32.693,[223185028]=18.2698,[223185072]=33.9646,[223185073]=27.2871,[223185099]=102.868,[223185408]=102.098,[223185409]=47.8425,[223185410]=49.1314,[223185411]=21.6096,[223185412]=77.0221,[223185413]=117.284,[223185433]=103.467,[223185459]=64.7992,[223185483]=69.3092,[223185792]=133.847,[223185793]=88.8069,[223185794]=51.2756,[223185796]=35.6918,[223185866]=167.307,[223193089]=4.77432,[223193547]=3.67141,[223194627]=34.1824,[223194674]=2.36166,[223197696]=42.5161,[223197697]=25.3716,[223197698]=78.7203,[223197744]=69.3346,[223197745]=20.502,[223197747]=34.1095,[223197749]=13.7233,[223197770]=88.7896,[223197771]=56.0798,[223197772]=36.5119,[223198080]=80.3323,[223198083]=50.0163,[223198085]=59.2432,[223198104]=73.8293,[223198131]=46.5986,[223198154]=64.2617,[223198155]=70.9531,[223198156]=63.0364,[223198464]=72.1114,[223198488]=68.934,[223198489]=44.4685,[223198490]=16.1712,[223198491]=11.6835,[223198492]=73.2884,[223198493]=47.2695,[223198515]=9.35754,[223198538]=69.8766,[223198539]=60.1995,[223198540]=42.1055,[223198848]=55.4116,[223198850]=39.1439,[223198851]=61.9121,[223198852]=25.2996,[223198853]=53.7906,[223198872]=25.791,[223198897]=42.9831,[223198898]=76.0278,[223198899]=15.8131,[223198900]=32.6637,[223198901]=32.6817,[223198923]=28.129,[223198924]=45.8255,[223199232]=50.4176,[223199233]=37.8925,[223199234]=-14.5416,[223199236]=79.7202,[223199256]=72.2335,[223199281]=61.4681,[223199282]=57.767,[223199283]=26.1686,[223199306]=7.18976,[223199307]=72.5844,[223199308]=54.7368,[223199616]=29.9591,[223199617]=25.7041,[223199618]=80.075,[223199620]=1.53914,[223199640]=84.4632,[223199642]=39.4419,[223199667]=75.5963,[223199668]=-4.02297,[223199690]=74.668,[223199691]=73.4482,[223222277]=22.7642,[223225392]=9.96044,[223225421]=21.0109,[223225728]=57.3185,[223225731]=8.27043,[223225800]=27.4722,[223226112]=34.1636,[223226186]=34.6993,[223226496]=48.9049,[223226497]=72.3773,[223226499]=16.3885,[223226546]=68.5134,[223226568]=32.8945,[223226880]=54.7184,[223226881]=36.2865,[223226883]=123.169,[223226904]=33.3659,[223226933]=35.2873,[223226952]=131.535,[223226953]=-32.6829,[223226956]=35.9614,[223226957]=20.56,[223227266]=52.9658,[223227288]=84.3095,[223227312]=62.9498,[223227336]=127.419,[223290240]=7.73284,[223290675]=5.96177,[223294852]=9.22642,[223294924]=7.72139,[223295232]=184.703,[223295691]=48.2145,[223296002]=74.1348,[223296004]=68.2838,[223296005]=155.989,[223296074]=51.4109,[223296384]=150.3,[223296385]=131.302,[223296386]=28.0335,[223296387]=95.2353,[223296388]=75.5713,[223296389]=18.3755,[223296408]=88.5069,[223296412]=62.9024,[223296458]=87.3361,[223305267]=8.46814,[223305604]=6.67518,[223308312]=68.8638,[223308362]=78.2495,[223308673]=-6.70481,[223308720]=33.786,[223308721]=55.8089,[223308724]=23.9634,[223308747]=-14.2637,[223309080]=50.8566,[223309107]=55.7113,[223309131]=27.635,[223309132]=-2.8051,[223309825]=0.757155,[223309877]=4.10946,[223309898]=30.469,[223309899]=56.0266,[223310210]=116.343,[223310211]=24.06,[223310232]=64.2989,[223310257]=13.1921,[223310283]=4.65666,[223310284]=46.4122,[223337473]=64.708,[223337857]=67.8075,[223337860]=37.2138,[223347076]=67.3036,[223350528]=160.456,[223350532]=41.9338,[223351680]=162.232,[223351681]=19.4659,[223351683]=93.7451,[223351684]=68.0986,[223351685]=118.065,[223364352]=21.4641,[223364381]=5.49023,[223364402]=1.4801,[223364403]=13.9133,[223365504]=67.4024,[223365505]=38.2603,[223365506]=44.7933,[223365508]=7.78351,[223365528]=-15.2352,[223365529]=20.2124,[223365553]=3.07944,[223365555]=2.28004,[223365557]=-22.3891,[223365578]=-7.96648,[223365579]=8.80796,[223392072]=66.8914,[223393152]=159.576,[223393157]=49.823,[223393225]=82.0308,[223400832]=34.3262,[223401240]=185.125,[223401291]=142.801,[223402368]=105.389,[223402372]=95.1744,[223402395]=109.067,[223402442]=24.0591,[223402443]=52.4028,[223402444]=1.4758,[223405440]=93.3481,[223405444]=14.413,[223405467]=15.6262,[223405824]=123.576,[223405825]=22.8729,[223405829]=129.026,[223405848]=102.875,[223405875]=74.8765,[223405877]=30.2209,[223405898]=15.6761,[223405899]=154.171,[223406208]=45.8642,[223406209]=75.5065,[223406210]=52.0446,[223406211]=31.7787,[223406212]=43.5614,[223406282]=61.4738,[223406283]=38.4681,[223406594]=170.435,[223406595]=18.9511,[223406596]=59.5638,[223406619]=50.3589,[223406621]=62.1931,[223406643]=142.372,[223406667]=113.712,[223406976]=168.02,[223406977]=154.46,[223406978]=190.285,[223406979]=129.946,[223406980]=172.179,[223406981]=124.073,[223407000]=224.445,[223407003]=129.409,[223407005]=149.077,[223407026]=13.5961,[223407027]=154.519,[223407050]=139.735,[223407051]=57.8972,[223407052]=140.743,[223415064]=90.1257,[223415091]=60.336,[223415114]=75.2558,[223415115]=67.5436,[223416245]=22.1949,[223416267]=23.5379,[223418880]=47.7866,[223418885]=7.58098,[223418955]=73.0534,[223419264]=16.9505,[223419266]=-45.3042,[223419267]=37.5911,[223419269]=44.0432,[223419317]=87.4787,[223419338]=32.1115,[223419339]=24.3675,[223419340]=29.2379,[223419648]=93.8792,[223419649]=8.65742,[223419650]=-6.16454,[223419651]=22.2436,[223419652]=37.724,[223419672]=74.0041,[223419674]=24.1767,[223419675]=5.65769,[223419677]=-4.86079,[223419697]=82.3672,[223419698]=16.6241,[223419699]=73.5943,[223419700]=19.1384,[223419722]=4.00223,[223419723]=55.2983,[223419724]=51.5165,[223420034]=45.9818,[223420036]=47.5064,[223420083]=42.6109,[223420416]=86.212,[223420417]=39.3493,[223420418]=70.8866,[223420420]=-8.97152,[223420440]=60.949,[223420466]=-28.0187,[223420467]=72.929,[223420469]=36.7576,[223420491]=63.2019,[223420492]=44.0129,[223420800]=73.278,[223420801]=55.4883,[223420802]=68.7086,[223420803]=36.4173,[223420804]=53.0358,[223420805]=68.147,[223420825]=22.2646,[223420826]=12.1912,[223420828]=97.3682,[223420829]=3.23958,[223420848]=49.6678,[223420849]=59.8716,[223420850]=105.328,[223420851]=77.4637,[223420852]=76.5729,[223420874]=27.8892,[223420875]=77.4005,[223420876]=75.47,[223442689]=19.026,[223443912]=48.3918,[223446912]=50.9379,[223447300]=47.4961,[223447344]=211.673,[223447368]=203.325,[223447728]=10.0632,[223447752]=54.906,[223448064]=56.7426,[223448112]=19.11,[223448115]=7.76623,[223448449]=120.654,[223448453]=184.341,[223448472]=16.5387,[223448496]=59.7795,[223448521]=28.1091,[223448524]=6.28323,[223456512]=11.8788,[223457664]=67.0369,[223457668]=42.3648,[223460736]=57.7485,[223461120]=178.412,[223461121]=110.259,[223461122]=95.2273,[223461123]=54.9285,[223461125]=117.193,[223461169]=55.4923,[223461195]=47.1895,[223461196]=35.654,[223461504]=60.369,[223461939]=57.0964,[223461963]=117.431,[223462272]=170.576,[223462273]=54.8087,[223462274]=63.2306,[223462275]=119.935,[223462276]=115.83,[223462277]=139.86,[223462296]=17.2403,[223462321]=98.8773,[223462323]=13.5718,[223462347]=107.335,[223462348]=40.5693,[223470337]=14.9855,[223470360]=18.8683,[223470385]=9.36441,[223470387]=50.4341,[223470411]=64.6492,[223471488]=34.2578,[223471489]=38.2608,[223474635]=31.7569,[223474944]=79.837,[223474945]=92.4575,[223474946]=68.4841,[223474947]=76.8241,[223474948]=22.6922,[223474949]=86.8883,[223474968]=54.8996,[223474971]=5.14662,[223474993]=53.0064,[223474995]=4.06185,[223474997]=116.72,[223475019]=60.2318,[223475020]=40.391,[223475763]=7.81305,[223476096]=110.467,[223476097]=65.0339,[223476098]=48.8037,[223476099]=70.812,[223476100]=65.3987,[223476101]=84.6701,[223476120]=117.66,[223476125]=21.6787,[223476144]=83.4111,[223476145]=92.4614,[223476146]=107.68,[223476147]=75.5915,[223476148]=102.277,[223476149]=130.677,[223476170]=41.5918,[223476171]=55.349,[223476172]=49.9278,[223502592]=107.846,[223502594]=-6.30971,[223502596]=26.9473,[223502597]=74.9116,[223502616]=90.8332,[223502664]=34.0949,[223503744]=139.865,[223503746]=92.913,[223503747]=24.5044,[223503768]=131.55,[223503792]=14.4693,[223503797]=157.262,[223503820]=4.5029,[223503821]=83.3719,[223511040]=179.496,[223511424]=142.463,[223511808]=57.455,[223512576]=168.041,[223512578]=20.377,[223515648]=124.145,[223515650]=21.2693,[223516032]=127.46,[223516800]=117.837,[223516801]=38.7956,[223516804]=24.2964,[223517184]=144.073,[223517185]=120.677,[223517187]=5.66347,[223517189]=23.4516,[223517235]=69.9809,[223517259]=114.941,[223517260]=49.6842,[223517568]=130.437,[223517569]=57.948,[223517592]=9.48973,[223517621]=55.6185,[223524864]=33.0331,[223525252]=7.53321,[223526400]=58.4255,[223526451]=14.0025,[223526452]=27.2061,[223526784]=22.8186,[223526859]=59.9086,[223529475]=41.4658,[223529476]=20.1838,[223529477]=7.31028,[223529496]=6.64279,[223529521]=1.69119,[223529522]=80.4617,[223529523]=10.7929,[223529546]=86.2791,[223529856]=64.7691,[223529857]=14.28,[223529858]=41.1102,[223529859]=33.0326,[223529860]=43.3158,[223529861]=65.0787,[223529905]=4.58784,[223529909]=43.9735,[223529931]=40.5929,[223529932]=5.94119,[223530291]=54.5768,[223530315]=92.179,[223530624]=63.8853,[223530625]=5.80377,[223530626]=59.9317,[223530627]=45.8862,[223530628]=36.1829,[223530629]=-21.9214,[223530648]=56.8595,[223530673]=40.3557,[223530675]=13.6912,[223530676]=56.7199,[223530698]=27.4077,[223531008]=67.7525,[223531009]=58.5714,[223531010]=63.6798,[223531011]=19.5007,[223531012]=22.9917,[223531013]=44.914,[223531032]=43.3943,[223531056]=74.0072,[223531059]=42.8875,[223531061]=82.0174,[223531082]=29.7609,[223531083]=49.2889,[223531084]=3.71007,[223531392]=95.4743,[223531393]=20.4959,[223531394]=97.6481,[223531416]=6.86299,[223531441]=75.3291,[223531443]=55.0304,[223531444]=42.5114,[223531466]=13.2469,[223531467]=11.2307,[223531468]=69.4348,[223552512]=190.085,[223552536]=155.383,[223552896]=132.35,[223552900]=6.33174,[223552973]=20.3778,[223554048]=143.684,[223557120]=36.4854,[223557123]=6.35667,[223557504]=48.607,[223557505]=27.2771,[223557509]=7.40935,[223557557]=-31.6617,[223557578]=23.7312,[223557888]=28.4037,[223557889]=28.1067,[223557891]=20.4468,[223558272]=40.7657,[223558273]=65.7504,[223558275]=69.4514,[223558276]=50.035,[223558344]=-4.32031,[223558656]=94.1585,[223558680]=44.9959,[223558709]=45.6453,[223558729]=111.39,[223558730]=4.1647,[223558731]=33.8033,[223559040]=87.2649,[223559041]=124.309,[223559064]=-2.92458,[223559088]=27.7733,[223559112]=82.3799,[223559114]=24.2584,[223622016]=46.1376,[223626624]=87.9887,[223627083]=82.5731,[223627396]=66.5893,[223627781]=177.026,[223628164]=119.047,[223628165]=25.01,[223640523]=20.9333,[223640834]=55.4232,[223641291]=18.429,[223641675]=14.6372,[223641984]=79.3254,[223642059]=4.73109,[223669248]=35.0642,[223669632]=53.6917,[223669680]=38.587,[223669682]=46.8344,[223669685]=15.4929,[223678848]=106.571,[223683456]=167.175,[223683458]=131.602,[223683459]=129.347,[223683460]=17.9466,[223692672]=1.36897,[223697280]=65.7961,[223697356]=14.9328,[223732608]=61.1282,[223732997]=16.3174,[223733376]=11.6792,[223734172]=50.4709,[223736832]=70.7022,[223737604]=65.568,[223737984]=18.9161,[223738059]=23.7676,[223738368]=113.937,[223738369]=98.7691,[223738442]=72.7071,[223738443]=143.319,[223738752]=126.547,[223738753]=117.713,[223738754]=38.7482,[223738756]=48.4216,[223738757]=14.6957,[223738803]=38.2248,[223738827]=122.816,[223746816]=12.3159,[223747968]=17.4177,[223748043]=9.98564,[223750656]=22.4216,[223750707]=34.7129,[223750730]=-30.8977,[223750731]=-20.3816,[223750732]=24.4155,[223751040]=90.9739,[223751424]=86.0745,[223751426]=8.97372,[223751808]=89.338,[223751882]=20.8295,[223751883]=57.843,[223752192]=43.9349,[223752194]=42.6453,[223752195]=72.7908,[223752196]=33.2576,[223752197]=31.6437,[223752240]=13.2674,[223752243]=-26.8616,[223752267]=58.4533,[223752576]=45.1889,[223752579]=31.6674,[223752581]=78.9594,[223752600]=0.882866,[223752625]=7.24356,[223752650]=29.0764,[223752651]=26.3291,[223752652]=47.839,[223773696]=6.19925,[223778688]=13.3573,[223779072]=97.3293,[223779075]=30.3651,[223779096]=37.8458,[223779456]=36.4255,[223779842]=39.8472,[223779912]=65.1064,[223780224]=52.9999,[223780227]=30.7101,[223780272]=8.398,[223780296]=16.1004,[223788288]=28.7794,[223789440]=153.868,[223789442]=47.0318,[223789515]=7.86838,[223792896]=115.34,[223792897]=128.841,[223792900]=60.1576,[223792901]=26.6043,[223794048]=203.054,[223794049]=135.127,[223794050]=84.5678,[223794051]=153.71,[223794052]=135.546,[223794053]=141.176,[223794122]=198.326,[223794123]=144.452,[223803264]=76.4777,[223806720]=66.9306,[223806721]=13.941,[223806722]=40.6018,[223806723]=74.9605,[223806745]=3.09831,[223806795]=31.085,[223807128]=4.73672,[223807872]=79.365,[223807873]=22.4079,[223807874]=78.9626,[223807875]=60.6367,[223807877]=77.3037,[223807896]=13.9236,[223807900]=37.7431,[223807921]=64.2553,[223807924]=5.38573,[223807946]=57.1239,[223807947]=15.9574,[223807948]=63.6965,[223829760]=8.04017,[223830917]=76.9742,[223834368]=12.7417,[223835523]=75.2789,[223835525]=60.8745,[223835568]=17.4795,[223843968]=9.79802,[223844356]=94.0889,[223844427]=24.9552,[223844811]=19.8698,[223848576]=132.124,[223848580]=52.515,[223848600]=56.7353,[223848651]=46.7093,[223848960]=107,[223848961]=39.2959,[223848964]=93.9585,[223848965]=111.789,[223849034]=40.4958,[223849344]=116.88,[223849348]=8.61932,[223849418]=122.993,[223857024]=2.81778,[223858176]=4.51699,[223858564]=1.25008,[223861248]=57.8087,[223861322]=-83.5061,[223861324]=31.9954,[223861632]=57.6794,[223861680]=26.1152,[223861682]=1.96589,[223861683]=136.087,[223861684]=39.6513,[223861685]=10.8195,[223861708]=25.0762,[223862016]=39.8233,[223862067]=26.0907,[223862400]=37.3826,[223862404]=10.3637,[223862448]=29.8262,[223862450]=29.7049,[223862452]=120.484,[223862475]=15.8658,[223862476]=3.64334,[223862784]=72.9253,[223862786]=78.6952,[223862787]=53.3084,[223862788]=58.7689,[223862833]=49.0838,[223862834]=66.2234,[223862837]=8.93261,[223862858]=-0.162264,[223862859]=27.1386,[223862860]=45.3249,[223863171]=27.899,[223863173]=36.102,[223863192]=-18.7274,[223863193]=5.40439,[223863219]=49.6254,[223863242]=98.0346,[223863243]=-72.7765,[223885825]=4.77071,[223888899]=81.4489,[223889280]=58.4521,[223890434]=83.6949,[223890480]=19.5954,[223953792]=40.0658,[223959552]=142.886,[223959627]=102.624,[223959939]=97.2296,[223959941]=33.9134,[223960012]=92.8154,[223972224]=30.2071,[223972226]=-27.8646,[223972228]=6.74051,[223972272]=20.5359,[223972275]=14.943,[223972299]=51.9402,[223972300]=26.7817,[223972611]=-5.61223,[223973376]=46.5721,[223973451]=31.3287,[223973760]=-1.67665,[223973762]=68.9501,[223973808]=-4.14619,[223973834]=35.529,[224001408]=56.5914,[224015232]=180.64,[224015233]=38.066,[224015236]=55.3756,[224015307]=92.4898,[224027906]=7.71872,[224027909]=31.001,[224027955]=7.7629,[224027956]=15.0192,[224029059]=5.31411,[224029061]=47.9158,[224029107]=5.38449,[224029130]=-20.6832,[224052168]=3.92243,[224056704]=5.27258,[224056707]=13.1028,[224064384]=134.534,[224065537]=35.1795,[224068613]=20.2865,[224068995]=43.1184,[224068997]=12.0108,[224069376]=21.9977,[224069760]=141.519,[224069835]=54.1469,[224070146]=155.418,[224070147]=129.708,[224070149]=126.549,[224070528]=178.055,[224070529]=112.066,[224070533]=57.6786,[224078208]=81.9475,[224078617]=48.8226,[224079365]=26.4221,[224079436]=13.511,[224079820]=15.1348,[224082432]=116.577,[224082435]=79.6615,[224082816]=72.1674,[224082817]=6.66612,[224082820]=24.8311,[224082867]=45.0764,[224082892]=56.81,[224083200]=67.9732,[224083201]=68.0165,[224083202]=51.769,[224083203]=46.1616,[224083204]=57.8193,[224083205]=65.4306,[224083251]=79.0984,[224083584]=25.5316,[224083586]=66.4898,[224083635]=46.0998,[224083968]=68.5977,[224083969]=73.848,[224083970]=17.065,[224083973]=73.5341,[224083992]=8.32793,[224084018]=14.5093,[224084021]=46.7107,[224084042]=26.8206,[224084043]=29.2123,[224084352]=69.27,[224084353]=58.8395,[224084354]=36.6855,[224084355]=64.0779,[224084356]=74.1651,[224084357]=72.7464,[224084376]=5.79837,[224084402]=77.0034,[224084403]=82.8302,[224084427]=59.6376,[224107392]=22.8218,[224107464]=5.01187,[224110080]=35.5311,[224110848]=87.6969,[224110850]=11.1245,[224110853]=27.9311,[224111616]=83.3672,[224111617]=40.0317,[224111618]=134.316,[224111619]=62.0065,[224111620]=23.0698,[224111621]=8.83486,[224111664]=45.1062,[224112000]=114.857,[224112002]=32.4612,[224112003]=64.5444,[224112005]=139.58,[224112072]=83.2684,[224112076]=0.886973,[224120068]=91.1721,[224121216]=23.1634,[224121218]=94.5939,[224124672]=141.652,[224124674]=35.5874,[224124675]=18.8588,[224124676]=66.0225,[224124677]=16.0102,[224125056]=124.026,[224125824]=181.169,[224125825]=162.963,[224125826]=180.634,[224125827]=171.894,[224125828]=121.01,[224125829]=99.4614,[224133888]=97.1945,[224135040]=15.1151,[224135045]=15.9796,[224138112]=8.47707,[224138496]=81.5071,[224138497]=60.8379,[224138499]=51.8414,[224138500]=62.2071,[224138501]=64.1647,[224138544]=49.3071,[224138545]=110.6,[224138546]=103.209,[224138547]=50.7356,[224138549]=54.441,[224138882]=83.0619,[224139264]=36.0104,[224139314]=40.5583,[224139648]=96.1727,[224139649]=95.5843,[224139650]=83.6912,[224139651]=63.533,[224139652]=65.632,[224139653]=72.0499,[224139698]=105.409,[224139699]=37.7056,[224139700]=6.58564,[224139722]=5.25569,[224139723]=55.044,[224166146]=33.4845,[224166147]=76.7157,[224166149]=35.9973,[224167296]=158.295,[224167297]=70.6353,[224167298]=71.9197,[224167299]=137.218,[224167301]=68.8087,[224174592]=208.548,[224175746]=6.40945,[224176128]=149.496,[224176131]=4.9381,[224176512]=9.49792,[224179200]=114.485,[224179275]=154.258,[224179584]=109.512,[224179968]=40.6919,[224179969]=30.4533,[224180352]=152.982,[224180357]=71.8668,[224180427]=67.2218,[224180736]=148.33,[224180737]=49.3616,[224180739]=7.23919,[224180740]=55.6263,[224180741]=99.6095,[224180812]=44.9612,[224181120]=154.351,[224181125]=107.638,[224188802]=0.611671,[224189235]=58.8896,[224190027]=10.7099,[224193024]=57.3859,[224193026]=14.6635,[224193028]=7.21996,[224193029]=9.41401,[224193072]=18.9279,[224193075]=50.3373,[224193408]=86.3506,[224193409]=71.3108,[224193410]=74.0092,[224193411]=56.0526,[224193412]=31.6296,[224193413]=8.44157,[224193458]=47.0773,[224193460]=35.6484,[224193482]=11.4958,[224193483]=47.1273,[224193792]=117.271,[224193793]=31.5062,[224193796]=13.8036,[224193797]=9.48486,[224193842]=59.055,[224193867]=35.6783,[224194176]=75.4759,[224194178]=31.1698,[224194180]=2.61158,[224194181]=67.2521,[224194205]=25.2934,[224194224]=-23.393,[224194226]=4.51231,[224194228]=60.0891,[224194229]=75.62,[224194251]=-38.3056,[224194252]=27.3862,[224194560]=62.0828,[224194563]=72.8076,[224194565]=44.7493,[224194612]=59.9054,[224194946]=71.007,[224194947]=60.2465,[224194949]=17.4615,[224194968]=47.7223,[224194969]=4.46513,[224194993]=107.711,[224216112]=138.006,[224216448]=51.681,[224217600]=50.9653,[224220675]=22.9368,[224220744]=57.7,[224220748]=7.01253,[224221056]=66.324,[224221057]=8.76323,[224221058]=42.4625,[224221132]=58.9472,[224221440]=57.029,[224221824]=68.7641,[224221826]=40.4737,[224221827]=68.3165,[224221829]=69.2802,[224221852]=36.3739,[224221872]=59.2653,[224222208]=120.715,[224222209]=77.4132,[224222210]=148.472,[224222211]=45.9198,[224222212]=60.9361,[224222213]=90.3069,[224222232]=2.07389,[224222236]=-1.22086,[224222256]=51.5821,[224222280]=131.009,[224222593]=65.0203,[224222595]=13.0567,[224222597]=170.115,[224305536]=-3.7133,[224305539]=38.6503,[224332416]=39.1473,[224333184]=2.16374,[224333186]=15.0577,[224360837]=2.23924,[224388480]=11.6327,[224388481]=9.39663,[224396160]=11.3157,[224400771]=58.9033,[224401541]=10.2984,[224401922]=41.7406,[224402304]=125.483,[224411525]=4.1543,[224414666]=15.8659,[224415050]=7.48667,[224415051]=3.95282,[224415360]=10.574,[224415434]=36.6835,[224415744]=62.3074,[224415796]=58.4258,[224415819]=20.004,[224416130]=55.9872,[224416132]=29.1592,[224416133]=1.60444,[224416152]=28.5838,[224416153]=31.2969,[224416176]=10.549,[224416202]=53.8976,[224416203]=-12.3054,[224416204]=-8.27663,[224442240]=82.3473,[224442264]=38.1799,[224442312]=-14.9934,[224443464]=21.3212,[224443777]=57.9909,[224443779]=42.4309,[224443780]=32.2037,[224443824]=13.4719,[224443828]=13.0865,[224443848]=16.9633,[224443851]=16.4562,[224443853]=-11.4757,[224451840]=12.6591,[224456448]=105.59,[224457600]=118.771,[224457603]=88.8063,[224457605]=19.2823,[224466820]=14.4576,[224470272]=199.398,[224470273]=28.1514,[224470275]=18.0419,[224471426]=97.2704,[224471429]=86.963,[224471473]=26.3142,[224471475]=42.5673,[224471477]=-11.201,[224471498]=-0.206929,[224471499]=20.4523,[224471500]=1.75195,[224497924]=75.7926,[224499072]=77.575,[224507979]=76.5588,[224508363]=62.2062,[224510976]=96.852,[224511051]=55.24,[224511361]=8.65707,[224511363]=84.2777,[224512128]=71.1383,[224512177]=6.44137,[224512203]=37.6991,[224512587]=55.9767,[224512896]=68.6225,[224520627]=2.15711,[224521011]=1.64579,[224524801]=43.2093,[224525184]=170.221,[224525185]=33.382,[224525954]=23.4416,[224525957]=65.3172,[224526002]=29.237,[224526026]=13.6751,[224526336]=5.9327,[224526338]=56.5183,[224526341]=10.2954,[224526384]=73.1718,[224526387]=0.358332,[224526389]=5.35827,[224526411]=9.18716,[224526412]=53.6608,[224549378]=2.51272,[224549381]=7.7286,[224549448]=6.08468,[224552880]=41.7072,[224553601]=56.6898,[224553986]=73.5616,[224554036]=24.6179,[224554056]=18.2008,[224635443]=28.278,[224635780]=-7.27822,[224635824]=-10.8893,[224635825]=7.55637,[224635828]=14.8167,[224636211]=61.487,[224636928]=43.7975,[224636933]=1.96355,[224636979]=36.093,[224636980]=20.1005,[224637312]=40.2368,[224637364]=5.42038,[224664960]=109.979,[224691456]=61.7758,[224691457]=50.3452,[224691458]=35.5706,[224691459]=52.2522,[224691460]=57.0676,[224691461]=57.7619,[224692608]=9.26847,[224692610]=-8.85252,[224719488]=9.00334,[224720328]=96.1538,[224732549]=35.4379,[224732928]=5.2907,[224733698]=71.213,[224733699]=171.595,[224733700]=31.4669,[224733771]=91.2858,[224733772]=8.09127,[224734080]=103.34,[224734082]=39.484,[224734085]=103.206,[224734156]=64.7843,[224745984]=47.5949,[224746368]=37.9491,[224746369]=57.9829,[224746370]=67.3235,[224746373]=57.4174,[224746392]=59.9612,[224746752]=59.9538,[224746753]=12.4084,[224746754]=32.7235,[224746757]=37.5508,[224746776]=22.2549,[224746803]=5.27751,[224747137]=17.2737,[224747210]=92.2058,[224747520]=46.7731,[224747521]=41.6971,[224747522]=96.8117,[224747525]=35.4973,[224747569]=7.51515,[224747572]=41.3089,[224747594]=125.342,[224747595]=49.2871,[224747596]=32.7905,[224747904]=73.3743,[224747905]=22.7449,[224747906]=34.5562,[224747907]=27.0284,[224747952]=31.6902,[224747955]=25.5882,[224747957]=43.9486,[224747978]=29.582,[224747979]=105.92,[224747980]=14.7849,[224770565]=14.3964,[224773632]=10.5488,[224774018]=67.0086,[224774404]=28.795,[224774451]=16.9245,[224774784]=56.9844,[224774789]=76.1076,[224775168]=85.3015,[224775169]=39.0315,[224775172]=10.6086,[224775173]=35.9416,[224775216]=88.1539,[224775244]=53.6211,[224775552]=81.7141,[224775553]=136.893,[224775554]=31.9184,[224775556]=50.2233,[224775576]=10.4689,[224784768]=90.1327,[224788224]=54.899,[224789376]=47.3423,[224789378]=116.036,[224797440]=25.9703,[224798596]=26.4255,[224802048]=57.3637,[224802049]=54.382,[224802050]=43.9121,[224802051]=50.7635,[224802052]=10.1333,[224802053]=55.6029,[224802099]=19.737,[224802123]=15.7822,[224803201]=10.3896,[224803202]=44.5145,[224803203]=10.759,[224803205]=106.968,[224803251]=98.5541,[224803275]=48.1623,[224826244]=19.4591,[224829696]=25.0482,[224830848]=51.3291,[224830849]=70.4041,[224830851]=59.4265,[224830853]=129.644,[224839680]=11.1039,[224839685]=13.217,[224842752]=44.4134,[224843136]=53.4613,[224843141]=22.4793,[224843904]=83.3891,[224843905]=33.4131,[224843909]=23.4259,[224843979]=35.3114,[224844289]=56.1297,[224851971]=123.128,[224852352]=95.2031,[224852403]=108.07,[224852427]=95.0156,[224852736]=10.1585,[224852737]=12.8475,[224852787]=76.9743,[224853504]=58.2599,[224856576]=6.78907,[224856577]=30.0713,[224856578]=62.8995,[224856579]=43.1106,[224856627]=11.4668,[224856651]=57.9648,[224856960]=66.571,[224856961]=62.6848,[224856962]=79.2607,[224856964]=42.3804,[224856965]=20.568,[224857011]=76.6263,[224857012]=4.87925,[224857346]=45.2352,[224857728]=46.7808,[224857731]=96.218,[224857778]=31.5149,[224857803]=8.3685,[224858112]=97.0721,[224858117]=2.40147,[224858136]=70.9206,[224858163]=102.976,[224858164]=5.4365,[224858186]=50.1208,[224858187]=4.96072,[224858496]=46.4182,[224858501]=61.3846,[224880000]=30.4357,[224884224]=28.6578,[224884225]=24.0429,[224884296]=19.5493,[224884611]=8.14354,[224884613]=42.4522,[224885376]=90.0082,[224885377]=8.23897,[224885379]=53.4503,[224885760]=108.525,[224885762]=59.3509,[224885808]=80.8071,[224885832]=19.4928,[224944896]=15.124,[224945664]=43.1759,[224945666]=77.9094,[224945669]=6.58736,[224946048]=112.156,[224946052]=15.7404,[224946077]=31.109,[224949121]=88.7927,[224949122]=47.3426,[224949123]=13.6062,[224949124]=45.0023,[224949125]=27.8507,[224949195]=28.8605,[224949504]=68.332,[224949528]=17.0036,[224949579]=27.1109,[224950272]=88.66,[224950277]=3.96039,[224950346]=18.6005,[224950347]=82.9063,[224950656]=12.3623,[224950657]=5.25038,[224950731]=38.6021,[224951424]=1.39161,[224951811]=1.05333,[224953803]=70.7901,[224954885]=36.1606,[224957952]=-5.10237,[224957955]=57.3319,[224958336]=-12.7165,[224958338]=-7.84051,[224958339]=-66.0513,[224958341]=-3.25027,[224958387]=0.387171,[224958720]=-6.1793,[224958723]=-55.3119,[224958724]=-38.3042,[224958771]=14.874,[224958795]=-18.478,[224958796]=-23.0195,[224959104]=8.02581,[224959109]=-30.0297,[224959128]=0.943579,[224959490]=-3.7392,[224959492]=-58.5938,[224959493]=-129.848,[224959538]=-25.5941,[224959872]=13.3109,[224959875]=30.9199,[224959898]=2.76721,[224959899]=21.7836,[224959923]=2.68152,[224959946]=15.641,[224959947]=-151.573,[224960642]=-1.87405,[224961024]=5.13359,[224962560]=5.80022,[224962561]=-7.55236,[224962564]=-30.3022,[224962565]=-3.3968,[224962589]=10.7575,[224962608]=-18.8381,[224962611]=-2.21636,[224962635]=-37.3515,[224962944]=0.862541,[224962945]=20.1813,[224962948]=28.0298,[224962969]=-10.3732,[224962972]=46.4677,[224962992]=-34.3375,[224962993]=21.9205,[224962995]=3.34026,[224963018]=13.2986,[224963019]=4.35923,[224963020]=-0.772071,[224963328]=22.8731,[224963329]=0.27308,[224963332]=33.2404,[224963333]=8.5912,[224963352]=18.8184,[224963354]=36.4215,[224963377]=5.609,[224963380]=1.50855,[224963403]=-7.71982,[224963404]=14.7012,[224963712]=0.452838,[224963713]=22.8524,[224963716]=7.18402,[224963736]=4.33736,[224963741]=-68.0162,[224964096]=60.7766,[224964097]=-45.4809,[224964098]=14.0542,[224964099]=2.1537,[224964100]=0.390282,[224964120]=57.4095,[224964121]=16.5918,[224964122]=-50.6364,[224964123]=-29.7756,[224964125]=1.39709,[224964144]=-5.42674,[224964145]=-7.713,[224964146]=26.5028,[224964147]=-10.0459,[224964148]=-18.2316,[224964149]=-7.3783,[224964171]=26.5241,[224964172]=20.3401,[224964480]=43.8439,[224964481]=-9.03475,[224964482]=7.3239,[224964484]=20.6779,[224964485]=19.7224,[224964505]=31.8217,[224964509]=0.807414,[224964529]=17.1496,[224964554]=46.4731,[224964555]=-102.078,[224964556]=6.09465,[224964915]=2.38143,[224965248]=-55.4837,[224965249]=14.2249,[224965272]=-14.3655,[224965296]=12.0853,[224965299]=-15.5942,[224965632]=3.33441,[224965633]=1.27964,[224965635]=1.51219,[224965637]=-8.54349,[224965656]=-23.8448,[224965661]=27.8604,[224965707]=-10.9986,[224965708]=1.84274,[224967168]=-40.8757,[224967173]=29.3896,[224967192]=-102.359,[224967193]=6.50386,[224967553]=5.71134,[224967555]=-17.6437,[224967556]=-10.3666,[224967576]=20.7733,[224967605]=13.3316,[224967627]=-0.231653,[224967936]=37.4431,[224967937]=7.70084,[224967939]=-21.0145,[224967940]=14.2262,[224967960]=-55.2807,[224967965]=33.6362,[224967984]=18.5611,[224968010]=28.2966,[224968320]=2.54881,[224968321]=1.08363,[224968324]=-44.0253,[224968345]=13.7581,[224968704]=-0.523171,[224968705]=-5.24977,[224968706]=-27.42,[224968707]=-20.6104,[224968708]=-5.34451,[224968728]=-33.2192,[224968729]=0.273947,[224968730]=-4.79923,[224968732]=7.13798,[224968752]=-3.28733,[224968753]=5.11336,[224968754]=2.93833,[224968757]=-9.19816,[224968778]=0.49599,[224968779]=-31.5032,[224969088]=0.179492,[224969089]=-21.9172,[224969090]=-10.7187,[224969091]=-18.871,[224969092]=-29.9027,[224969093]=-8.71092,[224969112]=5.25113,[224969113]=-26.7363,[224969114]=-13.3343,[224969115]=-7.44479,[224969117]=-0.364371,[224969136]=-20.6328,[224969137]=-0.179786,[224969139]=-20.5394,[224969141]=-12.5806,[224969162]=-0.429979,[224969163]=-12.831,[224969164]=-27.8972,[224969496]=-4.08847,[224969858]=57.12,[224970240]=21.3982,[224986824]=-114.664,[224987136]=14.2537,[224987160]=65.0006,[224987520]=34.0767,[224990208]=3.60412,[224990592]=16.5747,[224990596]=20.4314,[224990597]=24.4622,[224990616]=1.55967,[224990640]=40.7455,[224990976]=15.5764,[224991024]=12.1168,[224991744]=32.0083,[224991748]=4.32617,[224991749]=7.43327,[224991768]=-17.0075,[224991795]=-44.1819,[224991816]=-10.7676,[224991818]=-0.369779,[224992128]=23.113,[224992129]=6.21884,[224992200]=17.9568,[224993284]=14.2453,[224995200]=22.0194,[224995584]=42.8423,[224995608]=16.5869,[224995656]=8.98455,[224996808]=-0.465513,[224996812]=2.48519,[225000192]=7.37213,[225001347]=62.7023,[225004800]=92.8705,[225004801]=40.4929,[225004803]=4.81486,[225005953]=6.10438,[225014020]=2.28171,[225014021]=1.89482,[225015168]=-16.9892,[225015170]=24.5127,[225015172]=15.075,[225015173]=63.4305,[225015194]=5.78405,[225015242]=-6.94078,[225015243]=-137.155,[225015244]=-5.32376,[225016320]=40.0605,[225018624]=30.5067,[225018626]=-1.7458,[225018627]=12.2408,[225018629]=64.6357,[225018648]=28.0523,[225018651]=-13.2993,[225018672]=39.5684,[225018674]=-0.766818,[225018699]=11.2705,[225019776]=34.7894,[225019777]=27.5769,[225019778]=17.7156,[225019779]=-58.5092,[225019780]=8.14513,[225019781]=33.9185,[225019800]=0.649784,[225019801]=-58.9319,[225019803]=46.684,[225019824]=-87.8122,[225019825]=5.49394,[225019850]=-111.986,[225019851]=12.6313,[225020928]=35.2339,[225020931]=6.63785,[225020932]=5.49239,[225020954]=3.86198,[225021003]=-5.79404,[225022848]=20.7925,[225023232]=44.539,[225023233]=25.9773,[225023235]=45.2588,[225023236]=54.2614,[225023237]=48.9829,[225023256]=86.1214,[225023259]=8.75059,[225024000]=-3.13999,[225024384]=-9.63511,[225024385]=6.21594,[225024386]=5.21605,[225024387]=-11.6569,[225024388]=-7.34656,[225024389]=13.1856,[225024408]=9.65903,[225024433]=17.6493,[225024458]=33.5333,[225024459]=-2.77803,[225025539]=17.8053,[225041666]=-706.915,[225042818]=22.1153,[225042840]=19.5149,[225042888]=-2.48447,[225046274]=-4.22367,[225046276]=20.7512,[225047424]=62.4987,[225048580]=15.0734,[225052032]=20.9345,[225052056]=-1.73852,[225052057]=11.8276,[225055104]=0.139973,[225055155]=9.34106,[225055488]=1.4567,[225055538]=10.2465,[225055539]=0.0485578,[225055564]=18.1563,[225056258]=77.5517,[225056282]=32.0662,[225056307]=102.767,[225056640]=158.624,[225056644]=36.5784,[225056645]=28.4193,[225056664]=99.9741,[225056691]=72.7496,[225056716]=57.2743,[225059712]=22.2095,[225059787]=45.8554,[225059788]=6.7007,[225060096]=111.386,[225060097]=19.6843,[225060101]=28.474,[225060120]=24.712,[225060147]=47.5678,[225060171]=63.8249,[225060480]=5.90102,[225060864]=84.8918,[225060869]=6.25053,[225060915]=80.6047,[225060939]=9.90711,[225061248]=110.175,[225061249]=101.136,[225061250]=2.25826,[225061253]=3.83626,[225061272]=131.289,[225061299]=123.368,[225061323]=132.956,[225061324]=1.58587,[225062400]=14.408,[225062403]=7.55441,[225064011]=81.3862,[225064395]=86.9465,[225065472]=45.7897,[225068544]=-5.18706,[225068549]=-0.240775,[225068568]=5.15593,[225068931]=-16.6136,[225068933]=-53.428,[225068976]=-2.38017,[225068978]=-0.932497,[225068979]=-4.02294,[225069003]=1.67784,[225069312]=57.0278,[225069317]=28.6658,[225069336]=1.69267,[225069341]=2.21519,[225069360]=-11.2937,[225069363]=-20.5062,[225069386]=25.7961,[225069696]=5.6507,[225069699]=-33.5505,[225069720]=9.46375,[225069748]=-25.967,[225070080]=-4.61926,[225070082]=-44.8815,[225070083]=-47.104,[225070085]=-6.72997,[225070104]=-16.0373,[225070131]=-62.193,[225070154]=39.7086,[225070155]=44.1508,[225070464]=19.0018,[225070466]=-85.8145,[225070467]=19.6042,[225070468]=-27.662,[225070469]=10.01,[225070488]=22.338,[225070492]=14.4797,[225070512]=-87.6316,[225070514]=9.58921,[225070515]=-25.104,[225070539]=5.65288,[225070922]=1.27019,[225071232]=61.0615,[225071256]=-19.6095,[225073153]=34.66,[225073154]=74.5819,[225073201]=13.963,[225073226]=-7.80206,[225073227]=-3.97521,[225073536]=65.9335,[225073537]=29.8607,[225073538]=0.474564,[225073539]=31.3911,[225073563]=-34.9884,[225073587]=17.2521,[225073610]=29.9633,[225073920]=56.3708,[225073969]=33.0122,[225073971]=33.4644,[225073994]=11.1727,[225073995]=11.4136,[225073996]=36.7046,[225074304]=40.5714,[225074305]=-28.736,[225074306]=-19.1178,[225074307]=42.238,[225074329]=68.0319,[225074331]=1.12705,[225074352]=20.8629,[225074355]=45.8846,[225074380]=-52.5197,[225074688]=25.8797,[225074690]=-12.6422,[225074691]=-1.34063,[225074692]=4.94434,[225074693]=30.0649,[225074712]=19.6893,[225074713]=-0.495709,[225074717]=4.19602,[225074736]=-21.8443,[225074737]=0.495359,[225074738]=30.8719,[225074739]=-32.4919,[225074762]=15.6533,[225074763]=11.2885,[225075072]=32.3223,[225075073]=43.5258,[225075074]=-17.9559,[225075075]=9.98943,[225075076]=48.4588,[225075077]=40.2634,[225075096]=35.116,[225075097]=6.98222,[225075099]=9.83527,[225075100]=-11.3101,[225075120]=-6.01381,[225075121]=14.3399,[225075122]=0.164369,[225075123]=42.088,[225075125]=-14.7785,[225075147]=-28.6715,[225075148]=15.7165,[225075456]=-58.2617,[225075459]=2.68377,[225075840]=32.3439,[225075864]=19.6617,[225075891]=64.2786,[225075915]=8.74384,[225076224]=6.32358,[225076248]=18.5803,[225076299]=13.5963,[225077760]=-58.2578,[225077765]=8.3236,[225077784]=-13.6913,[225077785]=14.9413,[225077787]=-49.7505,[225077811]=-13.4822,[225077835]=-1.576,[225078144]=-14.9499,[225078145]=113.909,[225078146]=8.657,[225078148]=93.8185,[225078168]=0.307915,[225078169]=7.27541,[225078170]=3.78761,[225078193]=32.2344,[225078195]=-61.9631,[225078196]=-7.56218,[225078197]=0.0193276,[225078218]=-30.5993,[225078219]=31.2115,[225078528]=33.3739,[225078529]=42.5724,[225078530]=-8.04564,[225078532]=-6.37474,[225078552]=50.3261,[225078553]=19.3442,[225078554]=33.4327,[225078576]=36.4154,[225078581]=-8.26126,[225078604]=7.19613,[225078912]=-0.499971,[225078913]=-9.09258,[225078914]=-55.4305,[225078937]=-24.8718,[225078940]=-20.6434,[225078961]=-0.89694,[225078962]=-0.731804,[225078987]=-9.84447,[225078988]=-13.7053,[225079296]=7.66366,[225079297]=-14.7497,[225079298]=-12.3946,[225079300]=-25.4428,[225079301]=1.09873,[225079320]=21.8851,[225079321]=-16.9837,[225079344]=3.04638,[225079345]=-20.3674,[225079346]=12.2714,[225079347]=6.17503,[225079348]=10.2333,[225079349]=21.7587,[225079370]=-17.9141,[225079371]=-32.318,[225079372]=-27.8849,[225079680]=-27.0239,[225079681]=12.2989,[225079682]=-20.832,[225079683]=7.02855,[225079684]=15.3461,[225079685]=26.65,[225079705]=10.8414,[225079706]=78.4974,[225079728]=-12.9204,[225079729]=2.27139,[225079731]=-9.40822,[225079732]=-10.9179,[225079733]=27.1659,[225079754]=7.14073,[225079755]=-31.5664,[225079756]=16.2088,[225080064]=-2.74064,[225080472]=31.567,[225080883]=25.1063,[225096192]=-44.7098,[225096652]=-34.0602,[225097418]=12.2195,[225097728]=41.13,[225097757]=1.21679,[225101184]=59.7102,[225101568]=197.603,[225101592]=132.881,[225101952]=-8.57933,[225102336]=40.981,[225102340]=1.80764,[225102408]=38.274,[225102411]=10.2437,[225102720]=36.5961,[225102770]=65.1385,[225103896]=33.4445,[225105792]=79.2786,[225106181]=15.0359,[225106560]=-28.1866,[225106563]=1.78394,[225106946]=37.068,[225106968]=50.2258,[225106971]=1.34252,[225106992]=1.72245,[225107017]=-44.9878,[225107019]=28.2166,[225107328]=21.9325,[225107376]=20.5041,[225110784]=11.0932,[225111936]=88.0572,[225111938]=64.3626,[225111960]=19.8297,[225112011]=13.1705,[225116544]=97.963,[225116619]=4.37142,[225116620]=9.70485,[225120024]=91.4028,[225120075]=101.659,[225124608]=57.4654,[225124611]=-21.9374,[225124612]=20.0634,[225125760]=63.7509,[225125786]=-68.6684,[225126912]=30.0083,[225126963]=4.44716,[225129216]=65.1566,[225129220]=7.45815,[225129240]=13.1514,[225129264]=-19.1265,[225129265]=5.96038,[225129267]=-18.0955,[225129291]=12.7537,[225130368]=46.5629,[225130369]=-52.7823,[225130371]=1.34442,[225130373]=3.57143,[225130392]=20.8003,[225130396]=13.8284,[225130416]=-13.879,[225130418]=-2.58931,[225130419]=19.6168,[225130420]=18.2486,[225130442]=29.9741,[225130443]=5.94895,[225130444]=-9.41364,[225131521]=99.0313,[225131571]=4.75492,[225133824]=1.14181,[225133825]=54.8145,[225133827]=23.6341,[225133848]=-3.95723,[225133851]=1.88375,[225133872]=13.9329,[225133876]=82.7287,[225133899]=22.7247,[225134976]=-10.8434,[225134977]=7.438,[225134978]=-35.7666,[225134979]=4.22611,[225135000]=-7.13475,[225135024]=14.0484,[225135025]=12.3446,[225135027]=30.0662,[225135028]=-4.67144,[225135029]=13.7647,[225135050]=21.4308,[225135051]=18.5356,[225135052]=-2.17217,[225136128]=-13.7787,[225136177]=-26.9578,[225136178]=-23.2478,[225153408]=102.312,[225153457]=35.2612,[225158019]=6.84545,[225166466]=56.3907,[225166848]=118.926,[225166850]=47.2145,[225168384]=78.4995,[225169920]=23.5925,[225169922]=6.74682,[225169924]=7.50509,[225169994]=22.4808,[225170304]=121.753,[225170355]=18.0996,[225171072]=1.49217,[225171074]=-1.98688,[225171146]=7.56342,[225171457]=101.19,[225171531]=4.54829,[225171844]=20.0581,[225172608]=129.339,[225176064]=109.878,[225176453]=96.7375,[225179140]=11.842,[225179141]=2.63241,[225179211]=-18.0615,[225179212]=0.327295,[225179520]=-6.96111,[225179522]=-5.19517,[225179523]=-51.8469,[225179525]=24.5179,[225179595]=-7.43147,[225180292]=4.18735,[225180672]=9.41808,[225180675]=14.1141,[225180723]=0.708117,[225181130]=56.717,[225181824]=57.5595,[225181826]=80.3691,[225181829]=54.6024,[225181875]=9.02247,[225181900]=19.9052,[225183744]=-14.0121,[225183746]=-9.94422,[225183747]=2.82859,[225183795]=-42.9981,[225183818]=12.3388,[225183819]=7.1952,[225183820]=17.0989,[225184129]=24.0242,[225184131]=7.82726,[225184132]=18.8985,[225184133]=-13.5536,[225184155]=2.23665,[225184179]=-1.19224,[225184202]=-4.06014,[225184203]=26.1398,[225184204]=35.8965,[225184515]=-4.36388,[225184517]=39.5423,[225184539]=-2.29469,[225184563]=17.1276,[225184587]=18.7435,[225184588]=18.9629,[225184896]=26.8516,[225184898]=-5.16429,[225184899]=29.1754,[225184900]=-59.134,[225184944]=-51.0036,[225184945]=-28.8022,[225184970]=54.7386,[225184971]=-109.781,[225184972]=-11.2986,[225185280]=-2.42423,[225185282]=3.94782,[225185283]=-6.38452,[225185284]=-30.8165,[225185285]=11.66,[225185304]=20.1649,[225185305]=16.6851,[225185306]=9.69572,[225185328]=-141.73,[225185331]=4.03515,[225185354]=-16.0233,[225185355]=45.2246,[225185356]=-30.397,[225185664]=-12.1088,[225185665]=17.9542,[225185667]=-24.8147,[225185668]=11.0992,[225185669]=13.4289,[225185689]=34.4671,[225185738]=47.2296,[225185740]=-14.3958,[225186049]=-72.1955,[225186123]=-79.2145,[225186432]=-16.27,[225186434]=30.9274,[225186436]=-54.9494,[225186483]=-44.3406,[225186818]=25.3121,[225188352]=4.05393,[225188353]=1.61245,[225188354]=-0.386719,[225188355]=4.02487,[225188356]=-3.29462,[225188357]=14.1438,[225188400]=-19.2469,[225188403]=-2.30637,[225188426]=-21.341,[225188427]=21.8697,[225188428]=-4.82518,[225188736]=-6.6765,[225188737]=25.9762,[225188739]=32.3519,[225188761]=18.3714,[225188787]=19.1646,[225188810]=-3.96155,[225188812]=10.9519,[225189121]=-23.5579,[225189124]=-3.95028,[225189144]=-16.9522,[225189195]=52.5107,[225189196]=54.7335,[225189505]=6.45081,[225189506]=-3.1444,[225189507]=-4.61973,[225189528]=3.46983,[225189552]=-0.647209,[225189553]=16.2998,[225189578]=-6.84897,[225189579]=-37.3528,[225189580]=1.8687,[225189888]=-4.04474,[225189889]=-17.2468,[225189890]=-9.67122,[225189891]=-12.1804,[225189892]=1.10366,[225189893]=-11.3202,[225189912]=11.5554,[225189916]=7.4218,[225189936]=21.9454,[225189939]=10.4234,[225189962]=-42.5908,[225189963]=-9.38472,[225189964]=-4.83349,[225190272]=12.8349,[225190275]=-1.58742,[225190346]=18.5264,[225190348]=15.0265,[225190656]=-3.18157,[225190661]=-0.606833,[225190680]=-1.62418,[225190731]=-0.484593,[225191115]=-0.321085,[225207987]=9.81119,[225208320]=22.6441,[225208321]=-46.6417,[225208322]=-37.7139,[225208325]=1.06257,[225208344]=22.0508,[225208392]=0.822836,[225208706]=20.0467,[225208752]=3.32642,[225208776]=41.3088,[225209472]=3.10259,[225209904]=7.06554,[225211392]=10.2577,[225211776]=-10.6343,[225211780]=8.18881,[225211800]=11.0595,[225211848]=38.7718,[225212546]=-24.7192,[225212620]=3.04645,[225212928]=3.6421,[225212976]=30.1468,[225213001]=-14.8234,[225213002]=27.7432,[225213384]=-41.3108,[225213386]=-29.0569,[225214080]=83.6914,[225214157]=22.5969,[225216387]=-2.04269,[225216432]=3.60146,[225217224]=24.8381,[225217536]=-3.33426,[225217537]=-9.03971,[225217538]=0.485121,[225217608]=-4.48963,[225239808]=-13.7798,[225239809]=17.0741,[225239832]=23.388,[225240961]=-5.31569,[225240963]=12.1158,[225240985]=19.2417,[225242112]=-2.57591,[225242113]=-3.39997,[225242115]=-4.48425,[225243699]=-3.0039,[225244416]=1.19491,[225245568]=-0.0557275,[225245569]=0.962122,[225245571]=-4.06278,[225245620]=1.86428,[225264005]=79.4919,[225275904]=5.7049,[225276696]=3.51481,[225277442]=89.5595,[225277824]=111.649,[225280512]=20.0641,[225280514]=23.8932,[225280516]=19.0497,[225280896]=22.4808,[225280897]=65.1761,[225280899]=16.4863,[225280900]=16.0349,[225280901]=30.5944,[225281280]=120.425,[225282048]=169.883,[225282122]=29.6847,[225282432]=53.9822,[225285888]=80.6892,[225289728]=65.0899,[225289733]=3.69163,[225289779]=-86.4643,[225290116]=57.7399,[225290139]=-9.03471,[225290141]=4.08467,[225290496]=-5.60365,[225290498]=-4.2608,[225290499]=17.0411,[225290501]=7.87984,[225290525]=1.25152,[225290880]=45.0973,[225290904]=-3.78789,[225291264]=7.9441,[225291268]=-248.48,[225291269]=35.3983,[225291288]=17.3259,[225291312]=4.68134,[225291314]=29.6679,[225291315]=-0.832011,[225291339]=-51.1189,[225291648]=9.3642,[225291651]=-47.5783,[225291652]=10.7001,[225291653]=17.577,[225291674]=28.099,[225291699]=6.85678,[225291724]=5.86739,[225292800]=1.87731,[225292824]=-99.3773,[225292826]=9.58185,[225292875]=9.7467,[225294337]=20.4395,[225294338]=10.6054,[225294339]=13.4058,[225294360]=-33.7532,[225294361]=4.4085,[225294387]=75.7067,[225294720]=28.5979,[225294721]=-54.5411,[225294723]=7.48515,[225294724]=9.48351,[225294725]=34.7553,[225294744]=39.2098,[225294748]=0.572792,[225294749]=19.2809,[225294768]=22.3739,[225294772]=44.4714,[225294794]=18.4759,[225294795]=23.3293,[225294796]=18.4576,[225295104]=25.0255,[225295106]=3.90118,[225295108]=54.0961,[225295128]=66.9236,[225295129]=1.80287,[225295132]=-1.61464,[225295133]=22.2203,[225295152]=-8.30465,[225295155]=-9.52503,[225295157]=-0.620123,[225295178]=10.2508,[225295180]=-30.8525,[225295492]=34.8249,[225295516]=1.32516,[225295540]=12.1743,[225295541]=5.18664,[225295872]=-12.4758,[225295873]=4.94014,[225295874]=0.483828,[225295875]=-18.9865,[225295877]=23.553,[225295897]=37.0103,[225295900]=-24.9353,[225295920]=7.68616,[225295921]=-15.5794,[225295922]=-6.32694,[225295924]=5.31493,[225295946]=-1.47411,[225295947]=-6.71411,[225295948]=5.47097,[225296256]=-3.14863,[225296257]=3.84895,[225296258]=7.15281,[225296259]=-46.6718,[225296260]=20.929,[225296261]=32.5823,[225296280]=-2.62315,[225296283]=-28.3484,[225296285]=27.4394,[225296304]=-32.6658,[225296305]=-11.6307,[225296309]=12.7675,[225296330]=-20.3413,[225296331]=-45.3403,[225296332]=-30.02,[225297025]=7.97351,[225297410]=14.166,[225297412]=25.5152,[225297459]=1.13186,[225297483]=1.92532,[225298945]=1.24052,[225298968]=-27.3899,[225298995]=43.392,[225299328]=26.6598,[225299329]=-12.5654,[225299332]=15.3778,[225299333]=-25.3839,[225299352]=20.971,[225299378]=3.91462,[225299402]=1.72859,[225299403]=14.6925,[225299404]=-17.6147,[225299712]=13.681,[225299713]=28.0497,[225299714]=1.58075,[225299716]=14.7112,[225299717]=17.9149,[225299738]=76.6861,[225299762]=26.13,[225299787]=-2.15778,[225300096]=-9.85564,[225300097]=12.592,[225300099]=-64.1993,[225300120]=15.1115,[225300124]=-57.796,[225300147]=-0.813899,[225300480]=0.587728,[225300481]=-13.7926,[225300482]=-3.39179,[225300483]=-8.4662,[225300484]=0.978067,[225300485]=-1.77655,[225300504]=5.61346,[225300505]=2.65239,[225300506]=-12.4092,[225300509]=-6.85214,[225300528]=-7.81356,[225300533]=-29.4412,[225300554]=-110.873,[225300555]=4.75716,[225300864]=11.9012,[225300865]=-9.2067,[225300866]=-11.6703,[225300867]=-16.1068,[225300869]=-17.2343,[225300888]=4.32921,[225300889]=-28.2128,[225300891]=6.76151,[225300912]=-17.9136,[225300913]=15.2463,[225300914]=-1.26876,[225300915]=-3.74695,[225300938]=10.2814,[225300939]=10.1091,[225300940]=-3.59115,[225301249]=0.0258764,[225301633]=24.561,[225301635]=-0.0762075,[225302016]=17.9528,[225302067]=-20.4468,[225320115]=3.37987,[225320448]=1.97027,[225322032]=-1.06352,[225322369]=42.0012,[225322371]=-0.831678,[225322753]=24.3298,[225322800]=19.8936,[225323520]=6.64482,[225323544]=6.04778,[225323592]=31.3801,[225323904]=-13.1349,[225323928]=-35.4729,[225323929]=18.0207,[225323952]=-5.4123,[225323976]=63.4584,[225325080]=-0.217142,[225326593]=4.936,[225326616]=5.97176,[225326981]=0.848221,[225327049]=0.633232,[225327433]=17.1702,[225328129]=10.8593,[225328176]=0.67797,[225328512]=-0.0626593,[225328515]=-0.343518,[225328540]=-0.325283,[225328584]=33.3035,[225331972]=64.1715,[225341184]=10.9072,[225345795]=132.888,[225345816]=98.1934,[225345843]=0.945589,[225346944]=-0.341837,[225346947]=32.7158,[225346948]=34.9533,[225346971]=0.693542,[225348098]=38.0146,[225348100]=1.42947,[225350016]=65.0607,[225350400]=82.2568,[225350401]=35.9825,[225350403]=60.2792,[225350405]=66.5022,[225350424]=30.238,[225350429]=32.7483,[225350450]=-4.25183,[225351552]=40.6474,[225351553]=17.9215,[225351554]=-5.59625,[225351555]=3.55152,[225351556]=-5.20348,[225351557]=9.19298,[225351576]=22.4196,[225351577]=-6.0484,[225351603]=26.764,[225351604]=12.8278,[225352704]=28.9608,[225352728]=2.05662,[225355008]=-36.3915,[225355009]=25.5359,[225355011]=-52.0225,[225355012]=15.9253,[225355013]=35.4589,[225355059]=-2.04289,[225355776]=12.2859,[225356160]=13.1829,[225356161]=-29.1272,[225356162]=3.72103,[225356163]=11.6929,[225356164]=4.0594,[225356165]=-27.1226,[225356184]=-43.8452,[225356185]=31.9027,[225356208]=9.52103,[225356209]=-19.9107,[225356210]=-78.5868,[225357314]=-33.832,[225375744]=2.59876,[225378048]=125.84,[225379200]=-11.1194,[225379202]=-6.36609,[225379228]=-8.02148,[225380355]=4.52549,[225382659]=8.9921,[225383832]=-0.271706,[225386496]=4.39232,[225386880]=11.872,[225386904]=95.2255,[225387266]=39.3947,[225387315]=12.3068,[225387339]=12.5373,[225388032]=137.275,[225388416]=150.547,[225388440]=41.8477,[225388467]=154.557,[225388491]=54.5832,[225391104]=25.6586,[225391488]=100.158,[225391493]=88.9233,[225391514]=92.2664,[225391563]=20.5791,[225391872]=88.7768,[225391873]=101.725,[225391896]=118.552,[225391923]=145.941,[225391947]=52.6997,[225392261]=70.4787,[225392280]=94.5648,[225392640]=189.404,[225392664]=29.8338,[225392667]=43.083,[225392691]=107.914,[225393024]=83.9692,[225393029]=167.528,[225393048]=136.143,[225393052]=47.7233,[225393072]=7.67552,[225393073]=56.8208,[225393075]=163.574,[225393098]=1.03133,[225393099]=133.421,[225394176]=111.268,[225395712]=58.0787,[225396096]=66.9813,[225396147]=79.0052,[225396480]=93.5548,[225400320]=17.7323,[225400322]=-64.8476,[225400344]=6.69123,[225400704]=-4.8927,[225400728]=7.19748,[225400756]=121.753,[225400778]=56.4323,[225400779]=-24.3939,[225400780]=-7.66706,[225401093]=9.32918,[225401472]=-2.5122,[225401523]=-25.3501,[225401547]=8.47168,[225401856]=12.0371,[225401859]=-37.9305,[225401861]=-3.138,[225401880]=-17.9597,[225401909]=-76.4887,[225401930]=4.31136,[225401931]=-90.6884,[225402240]=24.1727,[225402245]=49.3453,[225402264]=36.7702,[225402288]=81.1837,[225402293]=47.4771,[225402314]=112.512,[225402316]=10.2824,[225403032]=1.2538,[225403084]=1.34887,[225403392]=1.88018,[225403416]=17.8626,[225403467]=10.4427,[225404928]=29.6585,[225404929]=55.6239,[225404930]=-29.1081,[225404954]=-0.469481,[225404981]=-21.449,[225405003]=35.169,[225405312]=65.4716,[225405316]=-1.1258,[225405317]=-13.9103,[225405336]=52.6441,[225405338]=-5.25044,[225405360]=-11.4136,[225405363]=-36.3776,[225405365]=15.8566,[225405386]=25.9167,[225405387]=-7.12182,[225405388]=-8.91416,[225405696]=38.1886,[225405697]=58.7205,[225405699]=10.4818,[225405700]=43.053,[225405720]=44.4782,[225405745]=81.7537,[225405747]=23.6456,[225405771]=57.9735,[225405772]=53.7513,[225406081]=35.8463,[225406083]=3.27311,[225406085]=10.7264,[225406105]=31.74,[225406154]=-84.9688,[225406156]=-13.9524,[225406465]=9.26022,[225406466]=57.7353,[225406467]=4.70534,[225406468]=73.7965,[225406469]=39.8211,[225406488]=5.21892,[225406489]=45.3595,[225406490]=-79.0568,[225406491]=3.13573,[225406493]=0.915596,[225406512]=15.2774,[225406513]=23.7368,[225406517]=33.6248,[225406538]=11.3643,[225406539]=-12.0143,[225406848]=28.0693,[225406849]=30.6167,[225406850]=-40.4621,[225406851]=3.01488,[225406852]=4.07041,[225406853]=57.0869,[225406872]=40.7138,[225406876]=17.5564,[225406899]=16.9893,[225406900]=-30.973,[225406901]=75.6594,[225406922]=66.7813,[225406923]=-57.1531,[225406924]=2.87764,[225407618]=67.5757,[225408000]=29.8753,[225409537]=9.20219,[225409539]=-28.291,[225409540]=-2.31473,[225409541]=-25.0963,[225409560]=20.9136,[225409584]=-2.64418,[225409587]=-8.13755,[225409920]=24.6025,[225409921]=-30.215,[225409923]=10.9786,[225409945]=14.6792,[225409968]=-33.6442,[225409971]=22.9985,[225409994]=-4.23501,[225409995]=1.43289,[225409996]=5.08098,[225410304]=47.9364,[225410305]=38.3181,[225410308]=0.401016,[225410329]=20.9396,[225410330]=38.8614,[225410331]=2.33559,[225410356]=6.34232,[225410357]=44.7759,[225410378]=-39.9569,[225410379]=-6.14223,[225410380]=18.4012,[225410688]=-3.2525,[225410692]=-38.0369,[225410737]=-21.7884,[225411072]=5.98033,[225411073]=-11.2748,[225411074]=-19.4454,[225411075]=-0.536718,[225411076]=-23.5398,[225411077]=-11.5379,[225411096]=8.4067,[225411097]=-3.11226,[225411123]=-5.30798,[225411125]=1.0407,[225411146]=8.33982,[225411147]=-11.7225,[225411148]=-43.9399,[225411456]=30.1012,[225411457]=18.7632,[225411458]=-13.1787,[225411460]=1.06003,[225411461]=2.90922,[225411480]=3.72516,[225411481]=-0.0479035,[225411504]=26.8691,[225411505]=15.2057,[225411507]=8.31776,[225411508]=18.1351,[225411530]=15.0081,[225411531]=-21.1091,[225411532]=-10.2179,[225412224]=-23.6574,[225429576]=10.0234,[225432960]=77.7818,[225433344]=137.538,[225433368]=23.1932,[225433392]=133.92,[225434112]=57.3642,[225434136]=81.0567,[225434138]=3.74736,[225434161]=8.90807,[225434496]=66.7246,[225434520]=42.3292,[225434568]=-4.13675,[225435648]=4.55775,[225437568]=0.466785,[225437571]=1.1259,[225437640]=23.3025,[225437952]=79.4208,[225438720]=-44.4611,[225439104]=14.5879,[225439108]=-4.45206,[225447172]=16.156,[225451776]=30.0218,[225457536]=-39.2109,[225457560]=-6.39529,[225457611]=-8.68694,[225458688]=4.19515,[225460992]=100.212,[225460997]=105.767,[225461016]=38.5844,[225461043]=16.4376,[225461067]=-6.46208,[225461068]=21.3366,[225462144]=9.49185,[225462145]=-11.9208,[225462147]=-1.07617,[225462148]=10.5185,[225462149]=10.8753,[225462168]=17.3578,[225462195]=-0.75306,[225462197]=22.9241,[225462218]=-44.2775,[225462219]=29.2101,[225463296]=4.95408,[225463299]=5.37369,[225465600]=46.0643,[225465601]=24.8061,[225465603]=-2.42062,[225465624]=63.4851,[225465648]=-31.8843,[225465649]=-6.1755,[225465651]=-88.6709,[225465652]=-92.2292,[225465653]=-13.7906,[225465674]=-22.3363,[225465675]=20.9024,[225466371]=35.9487,[225466752]=14.9315,[225466753]=-5.53793,[225466756]=8.10527,[225466776]=12.4904,[225466800]=-28.5997,[225466801]=-19.5091,[225466802]=22.863,[225466803]=-7.23007,[225466804]=-1.00548,[225466805]=12.0564,[225466826]=17.1846,[225466827]=16.3446,[225466828]=16.414,[225484104]=-9.94309,[225488645]=18.0464,[225489797]=26.5937,[225497088]=46.9751,[225497093]=41.9621,[225497472]=30.5579,[225498243]=48.678,[225498315]=22.9627,[225498627]=77.6703,[225499013]=106.065,[225501696]=88.1246,[225502080]=61.5127,[225502848]=-2.56843,[225503232]=103.263,[225503235]=5.83703,[225503618]=60.5231,[225503691]=12.9972,[225504384]=105.131,[225506688]=68.2682,[225510915]=-50.2493,[225510917]=14.4837,[225510987]=-13.7486,[225511322]=15.2327,[225511371]=-10.7984,[225511684]=-17.3024,[225511704]=-1.55254,[225512064]=0.661585,[225512069]=21.7297,[225512448]=-12.4198,[225512450]=-8.41197,[225512451]=9.73055,[225512453]=23.2737,[225512834]=59.0041,[225513600]=-3.94812,[225513984]=5.25333,[225515521]=0.157124,[225515523]=1.54061,[225515595]=-38.3596,[225515904]=56.0969,[225515905]=24.68,[225515906]=5.20268,[225515907]=41.859,[225515908]=55.7187,[225515933]=33.3138,[225515957]=-7.18311,[225515978]=-2.23189,[225515979]=-45.6538,[225515980]=23.6925,[225516288]=63.6773,[225516362]=17.6553,[225516363]=-1.2385,[225516672]=22.2134,[225516673]=-17.2517,[225516696]=-6.853,[225516697]=-50.2086,[225516720]=-59.5607,[225516746]=-2.49476,[225516747]=-62.3448,[225516748]=1.23403,[225517056]=21.4616,[225517057]=0.259726,[225517058]=36.7083,[225517059]=19.8318,[225517060]=-13.5084,[225517061]=-12.7165,[225517080]=24.1986,[225517108]=-55.7197,[225517109]=33.9014,[225517130]=36.44,[225517131]=-4.25346,[225517441]=-2.4187,[225517442]=-19.6965,[225517445]=16.0922,[225517464]=13.7577,[225517491]=2.16419,[225517516]=21.2373,[225517899]=-107.476,[225518213]=16.7773,[225518282]=36.4527,[225518592]=16.9483,[225520128]=24.17,[225520129]=12.9601,[225520133]=42.332,[225520177]=9.95265,[225520179]=30.1603,[225520203]=-81.3004,[225520512]=18.2578,[225520514]=29.1202,[225520515]=1.68593,[225520516]=15.6062,[225520588]=13.379,[225520896]=40.4274,[225520947]=0.0076018,[225520971]=35.6992,[225521280]=-26.4027,[225521281]=9.43288,[225521284]=-15.0896,[225521285]=-10.3542,[225521331]=-25.9219,[225521355]=-2.34432,[225521356]=-20.7031,[225521664]=-4.91576,[225521665]=2.51844,[225521666]=-11.4326,[225521667]=8.83698,[225521668]=-24.3356,[225521669]=16.1494,[225521712]=6.73413,[225521713]=3.32788,[225521714]=2.87108,[225521715]=1.609,[225521717]=-3.57024,[225521738]=-53.9055,[225521739]=-21.8522,[225521740]=-12.1586,[225522048]=-20.4108,[225522049]=9.86124,[225522050]=3.43924,[225522051]=-9.6376,[225522052]=7.72983,[225522053]=-2.05909,[225522072]=-8.49356,[225522097]=2.79394,[225522122]=-30.9742,[225522123]=-26.1883,[225522124]=-4.25489,[225522891]=-0.391691,[225539354]=-28.9587,[225541248]=3.14398,[225541250]=23.96,[225541252]=3.50882,[225543552]=13.2365,[225543936]=36.1612,[225544705]=43.1802,[225544729]=46.7128,[225544776]=-14.9155,[225544777]=40.0773,[225545089]=26.93,[225545136]=11.9973,[225545138]=-11.7901,[225546240]=29.4755,[225546312]=30.1544,[225547776]=11.3909,[225547777]=14.0493,[225548161]=8.64851,[225548164]=22.6247,[225548165]=-3.98231,[225548208]=27.8925,[225548928]=5.27156,[225549312]=21.8795,[225549384]=11.8734,[225549696]=7.72391,[225549744]=2.99952,[225549768]=2.2986,[225566976]=89.1472,[225566980]=1.14554,[225567000]=79.915,[225567052]=94.6947,[225569280]=4.67894,[225569283]=4.13266,[225572736]=7.84147,[225576192]=34.8957,[225577348]=2.43277,[225577420]=3.19407,[225595781]=3.90196,[225596928]=4.01605,[225599232]=-20.3572,[225603840]=-5.09474,[225609216]=101.028,[225609291]=45.3303,[225609600]=116.956,[225612672]=17.1696,[225612673]=11.0642,[225612676]=41.3038,[225612747]=117.899,[225613056]=42.3433,[225613131]=99.2806,[225613824]=137.633,[225614208]=119.067,[225621890]=76.311,[225621962]=13.842,[225622273]=-1.58323,[225622277]=40.943,[225622298]=81.6458,[225622347]=27.5372,[225622658]=40.0966,[225622680]=-131.807,[225623040]=25.4927,[225623042]=35.2614,[225623091]=9.46141,[225623424]=-76.6939,[225623451]=-62.4357,[225623475]=21.611,[225623499]=24.1246,[225626112]=-14.3404,[225626136]=28.7198,[225626188]=-10.9328,[225626497]=-5.30471,[225626498]=-0.588732,[225626501]=20.8998,[225626520]=4.11351,[225626545]=16.9981,[225626547]=5.02166,[225626571]=25.3759,[225626572]=-27.7485,[225626880]=-13.0592,[225626882]=-13.9128,[225626884]=13.6563,[225626904]=28.667,[225626931]=11.9547,[225626955]=10.3706,[225626956]=8.70158,[225627266]=2.07763,[225627292]=-9.90122,[225627316]=-42.0471,[225627338]=57.1367,[225627339]=-10.6828,[225627648]=10.92,[225627649]=53.4064,[225627650]=-73.7278,[225627651]=25.2244,[225627652]=33.9102,[225627672]=-48.1941,[225627673]=-20.9857,[225627674]=-10.5988,[225627675]=-9.96585,[225627697]=16.5532,[225627698]=0.283098,[225627722]=12.0633,[225627723]=-19.57,[225627724]=-30.3645,[225628032]=25.1279,[225628033]=4.92736,[225628057]=31.3463,[225628083]=94.2618,[225628106]=43.6134,[225628107]=-2.80946,[225628108]=13.1503,[225628466]=5.25557,[225628824]=1.7024,[225628875]=4.63008,[225629184]=45.4567,[225629259]=-8.64789,[225630720]=10.6009,[225630744]=7.21587,[225631104]=-9.03012,[225631105]=1.97657,[225631108]=-6.00059,[225631152]=-27.5494,[225631490]=-2.10106,[225631491]=13.188,[225631492]=1.93739,[225631493]=44.8113,[225631512]=-20.4947,[225631539]=8.89084,[225631563]=13.1763,[225631873]=-55.366,[225632256]=-22.6065,[225632257]=-21.0215,[225632258]=-39.0443,[225632259]=-15.7153,[225632260]=-13.6213,[225632261]=-8.23023,[225632281]=-0.0771261,[225632305]=3.53624,[225632331]=-5.65331,[225632332]=2.06331,[225632640]=6.84254,[225632641]=-8.58492,[225632642]=-5.67267,[225632643]=-17.8071,[225632644]=-3.00466,[225632664]=-18.8225,[225632688]=0.824995,[225632691]=-4.80439,[225632692]=-45.658,[225632715]=-6.42531,[225633409]=19.6727,[225649152]=-116.764,[225650739]=47.3762,[225651840]=1.05425,[225654145]=10.8581,[225654528]=2.21611,[225654531]=4.3378,[225654912]=16.4601,[225655297]=-28.2298,[225655320]=17.8973,[225655368]=-29.5976,[225655680]=-88.7976,[225655682]=0.453177,[225655709]=-67.1257,[225655754]=81.9744,[225656880]=-137.159,[225659905]=10.9574,[225659976]=0.352194,[225664896]=83.164,[225668352]=16.0861,[225668427]=76.8473,[225668811]=7.54932,[225669504]=14.28,[225677568]=-11.9704,[225677569]=36.2131,[225677571]=-11.3406,[225677573]=30.5663,[225677643]=18.9856,[225678720]=-34.5019,[225678721]=-17.3307,[225678723]=-9.45128,[225678725]=73.3895,[225678744]=11.8584,[225678768]=10.4294,[225678794]=-71.8774,[225678795]=15.1855,[225682176]=34.9319,[225682177]=17.2463,[225682179]=30.2157,[225682180]=1.03704,[225682181]=36.7432,[225682200]=0.76762,[225682227]=31.4233,[225682251]=23.268,[225682252]=10.3137,[225682560]=51.8224,[225683328]=20.6515,[225683329]=24.1943,[225683330]=11.2988,[225683331]=23.1844,[225683332]=-5.59593,[225683333]=12.9181,[225683376]=28.5939,[225683402]=25.1601,[225683403]=19.0667,[225683404]=46.4751,[225684480]=0.341379,[225684483]=14.759,[225684504]=25.388,[225684556]=31.0819,[225686400]=20.8572,[225686785]=32.633,[225686787]=19.0822,[225686788]=14.6102,[225686789]=25.1644,[225686808]=-1.70973,[225686859]=24.1978,[225687552]=20.3021,[225687936]=7.0236,[225687937]=18.2934,[225687938]=11.1124,[225687939]=17.7324,[225687940]=22.4798,[225687941]=12.4856,[225687960]=16.5143,[225687987]=3.54857,[225688012]=18.6675,[225689093]=34.4478,[225709824]=64.6253,[225709896]=68.9588,[225710976]=2.03438,[225710981]=36.7688,[225711000]=18.7354,[225711027]=2.36446,[225711048]=70.3428,[225712152]=-3.32022,[225714432]=63.1058,[225715585]=30.622,[225715586]=-30.9086,[225715587]=2.28541,[225715588]=-0.987356,[225715608]=2.2552,[225715632]=27.2367,[225716741]=2.80492,[225719808]=119.001,[225720192]=95.6301,[225723264]=140.267,[225723648]=106.035,[225724416]=177.137,[225724491]=135.748,[225724803]=12.7969,[225732096]=-2.91325,[225732171]=-10.8376,[225732485]=-9.81383,[225732864]=31.4922,[225732888]=-29.2253,[225733248]=29.8188,[225733635]=-6.46084,[225734016]=-16.2151,[225734018]=-6.05078,[225734021]=-13.9077,[225736709]=21.7331,[225736733]=6.88404,[225736779]=-5.8729,[225737088]=25.9873,[225737089]=46.9401,[225737091]=21.3122,[225737139]=9.51238,[225737163]=24.8344,[225737472]=-42.6496,[225737473]=-11.1772,[225737477]=2.8081,[225737547]=45.9883,[225737856]=19.9726,[225737859]=-58.4597,[225737860]=14.4246,[225737930]=60.6527,[225737931]=58.8626,[225737932]=2.13431,[225738240]=-15.4344,[225738241]=10.1098,[225738242]=-3.85102,[225738245]=6.70842,[225738266]=-70.149,[225738268]=11.2776,[225738288]=5.49961,[225738291]=-52.3226,[225738314]=-35.2309,[225738315]=17.1909,[225738316]=-1.61105,[225738625]=36.0133,[225738628]=0.921939,[225738629]=6.72889,[225738648]=13.432,[225738699]=-115.994,[225738700]=-22.6529,[225739008]=3.10711,[225739393]=-16.0623,[225739394]=-4.78634,[225739416]=-16.8379,[225739777]=-0.623894,[225741315]=-16.3184,[225741365]=-33.598,[225741386]=-4.93958,[225741700]=12.1378,[225741701]=-39.9696,[225741771]=-18.5167,[225742080]=129.831,[225742131]=6.85388,[225742155]=-8.15557,[225742464]=-20.0389,[225742465]=15.4253,[225742539]=-20.6529,[225742848]=-5.54164,[225742849]=-0.567279,[225742850]=1.19069,[225742852]=1.44051,[225742853]=-19.0305,[225742872]=0.481907,[225742875]=-37.1563,[225742896]=-14.0087,[225742899]=-11.1683,[225742922]=0.224225,[225742923]=-4.38132,[225742924]=-10.0832,[225743232]=-22.3691,[225743233]=-11.682,[225743234]=-13.5199,[225743235]=-0.224204,[225743236]=-9.98039,[225743237]=4.80981,[225743306]=4.04666,[225743307]=-9.92002,[225744025]=-0.222348,[225760944]=-87.2548,[225761352]=2.37533,[225762437]=2.38494,[225764355]=9.33432,[225765888]=-25.6739,[225765889]=-6.11973,[225765960]=42.1298,[225766272]=16.6161,[225766347]=20.738,[225767448]=-0.140564,[225768984]=30.6303,[225769348]=4.59925,[225769416]=-6.21441,[225769728]=10.9392,[225770112]=21.3559,[225770113]=17.9205,[225770544]=22.312,[225770568]=29.9261,[225774336]=34.9559,[225775488]=104.232,[225778944]=53.5991,[225780096]=118.008,[225780099]=59.4975,[225780171]=18.5503,[225788160]=2.60977,[225788163]=-6.17295,[225789312]=-4.01915,[225789313]=22.216,[225789317]=7.39979,[225789336]=36.0742,[225792768]=51.519,[225793536]=22.988,[225793920]=26.6733,[225793922]=-16.3241,[225793924]=50.279,[225793944]=26.5767,[225795072]=10.3694,[225797377]=47.4535,[225797400]=33.7693,[225798528]=8.31935,[225798529]=29.8022,[225798530]=19.6332,[225798533]=6.62292,[225798553]=6.98414,[225798603]=36.5076,[225798604]=16.7144,[225799680]=4.51775,[225825024]=74.7989,[225825025]=-0.921414,[225826176]=7.82904,[225830016]=57.2392,[225830400]=8.74272,[225830403]=36.7993,[225833472]=57.3967,[225833547]=84.1931,[225834624]=4.17639,[225835008]=51.9424,[225836160]=159.309,[225842688]=-36.6507,[225842763]=-31.4875,[225843073]=41.6394,[225843096]=0.173017,[225843840]=15.113,[225844228]=-45.2225,[225845376]=6.76139,[225845761]=6.80963,[225847297]=-16.7091,[225847298]=-10.9861,[225847299]=-16.1256,[225847301]=5.97991,[225847371]=16.8317,[225847680]=12.9407,[225847681]=48.7562,[225847682]=8.41815,[225847683]=-3.07714,[225847705]=-0.679749,[225847731]=-25.2996,[225847754]=2.21832,[225847755]=-30.5942,[225847756]=12.5102,[225848064]=2.05625,[225848140]=-9.21656,[225848448]=-37.544,[225848449]=12.549,[225848450]=2.59476,[225848451]=-32.9785,[225848452]=-44.6393,[225848453]=3.47525,[225848472]=-27.9444,[225848500]=-3.32586,[225848522]=19.8143,[225848523]=30.303,[225848832]=-18.9746,[225848833]=-5.51896,[225848834]=-6.41297,[225848836]=-47.727,[225848837]=-15.0462,[225848859]=0.738154,[225848880]=9.77246,[225848883]=-7.16391,[225848907]=69.3989,[225849216]=-6.22563,[225849290]=-13.3908,[225849291]=56.97,[225849984]=-0.790123,[225849989]=-27.525,[225850059]=-27.6312,[225851904]=-105.626,[225851909]=-5.42224,[225851978]=1.27762,[225851979]=-16.2381,[225852288]=13.4996,[225852291]=-12.1803,[225852292]=-3.29255,[225852673]=21.1802,[225853056]=3.76783,[225853058]=-27.0098,[225853059]=14.5892,[225853080]=13.363,[225853440]=-47.6695,[225853441]=-29.8492,[225853442]=-40.0586,[225853443]=-39.0411,[225853444]=17.9825,[225853445]=-24.6794,[225853464]=-16.2902,[225853516]=12.2987,[225853824]=13.9886,[225853826]=5.80333,[225853827]=1.77548,[225853898]=-82.1805,[225854208]=-0.979309,[225854284]=-0.767675,[225854668]=-0.267425,[225871899]=-66.4239,[225872305]=18.1662,[225874968]=-7.69368,[225875016]=-24.8401,[225875332]=10.6766,[225876120]=-57.9889,[225876480]=-17.2366,[225876483]=1.14751,[225876936]=34.8208,[225879984]=-4.8853,[225880008]=17.2841,[225880320]=16.8411,[225880392]=-6.55845,[225880704]=-18.6313,[225880705]=5.07212,[225903364]=17.828,[225904512]=12.2963,[225904587]=51.5095,[225907968]=69.4092,[225909123]=-0.677718,[225939840]=20.2544,[225940996]=6.78132,[225944448]=128.811,[225945600]=136.662,[225945984]=77.7475,[225948672]=53.3509,[225953281]=-106.649,[225953284]=42.7631,[225953304]=5.82396,[225953333]=17.6123,[225953664]=3.91191,[225953665]=24.5293,[225953668]=7.96541,[225953688]=42.3239,[225954049]=28.7667,[225954053]=-2.79538,[225954072]=4.11335,[225954456]=-6.58127,[225954508]=3.49257,[225954818]=17.6187,[225954819]=-37.0959,[225954865]=20.3143,[225954892]=0.195731,[225955202]=35.6508,[225955224]=-32.7144,[225955225]=-1.59967,[225955275]=42.9171,[225955968]=11.1309,[225957888]=-40.0826,[225957889]=12.685,[225957893]=32.6337,[225957936]=47.0209,[225957963]=-28.1916,[225958272]=-5.46226,[225958273]=-8.17755,[225958274]=28.2391,[225958276]=-17.4914,[225958299]=-31.4873,[225958320]=31.374,[225958321]=19.132,[225958325]=22.3209,[225958347]=15.0986,[225958657]=34.3651,[225958658]=21.9512,[225958681]=-3.15938,[225958707]=-4.17471,[225958730]=-9.51175,[225959043]=1.97205,[225959091]=3.35308,[225959115]=-97.1312,[225959425]=38.1699,[225959426]=12.0819,[225959427]=2.31112,[225959428]=-14.8188,[225959429]=23.6266,[225959448]=12.3057,[225959450]=-35.1426,[225959451]=-36.1553,[225959453]=-47.451,[225959472]=26.2455,[225959498]=25.9733,[225959499]=5.36925,[225959500]=1.02614,[225959808]=-24.4548,[225959809]=-3.19593,[225959811]=4.26009,[225959812]=-6.90557,[225959813]=-15.0379,[225959832]=12.6087,[225959857]=27.9477,[225959859]=-31.8834,[225959882]=12.6252,[225959883]=13.7183,[225959884]=-34.1064,[225960192]=-141.341,[225960576]=4.30861,[225960627]=64.886,[225960960]=11.7824,[225962496]=-8.7673,[225962497]=39.1425,[225962499]=1.66856,[225962501]=9.62138,[225962547]=6.02056,[225962572]=-21.643,[225962880]=11.8161,[225962881]=-79.4426,[225962904]=3.3245,[225962931]=8.22477,[225962955]=5.41188,[225962956]=7.33932,[225963264]=31.5416,[225963312]=-63.0311,[225963314]=-46.5972,[225963315]=-50.6361,[225963317]=-33.4761,[225963339]=5.0069,[225963648]=27.8757,[225963676]=-79.742,[225963699]=1.28116,[225963723]=-8.60435,[225963724]=7.14637,[225964032]=8.63663,[225964033]=-15.0754,[225964035]=-1.59797,[225964036]=-41.2896,[225964037]=-21.9855,[225964056]=7.28292,[225964083]=58.3795,[225964106]=-15.6877,[225964107]=-120.445,[225964416]=32.096,[225964417]=11.2381,[225964421]=4.21882,[225964442]=-4.89503,[225964467]=-13.6548,[225964490]=-23.9929,[225964491]=-3.22668,[225964492]=-4.85221,[225981696]=19.3245,[225982490]=57.1898,[225982512]=0.861096,[225985608]=-2.9832,[225985922]=1.36181,[225985968]=-6.10113,[225986305]=14.9188,[225987077]=4.65827,[225987120]=0.632996,[225987528]=28.9524,[225987530]=2.69582,[225988608]=-104.351,[225991680]=-8.01962,[225991704]=11.9882,[225991752]=0.00673345,[225995520]=6.12845,[226000128]=176.299,[226001280]=98.9945,[226009344]=7.24287,[226009345]=15.9504,[226009346]=-1.92135,[226009347]=8.75853,[226009368]=-0.301671,[226009395]=25.3621,[226010496]=-123.009,[226010498]=-20.4064,[226010499]=37.6759,[226010500]=-0.160112,[226010547]=-5.32429,[226010571]=22.2222,[226013952]=44.3425,[226013953]=31.6959,[226013955]=37.7709,[226013956]=47.1484,[226013957]=79.6241,[226013976]=59.3014,[226013979]=-4.08573,[226014001]=27.3304,[226014027]=-9.47984,[226014028]=34.1499,[226015104]=22.7206,[226015106]=-62.7651,[226015108]=-2.57484,[226015109]=40.573,[226015128]=33.4392,[226015129]=10.0064,[226015178]=17.7362,[226015179]=-11.8558,[226015180]=9.24873,[226016256]=3.61405,[226016280]=16.5147,[226016307]=-16.7835,[226016331]=-83.8725,[226018560]=42.9879,[226018561]=4.70335,[226018563]=38.454,[226018564]=42.6054,[226018565]=11.8026,[226018611]=-2.65723,[226018635]=-18.2228,[226019712]=15.7478,[226019713]=0.898796,[226019714]=-11.2793,[226019715]=4.04104,[226019716]=-12.4864,[226019736]=2.32337,[226019740]=4.10588,[226019764]=42.3787,[226019787]=13.6528,[226036992]=87.7426,[226038144]=80.1999,[226041600]=129.055,[226041672]=-2.29813,[226042755]=67.4738,[226042824]=-48.4197,[226043906]=67.0921,[226047432]=0.0545236,[226050048]=7.40042,[226050816]=19.4854,[226051584]=71.8238,[226051968]=170.462,[226055040]=212.438,[226055424]=136.847,[226055429]=66.2272,[226055808]=113.132,[226056192]=156.419,[226056576]=93.2897,[226056579]=5.70185,[226057728]=51.1017,[226059648]=68.2704,[226060032]=69.1748,[226064256]=98.7146,[226064307]=-69.5653,[226064330]=-15.3813,[226064331]=-5.83785,[226064643]=-2.37479,[226065024]=6.62422,[226065026]=-43.0296,[226065408]=-53.1043,[226065409]=-757.317,[226065411]=-42.1431,[226065413]=-3.81432,[226065433]=4.13836,[226065459]=6.07862,[226065794]=83.9101,[226065797]=4.36363,[226065816]=7.78072,[226068480]=-5.55491,[226068482]=-12.0301,[226068555]=40.4683,[226068864]=28.8826,[226068867]=18.6703,[226068869]=-13.8761,[226068939]=-37.0004,[226068940]=-7.9053,[226069248]=32.6119,[226069249]=3.52542,[226069322]=-12.5021,[226069323]=-0.604973,[226069635]=9.26011,[226069656]=9.61925,[226069706]=12.7293,[226069708]=10.8251,[226070016]=20.3006,[226070018]=-12.3953,[226070019]=14.3833,[226070021]=-15.4334,[226070040]=-26.623,[226070044]=-0.862416,[226070090]=-27.136,[226070091]=-25.8813,[226070092]=0.556577,[226070400]=33.7351,[226070404]=14.7068,[226070405]=-1.96087,[226070474]=2.65634,[226070475]=12.4827,[226071168]=20.6859,[226073089]=31.5072,[226073112]=-13.9478,[226073163]=2.14578,[226073472]=-19.2269,[226073473]=-19.2536,[226073475]=-2.864,[226073477]=16.5557,[226073496]=0.341353,[226073523]=34.2545,[226073547]=8.3185,[226073859]=27.2064,[226073860]=28.4355,[226073881]=-1.69947,[226073932]=11.7242,[226074240]=-26.1445,[226074241]=1.7449,[226074243]=-25.1216,[226074264]=-95.9411,[226074314]=12.1557,[226074315]=-27.9359,[226074624]=-7.75891,[226074625]=-0.709114,[226074628]=-13.2461,[226074629]=-14.4993,[226074699]=-14.9232,[226075008]=35.8809,[226075009]=4.23506,[226075011]=-5.53365,[226075034]=-9.56914,[226075059]=-50.294,[226075083]=-60.979,[226091522]=43.6854,[226091928]=-39.5365,[226091930]=20.0743,[226092292]=-12.9379,[226093488]=55.1966,[226096512]=-28.092,[226097664]=-22.0809,[226097736]=-9.21244,[226098048]=4.83922,[226098096]=-10.9022,[226098120]=40.8442,[226101120]=3.63818,[226101504]=2.13917,[226102272]=1.57397,[226106112]=84.6308,[226107267]=169.089,[226108416]=74.3312,[226110722]=164.481,[226110724]=39.1376,[226111872]=142.477,[226111873]=85.3279,[226113024]=86.8993,[226115328]=58.0586,[226119936]=-2.72595,[226119940]=-18.6077,[226121088]=42.3092,[226121140]=6.97511,[226122240]=29.4019,[226124544]=56.1694,[226124548]=49.6592,[226124549]=49.1591,[226124568]=30.7254,[226125696]=63.1465,[226125697]=-35.9612,[226125699]=5.57789,[226125701]=5.51654,[226125772]=28.1919,[226126848]=5.69164,[226129152]=48.9322,[226129157]=1.29651,[226130304]=42.9251,[226130307]=36.8762,[226130308]=10.1148,[226130309]=12.914,[226130355]=1.17148,[226130379]=10.0626,[226153347]=6.28117,[226153418]=4.20238,[226160640]=29.5093,[226161024]=4.93626,[226161408]=7.94802,[226161792]=8.79139,[226165248]=65.5937,[226165632]=74.0746,[226166400]=17.7578,[226166404]=9.25438,[226166784]=159.244,[226167168]=12.1654,[226167936]=89.0018,[226174467]=4.79983,[226174468]=-43.1022,[226174852]=18.3388,[226174853]=-9.00605,[226174873]=6.47478,[226174877]=-12.0052,[226176000]=29.4418,[226176002]=-351.86,[226176005]=-8.21718,[226176024]=-20.9474,[226176384]=4.37254,[226177152]=3.22356,[226179072]=-42.2775,[226179073]=-20.5805,[226179074]=-1.15485,[226179076]=-25.4392,[226179096]=-38.9967,[226179456]=28.7324,[226179458]=-42.2387,[226179461]=29.5675,[226179532]=27.7704,[226179843]=2.29704,[226179844]=16.086,[226179845]=11.874,[226179916]=5.83234,[226180224]=-20.8112,[226180225]=-16.7115,[226180226]=-32.0529,[226180228]=6.13145,[226180229]=-3.97465,[226180275]=9.27912,[226180299]=3.33515,[226180608]=-54.2417,[226180609]=7.21435,[226180610]=-1.69102,[226180611]=8.2615,[226180612]=-7.22302,[226180613]=-7.9735,[226180632]=3.38075,[226180682]=-6.17519,[226180683]=10.7657,[226180684]=3.85284,[226180993]=-0.527726,[226180995]=14.2582,[226181043]=9.40923,[226181066]=-2.33629,[226181067]=-0.206161,[226181760]=10.8401,[226183683]=-24.0658,[226183704]=2.31023,[226183709]=-1.315,[226183731]=-1.77624,[226183755]=-25.7839,[226184064]=-8.3184,[226184065]=23.4215,[226184067]=10.2616,[226184113]=9.90761,[226184115]=1.76389,[226184139]=34.8777,[226184448]=-11.0096,[226184523]=21.0588,[226184832]=-19.7417,[226184833]=-29.7349,[226184834]=-2.35079,[226184907]=-11.5675,[226185216]=-13.8617,[226185217]=4.30994,[226185218]=-18.4367,[226185219]=-32.6758,[226185220]=-3.76016,[226185221]=-10.6506,[226185241]=-30.1956,[226185264]=12.7778,[226185290]=-14.9084,[226185291]=-33.1337,[226185601]=5.14719,[226185603]=-1.22749,[226185674]=-0.613739,[226185675]=-51.3752,[226186059]=6.05029,[226202112]=-118.312,[226202115]=-155.643,[226202136]=-204.763,[226202160]=-89.9406,[226202880]=-1.74275,[226202928]=-2.2623,[226207104]=1.82962,[226207105]=7.8277,[226208256]=15.5027,[226208328]=25.0301,[226208329]=9.90401,[226208712]=55.4299,[226211712]=2.79327,[226211736]=26.7275,[226211784]=21.0719,[226212864]=-58.5143,[226212865]=-6.34466,[226212936]=-8.31745,[226235137]=110.957,[226235138]=11.6043,[226236292]=1.09427,[226236312]=3.16035,[226237440]=22.1551,[226240896]=13.0686,[226285440]=0.110501,[226285824]=-89.4792,[226285899]=-32.8973,[226286259]=7.60238,[226286283]=-31.211,[226286666]=37.6448,[226286667]=2.70885,[226287744]=2.59424,[226289664]=3.799,[226289667]=0.178036,[226289689]=0.26006,[226289715]=0.133616,[226290048]=13.5844,[226290051]=14.9519,[226290053]=6.31653,[226290072]=15.4645,[226290077]=8.14872,[226290122]=10.8577,[226290437]=11.7641,[226290456]=-0.397643,[226290816]=18.627,[226290817]=32.155,[226290820]=-43.8981,[226290864]=32.7494,[226290867]=-33.306,[226290891]=46.8521,[226291200]=-51.1647,[226291201]=28.6229,[226291203]=-12.6743,[226291224]=16.8407,[226291225]=28.582,[226291251]=-9.05668,[226291275]=-20.1506,[226291276]=-1.65435,[226291584]=0.701169,[226291585]=17.4151,[226291586]=37.8704,[226291587]=4.48241,[226291608]=5.73557,[226291611]=27.025,[226291635]=11.5209,[226291660]=22.0014,[226291968]=4.04457,[226294323]=-1.21154,[226294347]=4.83304,[226294730]=31.3638,[226295114]=-0.450275,[226295424]=-27.3262,[226295426]=-55.5122,[226295499]=-7.02524,[226295859]=15.5789,[226295882]=0.179933,[226296192]=-7.43698,[226296194]=-5.11974,[226296195]=-17.7934,[226296196]=-2.18689,[226296243]=-7.4892,[226296267]=6.4211,[226296268]=5.25751,[226313928]=7.84795,[226314240]=-25.1912,[226314241]=1.81544,[226314292]=6.24932,[226314624]=-37.8543,[226314625]=1.38196,[226315440]=1.45194,[226317314]=6.00071,[226318152]=4.60371,[226318848]=-64.1403,[226318849]=-15.0898,[226322352]=-3.86839,[226323145]=7.33042,[226323528]=15.6375,[226323840]=13.2133,[226341120]=-3.80243,[226342274]=28.2914,[226342296]=-29.385,[226343424]=3.38178,[226345728]=38.9512,[226345733]=1.89362,[226345752]=-0.492425,[226345779]=18.9101,[226346881]=25.54,[226346882]=27.3548,[226346885]=-1.71293,[226346955]=10.1673,[226348033]=26.3626,[226350336]=-10.4625,[226350337]=1.24329,[226350338]=-29.5932,[226351489]=-17.3258,[226351490]=-28.0296,[226351491]=5.8816,[226351492]=-19.2344,[226351562]=-0.52342,[226351563]=3.45764,[226351564]=6.10861,[226369920]=-0.888994,[226369924]=1.04636,[226371072]=2.8488,[226373426]=10.9078,[226374528]=11.5887,[226374552]=5.86698,[226379136]=21.5761,[226379210]=8.36959,[226389504]=4.90024,[226389506]=5.39537,[226395648]=-0.116978,[226396107]=-42.4984,[226396440]=0.062111,[226396800]=42.164,[226396802]=-19.5887,[226396805]=-110.264,[226396851]=4.86592,[226397184]=-49.2282,[226397186]=7.9794,[226397259]=-14.2586,[226397260]=-10.8599,[226398336]=1.98459,[226400256]=-5.87059,[226400331]=-4.48505,[226400640]=-27.176,[226400643]=-3.43204,[226400715]=25.7629,[226401024]=5.58109,[226401025]=32.2103,[226401099]=14.4006,[226401408]=-44.2012,[226401409]=-36.2786,[226401410]=-4.44291,[226401411]=-34.0517,[226401792]=66.2811,[226401794]=-5.97238,[226401816]=12.151,[226401867]=7.88281,[226402176]=4.74806,[226402177]=17.641,[226402178]=12.5634,[226402250]=26.8583,[226402251]=-7.12212,[226402564]=-110.678,[226402635]=3.49775,[226402944]=-7.78229,[226404864]=-24.5051,[226404865]=11.8302,[226404866]=-18.8817,[226405248]=25.537,[226405632]=31.2091,[226405683]=-5.17609,[226405707]=11.3746,[226406400]=-29.5883,[226406401]=-0.923827,[226406402]=-4.9737,[226406403]=-6.74297,[226406425]=-3.52229,[226406451]=-9.47158,[226406474]=6.26941,[226406475]=-27.3264,[226406476]=14.0039,[226406784]=1.908,[226406859]=-11.518,[226407552]=70.4112,[226424904]=28.738,[226430208]=5.90767,[226439040]=73.4066,[226444800]=3.76934,[226451713]=-0.123263,[226452867]=33.8246,[226456320]=0.875938,[226456321]=10.2358,[226457472]=-9.0936,[226457475]=32.8965,[226457476]=1.90329,[226457477]=9.28564,[226457496]=3.07808,[226460928]=72.1681,[226460952]=28.3344,[226461003]=23.3687,[226462080]=8.48573,[226462082]=-6.02481,[226462085]=0.669424,[226462154]=-7.07359,[226462155]=17.7517,[226485120]=17.0394,[226492800]=0.813459,[226497024]=4.5199,[226497408]=2.74852,[226497483]=3.47551,[226498565]=1.52889,[226499712]=6.18771,[226506240]=-16.8746,[226506314]=0.600822,[226507467]=19.4857,[226507851]=-48.5803,[226510848]=-21.8364,[226510853]=-22.3388,[226511232]=-14.2777,[226511233]=-21.3917,[226511236]=4.04455,[226511283]=6.62165,[226511306]=17.4712,[226511307]=-9.16501,[226511308]=-5.06864,[226512000]=-15.3281,[226512001]=-61.5618,[226512002]=-102.703,[226512004]=15.3597,[226512074]=2.71111,[226512384]=-6.35365,[226512385]=-17.9845,[226512386]=-23.0459,[226512387]=-0.372365,[226512388]=1.99331,[226512408]=16.6478,[226512458]=-7.26426,[226512459]=-4.23337,[226512842]=-166.134,[226513152]=4.5493,[226513536]=-46.296,[226515459]=-26.5531,[226515530]=-33.2652,[226515531]=-22.7124,[226515840]=-21.3689,[226515841]=-0.417079,[226515842]=-8.41325,[226515914]=1.82783,[226515915]=-16.5298,[226516224]=-13.5701,[226516248]=17.2138,[226516299]=-5.32581,[226516608]=-1.30256,[226516609]=0.295888,[226516610]=-36.7391,[226516682]=10.8349,[226516683]=-16.2616,[226516684]=3.65573,[226516992]=-32.5617,[226516993]=-5.75151,[226516996]=-36.8888,[226517040]=-1.72011,[226517043]=-23.4333,[226517045]=-2.68845,[226517066]=-41.0245,[226517067]=-1.28068,[226517376]=12.2027,[226517451]=-0.305219,[226535498]=-104.892,[226539648]=-134.964,[226543488]=7.05151,[226544712]=-14.3472,[226568064]=14.8646,[226568115]=0.867317,[226616856]=5.32524,[226617217]=11.8762,[226617291]=-3.57,[226617624]=6.9851,[226617651]=16.8253,[226617984]=-74.7419,[226618060]=10.7613,[226618369]=5.74114,[226618752]=-188.182,[226618754]=-29.7349,[226618776]=0.453384,[226618803]=-22.6219,[226618827]=0.523725,[226621440]=-9.43792,[226621491]=8.34967,[226621824]=-40.7126,[226621826]=-57.8743,[226621853]=-2.31873,[226621875]=-3.02017,[226621877]=-1.78564,[226622208]=32.6441,[226622209]=14.7032,[226622210]=48.7352,[226622211]=76.0978,[226622283]=27.3419,[226622592]=31.1267,[226622617]=21.464,[226622976]=39.6443,[226622977]=18.5287,[226622978]=15.2259,[226623000]=-38.674,[226623024]=32.4003,[226623050]=34.3047,[226623360]=-14.561,[226623361]=22.2709,[226623384]=-11.1333,[226623385]=0.792681,[226623434]=-46.6829,[226623435]=-43.3124,[226623436]=2.66288,[226623744]=68.5994,[226623749]=1.8197,[226624130]=-5.08327,[226624131]=18.6172,[226624513]=2.0616,[226626507]=-14.3841,[226626816]=30.929,[226626890]=-2.50836,[226626891]=-94.1237,[226627275]=1.3275,[226627584]=0.580565,[226627635]=0.793854,[226627968]=19.4487,[226627970]=5.78814,[226628042]=-63.4071,[226644480]=-0.646391,[226644481]=-29.7647,[226644864]=-26.5153,[226644869]=-5.5948,[226646400]=0.643356,[226649088]=-13.3638,[226649136]=10.5389,[226650293]=-9.60522,[226650624]=48.9457,[226650700]=3.61157,[226651032]=0.337953,[226655232]=16.0243,[226655256]=19.0845,[226655616]=47.304,[226655688]=-4.29788,[226672896]=38.548,[226674048]=-0.437871,[226674053]=7.85936,[226674122]=1.2017,[226677505]=25.2424,[226677509]=0.336655,[226677579]=50.7997,[226677580]=25.0901,[226678656]=32.0217,[226678658]=14.5735,[226678680]=-18.1047,[226678681]=19.9773,[226678731]=9.47005,[226679808]=32.4326,[226682112]=17.6967,[226682114]=15.6289,[226683264]=0.485505,[226683265]=0.657467,[226683267]=-0.250454,[226683269]=-10.7907,[226683338]=1.10511,[226700616]=-0.819725,[226706304]=0.466713,[226710912]=45.1218,[226710984]=-9.27782,[226710985]=-3.32073,[226715525]=20.3516,[226719748]=79.0724,[226727426]=8.08067,[226727499]=-94.0356,[226727812]=-4.90257,[226727813]=9.68171,[226727859]=11.2233,[226728192]=24.6306,[226728576]=-106.889,[226728960]=-8.55822,[226728961]=19.2855,[226729034]=61.9923,[226729345]=40.4004,[226729395]=12.1224,[226729419]=46.8563,[226730496]=-7.50348,[226732032]=6.8478,[226732034]=1.86857,[226732036]=14.8815,[226732416]=-1.38048,[226732440]=1.02525,[226732467]=22.6448,[226732490]=-20.7394,[226732802]=5.03799,[226732804]=-0.124374,[226732875]=2.17505,[226733259]=26.9798,[226733568]=10.0401,[226733569]=-26.8862,[226733570]=-20.347,[226733596]=-2.5493,[226733619]=0.138741,[226733642]=-6.59672,[226733644]=-1.60377,[226733953]=5.20995,[226733955]=13.4218,[226734000]=12.9068,[226734004]=2.37553,[226734028]=-5.79571,[226734336]=-24.4066,[226734725]=2.31631,[226734771]=-1.81886,[226736640]=-86.9557,[226736714]=-1.13911,[226736715]=-24.006,[226737024]=-12.1253,[226737025]=16.247,[226737098]=6.50336,[226737099]=-47.0446,[226737100]=-10.1776,[226737411]=17.8439,[226737459]=-3.46556,[226737482]=37.1628,[226737483]=12.0979,[226737484]=9.08073,[226737792]=-37.3423,[226737793]=-13.7953,[226737866]=-6.32683,[226737867]=-11.5145,[226737868]=-17.6568,[226738178]=34.8946,[226738227]=6.27332,[226738251]=13.2162,[226738560]=24.4392,[226738561]=24.379,[226738564]=1.10051,[226738635]=1.45179,[226755072]=-17.2332,[226755096]=-22.6445,[226755144]=-68.3783,[226755456]=35.1202,[226755531]=-51.9909,[226755841]=12.0829,[226761675]=38.3299,[226769664]=43.323,[226769667]=9.66299,[226770816]=18.6142,[226774274]=63.7006,[226775424]=62.2204,[226783489]=38.0526,[226785792]=18.2499,[226788096]=66.4851,[226788097]=42.0776,[226788100]=54.6076,[226788120]=19.2762,[226788171]=38.6943,[226789248]=44.2534,[226789249]=-37.0375,[226789252]=-2.71015,[226789253]=-22.7538,[226789323]=-23.9421,[226792704]=38.3641,[226792728]=4.84909,[226793856]=7.23639,[226793907]=-62.6008,[226793930]=30.8772,[226793931]=-17.719,[226811212]=-1.0478,[226816896]=17.7614,[226816968]=56.6428,[226824193]=47.2734,[226824576]=13.6313,[226828803]=66.3892,[226829952]=130.756,[226829957]=66.9357,[226830336]=71.4293,[226838016]=-93.8241,[226838017]=6.23141,[226838020]=-52.0557,[226838400]=4.44357,[226838405]=-6.52827,[226838475]=-79.8356,[226838859]=-45.0798,[226839168]=-8.62878,[226839170]=-11.3229,[226839552]=5.37624,[226839603]=-21.67,[226839626]=10.584,[226840704]=2.47148,[226841088]=25.123,[226842625]=4.94796,[226842627]=-53.6183,[226842629]=-10.3161,[226842648]=16.0785,[226842675]=-54.0497,[226842698]=-70.7669,[226842699]=40.2386,[226843008]=2.86324,[226843009]=30.5992,[226843032]=42.7434,[226843083]=51.4416,[226843393]=21.235,[226843776]=-4.81234,[226843778]=-1.30935,[226843800]=13.6515,[226843851]=-23.3243,[226843852]=-9.2824,[226844160]=-4.72281,[226844161]=-12.4769,[226844162]=7.85481,[226844163]=-3.5026,[226844187]=2.54118,[226844211]=-4.23697,[226844234]=-112.049,[226844236]=-3.37398,[226844544]=9.13539,[226845312]=-56.2977,[226845387]=-49.8276,[226847257]=-0.637792,[226847306]=-41.7252,[226847307]=-34.9757,[226847308]=-2.06148,[226847616]=22.6112,[226847617]=49.8093,[226847667]=-1.09649,[226847690]=10.8968,[226848000]=30.4066,[226848051]=31.8509,[226848768]=-12.003,[226848769]=-10.5076,[226848770]=-22.1399,[226848771]=-7.71992,[226848772]=2.14944,[226848773]=1.44797,[226848843]=-58.5611,[226848844]=-13.1358,[226849152]=5.02295,[226849203]=-24.7369,[226866432]=-1.34789,[226872197]=-6.3383,[226875265]=-12.4857,[226875312]=2.79345,[226904448]=5.78748,[226927488]=-8.30908,[226932096]=-22.2732,[226950528]=99.8474,[226950556]=10.5139,[226953987]=114.672,[226954059]=94.25,[226955139]=142.312,[226955211]=14.3052,[226958592]=153.075,[226959744]=76.6201,[227005824]=22.543,[227009280]=115.565,[227010432]=78.4617,[227010436]=15.1183,[227064627]=123.78,[227064651]=97.5262,[227064652]=17.5461,[227065419]=18.5094,[227115338]=15.5259,[227115339]=7.36661,[227116416]=52.5812,[227116420]=8.11538,[227119874]=179.359,[227121026]=141.807,[227170176]=26.2654,[227170560]=13.6461,[227175243]=173.631,[227176395]=58.854,[227281152]=73.921,[227281176]=9.5475,[227285760]=121.758,[227286912]=116.907,[227337600]=115.72,[227337602]=14.5743,[227341056]=148.62,[227342208]=142.615,[227391744]=23.0846,[227397553]=13.7854,[227447115]=80.6889,[227448192]=85.1928,[227448243]=85.9636,[227451648]=135.233,[227451699]=65.1179,[227452800]=121.804,[227452851]=138.904,[227452875]=110.127,[227501952]=127.28,[227503104]=66.2213,[227507713]=160.041,[227618688]=109.266,[227778816]=77.8007,[227779970]=131.506,[227783424]=118.36,[227783429]=10.3444,[227784576]=135.784,[227784652]=93.3299,[227788032]=128.794,[227944704]=87.9725,[227945856]=90.8281,[227949312]=137.819,[227950464]=114.71,[228000000]=98.5501,[228001152]=100.981,[228004608]=115.326,[228005760]=142.249,[228054912]=110.371,[228055296]=129.431,[228110592]=93.219,[228111744]=97.0466,[228115200]=129.684,[228116352]=125.88,[228165504]=108.208,[228166656]=96.2015,[228166660]=15.5961,[228167043]=13.6118,[228170112]=121.265,[228171264]=158.855,[228171648]=103.036,[228442442]=15.5259,[228451584]=80.0831,[228608256]=105.929,[228612864]=116.176,[228612940]=13.6276,[228614017]=87.6564,[228718464]=138.644,[228719616]=119.504,[228720000]=90.7593,[228723072]=80.7916,[228723073]=122.899,[228723147]=133.474,[228723456]=138.932,[228723531]=32.4134,[228724224]=118.572,[228724610]=170.871,[228727680]=203.567,[228728064]=162.176,[228774144]=9.92523,[228778752]=76.361,[228779904]=113.852,[228939648]=-2.4276,[228940083]=-81.2848,[228940464]=-27.5818,[228940467]=-712.885,[228940848]=-589.597,[228940852]=-34.3969,[228940874]=-612.476,[228940875]=-278.817,[228940876]=-337.113,[228941189]=-2.02064,[228941232]=-63.081,[228941234]=-228.734,[228941235]=-137.98,[228941237]=-148.866,[228941258]=-713.178,[228941259]=-690.354,[228941260]=-502.281,[228943923]=-121.69,[228944257]=0.909478,[228945456]=-45.0541,[228945841]=-139.058,[228945843]=-71.8168,[228945867]=-128.618,[228950400]=2.41635,[228996482]=-67.2529,[228996483]=-3.54749,[228996528]=-120.993,[228996530]=-204.772,[228996531]=-1708.51,[228996554]=-406.329,[228996555]=-322.07,[228996556]=-339.159,[228999936]=22.0392,[229001088]=-5.40547,[229001089]=-16.7486,[229001090]=-28.9014,[229001137]=-55.1007,[229001162]=-71.7842,[229004544]=11.0101,[229049931]=-47.7681,[229050264]=-4.1753,[229050288]=-283.582,[229050314]=-532.707,[229050315]=-62.7615,[229050316]=-95.0917,[229050624]=-95.0237,[229050626]=-222.832,[229050627]=-152.058,[229050628]=-95.8648,[229050629]=-59.2821,[229050650]=-70.7186,[229050653]=-39.1988,[229050672]=-142.955,[229050675]=-226.669,[229050677]=-517.99,[229050698]=-632.607,[229050699]=-397.667,[229050700]=-195.243,[229051008]=-60.6048,[229051056]=-15.0854,[229051058]=-39.8249,[229051059]=-430.743,[229051082]=-52.4453,[229051083]=-164.805,[229051084]=-256.748,[229051392]=-208.51,[229051394]=-195.579,[229051395]=-87.4231,[229051396]=-109.448,[229051397]=-77.3264,[229051416]=-12.9849,[229051440]=-585.038,[229051442]=-285.446,[229051443]=-487.321,[229051444]=-476.176,[229051445]=-202.652,[229051466]=-656.304,[229051467]=-249.471,[229051468]=-371.734,[229051776]=-244.942,[229051778]=-218.325,[229051779]=-311.361,[229051780]=-304.491,[229051781]=-198.364,[229051800]=-139.789,[229051802]=-205.229,[229051803]=-136.239,[229051804]=-119.474,[229051805]=-170.33,[229051824]=-496.493,[229051826]=-378.836,[229051827]=-358.318,[229051828]=-336.953,[229051829]=-244.233,[229051850]=-638.887,[229051851]=-514.122,[229051852]=-233.618,[229052928]=36.0782,[229054539]=-24.5105,[229054848]=1.99094,[229054896]=-7.73954,[229054899]=-43.2395,[229054923]=-43.7853,[229054924]=-14.0793,[229055237]=5.04432,[229055256]=17.4644,[229055257]=-26.7416,[229055280]=-18.1573,[229055283]=-7.80591,[229055284]=-103.375,[229055307]=-60.3072,[229055690]=-77.531,[229056002]=-21.6767,[229056048]=-111.031,[229056049]=-3.74648,[229056050]=-48.6542,[229056051]=-60.2791,[229056074]=-101.979,[229056075]=-40.7092,[229056076]=-92.525,[229056384]=-21.8916,[229056385]=-108.163,[229056386]=-20.248,[229056387]=-41.7363,[229056388]=-39.096,[229056389]=-62.8747,[229056408]=10.2307,[229056409]=-18.053,[229056432]=-110.376,[229056433]=-42.504,[229056434]=-230.404,[229056435]=-1.92363,[229056436]=-80.0028,[229056437]=-44.5413,[229056458]=-220.097,[229056459]=-4.78122,[229056460]=-70.5683,[229059840]=4.85824,[229059891]=5.3988,[229061043]=4.88351,[229078704]=-37.9582,[229079088]=-58.3616,[229079496]=-27.676,[229105611]=-10.1603,[229105920]=-113.487,[229105922]=-1.31062,[229105923]=-88.9845,[229105924]=-24.8773,[229105994]=-72.4142,[229105995]=-306.544,[229105996]=-161.881,[229106763]=-6.17959,[229107072]=-49.11,[229107074]=-225.927,[229107075]=-142.928,[229107076]=-171.413,[229107077]=-103.435,[229107096]=-132.307,[229107098]=-46.8334,[229107100]=-18.6374,[229107120]=-92.683,[229107122]=-292.571,[229107123]=-435.99,[229107124]=-292.919,[229107125]=-122.595,[229107146]=-225.213,[229107147]=-160.397,[229107148]=-222.386,[229110528]=20.1686,[229110576]=-42.1453,[229110579]=2.91357,[229110603]=-20.3033,[229110987]=-26.2299,[229111680]=-12.292,[229111683]=-45.2797,[229111684]=-16.3402,[229111685]=-2.81241,[229111728]=-120.968,[229111729]=-65.2924,[229111730]=-75.8859,[229111731]=-32.5234,[229111754]=-57.7754,[229111755]=-35.887,[229111756]=-46.7768,[229134768]=3.54824,[229134792]=-49.1207,[229134793]=-0.540214,[229139376]=33.127,[229160448]=-46.1311,[229160450]=-63.8389,[229160452]=-104.044,[229160453]=-39.1661,[229160496]=-321.378,[229160499]=-9.19426,[229160500]=-181.811,[229160501]=-291.986,[229160522]=-67.6384,[229160523]=-109.136,[229160524]=-271.905,[229160832]=-5.75657,[229160834]=-135.947,[229160835]=-30.1629,[229160858]=-47.263,[229160880]=-23.4701,[229160882]=-407.379,[229160883]=-5.35179,[229160884]=-101.077,[229160885]=-84.9833,[229160906]=-247.45,[229160907]=-198.545,[229160908]=-128.955,[229161216]=-0.446783,[229161264]=-73.6402,[229161268]=-12.6105,[229161291]=-100.98,[229161600]=-77.0994,[229161602]=-588.594,[229161603]=-228.149,[229161604]=-260.484,[229161605]=-171.821,[229161648]=-254.331,[229161650]=-504.688,[229161651]=-353.496,[229161652]=-531.886,[229161653]=-359.792,[229161674]=-498.946,[229161675]=-218.883,[229161676]=-266.601,[229161984]=-163.231,[229161986]=-269.821,[229161987]=-359.74,[229161988]=-156.286,[229161989]=-178.014,[229162010]=-283.072,[229162032]=-215.245,[229162034]=-365.913,[229162035]=-351.577,[229162036]=-327.417,[229162037]=-516.803,[229162058]=-269.765,[229162059]=-407.893,[229162060]=-235.408,[229162370]=-110.644,[229162371]=-70.8,[229162373]=-296.392,[229162416]=-436.07,[229162418]=-317.587,[229162419]=-198.845,[229162420]=-398.106,[229162421]=-198.257,[229162443]=-340.297,[229162444]=-190.615,[229165104]=-95.7068,[229165105]=-4.91595,[229165106]=-45.5504,[229165130]=-10.7065,[229165131]=-67.5701,[229165440]=-28.6076,[229165444]=-83.0183,[229165488]=0.177018,[229165491]=-1.02092,[229165514]=5.78847,[229165515]=-6.20783,[229166209]=-41.8289,[229166210]=-101.016,[229166211]=-26.2174,[229166212]=-114.835,[229166213]=-73.8946,[229166256]=-49.2108,[229166257]=-104.705,[229166258]=-141.129,[229166259]=-130.403,[229166261]=-77.6649,[229166282]=-50.8355,[229166283]=-37.8531,[229166592]=-3.51474,[229166593]=-2.12302,[229166594]=-32.4601,[229166595]=-10.734,[229166596]=-7.64147,[229166597]=-45.9345,[229166641]=-150.11,[229166642]=-18.7844,[229166643]=-70.0278,[229166644]=-13.5806,[229166645]=-42.1122,[229166666]=-102.195,[229166667]=-38.8087,[229166668]=-50.4013,[229167025]=-3.30947,[229167028]=-33.3009,[229167029]=-54.0469,[229167050]=-74.9036,[229167051]=-8.3243,[229167052]=-155.057,[229169715]=-103.084,[229169739]=-90.6448,[229170048]=1.76794,[229188144]=12.7152,[229188533]=-0.419948,[229188552]=-2.0244,[229189248]=-10.4688,[229189296]=-20.5958,[229189297]=-9.6799,[229189298]=-4.06229,[229189325]=-6.20737,[229189633]=-28.2551,[229189680]=-27.3632,[229189681]=-326.56,[229189682]=-12.6264,[229189683]=-11.6853,[229189704]=-36.6929,[229190064]=-2.86441,[229190069]=-2.20035,[229271091]=-4.72557,[229271500]=-23.9532,[229272267]=-18.9716,[229272576]=-76.3559,[229272624]=-725.756,[229272627]=-266.748,[229272628]=-22.0303,[229272650]=-258.498,[229272651]=-135.705,[229272652]=-293.648,[229273008]=-221.111,[229273010]=-408.079,[229273011]=-89.8709,[229273012]=-29.1817,[229273034]=-615.957,[229273035]=-357.079,[229273036]=-465.453,[229275648]=-2.16379,[229276467]=-166.262,[229277259]=-191.521,[229277616]=-48.6914,[229277642]=-113.511,[229277643]=-265.055,[229280640]=21.9145,[229327104]=-4.7182,[229328256]=-125.709,[229328258]=-89.4942,[229328259]=-51.6067,[229328260]=-13.3177,[229328330]=-843.566,[229328331]=-394.825,[229328332]=-375.561,[229332938]=-112.341,[229381707]=-3.56757,[229382016]=-15.8322,[229382018]=-26.2774,[229382019]=-31.0021,[229382020]=-32.5336,[229382067]=-3.53329,[229382090]=-118.208,[229382091]=-287.817,[229382092]=-45.2562,[229382400]=-82.2238,[229382402]=-281.865,[229382403]=-181.674,[229382404]=-29.5684,[229382405]=-32.5438,[229382424]=-26.7304,[229382448]=-120.487,[229382450]=-133.583,[229382451]=-53.2733,[229382474]=-333.057,[229382475]=-232.483,[229382476]=-136.89,[229382784]=-103.651,[229382786]=-31.3588,[229382787]=-421.424,[229382788]=-13.9696,[229382832]=-128.078,[229382834]=-194.171,[229382835]=-157.529,[229382836]=-919.16,[229382837]=-25.7361,[229382858]=-313.418,[229382859]=-601.437,[229382860]=-392.6,[229383168]=-114.383,[229383170]=-145.196,[229383171]=-120.255,[229383172]=-131.984,[229383173]=-154.817,[229383192]=-93.9008,[229383194]=-82.4515,[229383216]=-710.682,[229383218]=-884.615,[229383219]=-199.398,[229383220]=-341.643,[229383221]=-264.728,[229383242]=-526.456,[229383243]=-490.148,[229383244]=-288.187,[229383552]=-114.357,[229383554]=-187.54,[229383555]=-193.778,[229383556]=-184.012,[229383557]=-248.189,[229383576]=-153.181,[229383578]=-226.641,[229383579]=-42.7578,[229383580]=-81.416,[229383581]=-16.7184,[229383600]=-600.018,[229383602]=-576.24,[229383603]=-298.965,[229383604]=-361.391,[229383605]=-182.104,[229383626]=-377.879,[229383627]=-310.07,[229383628]=-295.802,[229386314]=-5.14275,[229386315]=-22.1435,[229386624]=12.5828,[229386672]=-6.05648,[229386675]=-97.3027,[229387012]=-26.2164,[229387033]=-44.9405,[229387056]=-174.971,[229387058]=-72.065,[229387082]=-151.532,[229387083]=-41.3044,[229387084]=-33.9716,[229387466]=-67.338,[229387467]=-72.1177,[229387468]=-108.668,[229387776]=-16.2658,[229387777]=-15.2083,[229387778]=-57.203,[229387850]=-174.82,[229387851]=-52.8547,[229387852]=-106.274,[229388160]=-44.4105,[229388161]=-10.0996,[229388162]=-8.63912,[229388163]=-11.4465,[229388164]=-58.5493,[229388184]=-41.2321,[229388208]=-105.856,[229388210]=-191.755,[229388211]=-36.3355,[229388212]=-8.36372,[229388213]=-8.29348,[229388234]=-141.522,[229388235]=-127.445,[229388236]=-92.1303,[229391283]=-29.2969,[229391307]=-42.4739,[229391667]=4.9975,[229392819]=-6.48604,[229409352]=0.435543,[229410504]=-10.6755,[229411248]=-58.5438,[229411249]=-35.3183,[229411273]=-108.245,[229411274]=-326.39,[229411277]=-8.11841,[229437696]=-39.3097,[229437699]=-14.9488,[229437747]=-10.3144,[229437749]=-7.08235,[229437770]=-237.298,[229437771]=-471.423,[229437772]=-421.513,[229438538]=-202.423,[229438848]=-104.031,[229438850]=-229.853,[229438851]=-175.554,[229438852]=-92.6172,[229438853]=-74.4341,[229438872]=-116.83,[229438874]=-20.461,[229438875]=-32.8322,[229438896]=-624.961,[229438898]=-194.309,[229438899]=-240.592,[229438900]=-124.348,[229438901]=-252.207,[229438922]=-344.167,[229438923]=-315.005,[229438924]=-298.723,[229442304]=35.1978,[229442352]=-17.246,[229442378]=-31.2578,[229442379]=-18.398,[229443456]=-7.5411,[229443457]=13.899,[229443459]=-1.69061,[229443460]=1.71685,[229443504]=1.54698,[229443505]=-54.3171,[229443506]=-23.2992,[229443507]=-32.9505,[229443530]=-27.1763,[229443531]=-27.8854,[229443532]=-25.2716,[229466544]=-2.83273,[229466568]=-23.4948,[229466569]=-40.8471,[229466570]=1.39848,[229466571]=-38.8468,[229466573]=0.801074,[229492224]=-19.9298,[229492226]=-11.4342,[229492227]=-33.5501,[229492228]=-71.8413,[229492229]=-260.281,[229492272]=-343.697,[229492275]=-10.5182,[229492298]=-564.31,[229492299]=-1.62078,[229492300]=-347.508,[229492608]=-75.7757,[229492610]=-70.5428,[229492612]=-8.87361,[229492656]=-46.5239,[229492658]=-431.452,[229492659]=-351.271,[229492660]=-173.959,[229492661]=-236.616,[229492682]=-203.344,[229492683]=-452.632,[229492684]=-253.127,[229492992]=-35.972,[229493040]=-73.1621,[229493042]=-251.757,[229493066]=-249.015,[229493067]=-16.562,[229493376]=-163.012,[229493378]=-347.574,[229493379]=-194.206,[229493380]=-470.075,[229493381]=-209.503,[229493400]=-86.6443,[229493424]=-344.129,[229493426]=-186.561,[229493427]=-231.723,[229493428]=-225.901,[229493429]=-536.086,[229493450]=-926.559,[229493451]=-518.36,[229493452]=-264.485,[229493760]=-185.564,[229493762]=-328.801,[229493763]=-219.474,[229493764]=-214.584,[229493765]=-156.964,[229493786]=-133.076,[229493808]=-427.484,[229493810]=-565.499,[229493811]=-319.207,[229493812]=-661.778,[229493813]=-371.631,[229493834]=-212.593,[229493835]=-228.956,[229493836]=-557.37,[229494144]=-63.0278,[229494146]=-17.3118,[229494147]=-168.811,[229494168]=-16.5947,[229494192]=-234.491,[229494194]=-244.571,[229494195]=-257.551,[229494196]=-280.292,[229494197]=-52.383,[229494218]=-222.377,[229494219]=-352.725,[229494220]=-159.008,[229496833]=-10.6455,[229496835]=-42.5528,[229496880]=-109.385,[229496881]=-117.748,[229496883]=-61.0628,[229496906]=-53.0826,[229496907]=-50.295,[229496908]=-45.1905,[229497216]=16.5435,[229497217]=-27.724,[229497218]=2.19172,[229497219]=-2.84542,[229497240]=-34.2601,[229497264]=-15.7643,[229497290]=-106.907,[229497291]=-117.973,[229497292]=-80.4911,[229497984]=-98.2765,[229497985]=-132.649,[229497986]=-23.9418,[229498032]=-44.0605,[229498033]=-104.399,[229498034]=-42.4755,[229498035]=-75.1105,[229498037]=-40.0005,[229498058]=-82.3787,[229498059]=-149.851,[229498060]=-88.4725,[229498368]=-84.4717,[229498369]=-31.0803,[229498370]=-0.527492,[229498371]=-5.96493,[229498373]=-10.2743,[229498392]=-130.239,[229498417]=-5.24866,[229498418]=-50.0472,[229498442]=-164.494,[229498443]=-83.6252,[229498444]=-128.034,[229498752]=-1.98156,[229498753]=-5.0955,[229498754]=3.86877,[229498800]=-26.9192,[229498802]=-36.5644,[229498803]=-93.1281,[229498826]=-37.0856,[229498827]=-69.33,[229498828]=-83.4629,[229501824]=25.3637,[229501899]=3.91567,[229502283]=4.86714,[229520328]=-6.15281,[229520333]=-0.524554,[229521024]=-33.2917,[229521029]=-48.2729,[229521096]=-28.0672,[229521097]=-24.2779,[229521098]=-22.4829,[229521484]=-19.996,[229521864]=-25.8588,[229521865]=-1.51816,[229521867]=-1.9668,[229524912]=-53.6477,[229526088]=-45.2903,[229603584]=-30.3148,[229604019]=-37.9413,[229604352]=-46.3897,[229604400]=-147.668,[229604401]=-508.804,[229604402]=-19.7265,[229604403]=-304.929,[229604426]=-65.0371,[229604427]=-89.3606,[229604428]=-239.767,[229604785]=-8.00941,[229604786]=-320.904,[229604787]=-238.068,[229604810]=-815.236,[229604811]=-363.876,[229604812]=-162.73,[229608243]=-227.363,[229609010]=-400.559,[229609395]=-47.6043,[229609419]=-86.341,[229612467]=-40.1881,[229658880]=-120.276,[229658954]=-105.819,[229658955]=-14.4803,[229659723]=-90.2781,[229660032]=-3.01368,[229660033]=-5.3288,[229660081]=-1304.76,[229660106]=-396.137,[229660107]=-776.785,[229660108]=-360.672,[229663562]=-36.1411,[229663563]=-37.7025,[229664640]=-7.89225,[229664641]=-8.30859,[229664691]=-38.9078,[229664715]=-4.95287,[229664716]=-90.7931,[229713408]=-61.2378,[229713412]=-47.6757,[229713456]=-1133.2,[229713459]=-52.5682,[229713482]=-49.2773,[229713792]=-1.3437,[229713793]=-127.123,[229713796]=-43.1664,[229713843]=-50.0821,[229713866]=-9.50352,[229713867]=-1003.45,[229714176]=-5.34759,[229714177]=-117.888,[229714178]=-68.0136,[229714227]=-33.5221,[229714251]=-88.5537,[229714561]=-324.226,[229714562]=-138.957,[229714608]=-167.451,[229714609]=-52.8561,[229714610]=-83.4337,[229714611]=-100.742,[229714635]=-46.5257,[229714636]=-106.872,[229714944]=-153.553,[229714945]=-158.532,[229714946]=-176.294,[229714947]=-194.554,[229714948]=-339.684,[229714949]=-244.83,[229714992]=-181.633,[229714993]=-432.204,[229714994]=-169.658,[229714995]=-217.608,[229714996]=-28.635,[229714997]=-221.328,[229715018]=-181.528,[229715019]=-293.786,[229715020]=-208.316,[229715328]=-162.694,[229715329]=-185.248,[229715330]=-133.848,[229715331]=-181.134,[229715332]=-174.844,[229715333]=-226.612,[229715352]=-124.396,[229715376]=-166.145,[229715377]=-483.09,[229715379]=-551.482,[229715380]=-226.645,[229715381]=-175.426,[229715402]=-589.168,[229715403]=-215.636,[229715404]=-39.7704,[229718016]=-67.1423,[229718017]=-6.09165,[229718400]=-53.5129,[229718451]=-42.9939,[229718784]=13.7229,[229719168]=30.7159,[229719216]=-15.9329,[229719217]=-82.065,[229719218]=-90.3161,[229719219]=-97.9961,[229719552]=-8.6754,[229719603]=-10.7722,[229719936]=-80.429,[229719937]=-0.683802,[229719939]=-11.0001,[229719984]=-81.1381,[229719986]=-6.40113,[229719987]=-82.7427,[229720011]=-24.0896,[229723392]=11.7229,[229724544]=5.67499,[229741104]=1.20465,[229741107]=-0.238696,[229741128]=-4.1423,[229742280]=-26.7236,[229743024]=-20.1722,[229743025]=-3.31926,[229743048]=-26.4018,[229747248]=13.2518,[229769472]=-48.0944,[229769473]=-5.21895,[229769474]=-129.866,[229769475]=-30.89,[229769476]=-118.255,[229769547]=-483.565,[229770624]=-197.536,[229770625]=-184.263,[229770626]=-151.945,[229770627]=-164.027,[229770628]=-259.107,[229770629]=-211.032,[229770673]=-507.749,[229770674]=-329.269,[229770675]=-125.215,[229770677]=-201.845,[229770698]=-292.435,[229770699]=-434.003,[229770700]=-231.184,[229774080]=-19.9285,[229774081]=-19.6628,[229774082]=-9.26743,[229774083]=-5.61612,[229774128]=-28.0468,[229774154]=-95.1512,[229775232]=-32.5831,[229775233]=-32.425,[229775234]=-74.566,[229775235]=-51.8886,[229775236]=-36.5177,[229775237]=-12.6644,[229775280]=-79.1373,[229775281]=-25.9224,[229775283]=-42.6729,[229775306]=-91.8898,[229775307]=-122.402,[229775308]=-30.6246,[229778688]=13.5358,[229797120]=-0.0156363,[229797192]=-0.283309,[229798320]=-12.0951,[229798321]=-34.9424,[229798347]=-20.0379,[229824000]=-187.868,[229824001]=-108.284,[229824048]=-340.736,[229824049]=-331.839,[229824050]=-41.4886,[229824051]=-395.732,[229824052]=-19.899,[229824053]=-40.3742,[229824384]=-51.3985,[229824385]=-97.6613,[229824387]=-53.9216,[229824388]=-26.1241,[229824432]=-594.234,[229824433]=-60.372,[229824435]=-55.0333,[229824436]=-57.1192,[229824459]=-76.7448,[229824768]=-11.2443,[229824816]=-78.2796,[229824819]=-90.6579,[229824820]=-11.1045,[229825152]=-23.4253,[229825153]=-326.247,[229825154]=-186.073,[229825155]=-362.917,[229825156]=-160.072,[229825157]=-152.771,[229825177]=-69.6142,[229825200]=-176.548,[229825201]=-723.971,[229825202]=-192.346,[229825203]=-391.771,[229825204]=-263.78,[229825205]=-167.331,[229825227]=-186.696,[229825536]=-193.945,[229825537]=-287.976,[229825538]=-256.129,[229825539]=-390.704,[229825540]=-244.447,[229825541]=-352.538,[229825584]=-198.19,[229825585]=-309.003,[229825586]=-597.377,[229825587]=-384.179,[229825588]=-396.948,[229825589]=-446.678,[229825612]=-392.922,[229825920]=-39.3777,[229825921]=-39.8464,[229825922]=-992.952,[229825923]=-107.129,[229825968]=-247.623,[229825969]=-197.357,[229825970]=-247.03,[229825971]=-187.702,[229825972]=-226.982,[229825973]=-342.066,[229825995]=-383.408,[229828608]=-32.7994,[229828609]=-6.4139,[229828612]=0.0732433,[229828658]=-93.094,[229828992]=-6.47708,[229828993]=-17.4923,[229828996]=-36.2425,[229829040]=10.5529,[229829042]=-104.253,[229829043]=-57.7272,[229829067]=-0.0214986,[229829376]=-29.9902,[229829761]=-0.317541,[229829762]=-85.367,[229829763]=-90.4475,[229829764]=-31.5713,[229829765]=-29.0315,[229829784]=-23.8126,[229829808]=-33.5885,[229829810]=-193.311,[229829811]=-101.618,[229830144]=-70.2782,[229830145]=-14.1603,[229830146]=-18.3843,[229830147]=-16.0279,[229830148]=-41.5413,[229830149]=-9.09563,[229830192]=-231.442,[229830193]=-40.3789,[229830195]=-70.573,[229830196]=-119.676,[229830197]=-103.941,[229830576]=-27.8124,[229830578]=-20.6501,[229830579]=-92.1951,[229830580]=-9.27975,[229834752]=-44.6686,[229851653]=-7.47223,[229851696]=10.043,[229852032]=-3.33483,[229852035]=-5.70229,[229852080]=-1.86921,[229852800]=-28.6822,[229852801]=-381.009,[229852848]=-28.7741,[229852849]=-4.741,[229852852]=-25.6208,[229853232]=-14.3088,[229853233]=-185.258,[229853234]=-35.2529,[229853235]=-0.863972,[229853236]=-12.3641,[229853616]=-1.69567,[229857840]=38.0205,[229934641]=-2.73044,[229935051]=-86.2685,[229935360]=-3.20004,[229935744]=-9.43315,[229935795]=-8.37126,[229936176]=-9.0708,[229936177]=-182.947,[229936179]=-544.873,[229936202]=-11.5241,[229936203]=-145.241,[229936513]=-9.28754,[229936560]=-164.423,[229936563]=-155.666,[229936586]=-443.958,[229936587]=-210.345,[229936588]=-572.23,[229990656]=-9.7817,[229990707]=-4.70877,[229991808]=-81.6576,[229991809]=-95.1923,[229991810]=-206.292,[229991811]=-134.659,[229991859]=-207.419,[229991882]=-152.575,[229991883]=-273.984,[229991884]=-158.794,[230045189]=-4.61828,[230045232]=-700.119,[230045236]=-31.3485,[230045569]=-24.4014,[230045616]=-84.1589,[230045619]=-156.661,[230045643]=-77.0022,[230045952]=-17.5913,[230045976]=-17.8576,[230046003]=0.305196,[230046336]=-83.1992,[230046337]=-47.6977,[230046338]=-59.2486,[230046384]=-239.657,[230046385]=-110.421,[230046387]=-254.672,[230046388]=-387.814,[230046410]=-99.5988,[230046411]=-327.418,[230046412]=-384.83,[230046720]=-175.021,[230046721]=-162.934,[230046722]=-249.949,[230046723]=-125.991,[230046724]=-137.835,[230046725]=-267.169,[230046768]=-557.991,[230046769]=-194.616,[230046770]=-414.611,[230046771]=-467.454,[230046772]=-74.1842,[230046773]=-466.803,[230046794]=-429.44,[230046795]=-115.518,[230046796]=-188.446,[230047104]=-131.652,[230047105]=-141.448,[230047106]=-228.677,[230047107]=-158.55,[230047108]=-314.676,[230047109]=-183.154,[230047128]=-143.99,[230047152]=-239.129,[230047153]=-255.172,[230047154]=-289.328,[230047155]=-147.813,[230047156]=-148.929,[230047157]=-77.5763,[230047178]=-403.26,[230047179]=-239.559,[230047180]=-258.096,[230049794]=-3.5368,[230049795]=-1.66788,[230049843]=-25.2244,[230050176]=-4.43539,[230050177]=-5.21148,[230050178]=-0.97849,[230050179]=-3.39371,[230050227]=-70.8723,[230050992]=-88.1702,[230051019]=-36.4979,[230051328]=-60.9432,[230051329]=9.4316,[230051332]=-7.90102,[230051713]=1.94608,[230051714]=-29.7499,[230051763]=-32.5075,[230054784]=31.3935,[230074800]=-13.4185,[230101248]=-244.537,[230101249]=-104.618,[230101253]=-13.3928,[230101322]=-1137.5,[230101324]=-208.136,[230102400]=-325.804,[230102401]=-262.572,[230102402]=-443.94,[230102403]=-258.343,[230102404]=-235.411,[230102405]=-232.821,[230102448]=-134.949,[230102449]=-117.665,[230102451]=-160.646,[230102452]=-175.4,[230102474]=-615.282,[230102475]=-315.014,[230102476]=-285.907,[230105856]=0.998032,[230107008]=9.70882,[230107009]=-20.986,[230107010]=-17.1901,[230128896]=-8.44689,[230155776]=-196.909,[230155778]=-9.80109,[230155824]=-163.318,[230155825]=-550.86,[230155826]=-89.6338,[230155827]=-196.694,[230155828]=-39.8241,[230155851]=-3.61483,[230156160]=-0.895096,[230156162]=-98.1601,[230156164]=-52.7207,[230156208]=-58.8142,[230156210]=-31.8422,[230156211]=-31.1818,[230156212]=-8.22635,[230156213]=-433.536,[230156235]=-6.77462,[230156592]=-231.869,[230156593]=-13.4858,[230156594]=-1025.38,[230156597]=-39.5226,[230156928]=-102.315,[230156929]=-457.738,[230156930]=-123.268,[230156931]=-104.572,[230156932]=-144.295,[230156933]=-130.538,[230156976]=-355.111,[230156977]=-441.48,[230156978]=-378.157,[230156979]=-456.55,[230156980]=-730.278,[230156981]=-286.27,[230157004]=-269.814,[230157312]=-140.689,[230157313]=-119.575,[230157314]=-248.833,[230157315]=-115.579,[230157316]=-202.715,[230157317]=-104.129,[230157360]=-327.412,[230157361]=-345.905,[230157362]=-638.696,[230157363]=-251.03,[230157364]=-271.197,[230157365]=-445.499,[230157386]=-725.402,[230157387]=-127.093,[230157388]=-72.4602,[230157696]=-74.0464,[230157697]=-260.18,[230157698]=-3.85525,[230157744]=-240.025,[230157745]=-408.915,[230157746]=-386.835,[230157749]=-543.249,[230157771]=-117.494,[230160384]=-13.3642,[230160433]=-2.8163,[230160435]=-135.39,[230160768]=17.1545,[230160769]=0.0490399,[230160772]=1.17465,[230160792]=4.27789,[230160819]=-88.8512,[230160843]=-7.92326,[230161203]=-41.8816,[230161585]=-12.6057,[230161921]=16.3451,[230161922]=-26.8354,[230161925]=-29.0967,[230161969]=-101.983,[230161972]=-115.994,[230161995]=-33.3791,[230165376]=23.8485,[230166531]=19.0085,[230183429]=-6.44304,[230183472]=-4.07754,[230183473]=-3.86382,[230183477]=-4.92011,[230184624]=-25.9369,[230185008]=-180.254,[230188080]=-214.518,[230266801]=-237.635,[230266803]=-17.8713,[230266827]=-15.0776,[230267594]=-34.9297,[230267952]=-826.46,[230267953]=-213.334,[230267955]=-126.686,[230267978]=-194.313,[230268288]=-3.93458,[230268336]=-417.51,[230268339]=-6.34365,[230268362]=-617.506,[230268363]=-306.071,[230268364]=-1020.41,[230272179]=-106.681,[230272561]=0.998944,[230272944]=-32.0668,[230272947]=-62.6994,[230272949]=-6.48615,[230272971]=-68.738,[230276019]=-52.6555,[230322506]=-137.535,[230322507]=-20.7568,[230323584]=-25.8929,[230323632]=-10.5079,[230323658]=-217.528,[230323659]=-208.727,[230323660]=-391.123,[230328192]=-6.03103,[230328240]=-19.8798,[230328241]=-66.3794,[230328266]=-155.956,[230328267]=-49.7349,[230328268]=-57.8761,[230377011]=-119.627,[230377036]=-0.943362,[230377345]=-18.7729,[230377346]=-41.3063,[230377394]=-20.4368,[230377419]=-574.662,[230377728]=-61.6094,[230377729]=-3.41765,[230377730]=-28.9074,[230377731]=-18.6968,[230377776]=-16.6996,[230377779]=-18.9944,[230377803]=-204.765,[230377804]=-84.7772,[230378112]=-157.485,[230378113]=-244.262,[230378114]=-57.6274,[230378161]=-59.2276,[230378163]=-822.574,[230378186]=-764.442,[230378496]=-218.982,[230378497]=-59.7406,[230378498]=-14.7018,[230378500]=-85.1533,[230378544]=-483.614,[230378545]=-386.898,[230378546]=-48.2489,[230378547]=-42.3552,[230378548]=-199.063,[230378549]=-183.563,[230378570]=-644.169,[230378571]=-628.408,[230378572]=-204.283,[230378880]=-360.715,[230378881]=-227.125,[230378882]=-118.955,[230378883]=-169.154,[230378884]=-176.358,[230378885]=-117.692,[230378928]=-423.765,[230378929]=-214.998,[230378930]=-243.538,[230378931]=-323.073,[230378932]=-13.4717,[230378933]=-858.481,[230378954]=-921.685,[230378955]=-361.601,[230378956]=-258.274,[230381568]=-40.1883,[230381643]=0.00243163,[230382336]=-111.828,[230382410]=-32.4826,[230382411]=-76.5839,[230382720]=7.86531,[230382769]=-35.3934,[230382771]=-95.7377,[230382795]=-31.4052,[230382796]=10.9907,[230383104]=-83.3312,[230383105]=-10.3269,[230383106]=-76.2506,[230383107]=-13.5573,[230383155]=-56.2604,[230383179]=-85.9541,[230383180]=-11.2897,[230383488]=-3.3381,[230383489]=-61.9238,[230383491]=-48.8783,[230383492]=-33.5525,[230383536]=-48.6203,[230383537]=-164.766,[230383538]=-62.7013,[230383539]=-59.2575,[230383540]=-1.46246,[230383562]=-11.8327,[230383563]=-127.571,[230388096]=5.16153,[230405376]=-2.39493,[230405760]=-22.3141,[230406528]=-8.75488,[230406600]=-6.67711,[230406601]=-9.21003,[230406602]=-21.6092,[230433024]=-17.6115,[230433026]=-67.66,[230433027]=-38.0257,[230433075]=-25.5002,[230433098]=-723.539,[230433099]=-68.5666,[230433100]=-350.792,[230434176]=-152.969,[230434177]=-224.053,[230434178]=-320.524,[230434179]=-218,[230434180]=-171.15,[230434181]=-157.871,[230434224]=-187.508,[230434225]=-821.767,[230434226]=-235.96,[230434227]=-714.241,[230434228]=-27.6616,[230434250]=-169.327,[230434251]=-629.964,[230434252]=-316.377,[230437632]=-54.5845,[230437633]=-47.8323,[230437706]=-210.942,[230438784]=-29.43,[230438785]=-40.1547,[230438786]=-92.6994,[230438787]=-11.6753,[230438788]=-24.4829,[230438789]=-10.5977,[230438832]=-54.895,[230438834]=-22.2165,[230438835]=-97.1125,[230438858]=-107.73,[230438859]=-134.352,[230438860]=-99.1819,[230442240]=10.8839,[230443392]=11.302,[230460744]=-26.4874,[230460745]=-2.93462,[230461824]=-63.366,[230461896]=-86.1324,[230461898]=-40.9082,[230461899]=-21.7826,[230461900]=-22.8969,[230487552]=-183.592,[230487600]=-380.298,[230487601]=-267.431,[230487603]=-111.173,[230487604]=-69.1379,[230487984]=-596.71,[230487986]=-136.747,[230487987]=-120.436,[230488010]=-29.0845,[230488320]=-23.3329,[230488368]=-121.034,[230488369]=-80.453,[230488370]=-13.6188,[230488371]=-14.5804,[230488373]=-585.096,[230488394]=-204.841,[230488395]=-2.57939,[230488704]=-213.135,[230488705]=-146.19,[230488706]=-432.296,[230488707]=-779.336,[230488708]=-192.557,[230488709]=-237.606,[230488752]=-569.401,[230488753]=-838.11,[230488754]=-187.376,[230488755]=-436.998,[230488756]=-312.305,[230488757]=-131.954,[230488779]=-94.9693,[230488780]=-97.8485,[230489088]=-555.393,[230489089]=-228.384,[230489090]=-180.192,[230489091]=-418.226,[230489092]=-80.4051,[230489093]=-129.693,[230489136]=-200.467,[230489137]=-534.262,[230489138]=-553.135,[230489139]=-160.816,[230489140]=-203.993,[230489141]=-369.414,[230489162]=-495.719,[230489163]=-116.373,[230489164]=-104.145,[230489472]=-68.0096,[230489473]=-50.0558,[230489474]=-164.118,[230489520]=-354.138,[230489521]=-315.497,[230489522]=-432.535,[230489523]=-176.594,[230489524]=-233.351,[230489525]=-332.219,[230489546]=-958.77,[230489547]=-28.7288,[230489907]=20.7084,[230492161]=0.0333354,[230492210]=-203.655,[230492544]=-2.62539,[230492592]=-7.90832,[230492595]=11.9423,[230492976]=-24.1596,[230493312]=-0.34664,[230493313]=-13.8248,[230493315]=5.91239,[230493360]=-115.563,[230493362]=-36.543,[230493364]=-39.9015,[230493387]=-20.2459,[230493388]=-16.835,[230493696]=-15.8616,[230493697]=-33.2111,[230493698]=-33.9556,[230493699]=-23.9277,[230493700]=-35.8189,[230493701]=-29.8776,[230493744]=-47.3498,[230493745]=-55.9724,[230493746]=-168.786,[230493747]=-22.9295,[230493748]=-8.34897,[230493749]=-136.004,[230493771]=5.7508,[230494080]=-11.6159,[230494082]=-12.001,[230494128]=-5.32426,[230494129]=-118.477,[230494130]=-76.5175,[230494131]=-103.631,[230494132]=-38.1723,[230494155]=7.37426,[230496819]=-82.9307,[230497152]=9.0134,[230515248]=-13.1551,[230515584]=-4.35714,[230516352]=-19.7796,[230516400]=-214.559,[230516402]=-70.8894,[230516405]=-155.888,[230516736]=-2.39943,[230516784]=-5.85476,[230517168]=-13.9476,[230598219]=-3.46199,[230598963]=-60.9039,[230598987]=-43.8297,[230599347]=-61.2116,[230599370]=-72.8169,[230599371]=-308.482,[230599372]=-61.9755,[230599731]=-48.8375,[230599754]=-696.685,[230600064]=-43.0296,[230600066]=-41.6777,[230600112]=-118.796,[230600113]=-466.482,[230600114]=-167.517,[230600115]=-445.153,[230600116]=-129.895,[230600138]=-194.001,[230600139]=-256.453,[230600140]=-168.195,[230603571]=-26.613,[230653488]=-17.4042,[230654208]=-6.17737,[230654260]=-103.659,[230654282]=-442.651,[230654283]=-381.076,[230655360]=-73.717,[230655361]=-87.8468,[230655362]=-12.3813,[230655408]=-105.847,[230655409]=-623.103,[230655410]=-508.473,[230655411]=-369.858,[230655434]=-402.529,[230655435]=-300.46,[230655436]=-186.49,[230658816]=8.66241,[230658891]=-46.1251,[230660019]=-97.6454,[230708736]=-41.8855,[230708737]=-10.3557,[230708784]=-171.308,[230708785]=-16.4991,[230708787]=-171.353,[230708811]=-17.0792,[230708812]=-74.6479,[230709120]=-46.2414,[230709121]=-61.5378,[230709122]=-3.51313,[230709124]=-1.727,[230709125]=-1.34198,[230709195]=-10.5235,[230709504]=-1.06181,[230709505]=-23.2346,[230709506]=-164.334,[230709528]=-5.46893,[230709555]=-22.1331,[230709579]=0.141261,[230709888]=-382.339,[230709892]=-24.1142,[230709936]=-246.192,[230709937]=-203.512,[230709938]=-236.926,[230709939]=-98.442,[230709940]=-102.701,[230709941]=-1390.58,[230709962]=-960.235,[230709963]=-165.047,[230709964]=-348.117,[230710272]=-65.7956,[230710273]=-168.617,[230710274]=-107.634,[230710275]=-95.307,[230710276]=-69.853,[230710277]=-174.725,[230710320]=-602.735,[230710321]=-160.89,[230710322]=-285.403,[230710323]=-128.106,[230710324]=-773.724,[230710325]=-356.994,[230710346]=-366.06,[230710347]=-382.037,[230710348]=-148.383,[230710656]=-261.884,[230710657]=-273.775,[230710658]=-124.66,[230710659]=-132.42,[230710660]=-156.285,[230710661]=-151.779,[230710680]=-56.903,[230710681]=-41.8827,[230710682]=-76.7413,[230710704]=-250.087,[230710705]=-692.103,[230710706]=-945.432,[230710707]=-446.762,[230710708]=-343.124,[230710709]=-240.572,[230710730]=-305.595,[230710731]=-206.044,[230710732]=-359.937,[230713395]=-16.2815,[230713728]=0.212652,[230713731]=7.54342,[230713779]=-55.6569,[230713802]=-31.1434,[230713803]=-0.844534,[230714112]=15.1386,[230714882]=13.6439,[230714928]=-5.92289,[230714931]=-105.027,[230714955]=-130.106,[230715264]=-6.64044,[230715265]=4.42085,[230715267]=-14.6834,[230715268]=-18.0283,[230715288]=8.10575,[230715315]=-44.5896,[230715339]=-3.65071,[230718336]=28.4798,[230719488]=11.6518,[230737968]=-62.2525,[230737992]=-27.1416,[230738352]=-20.9283,[230738377]=-62.2059,[230738380]=-18.9916,[230764800]=-14.8232,[230764801]=-69.4458,[230764874]=-146.795,[230764875]=-721.51,[230764876]=-236.853,[230765184]=-31.6984,[230765952]=-341.924,[230765953]=-238.528,[230765954]=-404.282,[230765955]=-178.372,[230765956]=-139.68,[230765957]=-198.78,[230765976]=-11.9261,[230766000]=-516.171,[230766001]=-434.047,[230766003]=-218.018,[230766004]=-90.3166,[230766005]=-381.748,[230766026]=-468.574,[230766027]=-305.365,[230766028]=-331.968,[230769408]=-22.4034,[230769459]=-17.1445,[230770563]=-25.5034,[230770565]=-70.6791,[230770635]=0.468137,[230770636]=-60.8678,[230792448]=-4.8405,[230793600]=-8.89285,[230793648]=-7.43465,[230793672]=-40.0697,[230793673]=-19.1918,[230793674]=-14.2977,[230793675]=-20.5903,[230793676]=-65.8053,[230819329]=-7.89376,[230819376]=-395.463,[230819377]=-438.602,[230819379]=-206.046,[230819381]=-347.488,[230819403]=-6.02266,[230819712]=-17.6025,[230819714]=-65.8114,[230819762]=-570.535,[230819763]=-0.911172,[230820144]=-574.577,[230820145]=-30.6631,[230820146]=-404.281,[230820147]=-127.874,[230820481]=-290.043,[230820482]=-477.107,[230820483]=-693.471,[230820484]=-202.336,[230820485]=-921.811,[230820528]=-377.246,[230820529]=-835.501,[230820530]=-440.056,[230820531]=-545.972,[230820532]=-406.425,[230820533]=-475.421,[230820555]=-77.1147,[230820556]=-155.519,[230820864]=-215.724,[230820865]=-163.083,[230820866]=-127.677,[230820867]=-180.558,[230820868]=-351.198,[230820869]=-239.106,[230820912]=-487.367,[230820913]=-477.207,[230820914]=-475.487,[230820915]=-636.304,[230820916]=-750.966,[230820917]=-426.065,[230820938]=-215.266,[230820939]=-525.556,[230820940]=-411.076,[230821248]=-162.088,[230821249]=-151.902,[230821250]=-219.208,[230821252]=-104.58,[230821253]=-90.5794,[230821296]=-253.14,[230821297]=-354.309,[230821298]=-472.68,[230821299]=-230.769,[230821300]=-379.574,[230821301]=-577.817,[230821322]=-401.358,[230821323]=-125.765,[230821324]=-204.672,[230823987]=-140.852,[230824011]=-193.181,[230824320]=-13.2648,[230824371]=-89.4573,[230824395]=-55.5688,[230824755]=-68.9351,[230824779]=-34.5753,[230825138]=-304.716,[230825473]=5.23098,[230825474]=-47.4555,[230825520]=-12.6748,[230825523]=-107.37,[230825546]=-19.7267,[230825856]=-32.2622,[230825904]=-4.05876,[230825907]=-10.4129,[230847024]=-3.83108,[230847029]=-0.850424,[230848128]=-330.021,[230848129]=-16.241,[230848176]=-480.83,[230848179]=-99.156,[230848180]=-23.5111,[230848512]=-6.78196,[230848560]=-755.236,[230848561]=-5.17769,[230848945]=-41.3951,[230851632]=-192.843};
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
