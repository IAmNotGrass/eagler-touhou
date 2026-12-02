local practice_code=0;
local practice_stage=3,practice_slot=1,practice_native=true;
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
local wait_for=1500;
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
local AE_TARGET=3;
local AE_PRACTICE=false;
local AE_LAST_STAGE=7;
local AE_WIN="murasa_stage3_win";
local AE_NEXT="murasa_stage4";
local AE_ENDING="ending/murasa";
local AE_SEED=2163279;
local AE_EPSILON=0.0;
local AE_ALLOWED=0;
local AE_NEAR=120;
local AE_FAR=240;
local AE_DURATION=24;
local AE_CHARGE=96;
local AE_CAUTION=70;
local AE_CRITICAL=40;
local AE_GUARD=true;
local AE_PALETTE=[0,1,2,3,4,5];
local AE_CHECKPOINT={["stage"]=2.0,["phase"]=1.0,["ehp"]=-1.0,["emax"]=300.0,["hp"]=50.0,["shield"]=1.0,["water"]=170.0,["water_max"]=1000.0,["stock"]=0.0,["energy"]=0.0,["enabled"]=0.0,["event"]="murasa_stage2_win",["continues"]=0.0,["px"]=735.499,["py"]=286.0,["ex"]=938.625,["ey"]=270.0,["com"]=0.0,["attack"]=0.0,["frame"]=16380};
local AE_EVALUATION=false;
local AE_Q={[95552309]=16.6578,[95553456]=-4.00514,[95553459]=-3.37799,[95556480]=74.2108,[95556528]=10.1605,[95556916]=76.3645,[95556917]=42.52,[95557632]=10.6986,[95557637]=2.17704,[95558016]=51.3235,[95558020]=-0.0892698,[95558021]=1.78453,[95558064]=-31.9147,[95558065]=67.4103,[95558067]=-16.277,[95558069]=1.70506,[95558092]=9.05629,[95560704]=26.2806,[95560753]=-12.7497,[95560755]=-15.9978,[95561136]=-113.653,[95561137]=2.90223,[95561138]=-104.238,[95561139]=1.99443,[95561163]=12.1557,[95561472]=16.5496,[95561473]=17.5584,[95561476]=8.9987,[95561496]=15.7535,[95561520]=-29.7949,[95561521]=-9.55051,[95561523]=-6.28641,[95561524]=0.431072,[95561525]=-9.95957,[95561547]=42.6887,[95561856]=24.568,[95562240]=5.78482,[95562243]=-0.337918,[95562288]=17.6006,[95562291]=-28.9246,[95562624]=-0.998396,[95562625]=4.29836,[95562626]=4.26088,[95562627]=9.59792,[95562628]=-21.6748,[95562651]=2.65258,[95562672]=-1.2093,[95562675]=0.386214,[95562676]=7.15593,[95562677]=-28.7494,[95562699]=-1.22023,[95607554]=-34.2825,[95607555]=8.50923,[95607602]=-29.1698,[95608704]=-9.53816,[95608706]=-14.062,[95608752]=11.2159,[95608755]=4.64428,[95608756]=-30.5448,[95612161]=72.7286,[95612162]=6.81827,[95612209]=-45.4031,[95612210]=13.5345,[95612211]=-32.2872,[95612212]=-30.4401,[95613314]=3.51843,[95613360]=15.0297,[95613361]=88.011,[95613362]=1.92969,[95613365]=-142.865,[95613386]=5.02796,[95613388]=-37.0953,[95616435]=-36.3748,[95616768]=15.9521,[95616769]=-12.4699,[95616771]=-5.88577,[95616772]=5.78746,[95616773]=-10.0205,[95616816]=-25.0096,[95616817]=-121.996,[95616818]=-53.6907,[95616819]=-21.5541,[95616820]=-13.0672,[95616821]=3.22439,[95616843]=-1.3776,[95617920]=-5.14678,[95617921]=1.47731,[95617922]=2.5929,[95617923]=-4.75792,[95617924]=12.4967,[95617968]=-34.2406,[95617969]=-22.6453,[95617970]=-129.65,[95617971]=-63.5306,[95617972]=-79.7634,[95617973]=-45.7862,[95617994]=-8.23127,[95617995]=4.59815,[95617996]=-0.509545,[95662082]=61.3166,[95662131]=-10.1169,[95662466]=35.7959,[95662539]=1.74753,[95662848]=-100.181,[95662896]=-2.90584,[95662898]=-131.888,[95662899]=56.1839,[95662923]=5.6362,[95662924]=44.0527,[95663232]=-112.022,[95663691]=-85.2333,[95664003]=40.7588,[95664005]=-6.1934,[95664026]=27.3402,[95664053]=54.5907,[95664075]=53.7804,[95664076]=6.40155,[95666692]=-25.4249,[95666740]=1.35316,[95667073]=-0.949278,[95667096]=77.8346,[95667123]=3.90084,[95667456]=76.3875,[95667457]=56.9968,[95667458]=12.4282,[95667459]=2.78122,[95667460]=65.1583,[95667482]=16.2768,[95667484]=67.0146,[95667504]=59.1998,[95667505]=57.6375,[95667507]=28.1809,[95667508]=-6.23712,[95667509]=63.0023,[95667530]=-6.13133,[95667532]=3.45653,[95667840]=7.8206,[95667843]=1.74875,[95667844]=5.03925,[95668228]=7.53176,[95668229]=20.132,[95668248]=3.37146,[95668298]=12.8091,[95668299]=-4.33491,[95668300]=11.0395,[95668608]=49.3021,[95668609]=6.81202,[95668610]=-17.4144,[95668611]=20.0987,[95668612]=-5.65269,[95668613]=49.0047,[95668632]=44.0282,[95668657]=67.7456,[95668658]=3.76061,[95668659]=24.4942,[95668682]=32.671,[95668683]=67.6416,[95668684]=13.0294,[95671296]=12.7379,[95671297]=11.6423,[95671298]=6.1942,[95671299]=3.20817,[95671300]=1.21555,[95671301]=3.67591,[95671323]=1.01624,[95671347]=11.1378,[95671348]=-19.5001,[95671349]=-40.1481,[95671371]=7.20421,[95671680]=-14.9978,[95671681]=44.5451,[95671682]=7.30411,[95671683]=-1.43195,[95671684]=-2.48422,[95671685]=-8.65558,[95671707]=2.05093,[95671729]=-8.87099,[95671730]=-13.5804,[95671731]=14.1064,[95671732]=-14.3154,[95671755]=10.2282,[95671756]=-6.18528,[95672064]=-0.436235,[95672065]=1.94158,[95672066]=-27.4703,[95672067]=20.8811,[95672068]=-11.6925,[95672069]=11.0776,[95672088]=0.340544,[95672089]=26.6442,[95672091]=10.7383,[95672092]=3.5016,[95672112]=-6.67439,[95672113]=-13.0823,[95672114]=-3.94522,[95672115]=2.01304,[95672116]=-16.9849,[95672117]=22.8391,[95672138]=-10.6283,[95672139]=-10.9476,[95672140]=10.9677,[95672449]=-1.77142,[95672499]=14.2115,[95672522]=-5.35078,[95672523]=3.96131,[95672832]=29.0718,[95672833]=-29.5542,[95672835]=3.66587,[95672836]=1.44712,[95672837]=-15.4874,[95672856]=10.014,[95672861]=-6.04667,[95672881]=10.8608,[95672885]=1.27297,[95672907]=5.47438,[95673216]=-14.7822,[95673217]=20.9592,[95673218]=2.38481,[95673219]=3.55315,[95673220]=9.0043,[95673221]=10.0437,[95673240]=6.28561,[95673244]=12.822,[95673245]=7.13714,[95673264]=-38.0151,[95673265]=-33.1828,[95673267]=-3.27475,[95673268]=-6.02717,[95673269]=4.31681,[95673291]=3.6107,[95673292]=9.49695,[95691648]=-4.3415,[95691649]=0.376936,[95691696]=8.42646,[95694720]=18.8047,[95695105]=17.9808,[95695106]=17.9709,[95695107]=11.69,[95695109]=67.5832,[95695133]=4.77946,[95695152]=85.6496,[95695153]=3.13809,[95695488]=9.97175,[95695872]=13.3405,[95695900]=-2.21406,[95696256]=35.7755,[95696257]=20.4054,[95696280]=-0.571614,[95696306]=6.70821,[95696307]=9.19354,[95696333]=4.52514,[95698992]=8.57917,[95698996]=1.6151,[95699328]=32.4169,[95699331]=3.81368,[95699332]=1.31526,[95699376]=0.383179,[95699712]=10.2965,[95699713]=-8.9983,[95699715]=1.95593,[95699717]=28.0531,[95699736]=56.9204,[95699760]=43.5572,[95699761]=6.48114,[95699784]=32.1997,[95700101]=0.970323,[95700480]=4.61119,[95700864]=15.28,[95700867]=4.91328,[95700868]=36.4792,[95700869]=11.4974,[95700888]=28.4731,[95700912]=7.05859,[95700913]=7.29784,[95700936]=45.6101,[95718144]=19.0545,[95718148]=52.9578,[95718149]=16.575,[95718168]=-5.60526,[95718194]=42.6709,[95719296]=86.7754,[95719298]=41.6725,[95719347]=-1.32159,[95719371]=102.952,[95722392]=10.7,[95722752]=122.768,[95722753]=68.4794,[95722755]=28.877,[95722756]=22.7963,[95722757]=0.0814057,[95722777]=-4.00723,[95722778]=42.0646,[95722779]=17.5782,[95722781]=15.0482,[95722800]=-0.752789,[95722801]=146.343,[95722804]=30.7694,[95722805]=26.2647,[95722826]=46.2312,[95722827]=3.43394,[95723140]=-0.369175,[95723904]=14.0678,[95723905]=68.2711,[95723906]=26.8236,[95723907]=30.7315,[95723908]=14.8059,[95723909]=84.6158,[95723928]=48.1581,[95723933]=146.901,[95723952]=54.4429,[95723953]=-72.6079,[95723954]=-23.6986,[95723956]=-32.6995,[95723957]=24.5571,[95723978]=-42.6011,[95723979]=55.9683,[95723980]=11.7292,[95726640]=0.482653,[95727027]=-5.97263,[95727360]=8.17161,[95727361]=2.90177,[95727362]=-11.6919,[95727363]=6.82247,[95727364]=19.3212,[95727365]=10.0941,[95727385]=12.9451,[95727409]=31.6963,[95727410]=-15.9735,[95727411]=-34.403,[95727412]=-20.7898,[95727413]=-8.0112,[95727434]=-21.701,[95727435]=2.16585,[95727436]=13.4635,[95728512]=-3.55284,[95728513]=-16.9046,[95728514]=-39.355,[95728515]=14.1476,[95728516]=2.95103,[95728517]=-12.7048,[95728536]=-6.02203,[95728541]=-3.8395,[95728560]=12.5719,[95728561]=11.0084,[95728563]=-10.4345,[95728565]=2.92322,[95728586]=11.5041,[95728587]=41.5169,[95728588]=-8.95221,[95745792]=64.1916,[95746632]=3.26493,[95746946]=-6.0763,[95746947]=0.268326,[95746949]=10.1313,[95746992]=16.2405,[95750400]=61.6417,[95750401]=38.8199,[95750403]=7.91802,[95750424]=25.8485,[95750426]=1.4117,[95750448]=110.159,[95750472]=71.6622,[95751555]=4.83839,[95751556]=2.97693,[95751557]=60.6414,[95751600]=69.7224,[95751601]=0.816818,[95751604]=1.54221,[95751626]=4.9374,[95751627]=8.99947,[95754240]=4.2389,[95755008]=12.5613,[95755011]=11.8394,[95755013]=35.0361,[95755056]=51.2988,[95755084]=1.16496,[95755085]=41.074,[95756160]=47.6491,[95756164]=1.19102,[95756184]=94.0852,[95756187]=1.41881,[95756208]=21.1944,[95756209]=15.9589,[95756211]=1.19134,[95756232]=105.325,[95756233]=8.46965,[95772672]=-44.2528,[95772674]=-0.987384,[95772723]=-106.612,[95772725]=-81.1058,[95772746]=1.14284,[95772747]=-14.1371,[95773060]=11.4417,[95773107]=-0.712484,[95773444]=-4.70287,[95774208]=-2.02757,[95774210]=19.6726,[95774211]=0.600078,[95774259]=-0.0365897,[95774283]=-12.8144,[95774594]=7.85101,[95774595]=12.7106,[95774666]=-112.588,[95774667]=-48.1388,[95777280]=62.0852,[95777281]=25.3343,[95777282]=-35.473,[95777284]=10.2984,[95777328]=5.5968,[95777354]=0.18538,[95777355]=22.5098,[95777664]=4.13571,[95777666]=4.36352,[95777668]=3.82649,[95777669]=31.3619,[95777688]=35.1564,[95777712]=16.6219,[95777714]=3.269,[95777740]=45.7045,[95778048]=35.8463,[95778049]=27.3819,[95778072]=1.0383,[95778099]=17.891,[95778123]=17.7638,[95778432]=15.7982,[95778434]=-24.1466,[95778436]=-6.22853,[95778507]=23.5845,[95778816]=14.6427,[95778817]=-0.893434,[95778818]=11.2493,[95778819]=3.52802,[95778821]=21.6883,[95778841]=-12.6564,[95778866]=-12.5789,[95778867]=11.1709,[95778891]=19.2066,[95779200]=9.67678,[95779202]=6.79357,[95779203]=2.22833,[95779204]=37.5006,[95779248]=2.18793,[95779250]=8.80225,[95779251]=21.9748,[95779253]=3.26174,[95781888]=-9.60456,[95781889]=7.04338,[95781890]=-4.93342,[95781891]=-20.6616,[95781892]=28.8742,[95781893]=5.96101,[95781912]=1.81224,[95781936]=-35.9375,[95781937]=0.794974,[95781939]=-1.98852,[95781962]=-103.466,[95781963]=-12.4828,[95781964]=-27.4713,[95782272]=-5.38463,[95782273]=3.75865,[95782274]=-43.46,[95782275]=-4.17571,[95782276]=1.58424,[95782277]=11.6977,[95782296]=-8.58323,[95782297]=2.3865,[95782320]=4.80808,[95782321]=0.115727,[95782322]=9.72409,[95782346]=-7.75705,[95782347]=14.0544,[95782348]=-1.71865,[95782656]=2.1123,[95782657]=-8.44814,[95782658]=-10.069,[95782659]=4.19852,[95782660]=5.44169,[95782661]=55.4662,[95782704]=-2.14806,[95782705]=-18.1699,[95782706]=1.0924,[95782707]=-0.296483,[95782708]=-17.4392,[95782709]=-20.4333,[95782730]=-11.1316,[95782731]=-5.30708,[95782732]=-35.9555,[95783040]=-12.6646,[95783041]=-0.791496,[95783042]=-57.5993,[95783043]=-5.79815,[95783045]=-1.57127,[95783090]=0.104565,[95783091]=5.63719,[95783114]=-11.2348,[95783424]=14.8922,[95783425]=-1.1248,[95783426]=10.0129,[95783427]=-43.9283,[95783428]=1.87252,[95783429]=-22.8348,[95783449]=27.4689,[95783472]=2.27315,[95783473]=1.64275,[95783475]=7.5908,[95783476]=2.94114,[95783498]=1.80388,[95783499]=1.00424,[95783500]=-0.768243,[95783808]=-6.22953,[95783809]=-15.2498,[95783810]=-15.096,[95783811]=11.1523,[95783812]=0.790421,[95783813]=-18.1166,[95783859]=-9.75304,[95783883]=3.05628,[95801856]=16.4733,[95804929]=-7.37528,[95804932]=-15.5849,[95804933]=4.26848,[95804952]=-0.0730972,[95804976]=-32.9315,[95805312]=7.82048,[95805696]=63.3266,[95805698]=24.1983,[95805701]=17.9656,[95806082]=22.6478,[95806464]=-37.1396,[95806467]=0.956784,[95806848]=24.0184,[95806850]=-87.5414,[95806853]=-17.3391,[95809536]=2.53392,[95809537]=7.69658,[95809539]=-8.6499,[95809541]=5.10044,[95809561]=3.64326,[95809586]=0.819142,[95809608]=0.834808,[95809610]=-27.475,[95809920]=-17.4304,[95809921]=7.8876,[95809923]=-8.70439,[95809925]=-2.62458,[95809992]=-26.369,[95810304]=9.88153,[95810305]=28.8843,[95810306]=2.93733,[95810307]=1.66368,[95810308]=1.50181,[95810352]=24.126,[95810688]=3.30119,[95810689]=1.03986,[95810690]=1.33066,[95810692]=-0.329321,[95810693]=1.30623,[95811072]=9.27776,[95811073]=1.30026,[95811076]=0.662581,[95811077]=1.64529,[95811096]=2.54345,[95811456]=26.7315,[95811457]=10.2157,[95811459]=4.98855,[95811480]=-5.23049,[95811481]=-0.946922,[95883672]=93.4302,[95883701]=-83.3518,[95884032]=61.7837,[95884080]=0.170518,[95885188]=3.49153,[95887874]=1.60003,[95887875]=15.205,[95888258]=21.5361,[95888640]=65.7748,[95888643]=3.74095,[95888669]=23.8014,[95888689]=24.8486,[95888691]=-12.1476,[95889408]=29.4625,[95889459]=28.9865,[95889460]=17.5823,[95889793]=6.48705,[95889796]=38.5592,[95889840]=-54.9385,[95889841]=2.35611,[95892482]=2.15764,[95892529]=-27.1604,[95892532]=-8.05661,[95892864]=-39.6976,[95892867]=15.6682,[95892869]=-27.9211,[95892915]=0.815826,[95893248]=-8.54503,[95893249]=0.131046,[95893250]=-2.48117,[95893251]=0.693655,[95893296]=-24.8079,[95893299]=-73.8409,[95893300]=-23.2874,[95893322]=5.79943,[95893324]=29.4009,[95894016]=0.424363,[95894019]=2.42241,[95894068]=3.77438,[95894403]=28.4391,[95894425]=0.281119,[95894429]=6.57497,[95894448]=20.1181,[95894451]=-56.1606,[95894475]=3.25887,[95939332]=6.74876,[95939402]=-47.5912,[95940480]=10.9196,[95940528]=19.9804,[95940530]=12.3779,[95943937]=93.2936,[95943984]=40.9313,[95943985]=29.1836,[95943986]=21.9867,[95943987]=22.0787,[95943989]=38.8418,[95944011]=65.9653,[95945090]=29.5916,[95945092]=-6.9355,[95945093]=30.2789,[95945136]=-51.0428,[95945137]=52.4912,[95945139]=-50.7886,[95945140]=-89.3486,[95945163]=7.62482,[95948544]=12.6561,[95948545]=7.0309,[95948546]=5.26749,[95948547]=-12.6908,[95948548]=5.71985,[95948592]=-56.2963,[95948593]=-36.9081,[95948594]=-64.6054,[95948595]=-73.4187,[95948596]=-93.8042,[95948597]=-43.1673,[95948618]=-7.82213,[95948619]=-22.9434,[95948620]=4.18128,[95949696]=4.93817,[95949744]=-41.4863,[95949746]=-76.978,[95949747]=-35.028,[95949748]=-8.72221,[95949749]=0.743175,[95949770]=-37.5677,[95949771]=-38.9617,[95949772]=-23.6389,[95994240]=-35.5394,[95994291]=82.0971,[95994624]=-4.21666,[95994628]=-4.81991,[95994648]=21.9522,[95994699]=21.9012,[95994700]=21.3678,[95995008]=0.427241,[95995781]=112.39,[95995803]=96.501,[95995824]=-519.559,[95995826]=-2.31378,[95995827]=28.468,[95995851]=21.4803,[95998466]=14.2848,[95998468]=19.0098,[95998488]=16.1998,[95998848]=89.1946,[95998852]=4.89935,[95998872]=50.1724,[95998873]=27.9347,[95998896]=8.25942,[95998922]=59.4956,[95999232]=42.5255,[95999234]=6.02465,[95999235]=-5.46492,[95999236]=62.6823,[95999237]=22.7388,[95999256]=40.2261,[95999257]=25.4949,[95999260]=35.6345,[95999280]=54.1925,[95999282]=-5.24167,[95999284]=6.05803,[95999285]=30.7584,[95999306]=53.6568,[95999308]=31.2522,[95999616]=50.0476,[96000003]=-35.3273,[96000004]=-6.04892,[96000005]=-25.2715,[96000024]=7.88859,[96000049]=1.55593,[96000050]=-19.4648,[96000076]=14.3235,[96000384]=28.8404,[96000386]=24.8371,[96000387]=43.1285,[96000388]=19.265,[96000389]=-14.2052,[96000408]=37.2009,[96000409]=47.4473,[96000411]=60.7896,[96000413]=1.26336,[96000432]=8.97147,[96000433]=58.7419,[96000436]=6.99378,[96000437]=25.8908,[96000459]=35.3417,[96000460]=21.6905,[96003072]=6.0503,[96003073]=56.0519,[96003077]=-14.5571,[96003096]=18.1863,[96003120]=-10.5608,[96003123]=14.9019,[96003146]=-2.43833,[96003147]=0.00974373,[96003148]=-3.87577,[96003456]=-1.56961,[96003457]=-14.197,[96003458]=-6.38505,[96003459]=-62.0766,[96003460]=2.43419,[96003480]=-14.9642,[96003481]=-23.4772,[96003482]=0.360235,[96003483]=2.7316,[96003504]=6.47995,[96003505]=-44.8794,[96003506]=-0.798756,[96003507]=-15.1301,[96003508]=-11.2851,[96003531]=44.1932,[96003532]=0.558477,[96003840]=27.995,[96003841]=-0.329856,[96003842]=-7.07574,[96003843]=5.2341,[96003844]=-12.8625,[96003845]=21.2525,[96003864]=29.5701,[96003865]=8.67687,[96003866]=-30.3082,[96003868]=7.08648,[96003869]=-34.5146,[96003888]=5.6033,[96003889]=-23.6048,[96003890]=-5.68374,[96003891]=-3.6555,[96003892]=0.630077,[96003893]=3.50275,[96003914]=-25.5819,[96003915]=-1.49635,[96003916]=1.61799,[96004224]=-3.33544,[96004225]=4.05862,[96004275]=9.93198,[96004608]=27.8158,[96004610]=48.9237,[96004611]=-8.1632,[96004613]=3.34378,[96004632]=51.8723,[96004656]=1.27049,[96004658]=-26.4619,[96004660]=-0.185911,[96004682]=1.51766,[96004684]=1.01796,[96004992]=36.1732,[96004993]=-9.72305,[96004994]=0.232338,[96004995]=18.9801,[96004996]=-2.32104,[96004997]=9.4221,[96005017]=-11.1216,[96005019]=21.827,[96005021]=24.6712,[96005040]=-8.19103,[96005041]=-22.0041,[96005042]=-0.171423,[96005043]=26.5538,[96005044]=-7.36816,[96005066]=2.7973,[96005067]=38.0237,[96005068]=-6.6499,[96021509]=-2.05826,[96022296]=54.7154,[96022297]=-99.2164,[96023040]=9.25011,[96023424]=3.70482,[96023427]=7.19605,[96023453]=3.02747,[96023496]=5.58732,[96026496]=20.48,[96026880]=17.6636,[96026928]=95.5112,[96026929]=18.2815,[96027268]=8.98485,[96027648]=0.201413,[96027651]=19.958,[96027672]=9.33097,[96028032]=63.8758,[96028056]=9.59776,[96028106]=8.6611,[96028107]=12.4269,[96031104]=4.22408,[96031106]=3.76928,[96031488]=13.8255,[96031489]=-2.93988,[96031490]=-26.2207,[96031493]=5.55575,[96031512]=80.4781,[96031536]=-8.96386,[96031538]=-20.7162,[96031539]=9.02593,[96031540]=17.1029,[96031560]=-7.36736,[96031561]=2.13196,[96031564]=-1.19844,[96031898]=15.9275,[96032640]=10.3133,[96032641]=-1.02845,[96032643]=1.95799,[96032645]=4.23564,[96032692]=5.57125,[96032715]=31.3327,[96049920]=8.16335,[96049944]=72.1712,[96049973]=6.91496,[96049995]=-11.1415,[96051072]=50.6106,[96051075]=-66.9111,[96051076]=-22.809,[96051077]=9.34968,[96054529]=27.7879,[96054530]=-13.1536,[96054532]=10.4429,[96054533]=65.7339,[96054553]=92.3719,[96054577]=72.0586,[96054603]=67.1844,[96055680]=57.1821,[96055681]=90.406,[96055682]=7.60159,[96055683]=58.1102,[96055684]=13.909,[96055685]=62.3181,[96055708]=8.13909,[96055732]=22.4538,[96055754]=26.134,[96055755]=20.0432,[96055756]=12.0965,[96058752]=-4.08217,[96059136]=5.33105,[96059137]=2.15582,[96059138]=0.276486,[96059139]=2.58548,[96059140]=-12.7601,[96059141]=-6.28446,[96059161]=8.42263,[96059162]=4.81522,[96059163]=-9.31035,[96059164]=3.12612,[96059165]=1.91231,[96059184]=4.15617,[96059185]=0.140974,[96059186]=-103.594,[96059187]=10.1929,[96059188]=17.1521,[96059189]=1.03311,[96059210]=-2.25603,[96059211]=1.2516,[96059212]=17.2798,[96060288]=35.6923,[96060289]=4.81932,[96060290]=2.08524,[96060291]=-6.79514,[96060292]=-25.7805,[96060293]=-6.10185,[96060313]=0.722424,[96060315]=-3.11601,[96060316]=-6.44885,[96060317]=-6.93879,[96060336]=-11.0183,[96060337]=6.81426,[96060338]=-9.84922,[96060340]=1.26669,[96060341]=-26.6163,[96060362]=-8.63678,[96060363]=16.2677,[96060364]=-73.8661,[96077572]=-2.64966,[96077616]=67.8662,[96078720]=73.1521,[96078722]=0.737245,[96078768]=60.7401,[96078794]=39.2181,[96078795]=2.33391,[96082181]=131.782,[96082248]=116.259,[96083328]=72.1724,[96083329]=25.6811,[96083330]=1.94372,[96083379]=5.70937,[96083400]=15.0451,[96083402]=12.7506,[96083405]=7.34145,[96086784]=20.0648,[96086785]=32.8479,[96086786]=10.6007,[96086787]=3.04537,[96086788]=-5.12028,[96086789]=0.859533,[96086808]=38.3067,[96086832]=-20.9801,[96086833]=29.3114,[96086861]=50.7949,[96087937]=29.6498,[96087940]=1.87391,[96087941]=6.07067,[96087960]=21.011,[96087984]=34.7514,[96087986]=-24.7302,[96087987]=1.65777,[96088012]=12.592,[96088013]=40.3568,[96104448]=7.89766,[96104452]=-19.2079,[96104522]=-26.8525,[96104836]=28.3889,[96105218]=11.1831,[96105600]=10.4712,[96105648]=0.0226037,[96105651]=-61.7212,[96105675]=-2.28447,[96105984]=-35.7919,[96105986]=-2.69737,[96106059]=-46.9883,[96106368]=1.36053,[96106371]=-36.6818,[96106373]=1.71843,[96106442]=-87.4788,[96109057]=-14.1653,[96109058]=-87.3404,[96109059]=14.0679,[96109060]=-104.363,[96109061]=-30.2546,[96109130]=-6.73974,[96109131]=9.80772,[96109132]=15.8411,[96109440]=1.86208,[96109441]=33.1975,[96109443]=1.76797,[96109464]=41.2781,[96109465]=4.89227,[96109488]=-0.814002,[96109489]=1.07717,[96109490]=-9.4214,[96109492]=-2.68085,[96109514]=-61.1009,[96109515]=-33.5955,[96109516]=13.7814,[96109825]=46.7964,[96109827]=9.0689,[96109898]=5.34436,[96110210]=-43.8903,[96110212]=20.5692,[96110213]=8.76745,[96110259]=-13.5208,[96110594]=30.0505,[96110596]=-16.0316,[96110597]=-10.6211,[96110667]=1.15503,[96110976]=28.3502,[96110977]=13.4171,[96110978]=13.6626,[96110979]=0.474632,[96110980]=7.49356,[96110981]=20.9497,[96111000]=2.05443,[96111024]=-0.997047,[96111027]=-1.47516,[96111050]=3.8334,[96111051]=2.78863,[96111052]=1.61728,[96113664]=-1.53311,[96113665]=-60.5219,[96113666]=-17.6236,[96113667]=-31.9848,[96113668]=-33.0751,[96113669]=-51.898,[96113688]=-28.1495,[96113689]=-3.86698,[96113713]=2.53212,[96113715]=0.129346,[96113717]=2.0017,[96113738]=-2.59132,[96113739]=-56.018,[96113740]=24.9361,[96114048]=-1.07471,[96114049]=-16.4215,[96114050]=-3.97706,[96114051]=-6.62695,[96114052]=-1.83752,[96114053]=-14.6826,[96114072]=0.917402,[96114096]=-3.88066,[96114098]=19.9282,[96114101]=2.08925,[96114122]=-92.6694,[96114123]=-28.4808,[96114124]=-11.8489,[96114432]=-30.9886,[96114433]=2.51127,[96114434]=-25.9552,[96114435]=17.0247,[96114436]=16.4395,[96114437]=38.3118,[96114456]=10.3023,[96114480]=-2.57499,[96114483]=7.08266,[96114484]=2.81426,[96114485]=-1.91436,[96114506]=-79.9801,[96114507]=-1.33324,[96114508]=1.44629,[96114816]=-8.04024,[96114817]=8.85507,[96114820]=3.57113,[96114840]=1.05449,[96114864]=1.75651,[96114867]=4.31897,[96114891]=4.10643,[96115200]=-24.3813,[96115203]=3.08052,[96115204]=13.9482,[96115205]=0.415047,[96115225]=1.90833,[96115251]=7.55949,[96115274]=22.302,[96115275]=-24.2007,[96115584]=14.4055,[96115585]=8.47917,[96115586]=-9.70032,[96115587]=6.78097,[96115588]=3.06056,[96115589]=7.06382,[96115632]=1.94091,[96115635]=4.53694,[96115659]=-16.8224,[96132096]=-3.50963,[96132099]=-6.01087,[96132100]=-7.55859,[96132101]=-6.50352,[96133637]=13.2632,[96136706]=4.45522,[96136707]=2.06976,[96136709]=-26.4258,[96136776]=0.424233,[96136781]=0.591295,[96137088]=84.4018,[96137091]=4.96471,[96137160]=84.5765,[96137473]=22.8023,[96137475]=4.22875,[96137476]=18.0855,[96137500]=23.8526,[96137856]=6.83131,[96138240]=-4.02245,[96138241]=2.47731,[96138242]=-4.05354,[96138624]=-11.4911,[96138625]=-7.98032,[96138627]=-3.12891,[96138628]=7.95249,[96138676]=15.5857,[96141312]=-24.1963,[96141314]=3.63773,[96141315]=-3.89529,[96141317]=-3.07642,[96141336]=3.10311,[96141360]=4.12458,[96141384]=-2.36215,[96141696]=-18.0866,[96141697]=-21.3088,[96141698]=-45.3514,[96141699]=-1.41408,[96141700]=-4.77383,[96141701]=-3.87,[96141745]=9.42211,[96142081]=18.043,[96142082]=-6.61951,[96142128]=26.7402,[96142465]=-6.09112,[96142467]=-0.492344,[96142848]=4.05048,[96142850]=-5.44511,[96142852]=1.9486,[96142853]=10.6013,[96142872]=43.1787,[96142896]=5.89526,[96143237]=15.5025,[96215088]=-58.1007,[96215857]=9.6723,[96220467]=61.4111,[96220851]=-13.2038,[96221187]=21.8273,[96221572]=98.7483,[96221619]=-14.577,[96221621]=-13.3699,[96224256]=4.33655,[96224307]=-15.0676,[96224641]=13.6413,[96224690]=-25.8924,[96225024]=-0.593771,[96225026]=2.73457,[96225027]=5.30181,[96225029]=-11.3889,[96225072]=-7.33896,[96225075]=1.2154,[96225459]=2.0422,[96225792]=-66.7532,[96225793]=29.0203,[96226176]=32.501,[96226178]=2.08659,[96226228]=-21.822,[96271104]=24.5983,[96271106]=22.673,[96271109]=8.07297,[96271154]=-109.149,[96271155]=-76.3216,[96271157]=-73.5254,[96272256]=7.36588,[96272257]=-2.48428,[96272258]=-16.3706,[96272261]=3.58951,[96275713]=83.9895,[96275717]=66.4665,[96275760]=-36.8502,[96275761]=-2.00492,[96275763]=-196.691,[96275786]=-50.9867,[96276865]=52.4571,[96276866]=51.2912,[96276867]=33.369,[96276868]=-22.8406,[96276869]=1.15787,[96276912]=16.6852,[96276915]=-10.5033,[96276916]=-36.6017,[96276917]=21.4077,[96280320]=17.5426,[96280322]=-46.7248,[96280323]=12.3349,[96280324]=9.58691,[96280325]=-13.6575,[96280368]=-95.7836,[96280370]=-31.3253,[96280371]=-8.80892,[96280372]=-31.3258,[96281473]=13.6212,[96281474]=-5.363,[96281476]=1.53962,[96281520]=-8.53244,[96281521]=-38.1059,[96281522]=-49.1916,[96281523]=-40.3608,[96281524]=-19.5537,[96281525]=-25.9071,[96281546]=-44.947,[96281547]=-93.3258,[96325656]=4.86675,[96326018]=7.12225,[96326019]=-50.5457,[96326091]=13.0325,[96326400]=-83.0494,[96326401]=-81.6632,[96326451]=-36.2637,[96326475]=12.0139,[96327168]=21.4606,[96327221]=-66.5082,[96327243]=26.2678,[96327556]=-7.59714,[96327557]=-69.7898,[96327603]=-1.50269,[96330241]=-6.50421,[96330264]=-39.613,[96330625]=19.8168,[96330627]=2.08999,[96330629]=18.65,[96330675]=46.6049,[96330699]=1.9321,[96331010]=4.4355,[96331012]=42.7646,[96331013]=41.6189,[96331058]=11.4125,[96331059]=106.927,[96331061]=4.97039,[96331082]=0.607771,[96331083]=4.08299,[96331392]=-112.483,[96331393]=46.2662,[96331440]=-23.2967,[96331776]=25.5008,[96331777]=-7.8897,[96331779]=25.6754,[96332161]=47.4683,[96332163]=44.0769,[96332164]=16.1256,[96332165]=-21.158,[96332211]=2.58091,[96332235]=25.8096,[96334848]=17.2588,[96334849]=3.62264,[96334850]=10.1857,[96334852]=1.21972,[96334874]=-37.4397,[96334896]=-12.2969,[96334899]=-18.237,[96334923]=7.80898,[96335232]=4.17994,[96335233]=-3.85029,[96335234]=-9.0901,[96335235]=32.3958,[96335237]=10.0974,[96335256]=4.67953,[96335283]=-8.39408,[96335306]=-34.6792,[96335307]=18.6805,[96335308]=-6.795,[96335616]=23.9981,[96335617]=-11.8198,[96335619]=-3.29444,[96335620]=-21.0598,[96335621]=5.00214,[96335664]=-0.509945,[96335665]=3.39779,[96336000]=30.2421,[96336051]=3.13306,[96336384]=7.77713,[96336385]=-23.7311,[96336386]=-30.0843,[96336387]=20.1991,[96336388]=3.35568,[96336389]=-47.2816,[96336434]=-31.7322,[96336435]=4.26338,[96336458]=-3.90412,[96336460]=0.826625,[96336769]=-10.7315,[96336770]=-6.44413,[96336771]=9.26863,[96336772]=19.471,[96336773]=10.5873,[96336816]=5.87603,[96336818]=-53.4878,[96336821]=-28.4657,[96336842]=-24.7606,[96336843]=-49.7163,[96336844]=3.84908,[96355224]=-2.46595,[96358344]=138.634,[96358660]=17.5386,[96359040]=10.5714,[96359424]=17.2637,[96359808]=17.2469,[96359810]=17.4348,[96359813]=40.692,[96359832]=15.6973,[96362496]=4.67844,[96362498]=4.66637,[96362880]=30.2035,[96362882]=1.77351,[96362885]=2.30582,[96363267]=35.7572,[96363268]=5.1285,[96363312]=12.4477,[96364034]=-0.245129,[96364416]=22.0785,[96364418]=2.47286,[96364420]=7.66084,[96364421]=3.67048,[96381699]=8.30991,[96381701]=74.6642,[96382848]=-17.9784,[96382849]=-10.8236,[96382850]=9.62515,[96382851]=23.1332,[96382853]=-14.666,[96382898]=-54.3598,[96382899]=40.4251,[96385920]=56.6627,[96386304]=72.5234,[96386305]=98.5814,[96386306]=-53.4884,[96386307]=94.6369,[96386308]=10.083,[96386309]=53.0012,[96386355]=75.5444,[96387456]=70.6568,[96387457]=90.0056,[96387458]=-41.4847,[96387459]=49.2288,[96387460]=21.5072,[96387461]=88.0214,[96387506]=-32.7972,[96387507]=13.5134,[96387509]=0.584059,[96390912]=9.23329,[96390913]=20.9358,[96390914]=-6.12055,[96390915]=29.6295,[96390916]=-0.355836,[96390917]=17.5357,[96390936]=-0.66852,[96390938]=-16.0061,[96390960]=-63.9272,[96390961]=36.6993,[96390962]=-35.3747,[96390963]=6.69671,[96390987]=-5.21956,[96390988]=-16.9252,[96392064]=17.8615,[96392065]=8.0221,[96392066]=-8.02523,[96392067]=0.236628,[96392068]=11.3881,[96392069]=-8.51786,[96392112]=-45.7431,[96392115]=3.60129,[96392117]=22.8999,[96392138]=-4.0268,[96392140]=3.26866,[96409344]=26.901,[96410496]=-28.0407,[96410573]=-3.1861,[96413952]=78.6859,[96413954]=12.0505,[96413956]=23.7482,[96413957]=-12.6417,[96415104]=7.10524,[96415105]=64.1448,[96415106]=14.1316,[96415107]=54.1229,[96415108]=11.7568,[96418560]=0.399941,[96418561]=28.1215,[96418565]=8.07781,[96419713]=31.2925,[96419715]=28.6833,[96419716]=-1.73565,[96436248]=3.76328,[96436272]=-0.831191,[96436995]=-21.0243,[96436996]=-63.2139,[96437067]=80.2045,[96437760]=-27.2826,[96437761]=14.9204,[96438144]=-86.4584,[96438145]=7.09688,[96440834]=39.3303,[96440835]=21.4924,[96440836]=-18.3427,[96440856]=-30.1504,[96441220]=10.493,[96441221]=37.1159,[96441291]=38.3391,[96441600]=35.9618,[96441601]=67.9572,[96441602]=-7.37047,[96441651]=24.4485,[96441676]=11.8192,[96441986]=47.8064,[96441988]=-51.7254,[96442035]=-32.4307,[96442368]=-43.6734,[96442369]=-38.9001,[96442370]=-58.6887,[96442373]=27.0726,[96442753]=-14.8109,[96442756]=14.9391,[96442757]=-12.6947,[96442803]=2.81407,[96445440]=-20.0125,[96445441]=1.22325,[96445443]=-7.12971,[96445444]=5.43155,[96445445]=25.8788,[96445464]=5.70102,[96445488]=-11.5045,[96445515]=-42.323,[96445824]=16.1521,[96445825]=-10.3123,[96445826]=-2.08478,[96445828]=-10.0003,[96445829]=1.62028,[96445848]=-3.8968,[96445872]=-101.28,[96445873]=-2.2124,[96445875]=4.74417,[96445898]=1.17593,[96445899]=0.907088,[96445900]=-31.204,[96446208]=12.6351,[96446209]=2.21097,[96446210]=-22.2084,[96446211]=-5.74746,[96446212]=2.05895,[96446213]=-39.8113,[96446256]=-45.0471,[96446257]=-5.04309,[96446258]=-79.4581,[96446259]=-2.92844,[96446260]=13.1503,[96446261]=2.36079,[96446282]=-42.9231,[96446592]=14.6633,[96446593]=18.7879,[96446595]=-1.75561,[96446596]=12.0104,[96446616]=1.3924,[96446645]=5.1481,[96446667]=13.6879,[96446668]=-0.314508,[96446976]=-6.09181,[96446977]=-11.126,[96446978]=-6.11635,[96446979]=-21.0176,[96446980]=-0.202469,[96447000]=1.44054,[96447024]=3.39267,[96447029]=-10.1218,[96447051]=0.721911,[96447052]=2.73063,[96447362]=-36.0891,[96447363]=-2.61038,[96447364]=12.8009,[96447365]=-10.2867,[96447384]=2.55913,[96447410]=1.14459,[96447411]=-13.2113,[96447435]=0.559431,[96463874]=-1.18427,[96465409]=10.3402,[96468482]=36.6053,[96468485]=17.5343,[96468867]=13.7309,[96470400]=61.9928,[96473088]=2.85369,[96473089]=-1.05749,[96473090]=-47.6152,[96473091]=2.67628,[96473475]=7.0019,[96473476]=-7.46494,[96473520]=15.8647,[96473856]=-25.2582,[96473857]=17.8608,[96473860]=-23.461,[96474240]=-6.56229,[96474241]=3.58891,[96474242]=-13.8711,[96474244]=-0.192957,[96474245]=-15.4139,[96474624]=14.7668,[96475008]=5.96902,[96475009]=4.74693,[96475013]=6.59785,[96475081]=24.2495,[96547204]=6.96899,[96547584]=0.330768,[96547659]=80.2581,[96548787]=-63.4436,[96548788]=-15.9954,[96551426]=9.27172,[96551808]=66.5331,[96552960]=4.83634,[96552965]=-14.2357,[96552984]=31.2063,[96553346]=-29.8112,[96556416]=-18.0934,[96556464]=-99.8209,[96556467]=-86.2872,[96556800]=-3.79664,[96556805]=2.08122,[96556848]=-1.14134,[96557235]=2.15151,[96557568]=0.62387,[96557619]=1.64154,[96557952]=20.0119,[96557955]=8.31564,[96558000]=1.69398,[96558003]=-6.48492,[96558004]=1.77462,[96558026]=11.1068,[96602880]=25.6798,[96604032]=22.9408,[96604082]=2.32924,[96604083]=-12.2528,[96607491]=11.8822,[96607493]=75.9651,[96607536]=67.5747,[96607563]=43.4468,[96608642]=6.28155,[96608645]=20.4535,[96608693]=54.8238,[96612099]=-19.0388,[96612120]=20.3689,[96612144]=5.75823,[96612145]=5.97308,[96612149]=11.3369,[96612171]=14.023,[96613248]=26.9237,[96613249]=-1.78484,[96613250]=0.55307,[96613251]=20.2594,[96613252]=15.6937,[96613296]=-35.1651,[96613298]=-29.4846,[96613299]=-26.8965,[96613300]=-2.22719,[96613301]=12.5036,[96658180]=18.706,[96659328]=28.2484,[96659329]=4.08438,[96659352]=3.01242,[96662017]=15.9038,[96662019]=7.59339,[96662400]=83.5908,[96662401]=22.5583,[96662402]=2.91746,[96662403]=65.5752,[96662451]=13.632,[96662784]=5.56489,[96662785]=58.942,[96662786]=6.04283,[96662788]=-11.6537,[96662835]=44.888,[96662859]=10.781,[96663552]=16.4554,[96663554]=-18.2639,[96663557]=36.8319,[96663577]=-24.9311,[96663605]=17.7597,[96663936]=33.3343,[96663937]=87.2361,[96663938]=28.6497,[96663939]=59.3269,[96663941]=37.9178,[96663986]=-17.6059,[96663987]=43.1293,[96664011]=-18.3049,[96666625]=35.6663,[96666648]=4.46214,[96666672]=-3.85134,[96666675]=-1.52115,[96666698]=17.3827,[96666699]=4.77919,[96666700]=4.89258,[96667008]=14.4939,[96667010]=-0.0614867,[96667012]=1.69169,[96667032]=-2.11304,[96667056]=-4.78301,[96667057]=6.21477,[96667059]=-1.23685,[96667082]=0.17408,[96667392]=-6.10229,[96667393]=-3.10656,[96667394]=1.57178,[96667395]=-7.73478,[96667396]=-11.1057,[96667397]=23.1931,[96667416]=17.4254,[96667440]=-15.4082,[96667442]=-16.1314,[96667443]=-31.5498,[96667444]=2.77104,[96667466]=-16.5184,[96667467]=-6.02853,[96667777]=7.59411,[96667827]=0.983582,[96668160]=10.7315,[96668161]=1.22535,[96668162]=2.86569,[96668164]=-3.83502,[96668211]=22.6171,[96668234]=5.97621,[96668544]=-3.76695,[96668545]=-9.00048,[96668546]=-61.5077,[96668548]=29.7164,[96668549]=-4.17995,[96668592]=19.3724,[96668594]=-33.5553,[96668595]=-33.217,[96668619]=-5.85986,[96668620]=4.47442,[96685826]=-27.8571,[96686978]=17.8886,[96690048]=134.519,[96690432]=77.5057,[96690437]=18.9246,[96691587]=14.8282,[96694272]=3.82064,[96694273]=2.53298,[96694656]=-3.13916,[96694704]=35.7791,[96695040]=29.7653,[96695041]=5.97067,[96695045]=-0.18554,[96695089]=5.1406,[96695112]=16.9425,[96696193]=-0.396311,[96696240]=25.2004,[96696264]=-13.6063,[96713473]=-14.4388,[96713475]=34.6496,[96713477]=109.31,[96714624]=50.7089,[96714625]=18.7335,[96714626]=-10.4109,[96714627]=7.92222,[96714628]=-31.3734,[96714629]=75.1261,[96714675]=48.9138,[96714676]=0.37937,[96717701]=23.8386,[96718080]=39.3128,[96718081]=88.8787,[96718082]=35.7792,[96718083]=48.5472,[96718084]=-0.613529,[96718085]=67.2016,[96718128]=-13.743,[96718131]=5.71435,[96718467]=-0.305366,[96719232]=20.8288,[96719233]=42.6809,[96719234]=-33.5054,[96719235]=53.8756,[96719236]=-3.84605,[96719237]=51.653,[96719280]=7.18352,[96719283]=-14.7833,[96719284]=13.1272,[96719285]=23.0571,[96719307]=107.594,[96722688]=8.77986,[96722689]=8.12086,[96722690]=26.9907,[96722691]=-1.16363,[96722692]=11.6761,[96722693]=19.681,[96722712]=40.1603,[96722736]=-92.2007,[96722737]=-64.275,[96722738]=-89.9035,[96722739]=-2.35781,[96722740]=-1.28305,[96722741]=2.31914,[96722763]=36.2153,[96723840]=21.2667,[96723841]=4.73043,[96723842]=14.9664,[96723843]=13.7534,[96723844]=1.01235,[96723845]=25.303,[96723864]=-4.30846,[96723888]=-1.28423,[96723889]=-34.4584,[96723890]=-65.6556,[96723891]=-4.80619,[96723892]=-19.0557,[96723893]=-13.2289,[96723915]=14.1477,[96741121]=-14.5833,[96741122]=22.1058,[96741123]=-21.2522,[96742272]=25.1563,[96742273]=13.7573,[96742274]=5.18399,[96742275]=61.8384,[96745733]=64.8694,[96746880]=11.1995,[96746881]=19.1736,[96746883]=55.1064,[96746885]=19.1734,[96746953]=45.4023,[96750336]=7.36041,[96750337]=-6.01055,[96750339]=21.1779,[96750341]=27.5054,[96751488]=13.6653,[96751489]=-37.3526,[96751490]=11.0482,[96751491]=22.4451,[96751492]=1.38386,[96751536]=7.59899,[96751562]=-1.20407,[96768003]=4.33394,[96768005]=2.9572,[96768384]=-4.63189,[96768768]=8.72573,[96769536]=6.64774,[96769922]=-124.222,[96769923]=-2.1082,[96769995]=-0.244551,[96772610]=-24.2272,[96772611]=3.50787,[96772612]=-62.0428,[96772613]=-0.965503,[96772993]=45.2219,[96772994]=5.98774,[96772995]=23.375,[96772997]=4.38929,[96773016]=-28.7157,[96773041]=-52.4966,[96773042]=-99.0745,[96773043]=-3.62144,[96773067]=-36.4794,[96773376]=58.0315,[96773377]=-12.5092,[96773378]=9.84926,[96773379]=18.3325,[96773380]=-16.8658,[96773381]=12.0967,[96773451]=20.4495,[96773763]=-46.4225,[96774144]=-27.5751,[96774149]=-30.3482,[96774528]=14.1659,[96774529]=-14.1612,[96774530]=12.3967,[96774531]=6.20755,[96774532]=-6.30152,[96774533]=11.8946,[96777217]=-22.7659,[96777218]=-4.48713,[96777219]=48.1383,[96777220]=-25.9698,[96777221]=-48.3145,[96777264]=-71.6719,[96777267]=8.94456,[96777290]=-110.064,[96777291]=-17.3107,[96777292]=9.716,[96777600]=-13.326,[96777601]=-8.40375,[96777602]=-20.9464,[96777603]=-45.0642,[96777604]=22.3195,[96777605]=-16.102,[96777624]=8.7636,[96777648]=0.717952,[96777649]=-9.85678,[96777651]=-108.3,[96777674]=-67.998,[96777675]=-15.1484,[96777676]=-42.8714,[96777984]=-3.43512,[96777985]=0.859697,[96777986]=-27.8916,[96777987]=15.3832,[96777988]=-18.2399,[96777989]=11.7901,[96778008]=26.5341,[96778036]=16.1592,[96778058]=-19.6432,[96778059]=18.1559,[96778060]=-15.6814,[96778368]=13.0847,[96778369]=8.77804,[96778371]=7.95026,[96778372]=-10.8434,[96778421]=2.25593,[96778752]=16.3881,[96778753]=2.31856,[96778755]=-2.79001,[96778756]=-6.51468,[96778801]=-26.537,[96778804]=0.135027,[96778827]=3.06427,[96778828]=-15.3844,[96779136]=4.09272,[96779137]=-17.343,[96779138]=-20.7432,[96779139]=1.41173,[96779140]=-8.36505,[96779184]=-29.451,[96779186]=-16.5223,[96779189]=-23.6117,[96779211]=12.7231,[96795648]=-7.31217,[96795649]=-9.51499,[96796416]=18.3687,[96797568]=14.6857,[96797616]=11.6426,[96800256]=52.777,[96800640]=57.5105,[96800664]=3.06337,[96800688]=-15.4391,[96801024]=25.4518,[96801792]=10.4555,[96801795]=-41.0888,[96801797]=2.63097,[96802176]=-2.72277,[96802180]=5.45439,[96804864]=-11.8356,[96804865]=6.38483,[96804912]=1.77479,[96804936]=-22.733,[96804937]=5.9994,[96805249]=-1.92095,[96805250]=2.51863,[96805252]=14.6038,[96805253]=35.1026,[96805272]=-138.269,[96805320]=14.6277,[96805632]=-20.4909,[96805636]=-2.06133,[96805637]=40.389,[96805704]=-13.8658,[96805705]=-0.468119,[96805709]=-0.887135,[96806016]=2.57416,[96806019]=3.35645,[96806400]=28.5899,[96806405]=7.00583,[96806474]=6.77067,[96806784]=0.142034,[96806786]=7.25505,[96806787]=12.4995,[96806856]=6.40368,[96806858]=-17.4781,[96883585]=48.084,[96883634]=9.43064,[96883635]=-12.839,[96884019]=38.3749,[96884403]=-24.7281,[96885124]=19.8607,[96885171]=14.0565,[96887859]=-39.4749,[96888192]=-0.180417,[96888193]=4.07371,[96888241]=1.01199,[96888243]=5.78935,[96888578]=14.491,[96888581]=25.0245,[96888624]=5.87577,[96888629]=-3.33909,[96889344]=-3.93288,[96889395]=20.9841,[96889728]=-21.9749,[96889729]=3.79374,[96889730]=-42.41,[96889732]=-5.81692,[96889779]=-46.5842,[96889780]=-24.1284,[96889781]=5.61328,[96889802]=-1.21486,[96935808]=-1.89912,[96935810]=-32.0543,[96939265]=63.7305,[96940416]=17.1308,[96940417]=39.9453,[96940418]=-49.2776,[96940419]=9.31505,[96940420]=-1.54613,[96940421]=18.6406,[96940466]=-9.53438,[96940468]=26.2907,[96940491]=10.3506,[96943872]=23.4377,[96943874]=2.22909,[96943875]=22.6316,[96943920]=-6.09931,[96943921]=-0.143363,[96943922]=5.46004,[96943923]=5.13207,[96945024]=-5.31079,[96945025]=-4.06458,[96945026]=-10.3813,[96945075]=-2.60919,[96989568]=-23.9844,[96989569]=3.77865,[96991105]=-6.14227,[96991107]=-43.7064,[96991109]=-12.0249,[96991178]=-6.33074,[96993792]=-5.06012,[96993843]=-40.2293,[96994177]=43.2306,[96994179]=27.2325,[96994181]=7.27674,[96994251]=118.386,[96994561]=52.1287,[96994563]=40.0029,[96994565]=24.858,[96994635]=88.1995,[96994944]=9.83599,[96995328]=21.9943,[96995403]=38.4929,[96995404]=-18.8597,[96995714]=-29.4802,[96995716]=9.2361,[96995717]=14.2012,[96995763]=16.3809,[96995787]=-10.4542,[96995788]=18.3579,[96998401]=-2.97653,[96998402]=-21.507,[96998404]=-32.8079,[96998424]=-5.41591,[96998784]=8.14789,[96998786]=-109.947,[96998788]=7.06197,[96998789]=29.6594,[96998832]=-123.721,[96998858]=16.9675,[96999168]=-2.70615,[96999169]=8.58056,[96999171]=3.8433,[96999172]=18.7655,[96999173]=13.8841,[96999195]=-2.0948,[96999220]=-76.2214,[96999221]=1.26238,[96999242]=-3.9684,[96999243]=-70.46,[96999244]=2.13641,[96999552]=22.4196,[96999557]=33.1563,[96999603]=2.1322,[96999627]=-2.81654,[96999937]=-0.0500133,[96999940]=-3.35151,[96999941]=3.54963,[96999987]=-2.47125,[96999988]=-0.303081,[97000011]=0.3908,[97000320]=-34.6715,[97000321]=-1.83683,[97000322]=-2.52644,[97000323]=0.0121736,[97000324]=-22.8838,[97000325]=-0.310262,[97000371]=3.39672,[97000395]=22.0772,[97000396]=0.955468,[97021440]=11.3526,[97021826]=3.01175,[97022209]=43.2998,[97023362]=13.2633,[97026048]=6.21131,[97026433]=1.03073,[97026436]=3.91557,[97026816]=9.23353,[97026817]=21.8051,[97026820]=-22.5911,[97026840]=14.2395,[97026888]=6.54052,[97027585]=31.7499,[97027588]=2.91809,[97027968]=3.43787,[97027970]=13.0529,[97027971]=3.94286,[97027972]=-5.888,[97027973]=1.27356,[97046401]=-99.8532,[97046403]=33.2147,[97046404]=-36.2493,[97046476]=-9.21973,[97049856]=42.213,[97049857]=65.9779,[97049904]=-2.35379,[97049908]=10.3871,[97051008]=36.9299,[97051009]=33.7256,[97051010]=9.4912,[97051011]=-14.9627,[97051012]=-8.10134,[97051013]=11.9461,[97051056]=-26.307,[97051057]=4.28334,[97051060]=2.03491,[97051061]=-32.3867,[97054464]=14.6268,[97054465]=10.8036,[97054466]=-4.96105,[97054467]=10.305,[97054468]=1.6422,[97054469]=-11.9968,[97054513]=-33.3468,[97054538]=-75.758,[97055616]=-32.8456,[97055617]=-11.9527,[97055618]=-25.1094,[97055619]=-5.58762,[97055620]=-4.35723,[97055621]=8.73613,[97055664]=-10.4398,[97055665]=-2.65694,[97055667]=-6.63023,[97055691]=-6.83917,[97055692]=-9.77183,[97072896]=12.7771,[97077505]=42.7747,[97077507]=24.779,[97078658]=-36.5451,[97078659]=50.094,[97082112]=10.9826,[97082115]=33.7253,[97082117]=-5.74224,[97083264]=6.17466,[97083265]=-10.9328,[97083267]=6.3147,[97083269]=32.0487,[97083288]=-130.535,[97083337]=8.04782,[97099776]=96.7438,[97100161]=8.11717,[97101696]=-6.42909,[97101699]=-13.7627,[97104385]=26.5149,[97104434]=52.191,[97104773]=25.0968,[97104819]=28.1472,[97104842]=-4.43044,[97105152]=38.1385,[97105205]=22.1913,[97105226]=-26.0191,[97105227]=7.20948,[97105920]=37.5162,[97105971]=3.33632,[97106304]=39.8626,[97106305]=27.7748,[97106355]=-4.50925,[97108992]=2.07503,[97108994]=-89.0024,[97108995]=10.9228,[97108996]=-21.4943,[97108997]=-2.61637,[97109043]=10.9421,[97109044]=4.06345,[97109067]=11.9411,[97109376]=-17.7269,[97109377]=9.53168,[97109378]=-11.3403,[97109379]=-28.0143,[97109380]=-37.2004,[97109381]=6.97505,[97109405]=9.3832,[97109424]=-23.351,[97109425]=-25.4653,[97109426]=4.45643,[97109427]=-10.9031,[97109450]=-39.2289,[97109451]=-45.7819,[97109452]=0.823577,[97109760]=0.889415,[97109762]=-0.864169,[97109764]=1.84252,[97109765]=0.246488,[97109808]=-7.95385,[97109811]=-31.8023,[97110144]=4.15915,[97110145]=1.55724,[97110147]=1.46358,[97110149]=13.9627,[97110195]=2.62814,[97110196]=0.166075,[97110218]=-20.255,[97110528]=11.1371,[97110529]=-12.2908,[97110530]=-13.6583,[97110532]=-5.40896,[97110576]=6.23636,[97110579]=-23.9762,[97110603]=10.3073,[97110604]=2.01039,[97110912]=-1.70945,[97110913]=-15.8038,[97110914]=-1.41183,[97110916]=-0.779454,[97110917]=-30.8299,[97110963]=2.73115,[97127424]=-1.47084,[97127808]=10.2001,[97132416]=40.7512,[97132800]=6.33768,[97133952]=57.915,[97136640]=5.39401,[97136641]=2.42449,[97136642]=6.20335,[97136645]=-6.52036,[97137025]=25.3788,[97137026]=9.26635,[97137027]=2.20119,[97137029]=6.84627,[97137412]=7.7925,[97137792]=-9.32771,[97138176]=10.1111,[97138177]=2.97426,[97138178]=0.443189,[97138251]=-6.04996,[97138560]=0.663981,[97138563]=4.53662,[97211136]=3.0329,[97211211]=70.07,[97215411]=21.0743,[97215744]=13.6661,[97216947]=7.88611,[97219968]=10.8915,[97220017]=2.0609,[97220353]=35.0412,[97220401]=-25.2376,[97220403]=-18.8031,[97221195]=4.211,[97221504]=8.25649,[97221507]=-0.0173783,[97221552]=-4.19734,[97267659]=18.8867,[97267660]=-57.7109,[97271040]=-3.05646,[97271044]=19.6357,[97271045]=-5.97892,[97271091]=17.8398,[97272192]=8.42004,[97272193]=33.5064,[97272243]=9.97153,[97272244]=42.046,[97272245]=5.00584,[97272266]=-12.223,[97275648]=-0.296332,[97275649]=11.1071,[97275653]=3.04508,[97275696]=3.5721,[97275699]=-7.29528,[97275700]=6.01661,[97276800]=2.08679,[97276801]=-15.7466,[97276803]=0.957726,[97276824]=-3.37716,[97276848]=-12.5714,[97276849]=-0.391995,[97276851]=-9.6147,[97276853]=1.80854,[97276874]=-83.5101,[97276875]=12.5188,[97276876]=1.27647,[97321728]=-41.6718,[97321729]=-13.2738,[97322880]=-24.7481,[97322881]=-89.1189,[97322882]=-2.08919,[97322884]=-216.802,[97325568]=8.59655,[97325569]=-1.27944,[97325573]=3.03025,[97325955]=42.2247,[97325956]=64.6192,[97326003]=21.0193,[97326027]=37.8755,[97326336]=-1.79484,[97326338]=-4.57356,[97326339]=28.8262,[97326341]=0.941021,[97326360]=156.932,[97326387]=3.94451,[97326411]=65.1539,[97327104]=6.42105,[97327105]=-26.5099,[97327488]=-2.32722,[97327489]=23.995,[97327490]=3.01957,[97327491]=-1.82753,[97327492]=9.24883,[97327493]=3.42845,[97327562]=1.39183,[97327563]=-17.8611,[97330176]=-13.8827,[97330177]=-13.2426,[97330178]=22.8515,[97330227]=-1.35988,[97330562]=-45.4312,[97330563]=4.19317,[97330565]=8.91834,[97330584]=-98.5496,[97330610]=3.70467,[97330636]=2.78146,[97330944]=-16.7767,[97330945]=-28.652,[97330946]=-30.642,[97330947]=-19.13,[97330948]=-2.91252,[97330949]=-2.60676,[97330992]=2.96313,[97330994]=-13.464,[97330995]=4.23521,[97330997]=-29.2251,[97331018]=-28.381,[97331019]=-10.8889,[97331020]=-41.7254,[97331329]=-4.65693,[97331330]=-54.0201,[97331379]=-41.397,[97331712]=-25.6098,[97331713]=-21.6808,[97331714]=-62.4349,[97331715]=-9.68432,[97331716]=-0.141156,[97331717]=-29.3789,[97331761]=-24.9825,[97331786]=45.4883,[97332096]=-18.3698,[97332097]=5.62452,[97332098]=-23.7697,[97332099]=-44.4862,[97332100]=-2.77749,[97332101]=-11.0598,[97332120]=15.7841,[97332144]=-6.46172,[97332147]=-33.4807,[97332148]=-29.1906,[97332170]=6.82898,[97332171]=-4.1416,[97332172]=-1.60193,[97353988]=44.1449,[97354752]=9.18412,[97355138]=39.0336,[97355141]=-29.7199,[97358208]=2.65487,[97358592]=5.38186,[97358593]=-3.29332,[97358594]=-19.886,[97358595]=-5.83148,[97358596]=4.96464,[97358597]=5.7214,[97358616]=15.5474,[97358640]=3.94817,[97359744]=18.3747,[97359745]=-3.88627,[97359748]=-0.680986,[97359816]=3.02005,[97377024]=-17.2989,[97377025]=-14.9999,[97377027]=-19.5635,[97378179]=-188.612,[97378180]=-355.877,[97378227]=-42.6002,[97378251]=0.112956,[97381633]=22.3196,[97381634]=24.7331,[97381635]=4.43466,[97381636]=13.1446,[97381637]=33.6874,[97382784]=20.6704,[97382785]=22.007,[97382786]=32.099,[97382787]=25.3566,[97382788]=14.6085,[97382789]=41.8881,[97382808]=8.62695,[97382858]=2.32899,[97382859]=-55.2961,[97386240]=-18.4379,[97386241]=-5.7894,[97386242]=1.21736,[97386243]=-24.4626,[97386244]=-28.1949,[97386245]=15.0589,[97386264]=-57.7147,[97386288]=-38.1632,[97386289]=-1.97419,[97386290]=-5.489,[97386292]=-1.69798,[97386293]=-20.7124,[97386315]=17.074,[97387008]=4.63241,[97387392]=-27.6166,[97387393]=-22.2415,[97387394]=-17.1842,[97387395]=-9.90977,[97387396]=8.80658,[97387397]=-7.82077,[97387416]=1.48465,[97387417]=-140.108,[97387440]=2.10115,[97387443]=-0.427393,[97387466]=-2.07645,[97387467]=-7.13712,[97387468]=-8.55179,[97405824]=-399.291,[97409280]=28.7226,[97409282]=5.75091,[97410432]=-14.5007,[97410433]=16.41,[97410434]=24.2449,[97410435]=11.8367,[97410436]=33.0585,[97410437]=23.0151,[97410504]=0.264545,[97410507]=6.19022,[97413888]=5.583,[97413889]=-10.7345,[97413890]=29.0162,[97413891]=1.61575,[97413893]=3.40232,[97413912]=-7.18572,[97415040]=4.26332,[97415041]=23.9359,[97415042]=-2.21215,[97415043]=4.56015,[97415044]=-13.0258,[97415045]=3.81921,[97415112]=-11.0075,[97415113]=2.39977,[97415117]=-13.1449,[97431552]=-7.32824,[97431557]=-5.04046,[97432704]=-8.3789,[97436160]=11.1471,[97436162]=-3.12734,[97436163]=20.2088,[97436164]=6.44382,[97436235]=2.41665,[97436545]=-3.17321,[97436546]=-1.53141,[97436547]=-13.8811,[97436548]=-16.9657,[97436549]=19.3549,[97436618]=-35.2624,[97436619]=7.46261,[97436928]=16.4231,[97436929]=5.45186,[97436930]=1.61947,[97436931]=5.08001,[97437003]=51.0133,[97437314]=10.7762,[97437363]=-116.799,[97437696]=9.73122,[97437700]=-50.6381,[97437701]=6.99128,[97438080]=16.3752,[97438130]=1.91482,[97440768]=-5.14233,[97440769]=3.47866,[97440770]=-13.3307,[97440771]=-9.16012,[97440773]=-4.12475,[97440818]=21.8594,[97440821]=-5.90676,[97440842]=-4.74977,[97440843]=-8.01176,[97441152]=-7.71107,[97441153]=-0.322132,[97441154]=11.6805,[97441155]=-6.23258,[97441156]=-9.06532,[97441176]=0.530272,[97441200]=-0.850642,[97441201]=0.241435,[97441203]=5.55901,[97441226]=3.05168,[97441227]=9.76181,[97441228]=-1.78792,[97441536]=3.08539,[97441537]=8.17498,[97441538]=-7.05944,[97441539]=1.87021,[97441540]=-3.6506,[97441585]=4.80282,[97441586]=11.7579,[97441610]=-8.20319,[97441611]=-5.9892,[97441612]=-0.377214,[97441920]=-3.56267,[97441921]=-10.2941,[97442304]=-3.9948,[97442305]=-14.4977,[97442306]=-45.8256,[97442309]=2.72847,[97442354]=-11.0757,[97442379]=6.61216,[97442689]=9.11256,[97442693]=-5.91463,[97442737]=10.5943,[97442762]=-13.0138,[97459200]=-3.97557,[97459201]=-68.1936,[97463809]=7.69937,[97464196]=22.7381,[97464960]=0.286665,[97464965]=21.9414,[97465344]=9.50128,[97465345]=1.64767,[97465347]=-3.11163,[97465349]=-4.57304,[97465728]=-11.1265,[97468416]=4.19376,[97468419]=-2.91643,[97468421]=-2.03569,[97468800]=6.39761,[97468801]=32.3202,[97468802]=1.65037,[97468803]=-2.18456,[97468804]=-2.63794,[97468872]=-35.5045,[97468873]=1.75847,[97469184]=-1.7087,[97469185]=-4.84656,[97469189]=-3.75439,[97469233]=-127.074,[97469257]=-9.0384,[97469568]=5.70867,[97469953]=3.19673,[97469976]=-121.016,[97470024]=-67.5113,[97470025]=-2.17922,[97470341]=2.55818,[97470410]=-14.395,[97542603]=0.990243,[97542914]=68.9425,[97542987]=30.0567,[97543296]=13.8169,[97543680]=-5.34252,[97543682]=0.271764,[97543685]=-4.07515,[97544064]=79.6079,[97544066]=-2.3294,[97544068]=22.701,[97544115]=5.46972,[97544138]=6.36023,[97547136]=25.3303,[97547211]=1.8715,[97547522]=113.678,[97548288]=22.0175,[97548363]=37.1774,[97548672]=32.0182,[97548673]=24.7759,[97548675]=3.21586,[97548723]=0.823046,[97548747]=85.5173,[97551362]=1.23127,[97552512]=3.1909,[97552517]=2.48886,[97553280]=27.2712,[97553283]=5.41889,[97553285]=0.48464,[97556019]=7.22422,[97556354]=1.47811,[97556400]=-7.31151,[97556402]=-26.2774,[97556427]=-9.20046,[97556736]=-43.7424,[97556738]=-503.377,[97556739]=-49.0328,[97556740]=-19.4334,[97556784]=-40.6758,[97556786]=-210.546,[97556787]=-163.823,[97556788]=-22.222,[97556810]=1.93645,[97557507]=-1.71853,[97557552]=-1405.27,[97557888]=-149.297,[97557890]=-61.5949,[97557891]=0.601278,[97557892]=-139.958,[97557893]=-112.082,[97557912]=17.3281,[97557936]=-153.16,[97557938]=-586.046,[97557939]=-65.0445,[97557940]=-353.125,[97557941]=-171.126,[97557962]=-74.09,[97557964]=-80.4745,[97560960]=-1.62544,[97560961]=-159.528,[97560964]=-3.82535,[97561008]=0.528277,[97561011]=-27.9235,[97561036]=3.82808,[97561344]=25.421,[97561345]=-49.9712,[97561346]=-55.4362,[97561348]=-3.44064,[97561349]=4.06993,[97561392]=26.3746,[97561395]=5.79066,[97561397]=-0.328579,[97561419]=2.93925,[97561728]=1.20463,[97561803]=1.51311,[97562112]=-0.891814,[97562116]=2.33237,[97562163]=-6.82778,[97562496]=16.722,[97562497]=-0.654583,[97562498]=7.01588,[97562499]=23.1906,[97562500]=18.0888,[97562501]=-4.92113,[97562544]=8.02217,[97562548]=-1.65158,[97562549]=-30.8064,[97562571]=3.42182,[97565184]=-22.4086,[97565568]=12.6493,[97565616]=0.324271,[97565619]=-41.5888,[97565952]=-9.67293,[97565953]=-7.33405,[97565955]=-11.3863,[97565956]=-8.82867,[97565976]=3.9206,[97566720]=-11.8614,[97567104]=-0.0180596,[97567105]=1.59354,[97567152]=-21.2246,[97567154]=0.11484,[97567155]=22.6132,[97567178]=5.45692,[97567179]=-5.19233,[97583664]=-11.8062,[97584385]=43.9663,[97584408]=-43.8411,[97585536]=-15.216,[97585537]=3.19683,[97585539]=-267.217,[97585540]=-2.36577,[97585541]=-8.70408,[97585560]=2.22007,[97585561]=-31.9968,[97585584]=-5.64675,[97585588]=-17.0783,[97588632]=1.53394,[97588680]=-13.4614,[97588993]=51.1601,[97589016]=62.1009,[97589040]=55.0195,[97589760]=-7.8403,[97589787]=-8.44872,[97589832]=2.30974,[97590147]=-5.98203,[97590168]=50.409,[97590192]=2.87804,[97598208]=90.7643,[97599360]=3.97636,[97599362]=-10.3766,[97602816]=53.7331,[97603968]=96.5499,[97603973]=25.0793,[97608576]=31.0675,[97608579]=0.131467,[97612032]=-197.288,[97612034]=-390.017,[97612056]=127.52,[97612080]=-415.208,[97612083]=-172.372,[97612084]=-404.943,[97612085]=-625.521,[97613184]=-199.662,[97613186]=-198.162,[97613187]=-208.997,[97613188]=-64.7504,[97613189]=-84.9383,[97613208]=-539.639,[97613232]=-1226.65,[97613234]=-609.627,[97613235]=-116.752,[97613236]=-360.644,[97613237]=-429.605,[97613258]=13.8142,[97613259]=-375.904,[97613260]=-10.2576,[97616640]=-25.5976,[97616642]=-36.1165,[97616643]=-18.6197,[97616645]=1.40872,[97616688]=-129.088,[97616689]=-44.6946,[97616690]=-2.56837,[97616691]=-25.5494,[97616714]=-5.64397,[97616715]=-2.72995,[97617408]=4.78516,[97617792]=-41.2456,[97617793]=-24.5062,[97617794]=31.3529,[97617795]=-43.0608,[97617797]=-5.32736,[97617817]=-36.7055,[97617818]=-26.2956,[97617842]=-234.867,[97617843]=-7.69891,[97617844]=-60.2462,[97617845]=-51.1332,[97617866]=5.61528,[97617867]=-7.74729,[97621248]=-0.938393,[97621249]=14.7214,[97621296]=-135.278,[97621299]=-1.1447,[97622400]=-0.875915,[97622401]=1.65977,[97622404]=-1.60632,[97622449]=-96.6069,[97639681]=49.3583,[97639752]=81.8673,[97640832]=2.94529,[97640835]=5.07461,[97640836]=-7.40728,[97640880]=6.42517,[97640905]=27.1175,[97644288]=-32.5911,[97644290]=0.351007,[97644291]=0.248351,[97645440]=58.3586,[97645488]=57.6033,[97650048]=-1.70171,[97650076]=-2.2083,[97653504]=63.2777,[97653528]=-209.077,[97653531]=41.1204,[97653555]=4.90624,[97653578]=-41.6173,[97653580]=30.9307,[97653939]=10.045,[97653940]=8.8194,[97654346]=-7.65486,[97654348]=-53.9025,[97654656]=0.226395,[97654658]=22.8016,[97654659]=42.7592,[97654660]=10.1389,[97654680]=34.1346,[97654708]=29.7861,[97654731]=12.1453,[97657728]=65.9456,[97657729]=11.5855,[97657752]=6.85499,[97657779]=1.88573,[97658112]=72.6631,[97658114]=25.1638,[97658163]=7.89725,[97658186]=40.2241,[97658187]=5.71471,[97658880]=27.3011,[97658882]=5.04506,[97659268]=72.3556,[97659269]=4.69697,[97659288]=14.6413,[97659292]=15.9681,[97659314]=18.2388,[97659315]=94.4275,[97659339]=39.0633,[97662336]=-1.09719,[97662720]=4.34104,[97662721]=1.27412,[97662723]=0.312734,[97663104]=13.7403,[97663155]=8.14055,[97663488]=23.4129,[97663491]=0.636916,[97663493]=4.57013,[97663872]=57.3778,[97663874]=13.0942,[97663877]=-2.78817,[97663896]=17.8459,[97663923]=11.0107,[97663924]=12.2396,[97663947]=7.04299,[97666562]=-525.785,[97666947]=6.51573,[97666968]=-290.469,[97666994]=-53.9132,[97666995]=-495.846,[97666996]=-1028.23,[97667328]=-9.263,[97667330]=-61.084,[97667332]=-18.8145,[97667333]=-50.0029,[97667376]=-9.47596,[97667378]=-54.5612,[97667379]=-86.6861,[97667380]=-112.152,[97667712]=1.94792,[97667763]=5.37601,[97668096]=-41.1058,[97668098]=-24.0179,[97668099]=-63.2523,[97668101]=-315.488,[97668120]=-579.134,[97668144]=-45.8656,[97668171]=-7.0312,[97668480]=-64.1607,[97668482]=-47.6903,[97668483]=-329.77,[97668484]=-109.665,[97668485]=-200.266,[97668504]=8.54552,[97668507]=-148.05,[97668508]=-45.7973,[97668528]=-213.656,[97668530]=-488.998,[97668531]=-169.973,[97668532]=-93.7654,[97668533]=-94.9123,[97668554]=-576.686,[97668555]=-115.971,[97668556]=-16.9827,[97671168]=-18.0314,[97671552]=5.92244,[97671576]=-2.40065,[97671600]=-69.0681,[97671603]=-5.3507,[97671627]=1.1725,[97671936]=-18.5298,[97671937]=2.40274,[97671939]=-10.9585,[97671960]=-10.1293,[97671984]=-17.8889,[97671985]=-3.60771,[97671986]=-29.8718,[97671987]=-50.1273,[97671988]=-7.02212,[97672011]=-1.93779,[97672012]=10.9854,[97672320]=5.19755,[97672344]=1.68936,[97672395]=21.22,[97672704]=-33.8701,[97672705]=9.61451,[97672752]=0.247075,[97672755]=-34.583,[97672756]=-1.28654,[97672779]=-12.8424,[97673088]=4.32323,[97673090]=-51.7004,[97673091]=2.94481,[97673092]=-7.84853,[97673093]=-11.146,[97673112]=0.722877,[97673113]=-12.1614,[97673114]=5.47619,[97673136]=-1.39164,[97673137]=0.421121,[97673139]=-8.21076,[97673141]=-8.22054,[97673163]=-14.7599,[97673164]=-8.12183,[97675776]=-60.0751,[97676160]=-0.262509,[97676161]=-2.54628,[97676208]=2.66815,[97676211]=-17.1752,[97676544]=3.48117,[97676546]=-105.529,[97676547]=-10.7319,[97676549]=7.43809,[97676568]=20.8327,[97676570]=4.73628,[97676619]=2.39554,[97676928]=-7.3179,[97676979]=-12.1148,[97677312]=-7.69689,[97677336]=-7.20925,[97677363]=1.04437,[97677387]=-9.23067,[97677696]=5.29065,[97677700]=-43.0886,[97677720]=-1.99279,[97677746]=6.18266,[97677747]=-4.85995,[97677748]=2.23256,[97677770]=-50.2552,[97677771]=-21.65,[97677772]=5.75954,[97694976]=29.5933,[97695024]=-50.5376,[97695384]=-9.13211,[97695744]=1.01226,[97695745]=6.0569,[97695816]=9.9105,[97696128]=-80.0619,[97696129]=-120.591,[97696131]=-30.4068,[97696152]=3.70465,[97696176]=-18.0523,[97696177]=17.3575,[97696200]=-96.8042,[97698816]=12.631,[97699200]=17.4046,[97699248]=62.1438,[97699585]=27.193,[97699608]=-34.055,[97699632]=3.06876,[97699968]=-18.9188,[97699992]=11.5247,[97700352]=3.55918,[97700376]=10.1084,[97700739]=-1.47971,[97700784]=-2.23924,[97700785]=-9.89054,[97700786]=13.1736,[97704219]=1.01729,[97705392]=60.4253,[97705416]=-5.46883,[97708800]=44.9997,[97708802]=-29.4138,[97708876]=-29.1437,[97709952]=12.9636,[97709954]=0.335581,[97709955]=14.3354,[97709956]=16.8104,[97709957]=34.9735,[97709978]=11.5107,[97710026]=-29.4925,[97710027]=5.46343,[97713408]=24.4741,[97713409]=87.9315,[97713459]=63.3859,[97713482]=103.199,[97714560]=138.687,[97714561]=14.0258,[97714562]=14.7253,[97714589]=19.1496,[97714634]=95.1857,[97714635]=22.6054,[97714636]=14.8008,[97718016]=0.200162,[97719168]=1.99784,[97719172]=0.594525,[97722624]=-66.6706,[97722626]=-242.97,[97722627]=-405.617,[97722629]=-35.5965,[97722648]=-15.0146,[97722672]=-50.8489,[97722674]=-32.2487,[97722675]=-34.9357,[97722676]=-14.4736,[97722699]=-403.343,[97722700]=-32.0255,[97723776]=-14.1524,[97723778]=-282.99,[97723779]=-182.157,[97723780]=-102.603,[97723781]=-62.0665,[97723800]=-20.7267,[97723803]=-216.264,[97723824]=-157.818,[97723826]=-149.729,[97723827]=-213.275,[97723828]=-360.066,[97723829]=-69.6157,[97723850]=-127.705,[97723851]=-42.846,[97723852]=-63.5669,[97726538]=2.16957,[97727233]=-26.7171,[97727234]=-56.7501,[97727235]=1.93227,[97727236]=9.8439,[97727256]=-103.635,[97727280]=-42.6239,[97727281]=2.67418,[97727282]=-199.161,[97727283]=-47.5005,[97727306]=-15.6972,[97727307]=-101.436,[97727308]=-21.9783,[97728384]=-38.4699,[97728385]=-3.47647,[97728386]=-122.635,[97728387]=-34.2815,[97728388]=6.90994,[97728389]=-22.4819,[97728408]=-6.35857,[97728409]=1.58068,[97728411]=2.07298,[97728432]=-10.174,[97728433]=-57.4212,[97728434]=-50.0632,[97728435]=-6.18864,[97728436]=-12.2294,[97728458]=-62.2102,[97728459]=-18.8868,[97728460]=-18.5419,[97731840]=5.38992,[97731841]=-5.34914,[97731843]=-2.9713,[97731864]=-59.5997,[97731891]=1.42604,[97731915]=26.849,[97732992]=-1.7922,[97732993]=13.6049,[97733016]=-8.38073,[97733017]=0.58663,[97733043]=9.73409,[97733044]=1.43608,[97733066]=-114.861,[97733067]=3.70214,[97750272]=-2.76029,[97751424]=1.61848,[97751425]=-30.4841,[97751426]=-151.908,[97751427]=-15.6377,[97751448]=12.7036,[97751472]=40.3079,[97751473]=-36.6812,[97751496]=16.5162,[97754496]=1.89008,[97754880]=39.5963,[97754928]=102.481,[97754952]=73.6514,[97754957]=-10.661,[97756032]=55.2772,[97756035]=2.80971,[97756056]=65.17,[97756080]=13.6145,[97756105]=39.3608,[97759560]=61.4941,[97760712]=30.4454,[97763712]=-23.5559,[97764096]=-8.61673,[97764099]=-17.947,[97764100]=-13.6914,[97764482]=-38.8681,[97764483]=-0.556679,[97764484]=11.9865,[97764864]=12.2026,[97764866]=-13.758,[97764867]=-29.6749,[97764868]=-20.1154,[97764869]=-39.667,[97765248]=-40.5001,[97765250]=-50.324,[97765251]=-28.7554,[97765252]=-69.8888,[97765253]=-28.1058,[97767936]=13.1549,[97767937]=1.34719,[97768320]=55.6073,[97768395]=-6.29172,[97768704]=21.965,[97769088]=7.09286,[97769472]=26.9171,[97769547]=3.48316,[97769856]=-2.1398,[97769857]=73.5711,[97772548]=2.29305,[97772931]=4.67518,[97773312]=0.0561346,[97773315]=0.102985,[97774080]=4.42251,[97777154]=-162.367,[97777157]=-17.0581,[97777536]=-46.4699,[97777538]=-266.282,[97777584]=-374.133,[97777586]=-13.6885,[97777610]=-251.211,[97777612]=-20.6985,[97777920]=-116.511,[97777995]=-292.045,[97778304]=-15.1911,[97778306]=-6.13071,[97778307]=-28.5018,[97778308]=-1.58075,[97778309]=0.159497,[97778352]=-206.229,[97778355]=-310.758,[97778357]=-483.056,[97778378]=-1909.96,[97778688]=-9.41918,[97778690]=-156.371,[97778691]=-979.004,[97778692]=-194.746,[97778693]=-50.2107,[97778712]=-168.261,[97778714]=-1.87287,[97778715]=-5.31589,[97778736]=-106.029,[97778739]=-72.7144,[97778740]=-56.3588,[97778763]=-191.628,[97779072]=-16.7811,[97779074]=-182.839,[97779075]=-79.5203,[97779076]=-29.6581,[97779077]=-498.081,[97779098]=-142.291,[97779120]=-107.259,[97779122]=-52.1737,[97779123]=-66.7057,[97779124]=-146.974,[97779125]=-6.18285,[97779146]=-308.917,[97779147]=-188.78,[97781760]=-4.69978,[97781761]=-17.9884,[97781762]=-14.614,[97781763]=-2.98891,[97781765]=-8.16498,[97781811]=0.392102,[97781813]=-1.38651,[97782144]=-1.20839,[97782145]=-3.13707,[97782146]=-40.2374,[97782147]=0.128122,[97782149]=-7.5312,[97782168]=-70.657,[97782218]=-68.9361,[97782219]=5.26365,[97782220]=-18.4242,[97782528]=9.34506,[97782529]=-5.18416,[97782530]=-23.0776,[97782531]=-45.6938,[97782532]=-27.9275,[97782533]=-16.5977,[97782552]=-3.37885,[97782553]=2.71928,[97782576]=-2.02091,[97782577]=1.34985,[97782579]=-54.3758,[97782912]=10.8884,[97782913]=-8.65373,[97782915]=-3.90208,[97782917]=2.8132,[97782987]=9.43625,[97783296]=-22.7537,[97783297]=4.89524,[97783298]=-11.6051,[97783300]=12.2355,[97783301]=-15.7428,[97783344]=-18.3185,[97783347]=-0.259306,[97783370]=-11.2186,[97783371]=0.561965,[97783372]=-0.516348,[97783680]=-22.4447,[97783681]=1.87998,[97783682]=-103.064,[97783683]=-37.1236,[97783704]=-6.96286,[97783705]=2.32764,[97783730]=-68.5931,[97783731]=-10.9521,[97783755]=1.77795,[97786368]=1.25606,[97786392]=-7.81755,[97786419]=-13.4632,[97786752]=9.01176,[97786753]=-3.82471,[97786757]=9.77252,[97787138]=-37.2412,[97787573]=1.75237,[97787595]=-9.2952,[97787904]=-9.76817,[97787905]=-1.44724,[97787928]=1.38498,[97787955]=1.33288,[97787956]=-5.52733,[97787979]=0.788797,[97788288]=-1.15509,[97788290]=-6.04025,[97804800]=-5.76467,[97804801]=-84.5092,[97805185]=11.5188,[97805209]=2.20947,[97805232]=0.384756,[97805256]=-1693.27,[97805568]=-156.861,[97805569]=-159.057,[97805570]=14.6877,[97805592]=-165.306,[97805952]=-58.9038,[97805953]=-515.554,[97805955]=-90.4355,[97806000]=6.84613,[97806336]=-10.7165,[97806337]=-683.183,[97806338]=-159,[97806339]=-50.9993,[97806340]=-59.2602,[97806341]=-32.736,[97806360]=-9.70443,[97806384]=-881.258,[97806409]=-1302.56,[97806720]=-44.6497,[97806721]=3.78666,[97806722]=-151.06,[97806723]=-48.7379,[97806724]=-18.9837,[97806744]=19.4854,[97806768]=-71.0738,[97806792]=-18.5718,[97809408]=-14.163,[97809409]=0.170331,[97809481]=-0.824473,[97809792]=8.73175,[97809864]=39.4299,[97810560]=-14.1683,[97810561]=11.2001,[97810562]=-7.77866,[97810563]=3.50345,[97810564]=8.89585,[97810565]=6.89464,[97810584]=9.53736,[97810608]=18.5554,[97810944]=8.65905,[97810947]=-24.8666,[97810968]=4.58983,[97811016]=3.45446,[97811017]=3.88858,[97811328]=-3.33927,[97811329]=4.57945,[97811330]=5.94602,[97811333]=-31.2702,[97814400]=1.9866,[97814403]=-5.96474,[97814448]=-4.54725,[97814784]=7.26078,[97815552]=-6.18549,[97815555]=-8.10802,[97815600]=0.678675,[97815601]=2.80351,[97815624]=6.64563,[97816008]=-3.4462,[97874304]=-18.8238,[97874690]=-2.6067,[97874691]=15.149,[97874739]=45.9363,[97874763]=40.2456,[97875456]=6.03186,[97875842]=21.6441,[97875844]=3.01703,[97875864]=26.2931,[97878912]=-4.82364,[97879296]=44.9822,[97880064]=42.4092,[97880448]=83.265,[97880523]=88.5591,[97883520]=0.421195,[97884288]=3.39835,[97884672]=16.5162,[97887746]=-18.2219,[97888128]=-158.877,[97888152]=58.1246,[97888179]=-209.866,[97888512]=-3.35291,[97888514]=-21.1124,[97888515]=-137.598,[97888517]=-216.905,[97888536]=-45.6058,[97888560]=-24.3405,[97888563]=-189.478,[97888564]=-24.1195,[97888565]=-348.265,[97888586]=1.83518,[97888587]=-41.4079,[97888896]=-8.57558,[97889280]=-120.808,[97889330]=-226.816,[97889332]=-82.0854,[97889664]=-15.3539,[97889666]=-194.929,[97889667]=-9.63221,[97889668]=-41.0633,[97889669]=-33.3069,[97889688]=-124.758,[97889690]=-101.887,[97889712]=-3.98726,[97889714]=-86.0812,[97889715]=-63.9721,[97889716]=-167.671,[97889717]=5.25194,[97889739]=7.45257,[97889740]=9.15713,[97892736]=-46.5988,[97892737]=6.29991,[97892787]=3.53857,[97893120]=-0.430325,[97893122]=8.269,[97893123]=6.37465,[97893145]=-0.399914,[97893168]=-47.2495,[97893169]=-18.8792,[97893172]=-54.3489,[97893173]=0.759501,[97893195]=24.5689,[97893504]=18.7851,[97893552]=-14.9046,[97893555]=-15.3085,[97893912]=-9.86407,[97893963]=1.76414,[97894272]=-40.2259,[97894273]=-83.0464,[97894274]=-6.11873,[97894275]=3.64552,[97894277]=3.25585,[97894320]=-57.1431,[97894321]=-28.8183,[97894323]=2.43834,[97894324]=-55.3006,[97894325]=-19.7102,[97894347]=7.52748,[97897011]=-8.02322,[97897344]=0.35965,[97897395]=-7.64446,[97897728]=-6.89506,[97897729]=-1.58203,[97897730]=4.88145,[97897776]=-12.0102,[97897779]=-48.4336,[97897803]=-0.0624506,[97897804]=-0.0708624,[97898881]=10.3425,[97898882]=-43.4365,[97898928]=-39.6282,[97898929]=0.772792,[97898931]=-2.86265,[97898954]=-5.23157,[97898955]=-2.31003,[97915392]=75.1181,[97916232]=3.56427,[97917313]=-19.1138,[97917314]=-5.98416,[97917315]=-10.4327,[97917317]=6.05728,[97917336]=-8.50805,[97917384]=-32.1377,[97917385]=9.0517,[97920000]=24.3719,[97920384]=-5.0067,[97920385]=29.2372,[97920408]=17.3113,[97920768]=-3.77345,[97921920]=46.2679,[97921921]=3.65455,[97921922]=-1.54772,[97921923]=-14.0591,[97921992]=4.15549,[97921994]=0.515545,[97925376]=1.80763,[97925424]=1.37574,[97926528]=-14.8197,[97926529]=20.6343,[97926600]=7.77965,[97931136]=-0.407156,[97931138]=-72.8198,[97931139]=-31.0732,[97931140]=-35.3649,[97931160]=3.73403,[97931187]=6.03566,[97934592]=53.7426,[97935744]=44.9757,[97935795]=6.18304,[97935819]=4.74734,[97943808]=-3.95093,[97943810]=-76.6432,[97943812]=-161.237,[97943813]=-69.7774,[97943859]=-6.76372,[97943860]=-42.8302,[97943882]=2.90674,[97943883]=-34.361,[97943884]=-0.65118,[97944192]=-11.3068,[97944960]=-143.425,[97944962]=-739.599,[97944963]=-31.5102,[97944964]=-117.256,[97944965]=-88.3134,[97945008]=-437.853,[97945010]=-739.269,[97945011]=-187.911,[97945013]=-671.34,[97945034]=-420.373,[97945035]=-128.855,[97945036]=-293.917,[97947648]=2.93982,[97948416]=-13.8676,[97948417]=3.71262,[97948419]=-11.5391,[97948420]=-13.876,[97948467]=-22.2312,[97948469]=-4.21564,[97948490]=7.70774,[97948491]=-16.7968,[97949568]=-70.4383,[97949569]=-12.2873,[97949570]=-65.5248,[97949571]=-14.7576,[97949572]=-25.9026,[97949573]=-152.796,[97949592]=-5.23299,[97949616]=-7.63575,[97949617]=-44.3173,[97949618]=-78.5619,[97949619]=-14.6747,[97949642]=0.487015,[97949643]=-31.0538,[97949644]=-67.6692,[97952691]=-0.294694,[97953024]=-91.8538,[97953025]=-1.53449,[97953026]=-58.3346,[97953027]=-119.963,[97953072]=-0.133137,[97953073]=-10.7672,[97953075]=-16.9274,[97954176]=-43.3883,[97954177]=-7.05553,[97954178]=3.2516,[97954224]=-69.5019,[97954227]=7.64173,[97971457]=130.814,[97971458]=-6.96322,[97971480]=20.5366,[97971528]=57.3898,[97971529]=42.7813,[97972608]=-3.88021,[97972609]=32.1297,[97972656]=-54.9683,[97972657]=10.0572,[97972680]=43.3041,[97972681]=25.4367,[97976064]=-9.38338,[97976065]=21.869,[97976112]=3.51231,[97976136]=64.0885,[97977217]=64.5176,[97977264]=27.4495,[97977289]=63.9114,[97977291]=-1.21865,[97980720]=-16.9784,[97981872]=42.0198,[97984896]=-5.60713,[97984898]=-3.30255,[97984947]=12.6476,[97985280]=-159.141,[97985282]=-110.126,[97985283]=-19.2257,[97985331]=123.76,[97985354]=13.0997,[97985739]=16.9925,[97986048]=4.12753,[97986099]=8.34265,[97986123]=0.411417,[97986432]=23.3713,[97986434]=6.98932,[97986435]=5.23566,[97986437]=13.5689,[97986456]=64.2877,[97986483]=22.669,[97986506]=0.051284,[97986507]=-39.4915,[97986508]=29.7263,[97989504]=40.6853,[97989889]=58.9057,[97989891]=11.7395,[97989912]=86.8612,[97989913]=8.16667,[97989939]=44.6726,[97989963]=60.4922,[97989964]=7.63714,[97990656]=20.9063,[97990680]=3.6018,[97990731]=7.44934,[97991040]=100.847,[97991044]=3.40414,[97991064]=87.1448,[97991091]=9.6469,[97991115]=8.00924,[97994163]=0.316097,[97994497]=1.00624,[97994520]=1.83559,[97994881]=4.42046,[97995672]=60.8734,[97995723]=42.8185,[97998410]=-22.0995,[97998720]=0.084706,[97998722]=-215.38,[97998723]=-71.4612,[97998746]=-86.3871,[97999104]=-10.9179,[97999106]=-344.793,[97999107]=-173.175,[97999109]=-445.924,[97999152]=-17.9958,[97999154]=-411.978,[97999155]=-29.3762,[97999178]=-13.4519,[97999179]=-22.8493,[97999538]=-89.6158,[97999872]=-121.675,[97999874]=-11.7478,[97999875]=-139.296,[97999876]=-24.4345,[97999920]=-9.12359,[97999922]=0.302597,[97999923]=-775.036,[97999947]=6.33713,[98000256]=-238.243,[98000258]=-141.851,[98000259]=-32.132,[98000260]=-366.817,[98000261]=-312.247,[98000284]=-615.114,[98000304]=-22.0435,[98000306]=-62.249,[98000307]=-444.85,[98000308]=-200.351,[98000309]=-58.0519,[98000330]=11.8285,[98000331]=-34.7667,[98000332]=-266.746,[98002944]=-1.70946,[98002945]=-16.325,[98002949]=2.64226,[98002996]=-0.498599,[98003328]=-2.63016,[98003330]=-4.09872,[98003352]=4.14756,[98003376]=-94.3981,[98003377]=4.08084,[98003379]=-15.6779,[98003381]=-6.39194,[98003402]=-73.4392,[98003403]=-18.922,[98003712]=11.6291,[98003713]=-17.7179,[98003714]=-6.49692,[98003715]=-117.264,[98003716]=-4.0346,[98003717]=-14.9225,[98003736]=11.956,[98003737]=-29.8424,[98003760]=-28.4256,[98003761]=-145.003,[98003762]=-76.4477,[98003763]=-14.0107,[98003764]=-2.96585,[98003786]=-4.03276,[98003787]=-13.9388,[98003788]=-1.53789,[98004096]=-1.46751,[98004097]=9.87623,[98004480]=-23.4132,[98004481]=-29.3274,[98004482]=-0.0028537,[98004504]=-8.72019,[98004531]=-1.73299,[98004554]=-0.863968,[98004555]=-5.99531,[98004864]=-160.062,[98004865]=-66.5528,[98004866]=-76.9366,[98004867]=-1.8487,[98004868]=-54.4504,[98004869]=-15.6866,[98004888]=-35.3163,[98004913]=-28.1928,[98004914]=-40.8656,[98004915]=-30.8558,[98004916]=-72.1017,[98004917]=-35.7496,[98004938]=12.9881,[98004939]=-5.1369,[98007627]=0.740635,[98007936]=-8.08521,[98007941]=-3.11539,[98007960]=0.227558,[98007961]=-2.98226,[98007987]=-7.2491,[98008011]=3.36692,[98008320]=-2.28298,[98008323]=-18.2438,[98008371]=-5.36304,[98008394]=-2.93754,[98008395]=-0.52699,[98008705]=3.77707,[98008755]=-0.140506,[98009088]=-14.6615,[98009112]=-3.16753,[98009139]=-3.23191,[98009163]=-5.58501,[98009472]=0.819965,[98009496]=4.62702,[98009520]=3.39757,[98009523]=0.133214,[98009546]=5.21058,[98009547]=44.3891,[98026368]=-0.100478,[98026416]=19.7312,[98026440]=-2.06915,[98026441]=22.6549,[98026752]=-228.335,[98026753]=45.9505,[98026754]=-134.668,[98026757]=-40.6481,[98026800]=-803.351,[98026801]=7.56607,[98026824]=25.1297,[98027136]=-59.8241,[98027208]=14.2961,[98027592]=2.04325,[98027904]=-83.0523,[98027905]=-29.9828,[98027906]=-73.2811,[98027907]=-133.296,[98027909]=-69.8937,[98027928]=2.90703,[98027931]=-3.47864,[98027952]=-24.5797,[98027953]=-80.7975,[98027954]=-15.9122,[98027955]=1.94786,[98027976]=-15.6027,[98027977]=11.3693,[98027978]=-308.596,[98030976]=5.01858,[98031360]=11.1512,[98031384]=43.0355,[98031408]=44.6733,[98031771]=16.0356,[98032128]=-46.4613,[98032152]=9.85007,[98032512]=5.63791,[98032513]=-13.5899,[98032584]=11.9457,[98032588]=-1.85052,[98032589]=-2.68193,[98035968]=34.5269,[98036016]=-2.87487,[98036040]=24.8561,[98037120]=4.5642,[98037124]=-4.72437,[98037125]=0.0541897,[98040576]=13.8205,[98040578]=-6.14483,[98040579]=-4.18964,[98040651]=22.2203,[98040652]=-8.86066,[98041728]=6.14911,[98041730]=9.68868,[98041732]=7.43242,[98041733]=12.9148,[98041802]=-16.5548,[98041803]=-12.0571,[98041804]=32.0433,[98045184]=35.7498,[98045186]=61.0472,[98046336]=89.5952,[98046338]=5.32431,[98046339]=17.1531,[98046360]=11.0251,[98046387]=1.66163,[98046411]=18.6146,[98049432]=1.07038,[98050944]=5.43082,[98050949]=5.74069,[98054400]=-77.7773,[98054402]=-247.589,[98054403]=-51.7182,[98054404]=-12.301,[98054405]=-328.406,[98054424]=-11.5254,[98054448]=-140.981,[98054450]=-381.236,[98054452]=-2.72374,[98054474]=-514.48,[98054475]=-54.3499,[98054476]=-99.6835,[98055243]=3.95577,[98055552]=-210.847,[98055554]=-228.755,[98055555]=-269.92,[98055556]=-151.018,[98055557]=-124.518,[98055578]=-493.243,[98055600]=-353,[98055602]=-1242.88,[98055603]=-43.3325,[98055604]=-400.356,[98055605]=-452.135,[98055626]=-144.381,[98055627]=-140.812,[98055628]=-60.7055,[98059008]=-9.38235,[98059009]=4.86422,[98059011]=-47.1305,[98059012]=-30.4169,[98059032]=1.03828,[98059056]=-30.4854,[98059057]=-15.9602,[98059058]=-209.21,[98059059]=-50.3922,[98059060]=-5.70025,[98059061]=-9.69276,[98059082]=1.44909,[98059083]=4.53932,[98059084]=12.6501,[98060160]=-108.051,[98060161]=-7.4724,[98060163]=-16.0622,[98060164]=-56.6126,[98060165]=-29.8747,[98060184]=-2.04255,[98060185]=-329.539,[98060208]=-79.0748,[98060209]=0.569278,[98060210]=-88.5285,[98060211]=-30.5777,[98060212]=-8.97078,[98060213]=-8.02012,[98060234]=-3.59671,[98060235]=-7.51322,[98060236]=-55.4482,[98063616]=-72.556,[98063617]=4.43856,[98063619]=-21.3156,[98063620]=-117.605,[98063621]=-69.7456,[98063664]=-39.3934,[98063665]=-51.1242,[98063691]=16.2118,[98064768]=-2.43897,[98064769]=-0.883249,[98064771]=-1.88297,[98064773]=-2.22554,[98064792]=-12.7012,[98064818]=-24.6438,[98064819]=1.04947,[98064842]=-15.1304,[98064843]=-27.4118,[98064844]=-66.0071,[98081736]=2.8458,[98082048]=-78.3089,[98082049]=21.9695,[98082096]=85.2355,[98082120]=47.5283,[98082121]=-44.1546,[98082123]=-8.73706,[98083200]=-62.2001,[98083201]=-170.791,[98083202]=-49.3533,[98083203]=-41.9203,[98083204]=-41.6616,[98083205]=-173.81,[98083248]=-20.2661,[98083249]=-38.9988,[98083250]=-12.5805,[98083272]=-25.2737,[98083273]=11.2802,[98083274]=-60.2333,[98083275]=-196.841,[98083276]=-10.6153,[98083277]=-39.6431,[98086296]=39.991,[98086656]=44.716,[98086704]=5.93224,[98086728]=49.3773,[98086729]=20.7836,[98087424]=7.76225,[98087813]=38.84,[98087856]=-18.1089,[98087883]=17.5815,[98091264]=2.61149,[98095107]=-4.9253,[98095490]=33.9582,[98095872]=0.0595441,[98095874]=0.606506,[98096258]=-29.7763,[98096260]=-48.8964,[98096280]=-18.2428,[98096331]=-27.2148,[98096640]=-13.9146,[98096642]=-90.4319,[98096644]=-23.2723,[98097024]=-17.8938,[98097026]=-195.936,[98097027]=-25.1003,[98097028]=-14.7118,[98097098]=-2.21228,[98099712]=4.67984,[98100096]=-0.793216,[98100097]=-3.18769,[98100098]=25.3207,[98100101]=6.0233,[98100480]=26.0826,[98101248]=-10.45,[98101249]=6.95128,[98101632]=27.3128,[98104320]=15.3576,[98104324]=5.41971,[98105088]=0.599973,[98106240]=59.0384,[98109312]=-52.3474,[98109314]=-140.228,[98109315]=-115.256,[98109363]=-441.114,[98109696]=-170.966,[98109698]=-19.1803,[98109747]=-25.1719,[98109771]=-123.309,[98110080]=-52.564,[98110082]=-19.3099,[98110083]=-96.3049,[98110130]=-174.5,[98110154]=-90.5322,[98110464]=-83.76,[98110466]=-49.7659,[98110467]=-167.805,[98110468]=-50.3231,[98110469]=-171.279,[98110512]=-92.1357,[98110514]=5.4187,[98110538]=-35.9493,[98110539]=-0.494685,[98110540]=-8.62841,[98110848]=-259.588,[98110850]=-32.0462,[98110851]=-7.6833,[98110852]=-27.0912,[98110853]=-133.63,[98110896]=-170.931,[98110898]=-33.405,[98110899]=-24.3383,[98110900]=-6.88869,[98110901]=-413.106,[98110922]=-738.578,[98110923]=-3.9067,[98113536]=-16.834,[98113537]=-23.2941,[98113538]=-11.25,[98113539]=-17.7238,[98113587]=1.24243,[98113611]=9.75212,[98113920]=-5.65068,[98113921]=-14.6275,[98113922]=-20.5501,[98113923]=2.41202,[98113968]=-1.93836,[98113969]=-0.21846,[98113970]=4.77862,[98113971]=-79.1511,[98113994]=31.1168,[98113995]=1.6564,[98114304]=-40.0077,[98114305]=-29.1991,[98114306]=-63.931,[98114307]=-18.8735,[98114308]=-5.81762,[98114309]=-23.858,[98114378]=3.43946,[98114379]=-0.547329,[98114688]=-1.26107,[98114689]=12.0088,[98114736]=6.64588,[98114739]=-3.74101,[98114763]=1.28453,[98115073]=0.280969,[98115075]=-0.491814,[98115077]=-31.0506,[98115096]=-3.46785,[98115121]=-12.1975,[98115148]=-11.2175,[98118148]=-3.06841,[98118149]=-6.86532,[98118193]=-0.340046,[98118195]=-16.131,[98118530]=-17.4817,[98118576]=-11.0475,[98118579]=-10.9018,[98118603]=-3.35212,[98118987]=-3.5542,[98119347]=2.90025,[98119371]=2.22146,[98119681]=0.697531,[98119682]=5.25772,[98119728]=2.43048,[98119755]=-0.0820783,[98120064]=-1.08869,[98137728]=-18.5656,[98138113]=-62.4888,[98138116]=-2.01431,[98141185]=5.07283,[98141208]=4.11883,[98141256]=3.16416,[98141617]=6.45985,[98141953]=26.414,[98142337]=27.0332,[98142720]=1.88924,[98142725]=2.73147,[98142744]=1.1229,[98142792]=4.20398,[98143104]=20.8194,[98145816]=1.47317,[98145864]=-12.1997,[98146176]=0.0283238,[98146180]=-2.66767,[98146200]=-5.24166,[98146204]=4.06178,[98146248]=-15.0406,[98210689]=9.99383,[98211840]=6.44546,[98212224]=6.91416,[98216449]=3.88646,[98216832]=4.93513,[98221440]=-19.8431,[98224512]=2.8952,[98224898]=-0.956357,[98224899]=-0.771301,[98225284]=-19.5805,[98225355]=6.49593,[98225716]=0.0416032,[98226050]=2.64754,[98229120]=0.449213,[98229504]=9.40732,[98230272]=-0.0190047,[98230657]=-1.15494,[98230680]=1.02879,[98252976]=8.42278,[98253336]=4.98044,[98257920]=0.786862,[98257992]=3.60083,[98258304]=2.16712,[98262912]=0.342015,[98262917]=3.83491,[98266368]=77.3872,[98266442]=8.48839,[98267521]=63.0667,[98272203]=8.12895,[98276741]=-144.419,[98285952]=-0.625573,[98304387]=-14.9267,[98308997]=14.3959,[98313600]=1.04672,[98316672]=-1.69546,[98317440]=5.97683,[98317441]=4.62772,[98317445]=7.75199,[98318210]=11.1472,[98318213]=1.21009,[98318283]=-0.473437,[98320896]=24.8083,[98321664]=9.35958,[98321668]=15.8091,[98322048]=22.9034,[98322432]=3.70479,[98322817]=73.0494,[98322818]=8.28417,[98326656]=5.83148,[98327091]=7.22011,[98327424]=10.291,[98330881]=-244.18,[98331650]=7.65841,[98335104]=-1.26405,[98335488]=1.39571,[98336256]=-1.38552,[98336258]=7.74344,[98336280]=0.821241,[98336330]=0.545013,[98336643]=-55.7859,[98336645]=-21.953,[98336693]=-6.35076,[98339713]=0.684781,[98340097]=-11.2671,[98340098]=-1.72462,[98340099]=-4.90429,[98340485]=-2.35539,[98341250]=2.24137,[98341253]=4.4196,[98341323]=4.30584,[98358912]=-0.930835,[98359299]=5.35739,[98359682]=-25.8142,[98362804]=4.97638,[98363905]=-7.16563,[98363976]=6.44324,[98364289]=0.406618,[98367744]=2.13574,[98367768]=1.28012,[98367792]=-3.05404,[98368899]=0.102336,[98373505]=-7.22878,[98373506]=-22.8472,[98373507]=9.60689,[98373508]=-4.21337,[98373509]=13.9204,[98376961]=97.6111,[98378113]=117.901,[98378117]=102.771,[98382720]=46.7615,[98382721]=8.49955,[98387331]=-35.6731,[98390787]=6.74438,[98391555]=-1.99402,[98391939]=3.25892,[98391940]=-19.2443,[98391988]=-14.0849,[98395392]=3.08927,[98395393]=2.52072,[98395394]=-21.9389,[98396545]=2.85501,[98396619]=-7.65639,[98414977]=-19.7264,[98419589]=48.4073,[98423045]=5.59167,[98424192]=11.4903,[98427649]=0.20313,[98427653]=0.202822,[98428416]=8.34995,[98428417]=-27.5609,[98428419]=-4.88783,[98428421]=10.9661,[98428490]=0.795965,[98431493]=7.81406,[98431564]=10.1409,[98431873]=20.1264,[98431896]=15.4641,[98432640]=9.1945,[98433024]=-8.87667,[98433025]=55.3839,[98433408]=2.65079,[98436096]=1.75061,[98436480]=1.00617,[98436484]=1.3309,[98437248]=0.853179,[98442243]=-145.716,[98442245]=-0.282274,[98442314]=-0.620112,[98446464]=18.2959,[98446512]=9.71386,[98446848]=-14.8013,[98446896]=-7.22137,[98447232]=-8.68969,[98447233]=1.00991,[98447283]=-4.26987,[98449920]=-10.2555,[98449995]=1.70058,[98450306]=-25.5692,[98450357]=-8.4195,[98450379]=1.29274,[98451075]=1.37975,[98451457]=4.19145,[98451531]=1.45636,[98451532]=-1.8135,[98451841]=0.362452,[98469506]=-54.1198,[98469889]=-198.533,[98469890]=3.46156,[98469912]=4.74846,[98469961]=3.65184,[98472960]=19.0721,[98473344]=9.05251,[98473729]=16.1733,[98474113]=-2.54147,[98474496]=1.38686,[98474497]=-2.24744,[98474499]=-2.95156,[98474520]=-6.02307,[98474883]=1.60247,[98477952]=0.507017,[98477977]=3.25508,[98478720]=0.112567,[98478768]=3.27327,[98479107]=0.0636757,[98479128]=6.73515,[98479130]=1.76696,[98539392]=7.18371,[98543616]=9.237,[98544000]=49.8484,[98548611]=0.0205284,[98556672]=7.90692,[98556674]=-28.1664,[98557440]=3.28841,[98557826]=-48.4987,[98557899]=-2.16965,[98560512]=3.5918,[98561282]=3.34931,[98561354]=0.420685,[98562048]=3.25432,[98562099]=-4.45128,[98562432]=3.84887,[98580869]=-662.186,[98585544]=0.858861,[98589699]=0.415826,[98598148]=16.7997,[98599296]=34.5637,[98603908]=-0.00760337,[98608516]=-51.2836,[98608563]=-83.519,[98611970]=11.5795,[98613173]=-103.533,[98617729]=5.16562,[98617779]=-5.1391,[98639616]=5.72843,[98652672]=20.3268,[98653056]=2.77413,[98653445]=29.8504,[98653515]=0.853842,[98654209]=6.3312,[98654213]=7.12548,[98654597]=61.4948,[98657283]=2.37441,[98658052]=2.03502,[98663041]=-1.22434,[98663426]=-130.802,[98663427]=1.08787,[98663472]=-2.11348,[98663808]=-28.5012,[98666496]=3.52339,[98666548]=0.795909,[98667265]=0.143084,[98667650]=6.96555,[98668035]=-15.3781,[98668421]=13.994,[98668465]=-6.4768,[98671104]=3.9264,[98671489]=-12.2961,[98671493]=3.63807,[98671873]=1.33554,[98672691]=-2.78444,[98672715]=0.298389,[98673027]=-1.16457,[98691073]=2.26086,[98695728]=1.29591,[98696066]=-6.47832,[98699136]=-0.00160486,[98700288]=5.02093,[98705281]=43.6195,[98705282]=-96.79,[98705283]=-6.496,[98705285]=-43.0006,[98708736]=69.908,[98709889]=12.8614,[98709892]=17.3412,[98709893]=68.7621,[98713344]=0.578869,[98719106]=-154.034,[98719108]=-89.9863,[98722563]=-7.69212,[98722565]=12.6001,[98722611]=8.13839,[98723712]=-6.95205,[98723714]=-90.2064,[98727169]=-3.38329,[98727171]=-0.202017,[98727172]=-6.09347,[98727173]=1.71504,[98728320]=-4.17924,[98728321]=14.2975,[98728322]=-59.3628,[98728395]=-9.3814,[98746753]=-43.8025,[98763264]=14.795,[98763648]=40.8389,[98763651]=2.56661,[98764083]=1.134,[98764107]=-1.56343,[98764467]=2.28389,[98764491]=6.37201,[98764800]=22.2854,[98767877]=1.81446,[98768256]=0.80525,[98773632]=-36.2505,[98773681]=0.234984,[98773683]=-7.6055,[98773685]=0.342758,[98773707]=3.68265,[98773708]=0.241405,[98774020]=-32.3526,[98774064]=-35.7158,[98774067]=-654.059,[98774403]=-44.4076,[98774451]=-0.331036,[98777088]=-0.822244,[98777476]=1.65717,[98778240]=5.36612,[98778288]=5.12054,[98778626]=-10.9228,[98778628]=-2.65897,[98778629]=-8.65008,[98781696]=-5.24104,[98781699]=-0.767889,[98781701]=-0.51742,[98781721]=-0.416639,[98782080]=0.816559,[98782081]=0.458351,[98782129]=-0.645561,[98782465]=-2.67637,[98782848]=0.175744,[98783233]=-12.7574,[98783308]=0.207496,[98783617]=-1.3913,[98801352]=4.7948,[98801666]=-12.9507,[98801713]=0.953962,[98802053]=-11.5206,[98804736]=0.75512,[98804737]=13.4381,[98805888]=-109.822,[98805889]=-21.8577,[98805960]=4.42398,[98806272]=4.9402,[98806275]=2.10188,[98806277]=1.64394,[98806320]=-0.769943,[98806344]=-21.695,[98806345]=-28.5352,[98806349]=1.14095,[98806656]=5.02402,[98809348]=1.11702,[98809371]=-10.5261,[98809392]=-13.8193,[98809728]=3.12055,[98810113]=1.34428,[98810496]=2.5971,[98810880]=3.99595,[98810883]=4.17451,[98810885]=1.54544,[98810929]=1.86245,[98810931]=-10.6719,[98884660]=-0.103324,[98885040]=-0.101926,[98888064]=-0.984081,[98888883]=4.76703,[98889267]=-7.26969,[98894209]=-2.86257,[98916864]=-9.28788,[98921472]=4.44266,[98921477]=5.18975,[98944945]=-7.70697,[98948352]=-2.49056,[98981765]=9.33306,[98984832]=-0.894056,[98985984]=2.11557,[98989056]=2.56194,[98989440]=1.2928,[98989514]=-1.39211,[98989824]=0.288924,[98999810]=6.97179,[98999882]=7.08834,[99000192]=2.52404,[99000268]=4.23281,[99003265]=-0.00898253,[99003649]=4.18604,[99003723]=4.73607,[99004418]=0.548651,[99004800]=1.25003,[99022512]=4.57397,[99022849]=-13.4589,[99022897]=-12.3734,[99023237]=-61.3443,[99027480]=-13.5026,[99027504]=-11.0859,[99027845]=9.6542,[99030912]=1.21638,[99031297]=0.764128,[99032067]=1.35953,[99032448]=1.25268,[99037058]=-72.2306,[99037059]=16.3541,[99041664]=38.1096,[99045120]=3.72866,[99046346]=8.30233,[99054337]=-11.9699,[99054339]=2.01154,[99055490]=-13.1446,[99058944]=11.9567,[99060097]=3.87849,[99078532]=-58.5651,[99082752]=1.93008,[99083137]=0.352766,[99083210]=0.810397,[99086595]=2.8484,[99087360]=-4.84201,[99087744]=0.0196791,[99087749]=0.0557358,[99087816]=8.36525,[99095425]=-0.557591,[99095429]=-0.702882,[99096577]=1.22609,[99096581]=1.61422,[99099648]=1.9597,[99100032]=0.772509,[99100800]=1.49348,[99100875]=1.13256,[99110403]=7.83024,[99110405]=-9.61514,[99110474]=-10.7744,[99110833]=0.262637,[99110834]=-6.32916,[99110859]=-31.0999,[99110860]=0.337735,[99113858]=-8.33454,[99115012]=0.504816,[99133441]=4.32214,[99136517]=6.76586,[99137669]=-10.4043,[99137712]=-25.733,[99138049]=2.47115,[99138072]=-55.187,[99138075]=-7.9307,[99138098]=-14.556,[99138101]=-29.418,[99138432]=0.283298,[99141528]=2.49621,[99142728]=-3.70333,[99216003]=-2.81173,[99216771]=0.838299,[99216816]=-11.1381,[99219484]=-1.35225,[99221378]=-9.13325,[99224064]=-0.0554043,[99224832]=0.453384,[99243650]=2.58806,[99244104]=1.49551,[99244488]=-6.77824,[99247874]=-2.26985,[99249025]=-5.55711,[99252096]=-0.0246197,[99272066]=-17.2009,[99276722]=0.820343,[99299716]=-165.749,[99303172]=-1.74849,[99304322]=-90.2567,[99304325]=-3.33984,[99307776]=-0.042111,[99327027]=-1.62964,[99327365]=-1.26193,[99330432]=3.30734,[99330820]=8.63908,[99331585]=2.26037,[99331586]=4.5171,[99331635]=-5.59047,[99334657]=4.67107,[99335041]=-12.4523,[99335042]=-0.258031,[99335043]=0.627823,[99335114]=-0.0513823,[99335424]=1.75568,[99336192]=1.49018,[99336195]=-3.40637,[99336576]=1.45344,[99336603]=0.833931,[99336651]=0.87502,[99354628]=-0.730941,[99355009]=-21.7673,[99355013]=-123.483,[99358083]=6.35899,[99358467]=9.21212,[99359618]=-24.0606,[99359619]=-4.36373,[99363073]=-2.47562,[99368834]=-2.45794,[99368837]=10.1836,[99371904]=9.68967,[99372288]=42.7586,[99373441]=28.7065,[99373443]=9.95072,[99376896]=1.06082,[99382659]=-46.3838,[99386115]=7.13848,[99387265]=-71.9865,[99387266]=-82.3923,[99387338]=-15.9016,[99390722]=5.8728,[99390795]=0.327557,[99391104]=0.622012,[99391873]=0.933861,[99410309]=4.28541,[99413762]=-152.105,[99413765]=6.51153,[99414915]=13.7297,[99414985]=-2.82401,[99419592]=-3.52937,[99427200]=4.62966,[99428352]=12.5873,[99431424]=1.66199,[99437186]=-31.1758,[99437187]=-13.0961,[99437235]=-9.97644,[99440641]=3.93782,[99440664]=-1.05111,[99441027]=-21.0758,[99441028]=1.81025,[99441075]=2.32363,[99441409]=1.16862,[99441793]=3.93978,[99441866]=-7.38664,[99442176]=0.0413575,[99442179]=3.02579,[99442200]=-9.8161,[99442634]=5.32443,[99445633]=-2.22003,[99445683]=-14.5054,[99446400]=0.599761,[99446475]=0.330944,[99446784]=-2.43073,[99447168]=-2.59131,[99468289]=-0.649999,[99468672]=0.0927346,[99468675]=-0.5174,[99469826]=15.8568,[99470209]=-7.48363,[99470233]=-5.71096,[99472896]=0.841292,[99473328]=-2.05083,[99474048]=3.3669,[99474050]=4.37979,[99534336]=2.57052,[99534339]=1.24617,[99534411]=3.64887,[99534720]=41.7984,[99534725]=118.097,[99534795]=4.23142,[99537792]=22.4242,[99537867]=2.78942,[99538227]=6.88986,[99539328]=70.8222,[99548160]=15.5433,[99548165]=9.15194,[99548544]=-2.38792,[99548546]=-160.202,[99548547]=11.8811,[99548548]=8.24781,[99548619]=0.990253,[99551232]=13.3796,[99551616]=14.2718,[99551667]=5.54915,[99552002]=49.6891,[99552051]=4.72116,[99552384]=2.36033,[99552768]=11.2796,[99552771]=6.23081,[99552819]=5.42676,[99553152]=27.9156,[99553153]=2.46729,[99553200]=-0.251689,[99553203]=2.88367,[99556275]=1.46574,[99557835]=0.836427,[99575808]=3.92006,[99576193]=6.91012,[99576196]=3.48835,[99579264]=0.764494,[99580420]=0.435238,[99580464]=0.593078,[99590016]=49.7541,[99590019]=6.33635,[99590021]=4.18246,[99593472]=98.2084,[99594624]=11.6782,[99603842]=-276.549,[99603844]=18.5355,[99603845]=-48.9911,[99607297]=28.2427,[99607347]=2.92369,[99608448]=18.4068,[99608449]=1.24617,[99608499]=-9.49028,[99608523]=-0.312401,[99643392]=2.97778,[99643396]=2.28126,[99644619]=2.63392,[99644930]=8.10761,[99644952]=4.22618,[99644954]=5.30574,[99644979]=2.01422,[99645314]=87.5707,[99645315]=0.226117,[99645336]=21.8089,[99645340]=2.50024,[99645386]=46.302,[99645387]=44.8554,[99648384]=45.2345,[99648435]=3.13094,[99648768]=21.2098,[99648792]=8.88358,[99648817]=6.55505,[99648843]=21.2516,[99649536]=23.9753,[99649920]=66.1728,[99649944]=5.63685,[99649971]=12.9419,[99649995]=3.65561,[99649996]=4.75335,[99657986]=1.2181,[99658032]=2.91403,[99658752]=-4.50207,[99658757]=-5.72058,[99658800]=5.94155,[99659136]=-134.489,[99659139]=13.6023,[99659141]=7.66542,[99659160]=2.42579,[99659162]=8.08991,[99659164]=1.54595,[99659187]=3.6408,[99659210]=8.06289,[99661824]=14.3905,[99661899]=4.33199,[99662209]=28.3975,[99662211]=1.11809,[99662232]=0.30874,[99662235]=0.891159,[99662259]=0.700289,[99662283]=8.3727,[99662592]=32.6893,[99662616]=35.9434,[99662643]=11.5446,[99662667]=3.92632,[99662976]=-0.989825,[99663384]=-5.66658,[99663411]=3.90525,[99663435]=7.32442,[99663744]=24.7869,[99663768]=-34.7637,[99663795]=-13.2852,[99663796]=-5.27149,[99663818]=-8.87341,[99663819]=-11.2583,[99667200]=4.05444,[99686789]=8.47831,[99686808]=26.9756,[99686832]=4.53792,[99689880]=4.51995,[99690240]=23.2059,[99690242]=3.02758,[99691008]=14.0547,[99691080]=-2.20241,[99691467]=-1.69723,[99699456]=9.98216,[99699461]=3.74312,[99700608]=109.239,[99700612]=0.956641,[99700632]=10.2562,[99700659]=5.54997,[99700682]=8.80377,[99700683]=6.7909,[99704066]=6.61362,[99704139]=4.93028,[99705216]=51.193,[99705266]=1.0904,[99713280]=1.99212,[99713285]=0.366682,[99713331]=2.60395,[99713332]=1.63106,[99714435]=-36.029,[99714436]=0.0959447,[99714437]=16.834,[99714456]=-0.26201,[99714507]=10.5693,[99717888]=3.93622,[99717891]=-4.4455,[99717912]=-10.7708,[99717939]=2.28555,[99717963]=5.67634,[99719040]=0.693333,[99719045]=-14.9792,[99719064]=-11.5861,[99719065]=-7.82833,[99719091]=-7.51678,[99719114]=0.0326586,[99719115]=-28.4137,[99719116]=-16.5097,[99723672]=0.113325,[99723722]=0.15068,[99723723]=1.35884,[99742080]=19.0771,[99745536]=105.411,[99745608]=3.80808,[99754443]=3.39042,[99754752]=2.61404,[99755136]=26.0183,[99755520]=7.76581,[99755904]=-12.325,[99755906]=18.3711,[99755978]=0.563348,[99758592]=10.3818,[99758976]=10.3474,[99759027]=0.737593,[99759051]=5.59458,[99760128]=8.71381,[99767808]=-1.16219,[99767812]=-1.49841,[99768960]=6.5437,[99768962]=-204.43,[99768963]=2.93051,[99769011]=-155.28,[99769035]=-118.036,[99769346]=-43.2877,[99769347]=1.91003,[99769348]=0.295275,[99769419]=-9.71507,[99769731]=3.8732,[99769802]=-36.5522,[99772416]=5.36099,[99772418]=4.61339,[99772419]=3.43668,[99772421]=1.37017,[99772800]=30.8917,[99772851]=1.88156,[99772875]=-19.8247,[99773621]=3.65295,[99773952]=12.4996,[99774026]=-9.48631,[99774028]=-7.23299,[99774337]=16.341,[99777024]=-3.25193,[99777408]=-1.9195,[99777409]=-0.334154,[99777412]=-2.49487,[99777792]=1.68311,[99795840]=-9.58305,[99795841]=6.80102,[99796608]=44.1548,[99796612]=-89.7311,[99796992]=6.88808,[99797016]=7.41966,[99797040]=0.867883,[99797376]=23.5951,[99800064]=100.714,[99800065]=5.31302,[99800448]=9.72816,[99800451]=5.54308,[99801600]=-54.3298,[99801672]=-5.6961,[99801985]=4.88405,[99866112]=9.75585,[99866496]=52.5375,[99866498]=16.3072,[99869568]=1.55725,[99869643]=0.818229,[99869952]=9.00595,[99870027]=0.67659,[99871106]=29.6057,[99871108]=8.65091,[99879578]=8.76726,[99879936]=3.7515,[99879938]=2.75299,[99879939]=-22.5496,[99879941]=0.725456,[99880011]=4.39565,[99880322]=42.1457,[99880324]=-17.3388,[99880368]=-1.39032,[99880373]=5.27649,[99880395]=3.38797,[99883008]=5.62757,[99883059]=3.85019,[99883392]=10.9081,[99883779]=44.9421,[99883824]=1.23088,[99884544]=4.40876,[99884547]=0.825209,[99884548]=3.38956,[99884930]=1.65187,[99884979]=13.5734,[99885003]=1.58366,[99888408]=2.53534,[99907248]=4.90226,[99907584]=5.7185,[99907968]=2.46794,[99907992]=7.15028,[99908016]=3.35004,[99911040]=1.00572,[99911064]=1.33009,[99912193]=4.17497,[99921794]=32.1122,[99925248]=4.96644,[99925323]=0.905383,[99935616]=-131.958,[99935618]=-179.497,[99935619]=4.51718,[99935620]=-66.1624,[99935621]=-43.664,[99935664]=2.58024,[99935691]=1.18462,[99939072]=26.5187,[99939074]=5.71863,[99939077]=1.83434,[99940224]=12.3047,[99940226]=-7.02212,[99944833]=0.623898,[99966720]=7.65523,[99967899]=0.797134,[99976320]=4.75276,[99976324]=0.732829,[99976708]=0.599924,[99976755]=3.65507,[99977088]=54.4577,[99977090]=2.70342,[99977093]=-2.04481,[99977139]=11.8364,[99977164]=6.34772,[99980160]=3.1838,[99980211]=2.05889,[99980235]=12.871,[99980544]=46.134,[99980546]=2.655,[99980548]=24.3232,[99980568]=8.86882,[99980595]=19.3781,[99980597]=12.3054,[99980619]=12.3023,[99981312]=6.75357,[99981696]=80.948,[99981701]=3.00363,[99981720]=31.9441,[99981747]=24.3418,[99981771]=19.6892,[99989786]=-66.1782,[99990148]=0.119021,[99990528]=12.0746,[99990533]=12.8104,[99990579]=-23.7675,[99990603]=-2.67345,[99990604]=7.41831,[99990912]=-49.8066,[99990915]=-177.885,[99990917]=-8.31729,[99990936]=11.438,[99990960]=-1.67566,[99990963]=-1.67897,[99990987]=-20.7979,[99993984]=19.2253,[99993986]=3.94391,[99993987]=6.12245,[99994008]=-4.19518,[99994035]=1.48216,[99994059]=-0.319394,[99994369]=3.18763,[99994371]=1.96876,[99994372]=24.5351,[99994392]=10.2068,[99994393]=-7.41724,[99994419]=11.7838,[99994442]=14.3797,[99995140]=0.607188,[99995184]=6.47013,[99995210]=1.63394,[99995522]=13.2032,[99995545]=-13.6648,[99995568]=5.23547,[99995594]=-11.727,[99995595]=-2.26168,[100018177]=12.3715,[100018224]=5.09516,[100018560]=-4.61346,[100018608]=4.09088,[100021704]=4.41633,[100021706]=0.956659,[100023168]=9.58433,[100023220]=-1.3133,[100023240]=4.56683,[100031306]=5.49118,[100032384]=60.4286,[100032386]=1.74136,[100032388]=3.42901,[100032389]=8.11846,[100032408]=4.93143,[100035840]=31.3509,[100035845]=10.666,[100035915]=5.76848,[100036992]=59.6015,[100036997]=5.61702,[100037043]=0.616526,[100046211]=-11.562,[100046213]=-16.4283,[100046232]=-9.03855,[100046258]=-8.8395,[100046282]=-81.6629,[100046284]=-72.9493,[100049280]=-14.3297,[100049664]=-101.047,[100049668]=-2.61791,[100049739]=-16.4513,[100050432]=0.717288,[100050816]=-3.80911,[100050817]=-17.7353,[100050818]=2.5927,[100050819]=-33.9969,[100050841]=0.199769,[100050845]=1.7299,[100050867]=4.94561,[100050868]=-3.04427,[100050891]=-11.2008,[100073856]=7.92047,[100073858]=16.0115,[100073882]=7.19173,[100073928]=-21.8459,[100073930]=-18.0659,[100077384]=5.73756,[100078464]=5.39393,[100078488]=2.05416,[100078536]=2.61956,[100078537]=0.920683,[100086912]=37.3785,[100086987]=3.66163,[100087298]=20.7754,[100087371]=2.81,[100087680]=24.5277,[100087755]=0.412454,[100090368]=19.2516,[100090371]=6.39011,[100090752]=11.8634,[100090753]=1.03304,[100090827]=5.98118,[100091136]=16.0206,[100091594]=23.5248,[100091596]=18.1878,[100091908]=18.7859,[100092290]=20.7227,[100099586]=3.47447,[100099971]=2.42402,[100099972]=0.448209,[100100354]=2.27054,[100100739]=5.57329,[100101120]=-43.1867,[100101122]=-25.7776,[100101124]=-133.221,[100101504]=-21.0451,[100101555]=0.676449,[100104192]=31.3335,[100104197]=0.635002,[100104267]=4.62769,[100104576]=7.91155,[100104579]=-14.7782,[100104580]=2.7094,[100104627]=3.12387,[100104651]=6.44314,[100104960]=8.44836,[100104961]=1.2774,[100104963]=2.39455,[100104984]=1.27369,[100105011]=1.36647,[100105344]=-1.8781,[100105345]=0.265735,[100105418]=7.38377,[100105728]=-32.7656,[100105729]=2.46011,[100105732]=27.1597,[100105733]=0.392968,[100105752]=1.30081,[100105753]=0.334287,[100105802]=1.81921,[100106113]=0.299166,[100106187]=1.38449,[100109184]=-0.868529,[100128384]=12.6039,[100128389]=-67.5765,[100128432]=-0.128207,[100128768]=0.72921,[100128770]=-11.7522,[100128772]=-51.204,[100131840]=12.4765,[100132224]=37.5285,[100132248]=6.48942,[100132608]=7.50487,[100132992]=-8.49756,[100132994]=-3.64191,[100133064]=16.1386,[100133065]=12.469,[100133069]=9.68018,[100133376]=20.4053,[100133377]=-3.25423,[100133400]=4.87557,[100133424]=3.74976,[100133760]=12.9223,[100133761]=0.80387,[100196352]=1.33239,[100197888]=14.2704,[100198347]=4.0831,[100202496]=5.25706,[100211328]=6.76298,[100211715]=8.7659,[100211763]=1.85169,[100212096]=-465.395,[100212097]=-5.29023,[100212147]=1.43567,[100214784]=6.2409,[100215168]=15.75,[100215219]=2.07783,[100215243]=2.60141,[100215552]=0.326102,[100215603]=0.519142,[100216011]=0.913067,[100216320]=7.92745,[100216704]=7.80602,[100216780]=3.04602,[100219851]=1.11101,[100239360]=41.5752,[100239384]=8.2249,[100243248]=1.25653,[100252417]=1.99985,[100253568]=1.90573,[100253569]=28.1293,[100253570]=9.01747,[100253643]=4.72856,[100253644]=2.41151,[100257024]=107.894,[100267397]=22.1735,[100267467]=1.77689,[100267468]=2.96848,[100270848]=51.5024,[100270899]=1.39371,[100272004]=15.5479,[100272075]=2.33035,[100306944]=1.75191,[100308096]=29.4526,[100308097]=8.25709,[100308481]=19.6307,[100308866]=19.6559,[100308868]=2.04965,[100311936]=28.4106,[100311938]=14.4304,[100311939]=8.10176,[100312320]=19.471,[100313088]=20.5091,[100320768]=-18.084,[100320769]=-12.9872,[100321587]=3.90939,[100322305]=0.814603,[100322306]=1.08306,[100322354]=4.73489,[100322379]=7.24891,[100322688]=1.30311,[100325376]=8.70391,[100325427]=17.9931,[100325760]=6.90512,[100326144]=3.52078,[100326168]=0.411971,[100326219]=-6.21843,[100326912]=-0.508761,[100326913]=3.48288,[100327297]=-14.0601,[100327301]=-14.3976,[100327347]=-13.5007,[100330368]=-0.48533,[100330752]=1.55361,[100349568]=27.6677,[100349572]=21.2307,[100349976]=6.34279,[100350341]=17.5096,[100353792]=8.53193,[100363008]=7.19697,[100363392]=24.9366,[100364161]=95.2443,[100364162]=25.7482,[100364165]=55.1715,[100364235]=17.0994,[100364236]=8.73106,[100367232]=4.94163,[100367616]=104.245,[100368768]=103.096,[100376832]=-27.3561,[100376883]=34.2823,[100377984]=-113.48,[100377985]=-83.2102,[100377988]=-2.75989,[100377989]=-13.4399,[100381440]=6.62529,[100381444]=2.81416,[100381491]=-7.33161,[100382593]=14.2649,[100382597]=4.98185,[100386048]=-13.8213,[100405632]=-274.74,[100405704]=7.27704,[100409088]=3.61085,[100409858]=-10.8663,[100410243]=37.3268,[100418688]=19.8008,[100418691]=3.41268,[100419073]=1.64173,[100419147]=21.9196,[100422528]=26.3816,[100422552]=5.85506,[100423296]=0.796686,[100423680]=39.9147,[100423685]=7.90444,[100423731]=0.530854,[100431360]=-18.8277,[100431744]=6.04725,[100431748]=-0.712464,[100431749]=1.5185,[100432128]=1.21625,[100432920]=5.79837,[100432947]=4.88583,[100432970]=-7.71485,[100432971]=-12.4863,[100433280]=0.331235,[100433309]=-0.865593,[100433355]=-11.9313,[100435968]=6.64676,[100436352]=4.39178,[100436354]=-13.2119,[100436376]=1.20173,[100436427]=1.43105,[100436736]=2.80777,[100436787]=-5.81855,[100437504]=27.115,[100437507]=-0.522064,[100437555]=2.80386,[100437579]=2.24737,[100437889]=-1.10265,[100459392]=-12.0115,[100459393]=3.94843,[100460160]=4.36751,[100460546]=30.1748,[100460548]=3.35717,[100460549]=9.22325,[100460616]=17.0623,[100460617]=7.19454,[100460621]=9.47896,[100464000]=5.9232,[100464005]=4.03334,[100465152]=-36.5721,[100465153]=-8.28181,[100465157]=-10.5647,[100529664]=3.98511,[100530048]=69.951,[100530053]=6.55766,[100530123]=8.50182,[100533120]=2.32898,[100533504]=2.11351,[100534656]=10.6771,[100543104]=4.28815,[100543488]=7.86786,[100543541]=0.0286776,[100543563]=13.2182,[100543873]=-807.298,[100543875]=0.00622691,[100543922]=18.2027,[100546560]=6.68545,[100546611]=5.1809,[100546636]=1.44939,[100546945]=23.2422,[100547328]=19.1616,[100547379]=1.03469,[100548096]=-0.457235,[100548484]=-0.331169,[100548485]=16.5356,[100548531]=-0.0847604,[100548556]=-0.13239,[100551552]=4.11234,[100553090]=-0.0184574,[100571136]=-1.64104,[100571520]=1.88758,[100574592]=2.50038,[100575744]=2.9625,[100585344]=28.3218,[100585345]=-3.05311,[100585349]=11.7842,[100588800]=2.55266,[100588875]=7.54919,[100589952]=2.55954,[100590027]=17.727,[100598784]=-4.71725,[100599168]=-252.995,[100599170]=0.227578,[100599171]=-46.0464,[100599172]=13.6332,[100599173]=13.9563,[100602624]=16.8855,[100602675]=0.698368,[100603777]=5.83339,[100603779]=-0.511814,[100603780]=1.51064,[100607232]=1.93909,[100630320]=1.61065,[100631424]=14.905,[100631426]=3.54996,[100631496]=5.93142,[100639947]=5.99983,[100640257]=9.02989,[100640330]=8.49415,[100640640]=-91.306,[100640641]=8.03419,[100640642]=-8.17549,[100640644]=5.77708,[100643328]=1.23405,[100643330]=4.796,[100643712]=6.3677,[100644096]=18.4395,[100644864]=27.5236,[100645248]=41.0975,[100654082]=11.7382,[100654083]=3.15443,[100654085]=-19.3519,[100654131]=3.17922,[100654466]=-79.3763,[100654469]=26.0487,[100654515]=1.71534,[100657152]=38.3164,[100657176]=4.73619,[100657203]=2.17246,[100657536]=15.1741,[100657587]=1.74927,[100657921]=3.40728,[100657923]=0.787982,[100658304]=0.473457,[100658689]=0.321604,[100658693]=0.44616,[100659075]=9.72704,[100680580]=1.1276,[100682112]=9.85196,[100684800]=3.97241,[100685184]=7.35121,[100686340]=3.20841,[100695936]=88.073,[100695937]=47.4115,[100695938]=84.9548,[100695939]=3.81904,[100699392]=45.7718,[100699397]=17.7022,[100699467]=7.26467,[100700547]=92.5367,[100700549]=90.7142,[100709760]=-1027.85,[100709761]=-93.284,[100709762]=-4.94733,[100709765]=-303.134,[100713217]=-11.9951,[100713220]=1.48325,[100713221]=21.6785,[100713267]=3.82378,[100714372]=8.73936,[100714396]=-0.237607,[100714419]=-0.281851,[100714444]=0.364818,[100718977]=17.7049,[100736257]=7.99288,[100737408]=54.9334,[100737432]=11.7391,[100740096]=5.06795,[100740864]=26.6106,[100742021]=24.6561,[100750464]=10.138,[100750848]=34.427,[100750849]=11.4824,[100750853]=0.816523,[100751307]=3.38674,[100753920]=9.66735,[100753923]=0.887448,[100754304]=53.027,[100754305]=11.7105,[100754308]=28.5529,[100755459]=20.733,[100764293]=-0.0456347,[100764362]=0.184331,[100764672]=-25.9139,[100764674]=0.773648,[100764675]=-2.55292,[100765056]=0.50091,[100767744]=20.7697,[100767795]=9.25862,[100767819]=6.77459,[100768128]=17.8377,[100768131]=1.12944,[100768132]=-8.8891,[100768133]=0.817155,[100768203]=1.29539,[100768513]=4.30879,[100768901]=4.58995,[100768970]=5.78125,[100769282]=7.52079,[100769355]=1.91092,[100769664]=2.53851,[100769666]=3.77313,[100769668]=1.17272,[100791168]=2.15909,[100791938]=-0.17714,[100792320]=-3.45189,[100792323]=3.39071,[100792324]=-0.158026,[100792704]=10.9843,[100795392]=9.78675,[100795776]=25.0176,[100796929]=0.60265,[100797000]=2.06301,[100797001]=1.57355,[100874882]=8.55508,[100875264]=6.81223,[100875267]=6.59808,[100875653]=6.46052,[100875722]=-16.3384,[100879104]=3.69041,[100879488]=3.0723,[100880256]=4.00009,[100902913]=3.01046,[100903296]=4.56029,[100907520]=-8.40845,[100907904]=1.78458,[100907977]=-9.05523,[100931018]=-24.9616,[100931019]=4.97736,[100934400]=1.86976,[100935552]=19.4784,[100958594]=4.17658,[100958596]=8.2012,[100958666]=2.48478,[100962048]=0.425843,[100972417]=31.8258,[100985880]=2.0718,[100986240]=4.79118,[100988928]=2.94243,[100989003]=2.25398,[100989312]=8.2771,[100989363]=2.17228,[100989387]=4.29158,[100989696]=0.993149,[100989745]=-5.73553,[100989771]=-7.28312,[100990155]=2.35419,[100990465]=2.14662,[100990539]=5.16646,[100990848]=-3.07747,[100990852]=1.6379,[100990923]=3.40851,[101013888]=2.30642,[101013891]=7.48768,[101013960]=6.80365,[101016961]=2.86598,[101017008]=2.72749,[101017032]=-10.1899,[101017416]=-9.55227,[101018112]=-37.3502,[101018496]=7.42481,[101018568]=2.36093,[101027712]=44.8566,[101032320]=29.5989,[101041536]=0.602536,[101041538]=12.9726,[101041539]=-384.548,[101041540]=0.23284,[101045016]=0.562795,[101045043]=5.28765,[101045066]=-10.8855,[101046144]=9.97141,[101046219]=-7.6814,[101048832]=-9.55262,[101069187]=33.4994,[101069256]=8.28813,[101072641]=17.142,[101072712]=3.5551,[101073865]=8.35844,[101082240]=22.9173,[101082243]=5.42619,[101082625]=23.4742,[101083008]=0.71394,[101083011]=0.593126,[101085696]=2.25701,[101086080]=1.75139,[101086131]=1.7227,[101086464]=1.33152,[101096064]=2.30806,[101096139]=1.76139,[101096452]=0.962095,[101096523]=1.3386,[101096907]=-1.40438,[101099520]=3.85883,[101099568]=2.66373,[101099905]=3.07938,[101099907]=2.03771,[101099908]=2.07714,[101099955]=-6.47123,[101099979]=1.94064,[101100288]=1.77055,[101100339]=-7.6252,[101101056]=8.98735,[101101441]=17.882,[101101442]=-26.3197,[101104128]=-7.28339,[101104179]=-9.29474,[101128704]=-20.9292,[101128752]=-9.76771,[101206656]=-2.36729,[101206658]=-30.8862,[101207091]=-24.1321,[101207092]=2.88055,[101207115]=1.54051,[101207424]=-234.593,[101207425]=-86.0523,[101207427]=1.67168,[101207429]=2.93043,[101207450]=-14.7716,[101207472]=-0.998762,[101210496]=0.979456,[101210547]=0.750691,[101210571]=9.1628,[101210880]=3.06051,[101211648]=0.383121,[101211653]=-0.370899,[101211723]=1.13243,[101212033]=-10.7185,[101212037]=1.98194,[101212083]=0.841188,[101212108]=-25.3635,[101235073]=5.73646,[101238576]=4.52192,[101239348]=2.27007,[101262721]=0.9283,[101262724]=0.40874,[101262795]=-0.70542,[101266176]=16.324,[101266227]=0.777752,[101267328]=-1.71629,[101267376]=2.68059,[101290369]=-20.1142,[101293824]=1.42464,[101293827]=1.07782,[101295048]=1.2839,[101295053]=1.68944,[101303883]=6.96586,[101304192]=-10.228,[101304267]=7.31808,[101307264]=2.40358,[101307648]=1.83667,[101308416]=0.905112,[101308801]=4.60008,[101316482]=3.81118,[101317633]=6.80269,[101317636]=-2.40249,[101317680]=-11.035,[101317708]=-28.1505,[101318016]=-5.91405,[101318018]=-0.911803,[101318020]=-8.46613,[101318064]=-19.6112,[101318090]=-268.905,[101320705]=0.815957,[101320755]=20.0195,[101321089]=8.6116,[101321136]=2.50074,[101321162]=2.09534,[101321472]=5.3087,[101321546]=3.68901,[101321907]=3.43867,[101322240]=5.24229,[101322626]=0.465512,[101344898]=2.58906,[101345280]=-1.80517,[101345304]=8.03413,[101345664]=5.32793,[101345667]=-7.06352,[101345739]=1.43815,[101348736]=5.03294,[101349121]=9.90689,[101350344]=7.39505,[101359488]=1.51441,[101359491]=2.08851,[101364097]=16.6324,[101364101]=12.7805,[101373314]=5.49136,[101373315]=0.364853,[101373360]=1.30407,[101373386]=1.95528,[101373387]=2.22859,[101376768]=12.9082,[101377996]=-11.1143,[101400961]=-126.635,[101400965]=-5.36373,[101404420]=6.32955,[101405641]=5.70031,[101414016]=2.50158,[101414091]=7.78176,[101414092]=1.21339,[101414400]=8.97286,[101417856]=5.36361,[101427146]=2.4837,[101427842]=-0.0292562,[101428224]=-13.2977,[101428225]=0.733373,[101428274]=-62.4254,[101428298]=5.91044,[101431297]=2.27953,[101431300]=0.481085,[101431371]=8.19208,[101431680]=6.28354,[101431704]=-0.929675,[101431754]=-1.21194,[101431755]=6.30609,[101432448]=3.58876,[101432837]=-0.561218,[101454768]=1.0009,[101454792]=0.751147,[101455488]=1.98079,[101455491]=1.50987,[101455872]=-34.3573,[101455875]=-38.9279,[101455877]=-4.51118,[101458944]=5.66392,[101459329]=7.58048,[101460481]=2.21346,[101460482]=-2.92967,[101523840]=4.28166,[101523915]=-0.443571,[101524224]=153.128,[101524299]=-2.34495,[101524996]=-2.05649,[101525067]=3.28906,[101525376]=12.5747,[101525400]=3.04837,[101537282]=-12.0271,[101537355]=-9.43147,[101537666]=-159.705,[101537667]=-9.52472,[101537669]=-157.694,[101537715]=-11.01,[101537739]=-24.1015,[101538050]=-4.11305,[101538051]=-23.372,[101538052]=-4.5769,[101538072]=-5.54266,[101538099]=-7.26218,[101538123]=0.740109,[101538432]=-80.6429,[101538435]=-68.3788,[101538437]=-22.0417,[101538485]=-3.42243,[101538507]=-81.7532,[101538816]=-290.3,[101538818]=-255.843,[101538819]=-122.82,[101538820]=-44.5839,[101538821]=-7.52191,[101538867]=-108.159,[101538891]=-16.756,[101539200]=-109.473,[101539202]=-420.178,[101539203]=-83.9536,[101539252]=-0.40312,[101539276]=-24.0682,[101541888]=-27.2929,[101541939]=-10.6084,[101542272]=-37.2272,[101542276]=-3.74608,[101542277]=-0.115736,[101542323]=-21.2766,[101542347]=-2.63057,[101542660]=-4.11422,[101543040]=2.16515,[101543043]=2.07272,[101543424]=-14.6926,[101543428]=-0.38277,[101543499]=-11.6574,[101543809]=-73.2158,[101566464]=7.22598,[101566848]=3.94648,[101579520]=6.52478,[101580672]=29.9653,[101593347]=2.98575,[101593349]=-517.649,[101593396]=-18.6626,[101594112]=-45.9096,[101594496]=-180.619,[101594498]=-311.744,[101594499]=-200.938,[101594500]=-21.227,[101594501]=-50.4789,[101594520]=6.0735,[101594571]=1.29037,[101597953]=-26.1855,[101597954]=-12.7234,[101597956]=-8.71818,[101599106]=-47.3553,[101621040]=99.4142,[101634432]=10.23,[101634435]=6.51257,[101634483]=10.1336,[101634507]=4.27131,[101634818]=-1.0449,[101634840]=-1.72855,[101634867]=4.17695,[101634890]=5.56988,[101634891]=23.4267,[101634892]=8.07016,[101635275]=3.43392,[101635584]=-1.58633,[101635608]=1.11099,[101635658]=-0.184341,[101635659]=2.68126,[101635968]=83.6503,[101635971]=3.5296,[101635992]=21.3563,[101636019]=8.18311,[101636042]=15.1368,[101636043]=1.15206,[101648307]=-5.4888,[101648331]=-6.20558,[101648664]=-1.87264,[101648715]=18.7476,[101649024]=3.81757,[101649026]=-1.52766,[101649408]=-27.3675,[101649483]=-2.51007,[101649792]=-181.363,[101649794]=-4.74923,[101649816]=-22.7468,[101649821]=-0.233971,[101649843]=2.63201,[101649866]=-28.5621,[101652480]=-3.1915,[101652864]=0.365233,[101652939]=-0.557898,[101653248]=13.2996,[101653299]=-0.910571,[101653323]=0.259216,[101654069]=0.759733,[101654091]=0.958283,[101654400]=17.6251,[101654401]=1.3886,[101654424]=1.22747,[101676312]=-17.6006,[101676748]=-1.69115,[101677056]=1.98604,[101677440]=3.03333,[101677512]=-9.55372,[101681280]=2.70781,[101690112]=28.5527,[101690163]=3.94372,[101690187]=1.94128,[101690188]=2.78488,[101691264]=130.926,[101691315]=7.07402,[101703938]=4.56401,[101705088]=1.38156,[101705091]=-1.61188,[101705139]=5.05151,[101705163]=48.8909,[101708544]=0.093427,[101708618]=-4.90682,[101709747]=-0.17864,[101732737]=10.0152,[101732785]=7.72847,[101736216]=1.31275,[101736240]=0.992914,[101736264]=1.23327,[101744640]=1.32562,[101744643]=-0.597813,[101745024]=8.55774,[101745075]=-1.02908,[101745408]=1.20869,[101745792]=-5.22273,[101745866]=1.70716,[101746176]=-20.0566,[101746178]=-38.3278,[101746251]=-2.83745,[101746560]=33.4049,[101746611]=-8.67002,[101758491]=0.0366163,[101758848]=1.4592,[101758923]=-5.9594,[101759232]=0.541091,[101759256]=-12.0765,[101759616]=3.08134,[101759667]=0.539925,[101760002]=-23.26,[101760075]=-24.6114,[101760386]=8.16449,[101760387]=2.63922,[101763531]=-1.03472,[101763840]=0.649566,[101763915]=-1.69914,[101786112]=6.12798,[101786160]=4.71983,[101786496]=-0.881424,[101786882]=17.103,[101786905]=-4.80934,[101787264]=-108.045,[101787266]=1.17692,[101787648]=39.0554,[101787652]=5.85749,[101787672]=1.66437,[101787720]=2.2625,[101787722]=-15.732,[101788033]=1.78887,[101790720]=-0.206231,[101791152]=-1.45569,[101855232]=1.71027,[101855691]=1.29997,[101856000]=22.4726,[101856768]=-1.51421,[101857152]=1.53999,[101857155]=-1.1742,[101857227]=2.92227,[101869058]=-25.2067,[101869107]=2.21406,[101869131]=2.89015,[101869440]=-117.595,[101869442]=-0.182129,[101869443]=-218.063,[101869464]=-10.5348,[101869514]=-204.826,[101869515]=-70.8755,[101869824]=1.77725,[101869848]=1.54854,[101869874]=-17.3355,[101870208]=-224.458,[101870212]=-36.9507,[101870213]=-16.4695,[101870236]=-118.514,[101870259]=1.2744,[101870283]=-144.361,[101870594]=-231.241,[101870595]=-172.677,[101870596]=-70.9252,[101870642]=-18.6531,[101870643]=-114.048,[101870666]=-26.8979,[101870667]=-238.448,[101870668]=-21.7154,[101870978]=-589.11,[101870979]=-43.529,[101870980]=-165.603,[101870981]=-119.067,[101871000]=-13.5633,[101871026]=8.45655,[101871050]=-144.214,[101873664]=-27.9163,[101873714]=-26.6222,[101874048]=-40.4781,[101874099]=-10.4132,[101874123]=-6.90666,[101874432]=-32.4536,[101874483]=-0.0807679,[101874816]=-0.0913711,[101875201]=-38.2961,[101875203]=0.512582,[101875205]=-14.0957,[101875251]=-29.5253,[101875275]=-22.8685,[101875584]=-28.8563,[101875585]=-0.13019,[101875659]=-16.525,[101897520]=1.78344,[101898624]=6.2854,[101898628]=0.681944,[101898648]=2.1199,[101911296]=34.278,[101912448]=7.69005,[101912452]=-0.146716,[101924787]=-0.135863,[101925122]=-17.7062,[101925124]=1.25058,[101925125]=-28.2819,[101925171]=2.03151,[101926275]=-306.666,[101926276]=-137.984,[101926300]=-0.546546,[101926323]=-0.472383,[101926346]=-32.2226,[101926347]=-60.013,[101926348]=-75.4113,[101929728]=-13.9328,[101929732]=0.636116,[101929733]=0.852154,[101929779]=-11.0338,[101930880]=-13.6797,[101952768]=6.32109,[101952769]=4.16902,[101953920]=3.68469,[101953993]=20.1959,[101957448]=1.22439,[101966208]=-0.552857,[101966592]=34.8637,[101966616]=4.16941,[101966643]=13.9443,[101966645]=3.73091,[101966667]=41.4685,[101967360]=5.44141,[101967435]=3.97381,[101967744]=32.4338,[101967748]=5.89839,[101967768]=14.6468,[101967795]=5.74838,[101967819]=11.8633,[101979723]=1.43642,[101980032]=-30.4576,[101980056]=-3.60989,[101980083]=3.36819,[101980107]=-1.87083,[101980108]=2.96211,[101980416]=11.7098,[101980419]=4.90507,[101980440]=10.0079,[101980491]=0.0355165,[101980800]=0.889403,[101980874]=4.62779,[101981184]=-166.997,[101981186]=-16.3872,[101981208]=0.210679,[101981258]=-1.0391,[101981259]=-5.34861,[101981568]=-11.2776,[101981570]=-3.62925,[101981572]=-1.10864,[101981573]=0.191738,[101981592]=0.277636,[101981616]=2.70036,[101981619]=6.88038,[101981620]=-0.518773,[101981644]=-30.3846,[101984307]=-0.703287,[101984331]=-0.00541068,[101984715]=-2.03793,[101985024]=11.7358,[101985099]=18.2138,[101986251]=0.642262,[102007368]=3.23175,[102007728]=-12.5017,[102008064]=19.961,[102008112]=1.28086,[102008137]=2.33411,[102008140]=-23.1712,[102008451]=1.781,[102008452]=-0.0100672,[102008496]=6.50908,[102008832]=16.3073,[102008904]=4.34469,[102009217]=3.27159,[102009240]=4.01466,[102012288]=0.416632,[102012696]=0.924417,[102021888]=27.9143,[102021912]=6.24116,[102021939]=0.484272,[102021963]=-3.2598,[102021964]=0.737499,[102023040]=0.377311,[102023044]=1.2843,[102023045]=-0.474542,[102023064]=12.5632,[102023115]=-2.67512,[102035712]=2.29513,[102035786]=-0.128572,[102036531]=2.3186,[102036864]=-62.4816,[102036867]=-0.512737,[102036888]=0.388498,[102036912]=5.0171,[102036939]=-15.7263,[102041546]=-1.79302,[102041547]=-0.122344,[102063432]=8.23709,[102064513]=7.15178,[102064536]=-204.751,[102064560]=4.44644,[102064584]=5.73982,[102076800]=16.2605,[102077184]=6.82984,[102077572]=1.29843,[102077952]=9.24393,[102077955]=0.578231,[102078336]=3.38338,[102090240]=0.0775955,[102090242]=-6.36429,[102090264]=1.8871,[102090627]=-4.87218,[102090675]=-0.0196731,[102090699]=1.54599,[102090700]=-1.20857,[102091392]=7.06007,[102091776]=-12.1454,[102091779]=1.77153,[102091780]=-19.5719,[102091827]=-12.6525,[102091850]=-49.2575,[102091851]=-52.7018,[102091852]=-9.63926,[102092160]=0.218781,[102092165]=-3.99047,[102092235]=-34.9686,[102094848]=4.33188,[102094923]=3.71187,[102095232]=-0.87756,[102095307]=-5.95436,[102095691]=-2.20492,[102096458]=-0.154096,[102096769]=-5.49999,[102117888]=3.93351,[102117964]=-1.55944,[102118272]=4.17646,[102118344]=0.0597651,[102118657]=2.65558,[102119040]=-1.23633,[102119112]=4.12304,[102119424]=-94.1976,[102119448]=-204.751,[102119472]=-11.9476,[102119496]=2.62798,[102119809]=1.36033,[102122544]=3.6136,[102122568]=4.69849,[102122880]=0.333193,[102122952]=-1.88222,[102123265]=0.208083,[102188619]=0.83678,[102189003]=2.57445,[102200836]=1.69059,[102201216]=-119.871,[102201218]=-0.969617,[102201220]=1.89419,[102201267]=1.02325,[102201602]=-0.401407,[102201984]=-140.862,[102202369]=-25.7595,[102202371]=-19.663,[102202443]=-20.5712,[102202756]=-95.4106,[102202757]=-15.6667,[102202827]=-8.42407,[102205440]=0.0165053,[102205515]=-4.71152,[102205824]=-17.8198,[102205899]=-3.60415,[102205900]=-2.76256,[102206209]=-11.3474,[102206592]=1.64158,[102206976]=-0.262272,[102230400]=9.36579,[102230448]=3.65766,[102243072]=11.7433,[102256128]=1.25657,[102256897]=-2.11266,[102256901]=-91.0992,[102258048]=-127.163,[102258049]=-207.63,[102258051]=-34.4585,[102258099]=-4.20887,[102289152]=0.0970167,[102297600]=9.82525,[102298368]=10.3316,[102298370]=11.4387,[102298754]=4.15623,[102299520]=19.4434,[102299522]=3.79386,[102311424]=1.33181,[102311429]=2.47778,[102311808]=-72.085,[102311811]=-2.24362,[102311812]=-2.74902,[102312192]=-0.139131,[102312651]=-0.330687,[102312960]=-14.8865,[102313035]=-0.275819,[102313344]=-0.14514,[102313345]=-2.85739,[102313368]=5.65732,[102313419]=-5.76215,[102316826]=-2.29089,[102317568]=0.564627,[102339912]=-0.127946,[102340224]=4.10072,[102340608]=1.4336,[102340610]=-0.98845,[102344448]=0.155675,[102344856]=-0.982473,[102353664]=-72.9698,[102353665]=20.1662,[102353666]=6.1787,[102353669]=4.65257,[102354817]=55.8132,[102354890]=8.97917,[102354891]=8.87705,[102368641]=-3.48464,[102372100]=0.463316,[102373248]=12.9548,[102373323]=-3.21798,[102395136]=3.3489,[102395140]=-4.60625,[102396291]=-9.66658,[102396293]=28.613,[102396336]=0.605584,[102400898]=-1.26194,[102408192]=2.97543,[102408195]=3.87476,[102408576]=1.27131,[102408651]=-0.459727,[102408960]=-2.96113,[102409344]=-0.229034,[102409419]=-0.274722,[102409728]=-22.8745,[102409731]=5.5329,[102409803]=-1.84182,[102410187]=-29.1525,[102422400]=-41.6842,[102422402]=-5.58345,[102422784]=-2.43322,[102423168]=-146.613,[102423171]=0.00505715,[102423552]=-16.7405,[102423627]=-0.723024,[102423936]=-3.46098,[102424011]=0.128303,[102427776]=-0.608661,[102449664]=7.94694,[102450048]=3.40137,[102450816]=-10.9234,[102450840]=-204.767,[102451201]=7.63658,[102451203]=-0.755288,[102454272]=0.0516269,[102454656]=-0.884286,[102519552]=14.4988,[102520320]=7.95106,[102520704]=12.4799,[102532608]=-37.9793,[102532992]=-25.2825,[102533376]=0.548995,[102533451]=-0.0525472,[102533760]=3.90285,[102533763]=-0.05307,[102534144]=-206.205,[102534145]=0.326973,[102534146]=-201.993,[102534149]=1.44248,[102534219]=-1.90229,[102534529]=-78.9973,[102534531]=0.130686,[102534603]=-1.46914,[102537216]=-0.894588,[102537600]=-15.7096,[102537984]=0.226057,[102538368]=-0.366113,[102538444]=0.925046,[102538827]=-0.244125,[102538828]=0.692548,[102539139]=1.37417,[102561408]=0.879951,[102562176]=8.1519,[102562200]=2.76948,[102588672]=-48.7763,[102588673]=-0.0615569,[102589827]=-48.8071,[102589828]=-32.6442,[102589829]=-29.8268,[102589875]=-16.8477,[102593280]=-0.0847836,[102616325]=1.68482,[102617473]=7.02046,[102629760]=-4.09397,[102630146]=-4.28062,[102630912]=12.159,[102631296]=8.15487,[102631301]=-16.5627,[102631320]=5.3193,[102643585]=-0.725745,[102643968]=-9.20156,[102644353]=3.5597,[102644427]=0.48456,[102644736]=-16.4524,[102644738]=-1.20586,[102644740]=-57.7721,[102645121]=-38.4125,[102645122]=1.30019,[102645125]=-148.931,[102645171]=-20.3561,[102648192]=4.24775,[102648576]=6.98952,[102648627]=-0.509735,[102670848]=5.08551,[102670896]=3.73662,[102671235]=-16.4189,[102672072]=0.65699,[102672384]=14.3626,[102672388]=-0.0227221,[102672768]=-3.75448,[102672769]=15.263,[102685056]=6.93837,[102685440]=50.0481,[102686593]=6.43608,[102686595]=5.29425,[102686597]=66.2665,[102686616]=6.88271,[102699264]=5.21435,[102699288]=3.35961,[102699293]=2.57666,[102700032]=0.886452,[102700416]=-25.0174,[102700418]=-15.7148,[102700419]=2.04721,[102703872]=3.75058,[102703875]=3.03646,[102703876]=-1.76448,[102703877]=0.471927,[102705099]=1.0404,[102726912]=3.20825,[102728065]=12.0257,[102728068]=1.0288,[102728088]=4.22801,[102731520]=4.63398,[102731523]=4.40366,[102739968]=-0.994874,[102740352]=2.51398,[102741120]=6.26733,[102741504]=-4.10892,[102741505]=-0.377879,[102741507]=0.760701,[102741509]=-0.287089,[102753793]=-4.85922,[102753816]=2.4696,[102754176]=-5.45745,[102754251]=-6.2238,[102754560]=-3.95724,[102754565]=-0.0927922,[102754944]=-9.43099,[102755019]=-0.276867,[102755020]=-0.33351,[102755329]=-22.5001,[102755330]=-15.6786,[102755332]=-7.48525,[102755352]=1.68552,[102755379]=0.0644746,[102755715]=0.0351427,[102755763]=-51.9879,[102758405]=-0.289132,[102758784]=-0.0919178,[102758835]=-0.639915,[102759936]=-23.7645,[102781440]=5.01094,[102781824]=3.98453,[102781848]=3.36017,[102782592]=0.285089,[102782595]=2.77588,[102782664]=1.52946,[102782976]=0.956867,[102783024]=-111.983,[102783361]=10.2452,[102786048]=4.60038,[102786432]=0.299081,[102787584]=-0.0656945,[102787589]=-0.0733278,[102864459]=-0.221275,[102864768]=1.80019,[102865154]=2.23726,[102865155]=-0.328469,[102865537]=-68.4951,[102865541]=-90.0943,[102865921]=3.14261,[102865924]=-134.2,[102866305]=-65.7816,[102866306]=-52.297,[102868992]=-6.33543,[102869376]=-12.3419,[102870144]=-0.441873,[102870528]=-5.56128,[102870912]=-10.0008,[102870913]=-4.40621,[102892493]=-0.137561,[102893568]=1.30715,[102897792]=-0.693714,[102920523]=-0.260362,[102921216]=-4.33965,[102921602]=-124.641,[102925057]=-11.0487,[102925058]=1.26638,[102926283]=-3.37212,[102947714]=0.466776,[102974976]=0.130038,[102975360]=-1.62902,[102976128]=-9.62346,[102976131]=-3.27929,[102976512]=-85.8039,[102976517]=-0.56243,[102976897]=-0.450847,[102981504]=0.926898,[103002624]=6.55455,[103003008]=6.00905,[103003058]=-6.44828,[103003392]=-13.3999,[103003776]=-9.62554,[103003777]=-123.495,[103003779]=-3.76571,[103003800]=-10.8211,[103003848]=5.7802,[103004187]=0.534634,[103004547]=-7.28423,[103017216]=18.9941,[103032193]=-105.706,[103032194]=-18.8473,[103032267]=1.23709,[103036824]=2.64417,[103058765]=-4.92409,[103059456]=-5.55941,[103059842]=-60.0792,[103059845]=-10.2073,[103059912]=1.72033,[103063296]=-0.881992,[103071744]=3.79923,[103071748]=2.91668,[103072128]=2.25197,[103072512]=1.71985,[103085572]=-0.191569,[103085952]=-50.706,[103085954]=-2.92134,[103085956]=-0.168992,[103086720]=-1.78047,[103086725]=-2.42389,[103087104]=-2.02218,[103087489]=-28.7067,[103087492]=-5.21219,[103090176]=-8.88443,[103113217]=5.04915,[103113240]=-25.366,[103113600]=8.69846,[103113624]=5.74911,[103113984]=3.46194,[103114368]=-170.738,[103114372]=4.45158,[103114392]=-37.4975,[103114416]=-204.752,[103114752]=-3.24049,[103114755]=-11.2762,[103114757]=-3.2523,[103114800]=-204.751,[103114824]=0.390399,[103118976]=-1.26216,[103196160]=-29.8511,[103196211]=-16.2574,[103197313]=-52.953,[103197314]=-361.203,[103197315]=-21.4264,[103197316]=-2.23557,[103197696]=-18.9475,[103197697]=-81.1659,[103197698]=-385.178,[103197700]=-2.62445,[103197701]=-12.8277,[103197747]=-13.7875,[103198081]=-965.666,[103198082]=-15.158,[103198104]=-27.5751,[103200768]=-21.8481,[103201152]=-7.50817,[103201156]=-0.0473471,[103201920]=-0.086889,[103225344]=0.425299,[103225777]=-0.880169,[103252224]=-4.32811,[103252608]=-0.0208027,[103253377]=-79.6847,[103253381]=-258.575,[103256832]=-11.6998,[103256835]=0.151625,[103280260]=-0.638224,[103281024]=-5.2994,[103285632]=-0.0791291,[103292928]=-2.14174,[103294080]=-9.41344,[103294464]=-0.35398,[103294848]=-4.60008,[103307137]=-15.9488,[103307907]=-0.506104,[103307979]=-13.0734,[103308288]=-133.645,[103308293]=-30.4467,[103308339]=-3.82696,[103308674]=-372.866,[103308675]=0.110118,[103311360]=-3.98046,[103311744]=-5.74166,[103312128]=-1.08376,[103334401]=4.09449,[103334784]=7.83758,[103334832]=-28.3547,[103335552]=1.72103,[103335555]=5.01586,[103335936]=5.1366,[103336320]=8.57746,[103336394]=0.294311,[103336395]=0.784485,[103339392]=2.67848,[103340160]=-0.0835381,[103348992]=25.5824,[103348993]=-0.137866,[103348994]=1.41077,[103348996]=2.55082,[103350144]=1.78818,[103350146]=2.27749,[103350147]=7.71614,[103362818]=-0.678344,[103363968]=9.4839,[103367424]=2.27351,[103390465]=11.57,[103391618]=-2.01464,[103391665]=2.10027,[103391688]=0.584184,[103395072]=3.49093,[103395073]=-0.847054,[103403520]=-1.65113,[103403525]=-1.27826,[103403904]=8.99933,[103404672]=-1.60028,[103404673]=-5.47839,[103405056]=-19.1091,[103405061]=-25.824,[103417344]=0.129321,[103417348]=0.197381,[103417728]=-15.07,[103417729]=-12.5905,[103417802]=4.36115,[103418496]=-62.2614,[103418497]=-0.30077,[103418572]=-0.408039,[103418881]=-36.2566,[103418884]=-7.84281,[103418955]=-9.95917,[103419264]=-7.9676,[103419339]=-35.9451,[103421952]=-10.1042,[103422336]=-0.090155,[103422411]=0.78383,[103444992]=7.36314,[103445376]=8.22965,[103445381]=1.65982,[103445400]=-21.573,[103446144]=6.30479,[103446145]=3.41375,[103446192]=0.120706,[103446216]=0.186409,[103446529]=-16.2464,[103446600]=-89.9355,[103446912]=-1.23279,[103446941]=-68.3744,[103449600]=-13.2923,[103449624]=2.75622,[103449984]=2.04959,[103450056]=1.00782};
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
