local practice_code=0;
local practice_stage=7,practice_slot=1,practice_native=true;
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
local wait_for=1491;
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
local AE_TARGET=7;
local AE_PRACTICE=false;
local AE_LAST_STAGE=7;
local AE_WIN="kanako_stage7_win";
local AE_NEXT="kanako_stage8";
local AE_ENDING="ending/kanako";
local AE_SEED=2150405;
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
local AE_CHECKPOINT={["stage"]=6.0,["phase"]=3.0,["ehp"]=1.0,["emax"]=1.0,["hp"]=60.0,["shield"]=4.0,["water"]=695.0,["water_max"]=1000.0,["stock"]=0.0,["energy"]=0.0,["enabled"]=0.0,["event"]="kanako_stage6_win",["continues"]=0.0,["px"]=208.0,["py"]=319.0,["ex"]=144.0,["ey"]=319.0,["com"]=0.0,["attack"]=129.0,["frame"]=62820};
local AE_EVALUATION=false;
local AE_Q={[222962688]=19.7365,[222963072]=94.1141,[222963840]=31.0462,[222964224]=44.5941,[222976512]=38.9735,[222976560]=53.1455,[222976563]=-36.2735,[222976587]=-21.0008,[222976896]=-7.38396,[222976945]=9.83786,[222976947]=16.3055,[222977331]=46.5822,[222977355]=32.0625,[222978435]=8.42801,[222978483]=13.6367,[223005315]=12.6145,[223005720]=10.441,[223017984]=69.564,[223032628]=18.1965,[223032650]=23.2486,[223070208]=22.3977,[223070592]=35.3963,[223073280]=17.3922,[223073282]=15.3898,[223073304]=14.4307,[223073308]=10.9975,[223073331]=16.2862,[223073354]=14.3823,[223073355]=10.9593,[223073664]=219.775,[223073666]=25.9664,[223073668]=53.5957,[223073715]=61.2607,[223073716]=48.0444,[223073739]=64.099,[223074048]=18.7995,[223074432]=181.275,[223074435]=31.9225,[223074820]=35.5541,[223074867]=24.2934,[223074891]=16.6237,[223084083]=5.08203,[223087104]=66.7014,[223087107]=3.6522,[223087132]=9.98153,[223087152]=33.4932,[223087155]=-24.2512,[223087179]=20.1854,[223087488]=83.4008,[223087490]=11.4277,[223087491]=15.6596,[223087512]=6.95915,[223087537]=-9.40062,[223087563]=106.245,[223087564]=6.23469,[223087872]=28.4598,[223087875]=19.5964,[223088257]=52.9024,[223088258]=19.7739,[223088307]=6.56849,[223088331]=18.6351,[223088640]=71.1019,[223088641]=-8.96519,[223088642]=30.3524,[223088643]=23.2768,[223088645]=7.45921,[223088667]=6.61171,[223088689]=5.36636,[223088691]=38.8576,[223088714]=5.30041,[223088715]=31.0852,[223089024]=41.8523,[223089025]=35.5846,[223089026]=13.9576,[223089048]=29.3172,[223089075]=9.58461,[223112064]=9.65901,[223115136]=47.7645,[223115138]=17.7563,[223115208]=152.519,[223115592]=42.3017,[223115904]=60.4573,[223115928]=15.0389,[223115976]=58.4609,[223116288]=34.2684,[223116340]=17.1076,[223116360]=6.28387,[223116672]=4.13703,[223142400]=8.65328,[223143168]=48.3724,[223143169]=-0.691256,[223143171]=8.16982,[223144395]=3.72116,[223181184]=17.0861,[223183872]=80.7433,[223183873]=54.7583,[223183876]=58.6959,[223183923]=121.161,[223184256]=171.742,[223184331]=288.905,[223184640]=24.6397,[223185024]=191.806,[223185026]=13.4606,[223185028]=6.919,[223185099]=103.585,[223185408]=130.741,[223185409]=22.0734,[223185410]=23.887,[223197696]=-9.93581,[223197697]=62.8307,[223197699]=18.4803,[223197700]=-44.7345,[223197701]=7.78912,[223197721]=33.1127,[223197744]=32.5322,[223197747]=42.8344,[223197749]=8.97951,[223197771]=-26.8621,[223198080]=71.7022,[223198081]=53.3445,[223198082]=-8.85755,[223198084]=8.29658,[223198085]=40.5672,[223198104]=24.5564,[223198128]=21.696,[223198131]=-16.3196,[223198133]=-2.73156,[223198154]=12.9583,[223198155]=15.4128,[223198156]=21.4683,[223198464]=109.475,[223198465]=17.5747,[223198468]=18.2981,[223198512]=19.3898,[223198515]=129.375,[223198516]=8.53918,[223198848]=51.5413,[223198851]=9.41348,[223198852]=8.30133,[223198853]=-2.07783,[223198872]=-8.28656,[223198873]=-5.34428,[223198875]=15.9736,[223198876]=53.4656,[223198896]=45.6241,[223198897]=2.38825,[223198899]=61.6153,[223198900]=10.8863,[223198922]=28.4845,[223198923]=16.2051,[223199232]=65.8882,[223199234]=-15.6378,[223199235]=35.0758,[223199236]=41.6392,[223199237]=-0.543655,[223199260]=7.03336,[223199280]=33.1882,[223199282]=-33.0936,[223199283]=54.2124,[223199284]=34.0185,[223199285]=29.855,[223199306]=9.07092,[223199307]=31.724,[223199616]=35.2742,[223199619]=4.47027,[223199621]=53.8535,[223199667]=20.2905,[223225344]=50.6045,[223225348]=10.2576,[223225752]=-7.10759,[223225800]=182.825,[223226114]=-0.786711,[223226497]=10.2765,[223226500]=25.7414,[223226501]=5.41449,[223226525]=15.5648,[223226568]=12.1215,[223226880]=13.6808,[223226904]=49.5994,[223226953]=-35.3982,[223226956]=20.7679,[223227264]=5.45293,[223290240]=26.5507,[223294464]=20.2258,[223294848]=210.828,[223295232]=143.416,[223295621]=41.0401,[223296000]=92.663,[223296005]=20.2074,[223296387]=23.2287,[223308337]=-22.2226,[223308339]=-29.483,[223308672]=1.14833,[223308723]=16.9669,[223308724]=2.03804,[223308746]=-4.3467,[223308747]=5.33562,[223309131]=-1.32808,[223309440]=3.86266,[223309491]=10.7821,[223309875]=25.2064,[223310208]=6.06328,[223310256]=5.206,[223310259]=-29.74,[223336320]=40.9178,[223337093]=36.4632,[223337160]=38.2964,[223365504]=19.6999,[223365555]=-10.3737,[223400448]=14.6776,[223400832]=35.1005,[223400833]=33.7979,[223400835]=17.7371,[223405056]=220.104,[223405440]=215.709,[223405442]=16.4478,[223405514]=29.0248,[223405824]=138.819,[223405899]=114.533,[223406208]=133.643,[223406209]=8.40476,[223406213]=97.8461,[223406592]=127.579,[223406595]=20.4819,[223406640]=76.6936,[223406644]=36.2373,[223406667]=75.4631,[223406668]=18.4002,[223406976]=79.8122,[223406979]=14.1587,[223414656]=23.5764,[223418885]=-0.842008,[223418904]=-1.76343,[223418905]=8.23434,[223418928]=8.36583,[223418931]=-61.9317,[223418933]=-17.5611,[223418954]=15.5508,[223418955]=-34.7324,[223418956]=-3.04051,[223419264]=38.5681,[223419267]=3.62285,[223419268]=4.77736,[223419269]=5.819,[223419288]=41.1844,[223419289]=-10.6252,[223419314]=-0.159204,[223419315]=29.9492,[223419338]=10.2229,[223419339]=-26.601,[223419648]=77.4243,[223419651]=-10.4643,[223419699]=3.17901,[223419722]=12.8365,[223419723]=10.0573,[223420032]=69.0123,[223420036]=5.14611,[223420059]=13.482,[223420080]=28.6206,[223420107]=37.9984,[223420108]=13.9565,[223420416]=72.6917,[223420417]=26.1021,[223420419]=17.5776,[223420420]=16.3924,[223420440]=1.25922,[223420444]=24.1537,[223420465]=36.6426,[223420491]=12.8396,[223420492]=6.61111,[223420800]=44.1859,[223420801]=4.42395,[223420803]=17.1243,[223420804]=21.4593,[223420851]=21.7606,[223420875]=12.9967,[223443072]=47.2458,[223443533]=6.59238,[223446528]=2.55906,[223446552]=79.6944,[223446912]=97.9637,[223447298]=12.1354,[223447680]=62.4545,[223447683]=3.4362,[223447730]=48.7828,[223448064]=21.3337,[223448065]=65.7825,[223448067]=30.8232,[223448069]=14.8833,[223448112]=10.725,[223448139]=16.5769,[223448141]=12.6375,[223448496]=23.8233,[223474176]=1.60185,[223474944]=9.27028,[223476147]=10.9336,[223476171]=9.80658,[223502595]=17.6449,[223511040]=27.5323,[223511424]=45.261,[223511427]=27.0934,[223512576]=136.273,[223515648]=215.834,[223515650]=18.848,[223516032]=197.605,[223516034]=104.654,[223516035]=83.533,[223516037]=29.645,[223516083]=70.4581,[223516084]=89.4231,[223516107]=164.333,[223516416]=188.565,[223516421]=82.775,[223516800]=191.339,[223516801]=34.9127,[223516802]=23.241,[223516803]=113.062,[223516804]=42.0177,[223517184]=169.335,[223517186]=17.8394,[223517187]=32.651,[223517235]=21.3194,[223517259]=33.4013,[223517568]=100.678,[223517642]=48.9953,[223517643]=38.5107,[223524915]=18.1148,[223525248]=24.8612,[223525299]=39.8216,[223529472]=62.8277,[223529473]=8.13298,[223529474]=16.5896,[223529475]=6.08939,[223529476]=23.419,[223529496]=-3.57836,[223529498]=-5.94746,[223529520]=-0.59204,[223529522]=-14.1742,[223529523]=60.5741,[223529546]=-22.869,[223529547]=17.0388,[223529548]=12.9153,[223529856]=63.5472,[223529857]=60.8428,[223529858]=29.48,[223529859]=11.1701,[223529860]=22.1659,[223529861]=41.5993,[223529880]=53.2658,[223529881]=-5.04429,[223529904]=12.0705,[223529905]=-3.04384,[223529906]=-26.8954,[223529907]=24.877,[223529908]=4.81841,[223529909]=-5.50626,[223529931]=23.2852,[223530240]=73.6303,[223530242]=21.3746,[223530291]=17.8048,[223530293]=6.09597,[223530314]=14.5673,[223530624]=75.4151,[223530625]=19.6253,[223530626]=27.6138,[223530627]=18.5104,[223530628]=37.7959,[223530629]=24.3347,[223530648]=2.21763,[223530672]=35.9255,[223530673]=21.6736,[223530674]=-4.67761,[223530675]=34.4381,[223530676]=9.97472,[223530677]=7.07385,[223530698]=-27.8939,[223530699]=13.3972,[223531008]=82.9117,[223531009]=40.9135,[223531010]=54.4268,[223531011]=8.10202,[223531012]=32.0962,[223531013]=31.3738,[223531032]=-18.735,[223531033]=6.07894,[223531058]=10.1882,[223531059]=79.0637,[223531060]=10.3586,[223531082]=19.8728,[223531083]=16.8015,[223531392]=62.4955,[223531396]=2.91486,[223531419]=13.5349,[223531441]=14.4943,[223531442]=42.593,[223531443]=13.1235,[223531467]=44.7671,[223554050]=47.4907,[223554432]=59.9683,[223554507]=76.0367,[223557120]=8.44572,[223557147]=1.92582,[223557504]=64.52,[223557509]=3.86389,[223557552]=50.7687,[223557553]=93.3619,[223557576]=8.1631,[223557888]=75.2854,[223557889]=19.5215,[223558272]=32.4229,[223558297]=28.2662,[223558347]=26.2296,[223558349]=-5.65941,[223558656]=58.3901,[223558657]=15.4058,[223559040]=13.6681,[223559042]=12.4152,[223559112]=18.6474,[223623168]=17.0885,[223640448]=5.64176,[223641602]=7.18407,[223664304]=12.303,[223668864]=26.8279,[223669251]=11.4627,[223696152]=34.107,[223737216]=17.8394,[223737218]=28.2369,[223737984]=18.2435,[223737987]=5.14556,[223738752]=6.77496,[223747251]=2.95603,[223750658]=-10.3311,[223750707]=5.40812,[223750732]=6.35217,[223751040]=-12.4387,[223751041]=7.4232,[223751091]=9.75474,[223751116]=-15.9005,[223751809]=28.3919,[223752192]=77.226,[223752193]=19.9842,[223752216]=3.03737,[223752240]=19.875,[223752241]=43.6349,[223752576]=24.4523,[223779841]=14.9779,[223794048]=9.09396,[223807872]=8.14739,[223807923]=4.01431,[223847424]=23.5407,[223847451]=19.9106,[223848576]=61.9318,[223848960]=39.8888,[223848962]=33.0188,[223849344]=24.4614,[223849349]=18.0637,[223857792]=2.21919,[223858611]=3.89247,[223861248]=-32.2521,[223861249]=10.5138,[223861250]=-0.540537,[223861272]=6.49101,[223861299]=44.9341,[223861322]=-49.2984,[223861323]=36.2228,[223861324]=-5.80158,[223861632]=-22.706,[223861707]=-29.7312,[223862067]=8.35356,[223862400]=18.5865,[223862424]=36.1069,[223862451]=38.8483,[223862474]=44.2142,[223862475]=-35.9071,[223862476]=7.39354,[223862784]=67.0721,[223862808]=9.23858,[223862833]=-21.0053,[223862835]=35.5738,[223862859]=39.7407,[223863168]=33.1632,[223863219]=15.9537,[223863243]=4.67815,[223890052]=13.218,[223890432]=35.4772,[223954945]=59.4551,[223958400]=17.3448,[223959552]=11.5462,[223959553]=11.9783,[223972224]=51.6574,[223972225]=20.2711,[223972226]=15.5449,[223972227]=22.6023,[223972228]=11.1103,[223972229]=18.7605,[223972248]=4.54621,[223972275]=5.25156,[223972608]=-1.81892,[223972659]=6.84726,[223972684]=5.70988,[223972992]=-2.7582,[223973376]=5.7061,[223973426]=13.4698,[223973429]=-3.85296,[223973451]=-4.92638,[223973811]=-6.43117,[224000640]=22.3187,[224027520]=6.43647,[224027904]=-28.0668,[224029057]=18.7983,[224056709]=4.53641,[224064000]=27.7086,[224064001]=15.8569,[224064384]=46.3174,[224064768]=15.5628,[224065536]=75.3871,[224068608]=76.4623,[224068992]=104.392,[224068996]=21.0263,[224069376]=122.359,[224069760]=35.4269,[224069762]=71.2043,[224070144]=81.1915,[224070145]=56.7853,[224070148]=10.0663,[224070528]=14.2807,[224070530]=9.2976,[224078208]=38.0707,[224078592]=8.21098,[224078594]=32.1474,[224082432]=1.49655,[224082436]=21.5281,[224082437]=16.2792,[224082816]=53.7282,[224082817]=9.77613,[224082818]=27.0663,[224082819]=23.77,[224082820]=51.646,[224082821]=24.6945,[224082867]=14.499,[224082891]=3.45218,[224083200]=4.56686,[224083224]=2.04644,[224083251]=7.42832,[224083275]=-20.3822,[224083584]=40.8209,[224083588]=2.67147,[224083633]=14.1749,[224083968]=39.469,[224084019]=4.48291,[224084043]=-28.8252,[224084352]=33.4469,[224084353]=10.0727,[224084357]=4.66177,[224084403]=4.5948,[224105856]=14.0222,[224107008]=10.9402,[224107080]=8.50909,[224110084]=-8.24812,[224110464]=71.6142,[224110467]=2.01076,[224110848]=46.8967,[224111232]=25.4657,[224111616]=9.22967,[224111617]=12.8008,[224111618]=68.0077,[224111619]=4.49884,[224111664]=-26.8689,[224112000]=22.1829,[224133939]=10.5869,[224138496]=48.0423,[224138497]=15.5321,[224138498]=8.60154,[224138499]=26.162,[224138500]=22.226,[224138501]=12.2381,[224139653]=60.2415,[224165760]=4.77942,[224166144]=30.3445,[224166145]=12.4617,[224167296]=7.20035,[224174592]=27.0575,[224175000]=29.8239,[224175027]=27.4678,[224179200]=174.424,[224179584]=17.9814,[224179586]=91.8001,[224179589]=17.2481,[224179968]=32.2203,[224179970]=54.4109,[224180352]=19.2538,[224180353]=69.0297,[224180354]=27.6358,[224180356]=15.4235,[224180357]=31.8596,[224180736]=95.6624,[224180738]=13.0649,[224180740]=34.0321,[224180760]=35.1895,[224181120]=15.8668,[224181122]=80.4124,[224181125]=17.9808,[224188466]=32.0528,[224189184]=27.6644,[224189259]=4.10719,[224193024]=18.6714,[224193025]=7.7581,[224193026]=-25.6526,[224193027]=11.8949,[224193029]=1.91191,[224193098]=5.99522,[224193099]=-29.2722,[224193408]=57.6999,[224193409]=19.2749,[224193412]=28.214,[224193413]=14.5813,[224193432]=15.4501,[224193437]=-0.583735,[224193457]=0.768402,[224193459]=24.753,[224193482]=20.9821,[224193483]=-3.92213,[224193792]=47.4303,[224193793]=13.7047,[224193794]=6.97256,[224193795]=30.3393,[224193796]=40.3011,[224193797]=28.3861,[224193866]=6.4258,[224193867]=-38.0899,[224194176]=32.8386,[224194178]=5.05231,[224194181]=9.47125,[224194200]=22.1682,[224194224]=-1.72008,[224194227]=7.64207,[224194250]=-8.95912,[224194251]=-9.26138,[224194252]=-18.5546,[224194560]=30.4895,[224194562]=12.4114,[224194563]=11.481,[224194564]=80.0307,[224194565]=4.25196,[224194611]=29.946,[224194612]=6.55815,[224194634]=-8.98187,[224194635]=19.7303,[224194636]=4.39741,[224194944]=41.282,[224194948]=5.09189,[224194995]=22.9683,[224195019]=-33.1988,[224216496]=17.927,[224220672]=41.5127,[224220696]=-11.4076,[224221056]=49.9648,[224221104]=39.3573,[224221128]=-8.08712,[224221130]=23.2817,[224221440]=8.77855,[224221464]=-2.70764,[224221488]=58.2266,[224221512]=38.8345,[224221824]=50.9846,[224221827]=5.55255,[224222209]=25.4421,[224222232]=1.18564,[224222256]=17.5717,[224222280]=19.9215,[224222592]=28.5126,[224222616]=7.24726,[224222664]=9.29455,[224305157]=5.46017,[224415360]=3.24078,[224415744]=4.89133,[224524800]=4.28067,[224525953]=4.14278,[224526336]=3.70643,[224526411]=2.44632,[224526722]=-13.3414,[224635776]=0.0376649,[224636928]=5.28226,[224727552]=15.0897,[224745984]=25.4476,[224746368]=25.7642,[224746752]=54.5002,[224746755]=3.91948,[224747137]=4.01607,[224747904]=11.6297,[224774016]=44.4919,[224774017]=3.07095,[224775168]=-9.77276,[224775216]=-13.1772,[224775600]=-9.98807,[224797443]=5.37271,[224802432]=5.4261,[224830464]=-5.79977,[224851968]=20.6013,[224852043]=25.1957,[224852736]=6.98506,[224856576]=29.9186,[224856578]=11.166,[224856579]=3.6172,[224856580]=-1.36838,[224856581]=4.3664,[224856651]=8.76192,[224856960]=-0.669046,[224856964]=-0.531246,[224857011]=35.0932,[224857728]=0.819287,[224857777]=22.5346,[224858112]=14.1105,[224858163]=17.5587,[224884224]=8.02456,[224886144]=18.0773,[224944512]=154.524,[224944587]=86.229,[224945664]=54.6925,[224946052]=61.2003,[224949889]=6.74927,[224950272]=8.87036,[224957952]=-68.1142,[224957955]=-5.34747,[224957979]=-6.28592,[224958026]=-28.3032,[224958027]=20.7124,[224958336]=-13.2329,[224958338]=9.40748,[224958339]=42.6413,[224958360]=-72.8943,[224958363]=-96.3485,[224958387]=-7.03318,[224958411]=9.25644,[224958720]=-65.6612,[224958723]=-3.62717,[224958749]=-1.13961,[224959104]=-14.7298,[224959107]=-33.8692,[224959108]=-1.81545,[224959128]=-10.3772,[224959131]=-48.1267,[224959132]=3.39783,[224959155]=14.0154,[224959179]=-90.7035,[224959491]=-31.2155,[224959493]=-28.7071,[224959512]=41.1644,[224959536]=6.63472,[224959539]=8.14876,[224959563]=-12.3795,[224959564]=10.7616,[224959872]=-8.24305,[224959896]=2.31551,[224959898]=4.20081,[224959899]=-2.31174,[224959920]=4.43668,[224959923]=-24.0328,[224959947]=4.85185,[224960256]=20.2805,[224961029]=15.8511,[224962560]=-90.0483,[224962561]=-1.38088,[224962562]=-14.1636,[224962563]=12.3575,[224962564]=-0.14097,[224962584]=-19.6864,[224962588]=-3.67399,[224962589]=-4.82242,[224962611]=6.21502,[224962634]=-8.97804,[224962635]=-14.139,[224962944]=-42.7819,[224962945]=-38.842,[224962946]=-33.2293,[224962947]=-16.2112,[224962948]=-2.75018,[224962949]=-45.2608,[224962968]=-52.8578,[224962969]=-5.2109,[224962970]=-27.4983,[224962972]=-16.3526,[224962992]=-35.4986,[224962995]=-32.5784,[224962996]=-8.77693,[224963018]=-1.48446,[224963019]=-31.2321,[224963020]=-52.9912,[224963328]=-23.4306,[224963329]=-6.71853,[224963330]=-13.3265,[224963331]=21.6214,[224963352]=-5.62473,[224963355]=49.2913,[224963376]=-7.15704,[224963379]=-13.9002,[224963380]=-1.49959,[224963712]=-36.2495,[224963713]=-17.3153,[224963714]=20.0651,[224963736]=-0.442742,[224963737]=-3.9794,[224963740]=1.97616,[224963741]=-98.4178,[224963762]=-3.25769,[224963763]=-0.837083,[224963786]=2.09784,[224964096]=-56.8352,[224964097]=-4.6668,[224964098]=-11.2647,[224964099]=-6.69732,[224964100]=-7.95441,[224964101]=-13.6145,[224964120]=-21.4979,[224964121]=-8.29313,[224964122]=7.95442,[224964123]=0.735575,[224964144]=13.3105,[224964145]=-17.0492,[224964147]=-3.60012,[224964148]=3.39912,[224964170]=13.946,[224964171]=-22.2309,[224964480]=-3.05039,[224964482]=15.662,[224964483]=17.3434,[224964484]=-30.6351,[224964504]=-0.359596,[224964505]=7.77863,[224964528]=1.10746,[224964531]=3.43895,[224964555]=9.51203,[224965248]=-6.88727,[224965250]=32.6935,[224965323]=-8.8042,[224965632]=-4.67022,[224967168]=-23.2645,[224967171]=7.78047,[224967173]=12.0416,[224967192]=-7.33768,[224967552]=-57.2062,[224967553]=-24.8819,[224967555]=-3.19484,[224967557]=-21.9417,[224967576]=-78.6608,[224967579]=3.6466,[224967600]=-1.9308,[224967603]=-35.87,[224967626]=-14.3791,[224967627]=-8.87416,[224967936]=-38.4279,[224967937]=-9.17288,[224967960]=-67.6606,[224967987]=-11.4546,[224968320]=7.48127,[224968321]=-1.37177,[224968323]=-34.9238,[224968324]=-27.7535,[224968344]=-29.1603,[224968345]=15.1162,[224968349]=-14.5451,[224968372]=-48.95,[224968395]=0.115198,[224968704]=-40.6663,[224968705]=-30.6461,[224968706]=-28.5512,[224968707]=-7.74322,[224968708]=-1.54235,[224968709]=-9.73247,[224968728]=-35.9023,[224968729]=-15.8918,[224968730]=-12.0878,[224968752]=-2.61937,[224968753]=-5.07712,[224968755]=0.103628,[224968778]=-6.98818,[224968779]=-21.712,[224968780]=0.5161,[224969089]=10.6696,[224969090]=8.81074,[224969091]=9.21925,[224969092]=-7.90775,[224969093]=-1.80678,[224969139]=-0.760339,[224985600]=-143.586,[224985648]=-65.5097,[224985984]=-289.361,[224985986]=10.8999,[224986008]=23.3627,[224986032]=-292.034,[224986033]=-1.2371,[224986037]=-3.52679,[224986368]=2.91637,[224986416]=26.5005,[224986440]=2.19699,[224986752]=5.99771,[224986824]=1.56585,[224987136]=27.6108,[224987160]=17.5443,[224987161]=7.67472,[224987184]=20.7042,[224987544]=16.8092,[224987592]=2.00042,[224988288]=2.58153,[224988360]=1.93144,[224988672]=1.42444,[224990592]=-65.71,[224990593]=1.53648,[224990595]=-9.22724,[224990597]=-41.9242,[224990616]=13.0892,[224990618]=4.79721,[224990621]=-16.7184,[224990640]=27.9865,[224990664]=2.61279,[224990976]=-13.2587,[224990977]=5.25505,[224991000]=-12.2236,[224991024]=21.5382,[224991360]=7.29959,[224991363]=-13.4754,[224991385]=-13.6347,[224991408]=-21.8904,[224991410]=-1.98406,[224991411]=1.87284,[224991744]=-102.64,[224991745]=3.29076,[224991747]=-3.29361,[224991748]=-36.7457,[224991768]=-9.9384,[224991792]=16.5738,[224991794]=-7.4404,[224991797]=-21.1098,[224991816]=-1.68238,[224991817]=-16.2455,[224991818]=-2.67771,[224991819]=0.535453,[224991821]=-2.38092,[224992128]=10.2518,[224992133]=2.87905,[224994816]=5.98823,[224995200]=1.03756,[224995224]=7.7746,[224995248]=9.92413,[224995275]=1.39589,[224995968]=13.1495,[224995969]=5.68585,[224995992]=-39.0032,[224995993]=14.2344,[224995995]=1.80255,[224995996]=4.08536,[224995997]=0.417413,[224996352]=-4.60571,[224996356]=-6.06419,[224996376]=18.8952,[224996377]=3.02789,[224996400]=-51.8478,[224996401]=-8.214,[224996425]=8.68695,[224996736]=5.36381,[224996784]=19.5751,[224996785]=8.90417,[224996787]=5.88929,[225013656]=7.69121,[225014016]=-19.7025,[225015168]=-64.0073,[225015170]=-10.6677,[225015171]=-3.76889,[225015192]=0.764928,[225015219]=6.65411,[225015243]=-4.8978,[225016395]=12.1907,[225018244]=4.70824,[225018624]=-1.08678,[225018625]=-7.4107,[225018648]=-4.34715,[225018651]=5.60184,[225018673]=-22.7676,[225018675]=7.3283,[225019851]=-22.9304,[225022464]=-38.3008,[225022872]=0.871079,[225023232]=-3.98408,[225023237]=-4.74304,[225023256]=1.17807,[225024024]=-0.571428,[225024384]=-2.74534,[225024386]=4.89596,[225024387]=0.0617187,[225042432]=23.0148,[225046272]=1.19018,[225046277]=-30.3124,[225046320]=5.80933,[225046324]=-40.5528,[225047424]=-2.10766,[225047448]=-27.465,[225047449]=1.60511,[225047500]=-4.5928,[225051269]=-2.2649,[225055104]=68.7773,[225055872]=9.5199,[225056256]=77.5285,[225056640]=38.3741,[225056643]=74.6726,[225059716]=7.45014,[225060480]=8.9119,[225060485]=8.6382,[225060504]=6.78107,[225060864]=11.6456,[225061632]=21.7033,[225062020]=16.5572,[225068544]=-54.6076,[225068547]=5.10972,[225068595]=-59.7907,[225068928]=-103.237,[225068931]=-1.47985,[225068952]=-30.1227,[225068956]=-2.97288,[225068979]=-23.7305,[225069003]=-21.1807,[225069004]=-31.6831,[225069317]=-1.25968,[225069696]=20.0071,[225069771]=-68.1358,[225070080]=8.91962,[225070082]=16.1762,[225070084]=-3.96559,[225070104]=7.79982,[225070131]=-23.5763,[225070132]=3.17711,[225070155]=-51.2029,[225070464]=-14.1819,[225070466]=-0.424854,[225070488]=13.5834,[225070515]=11.3887,[225071616]=-3.89243,[225073152]=0.637424,[225073153]=13.6546,[225073157]=-10.8264,[225073176]=42.2854,[225073202]=-1.61182,[225073203]=-61.0795,[225073227]=10.9537,[225073536]=-23.8668,[225073538]=-7.34868,[225073540]=1.34958,[225073560]=43.3065,[225073565]=37.7429,[225073584]=40.9444,[225073587]=-49.3056,[225073588]=8.95489,[225073589]=3.27361,[225073611]=10.9788,[225073612]=8.70953,[225073920]=71.6945,[225073921]=13.5468,[225073944]=-11.6122,[225073945]=31.7849,[225073946]=4.20309,[225073968]=48.9051,[225073972]=6.30636,[225073995]=8.70727,[225074304]=9.77124,[225074305]=-17.5468,[225074307]=-1.80294,[225074308]=0.587673,[225074309]=-8.83226,[225074328]=15.0472,[225074332]=10.8582,[225074355]=-0.877431,[225074379]=0.347004,[225074688]=-17.2363,[225074689]=9.36251,[225074691]=-12.163,[225074692]=-19.8973,[225074712]=-62.0429,[225074713]=4.22391,[225074736]=-14.6095,[225074739]=9.35261,[225074762]=-24.4187,[225074763]=2.9614,[225074764]=-21.3065,[225075072]=29.1145,[225075073]=7.69042,[225075075]=4.34581,[225075077]=13.1966,[225075096]=-15.6358,[225075097]=29.5892,[225075100]=-1.81529,[225075101]=17.2633,[225075123]=9.32571,[225075124]=2.43443,[225075146]=13.408,[225075147]=10.9062,[225075148]=6.99754,[225075507]=-46.2869,[225075531]=9.46674,[225075532]=7.26141,[225075845]=-4.48372,[225075864]=2.83063,[225075890]=14.9941,[225075915]=1.96319,[225075916]=15.3737,[225076248]=3.99796,[225077760]=-8.53502,[225077761]=14.3283,[225077762]=11.6765,[225077764]=-11.1886,[225077765]=-50.8803,[225077835]=-20.821,[225078144]=-47.3386,[225078145]=-23.6267,[225078146]=-24.0851,[225078147]=-19.9799,[225078148]=-18.5189,[225078149]=-25.646,[225078168]=-0.538337,[225078169]=-7.92641,[225078192]=0.276266,[225078195]=-17.0134,[225078219]=12.316,[225078528]=26.0251,[225078532]=0.281235,[225078603]=-26.7727,[225078912]=-21.5454,[225078913]=-16.8339,[225078914]=-25.6253,[225078915]=-14.7946,[225078916]=-8.56381,[225078917]=-20.6491,[225078936]=3.51111,[225078938]=-1.01596,[225078963]=-5.01945,[225078986]=4.55007,[225078987]=-9.13458,[225079296]=-23.5437,[225079297]=8.09752,[225079299]=13.6483,[225079300]=-29.9979,[225079301]=-9.7192,[225079320]=23.1825,[225079325]=5.7705,[225079344]=-6.64435,[225079345]=-6.80045,[225079346]=-4.69345,[225079347]=-8.44475,[225079370]=10.5114,[225079371]=-3.99595,[225079680]=9.89794,[225079681]=-4.33823,[225079682]=-1.85387,[225079684]=-6.53587,[225079704]=12.2803,[225079731]=10.5431,[225079755]=3.66326,[225080448]=2.99632,[225080832]=-6.58863,[225080883]=-4.205,[225096576]=33.8557,[225096580]=-7.54856,[225097730]=8.41633,[225098136]=21.4458,[225101184]=7.6233,[225101208]=6.88057,[225101235]=7.7587,[225101256]=-2.32772,[225101257]=7.86703,[225101260]=-22.2569,[225102029]=-4.25505,[225102337]=24.3833,[225102384]=19.062,[225102720]=15.8816,[225102744]=4.75199,[225102792]=-0.240833,[225103560]=3.36607,[225105792]=22.945,[225105840]=12.7049,[225106176]=16.9436,[225106200]=7.03054,[225106248]=3.02665,[225106560]=2.45659,[225106584]=3.2516,[225106608]=-10.5987,[225106609]=-8.00801,[225106944]=-0.303595,[225106945]=5.32178,[225106968]=0.775514,[225106992]=1.37637,[225107020]=6.26992,[225107021]=4.76227,[225107328]=2.45518,[225107400]=13.4123,[225124608]=-1.54429,[225125760]=-2.34422,[225126912]=-14.6062,[225129291]=9.83728,[225130369]=41.8919,[225130419]=20.2603,[225130443]=8.65297,[225133824]=12.0803,[225133899]=-7.92741,[225134976]=24.2014,[225134978]=11.5991,[225135000]=8.73228,[225135027]=-0.082124,[225152256]=24.6541,[225153480]=21.6252,[225158016]=6.18978,[225158088]=-28.0604,[225165696]=125.978,[225166080]=62.0949,[225166464]=16.3233,[225166467]=19.8656,[225166848]=35.8569,[225166923]=8.41567,[225167232]=86.2925,[225169920]=67.9588,[225170304]=7.23553,[225170739]=19.4329,[225171072]=73.7065,[225171456]=9.15331,[225171531]=47.025,[225171532]=27.0336,[225172226]=28.4359,[225172683]=12.6239,[225173067]=19.365,[225179211]=-165.276,[225179520]=-24.7648,[225179549]=-9.51224,[225179904]=-24.5432,[225179928]=-1.92361,[225180288]=7.7254,[225180339]=12.4682,[225180340]=13.9929,[225180362]=12.5603,[225180363]=-19.5216,[225180364]=-27.3085,[225180672]=11.8032,[225180674]=22.209,[225180676]=1.0066,[225180696]=10.446,[225180747]=16.6347,[225181056]=-3.08533,[225181084]=16.9239,[225181107]=12.0214,[225181440]=30.8149,[225181443]=37.0487,[225181824]=-5.53401,[225181826]=34.3206,[225181848]=-1.92102,[225181875]=-67.3918,[225181899]=-48.5254,[225182212]=20.5859,[225183744]=1.96014,[225183745]=-37.3717,[225183746]=0.992632,[225183749]=14.9905,[225183768]=-2.099,[225183769]=-14.1497,[225183795]=-28.1771,[225183819]=-30.6712,[225184128]=0.0254316,[225184129]=0.820008,[225184132]=23.7902,[225184152]=5.69222,[225184157]=6.88198,[225184176]=13.1027,[225184202]=13.4358,[225184203]=13.7435,[225184512]=41.0617,[225184513]=7.93143,[225184515]=14.0347,[225184517]=3.56391,[225184537]=10.1465,[225184896]=-15.4371,[225184897]=-9.75845,[225184898]=-33.9268,[225184899]=-4.61631,[225184900]=-28.3577,[225184920]=-16.6392,[225184921]=7.07529,[225184922]=-17.8657,[225184947]=25.2854,[225184970]=-14.4653,[225184971]=17.2574,[225184972]=3.9682,[225185280]=14.3889,[225185282]=-4.58558,[225185283]=-42.5683,[225185284]=3.48457,[225185285]=-20.2377,[225185304]=-41.6986,[225185306]=-13.8434,[225185309]=31.9306,[225185354]=33.0839,[225185355]=-18.9347,[225185356]=7.20366,[225185664]=45.4929,[225185665]=44.8848,[225185666]=3.02742,[225185668]=-1.87909,[225185669]=32.4593,[225185688]=-5.74197,[225185715]=14.1622,[225185738]=-4.46421,[225185739]=-3.43891,[225186048]=11.2397,[225186051]=-2.68041,[225186122]=0.902392,[225186456]=11.78,[225188352]=-27.5437,[225188353]=-3.45884,[225188354]=-21.3336,[225188355]=3.47811,[225188356]=1.68919,[225188403]=-41.9394,[225188427]=-9.08819,[225188736]=-5.68421,[225188737]=-22.4835,[225188739]=4.70313,[225188740]=-1.85109,[225188741]=8.93376,[225188760]=-38.7185,[225188787]=-4.51482,[225188811]=-8.61747,[225189120]=31.1884,[225189195]=1.47807,[225189504]=-39.3162,[225189505]=-7.62991,[225189506]=-12.0593,[225189507]=-35.4332,[225189553]=-0.707295,[225189555]=3.03009,[225189578]=-117.436,[225189579]=-56.0372,[225189580]=-52.7218,[225189888]=1.35343,[225189889]=-6.10154,[225189890]=-22.159,[225189891]=12.7183,[225189892]=-5.13058,[225189893]=34.9732,[225189912]=17.4518,[225189939]=-14.4479,[225189940]=-24.4363,[225189962]=11.5376,[225189963]=-17.8713,[225189964]=-0.745289,[225190272]=3.27272,[225190273]=-0.629751,[225190274]=-0.339556,[225190276]=0.676849,[225190296]=-22.3354,[225190301]=0.314893,[225190321]=9.54276,[225190325]=-4.7732,[225190346]=-9.30926,[225191040]=5.22733,[225191064]=6.95236,[225191115]=-1.26124,[225191428]=-9.52182,[225191499]=5.31802,[225207552]=31.4807,[225208368]=10.083,[225208704]=-2.70174,[225209472]=6.58217,[225209496]=7.20402,[225209856]=5.542,[225211776]=19.894,[225211777]=13.1454,[225211781]=2.87521,[225211800]=3.80028,[225211824]=57.6007,[225211848]=-29.5892,[225212160]=12.108,[225212208]=2.47161,[225212213]=8.45978,[225212546]=2.43243,[225212616]=-5.53644,[225212928]=8.952,[225212929]=4.64141,[225212930]=8.30434,[225212932]=-6.3037,[225212952]=1.19141,[225212976]=7.81957,[225212979]=6.43932,[225213000]=49.5382,[225213312]=17.4838,[225213313]=33.7789,[225213317]=5.21898,[225213340]=7.9721,[225213385]=-4.4844,[225213696]=8.6166,[225214152]=2.54305,[225216384]=15.5447,[225216387]=28.984,[225216768]=3.98898,[225217224]=4.27988,[225217536]=-9.05266,[225217537]=23.8295,[225217584]=19.9729,[225217588]=7.07994,[225217608]=-8.17866,[225217613]=1.02233,[225217920]=15.8416,[225217992]=-6.00876,[225239859]=4.22074,[225240960]=-5.37889,[225241035]=46.2915,[225244416]=0.720346,[225244440]=-7.00318,[225244491]=-9.05393,[225245572]=-30.2366,[225245643]=-9.69457,[225275904]=93.1589,[225275907]=54.4553,[225277440]=29.3834,[225280896]=6.15051,[225281280]=-1.11186,[225281664]=32.8781,[225282048]=47.5279,[225282050]=59.8231,[225282099]=5.78413,[225282123]=41.0796,[225282124]=10.4384,[225283200]=54.4485,[225289728]=1.12488,[225289752]=-74.8748,[225289803]=6.55641,[225290112]=-7.74142,[225290114]=-17.577,[225290115]=-72.1249,[225290116]=-52.5002,[225290117]=-11.232,[225290136]=-46.9869,[225290138]=-13.2054,[225290163]=8.80661,[225290187]=-54.444,[225290188]=-164.505,[225290496]=37.7883,[225290520]=19.5901,[225290571]=21.8305,[225290880]=-59.0286,[225290882]=-20.0287,[225290883]=3.40487,[225290885]=-8.03663,[225290904]=2.18282,[225290955]=2.96492,[225291264]=-81.3157,[225291266]=-1.10955,[225291267]=1.63909,[225291269]=0.379561,[225291288]=-62.1904,[225291290]=-5.85227,[225291291]=-5.20808,[225291312]=-72.3367,[225291315]=18.0009,[225291338]=-10.9091,[225291339]=-84.0178,[225291340]=-18.0724,[225291648]=-21.8151,[225291651]=17.9898,[225291674]=-5.1482,[225291676]=7.92185,[225291699]=0.645487,[225292032]=-18.1683,[225292418]=-24.14,[225294336]=-27.5995,[225294337]=-4.88461,[225294360]=-8.84768,[225294386]=1.42123,[225294388]=4.41918,[225294411]=-55.755,[225294412]=5.19217,[225294720]=-60.586,[225294721]=-3.73882,[225294722]=-104.387,[225294723]=-20.6334,[225294724]=-25.8275,[225294725]=-14.1966,[225294744]=-39.3286,[225294745]=-30.495,[225294746]=-6.23655,[225294747]=-39.9188,[225294749]=-3.8055,[225294768]=14.9137,[225294771]=-3.12552,[225294794]=-0.995544,[225294795]=-73.3486,[225294796]=-38.311,[225295104]=-29.29,[225295105]=12.0293,[225295109]=4.44806,[225295128]=12.3728,[225295132]=3.73826,[225295179]=6.76709,[225295488]=-65.3341,[225295489]=10.6652,[225295490]=-0.641885,[225295492]=-54.6453,[225295512]=6.08451,[225295514]=1.00861,[225295537]=5.03767,[225295539]=-2.39826,[225295563]=-20.9987,[225295872]=-39.654,[225295873]=-4.51393,[225295874]=-0.597693,[225295875]=-13.7841,[225295877]=-19.9812,[225295896]=-28.5606,[225295897]=-94.2519,[225295898]=-15.8085,[225295899]=-2.05612,[225295900]=-45.6603,[225295901]=-1.90004,[225295920]=-33.2025,[225295921]=-5.77512,[225295922]=-32.2405,[225295923]=-29.5899,[225295924]=-26.5709,[225295946]=-47.2747,[225295947]=-27.2894,[225295948]=-36.6151,[225296256]=15.219,[225296257]=-2.66093,[225296259]=-33.8785,[225296260]=45.7869,[225296261]=9.83438,[225296280]=36.3187,[225296307]=13.8682,[225296331]=7.73741,[225296640]=15.0587,[225296664]=11.5755,[225296715]=0.0752954,[225297024]=-2.2028,[225297048]=17.375,[225297099]=0.00155346,[225297411]=0.172363,[225297434]=-1.59489,[225297458]=1.3732,[225298944]=-34.6409,[225298945]=1.84534,[225298947]=4.16864,[225298948]=-49.6507,[225298968]=0.776074,[225298995]=-42.4344,[225299328]=3.62302,[225299329]=5.42965,[225299379]=-84.2816,[225299404]=1.9133,[225299712]=22.2278,[225299714]=4.22029,[225300096]=-27.2139,[225300097]=-4.44651,[225300101]=-5.41551,[225300120]=1.92177,[225300146]=-16.7439,[225300147]=-10.6717,[225300480]=-62.5455,[225300481]=-40.6646,[225300484]=-7.7581,[225300504]=1.97335,[225300507]=-14.7674,[225300531]=-25.856,[225300864]=12.6552,[225300915]=5.15609,[225317379]=8.33646,[225317400]=18.834,[225317424]=16.5169,[225317452]=4.88407,[225317760]=34.7737,[225317764]=7.1219,[225317784]=29.1561,[225317812]=29.3557,[225317832]=22.8118,[225318144]=23.3122,[225318192]=21.0072,[225318528]=9.53697,[225318552]=10.3677,[225318916]=43.3992,[225318936]=25.2513,[225318960]=1.69317,[225318964]=3.1802,[225318984]=4.57788,[225319296]=15.548,[225319344]=19.7131,[225319368]=37.1906,[225321984]=4.22841,[225322056]=-6.04218,[225322368]=-78.8613,[225322369]=10.0477,[225322392]=16.6392,[225322395]=4.89424,[225322397]=8.30396,[225322416]=-73.3193,[225322417]=10.7194,[225322440]=6.69411,[225322752]=8.02338,[225323136]=-21.5852,[225323137]=8.7381,[225323160]=-6.16253,[225323165]=6.3185,[225323188]=3.17812,[225323208]=-4.50361,[225323209]=-0.272799,[225323520]=33.5366,[225323522]=-0.969497,[225323523]=1.02894,[225323524]=-15.4817,[225323544]=5.47534,[225323568]=-5.91217,[225323596]=7.16585,[225323597]=29.2714,[225323904]=17.2136,[225323907]=12.1146,[225323928]=-4.19781,[225323952]=41.4585,[225323976]=5.87133,[225324672]=3.0252,[225324720]=3.98987,[225324748]=5.23833,[225326592]=1.19148,[225326978]=1.64175,[225327744]=-45.6258,[225327746]=-4.2865,[225327768]=-25.4231,[225327792]=-34.3255,[225328130]=0.584699,[225328155]=3.47799,[225328200]=9.851,[225337728]=51.5843,[225345792]=9.99129,[225346948]=9.20581,[225350016]=-30.8372,[225350400]=-11.084,[225350424]=-56.8197,[225350784]=-7.2361,[225351552]=-5.1028,[225351553]=-14.6053,[225351627]=2.82477,[225352728]=4.91776,[225355083]=11.3076,[225355443]=-9.76184,[225356163]=-14.0884,[225373440]=17.8181,[225374664]=24.9812,[225378434]=2.32781,[225386500]=39.7562,[225386501]=41.8956,[225386520]=27.3506,[225386547]=108.34,[225386571]=47.4162,[225386880]=155.333,[225386904]=36.6706,[225386955]=44.4227,[225387264]=84.6951,[225387651]=68.4618,[225388032]=143.139,[225388034]=14.1116,[225388036]=6.11979,[225388037]=21.1508,[225388058]=19.8442,[225388416]=7.09471,[225389184]=21.3802,[225389189]=16.4689,[225391488]=36.1714,[225391491]=9.74637,[225391947]=76.589,[225392256]=35.7575,[225392258]=40.7789,[225392640]=74.6989,[225392641]=37.6917,[225392643]=46.8236,[225392716]=10.8967,[225393024]=31.6855,[225393792]=64.1197,[225393796]=6.21364,[225400704]=-77.3084,[225400706]=-189.699,[225400707]=-14.9302,[225400728]=-43.4553,[225400730]=-17.8068,[225400755]=12.1166,[225400757]=-12.805,[225400779]=37.3256,[225401088]=72.9542,[225401093]=-1.79901,[225401112]=4.36694,[225401115]=-2.4785,[225401472]=5.07377,[225401474]=6.38806,[225401856]=-20.0204,[225401858]=15.8743,[225401859]=5.09995,[225401861]=-3.33374,[225401880]=19.4068,[225401904]=-28.3811,[225401907]=-47.6569,[225401909]=-706.837,[225401931]=-69.0972,[225402240]=22.4079,[225402243]=9.09026,[225402244]=6.3786,[225402264]=18.3408,[225402268]=-0.872056,[225402291]=15.0963,[225402315]=-6.49596,[225402626]=-1.6011,[225402627]=-35.1377,[225402675]=-89.7119,[225403083]=15.6173,[225403084]=-23.0771,[225404928]=-10.1746,[225404931]=-9.22668,[225404933]=5.11255,[225404952]=16.6154,[225404955]=-0.791089,[225404957]=-4.9259,[225405003]=4.55182,[225405312]=-61.0926,[225405313]=2.85935,[225405314]=2.06638,[225405316]=0.164251,[225405317]=-12.6444,[225405336]=-24.3173,[225405337]=17.538,[225405341]=2.95038,[225405362]=7.76223,[225405363]=5.81977,[225405386]=-9.62122,[225405387]=-3.21518,[225405388]=1.15515,[225405696]=11.8534,[225405697]=3.26301,[225405699]=3.3706,[225405700]=2.15117,[225405720]=-5.61976,[225405747]=3.21574,[225405771]=-82.8038,[225406080]=-6.46188,[225406081]=16.6119,[225406082]=3.74768,[225406083]=6.29483,[225406084]=-7.7823,[225406085]=1.14435,[225406104]=-10.6176,[225406105]=4.20073,[225406131]=2.66875,[225406154]=0.240621,[225406155]=-0.143926,[225406156]=-6.16873,[225406464]=-46.228,[225406466]=13.234,[225406467]=2.89508,[225406469]=12.4531,[225406488]=24.774,[225406490]=-27.8127,[225406512]=1.75445,[225406515]=-63.158,[225406538]=-12.5036,[225406539]=14.5566,[225406540]=5.75269,[225406848]=6.26317,[225406851]=4.26202,[225406872]=-8.39591,[225406873]=13.2711,[225406896]=3.22313,[225406898]=-3.40064,[225406899]=-3.2426,[225406923]=18.2198,[225406924]=0.749602,[225407616]=35.372,[225407619]=6.90049,[225407620]=-0.580316,[225407640]=7.54328,[225407691]=1.73706,[225408000]=5.2279,[225408005]=2.07819,[225408051]=0.362873,[225409536]=-8.88519,[225409537]=-17.0278,[225409538]=-6.61497,[225409560]=-6.96598,[225409561]=0.563897,[225409587]=2.26918,[225409611]=1.32983,[225409920]=41.4623,[225409922]=11.7528,[225409923]=0.25393,[225409944]=3.71619,[225409947]=1.74905,[225409948]=-2.07872,[225409971]=19.7539,[225409972]=7.56348,[225409995]=14.1368,[225409996]=0.401716,[225410304]=63.7357,[225410306]=18.6305,[225410328]=18.3533,[225410355]=23.5325,[225410379]=19.468,[225410688]=-6.28034,[225410689]=-8.8596,[225410739]=-2.32826,[225410762]=-16.7222,[225411072]=4.44662,[225411077]=0.381243,[225411096]=-2.15682,[225411120]=4.49683,[225411146]=-1.18104,[225411147]=-3.99911,[225411148]=-12.3684,[225411456]=36.3381,[225411457]=2.54346,[225411480]=20.4886,[225411482]=10.8442,[225411507]=5.46628,[225411531]=6.97996,[225411532]=-1.74003,[225411844]=-18.9402,[225412229]=4.71245,[225412248]=7.74261,[225412299]=-3.21073,[225412683]=-0.980763,[225427968]=21.1827,[225428016]=44.5003,[225428352]=13.2737,[225428376]=44.7344,[225428424]=21.4774,[225428427]=6.46494,[225428760]=3.84707,[225429120]=10.7831,[225429504]=47.9173,[225429528]=16.032,[225429552]=18.9082,[225429555]=3.81348,[225429557]=15.0854,[225429579]=3.0958,[225429960]=13.4504,[225430272]=12.8956,[225432576]=3.10283,[225432624]=-14.1439,[225432627]=-17.2096,[225432648]=-61.2828,[225432960]=20.4553,[225432984]=13.3014,[225433392]=0.667832,[225433728]=1.32606,[225433800]=1.0516,[225434112]=73.9455,[225434115]=3.27523,[225434136]=38.1282,[225434141]=15.7863,[225434160]=29.5699,[225434184]=4.81344,[225434520]=-5.52056,[225435264]=-0.451957,[225435266]=25.4331,[225437184]=2.45303,[225438362]=-5.00415,[225438792]=29.6134,[225443712]=5.94356,[225456384]=-14.0425,[225456387]=-0.898195,[225457536]=15.6251,[225460992]=9.77627,[225461067]=-5.00991,[225462144]=32.2181,[225462195]=3.40737,[225462218]=7.0552,[225465600]=53.0487,[225465602]=21.4924,[225465624]=5.54868,[225465651]=4.17082,[225466752]=38.7959,[225466754]=2.44076,[225466756]=3.01816,[225466776]=-5.03338,[225467904]=-0.787003,[225484080]=8.1559,[225488640]=-3.02815,[225489072]=4.18292,[225497088]=81.7173,[225497093]=33.9269,[225497472]=145.026,[225497547]=44.7143,[225497548]=23.8163,[225497856]=66.781,[225498240]=123.302,[225498243]=5.39222,[225498245]=16.3368,[225498315]=17.0094,[225498624]=129.007,[225498626]=35.2225,[225498627]=45.6296,[225498629]=13.9633,[225498648]=5.85968,[225498674]=6.54681,[225498675]=46.1497,[225498699]=22.7138,[225499008]=83.7467,[225499392]=27.949,[225502081]=92.3891,[225502082]=26.0154,[225502848]=150.243,[225502852]=11.7703,[225502853]=24.9337,[225503232]=142.074,[225503235]=53.0646,[225503236]=16.1924,[225503283]=21.3467,[225503285]=27.7054,[225503307]=16.5756,[225504435]=15.7115,[225504772]=8.12027,[225511296]=-52.1069,[225511300]=-12.1291,[225511347]=-0.947065,[225511371]=9.53998,[225511680]=-18.5808,[225511682]=-21.3716,[225511755]=-0.87856,[225512064]=-13.5921,[225512088]=-3.57826,[225512139]=8.21307,[225512448]=-609.328,[225512450]=-16.093,[225512451]=-25.1387,[225512476]=-8.72818,[225512496]=-3.91232,[225512499]=-290.63,[225512523]=29.5852,[225512832]=-24.2436,[225512834]=31.4533,[225512836]=-0.7061,[225512856]=1.50899,[225512906]=-33.9576,[225512907]=-41.4079,[225512908]=35.7074,[225513216]=9.63396,[225513220]=-52.0794,[225513600]=2.38837,[225513648]=-16.1695,[225515520]=33.3567,[225515521]=19.6872,[225515544]=-16.5236,[225515571]=-2.6552,[225515595]=-1.06171,[225515904]=-10.5111,[225515905]=9.49891,[225515906]=-6.22911,[225515908]=-5.56835,[225515909]=-27.0902,[225515928]=5.04922,[225515954]=-0.119842,[225515955]=7.6701,[225515979]=26.7443,[225516288]=36.125,[225516289]=-2.53387,[225516291]=10.072,[225516292]=-5.12307,[225516293]=10.2495,[225516362]=4.23139,[225516364]=-3.2358,[225516672]=0.387712,[225516673]=28.6943,[225516676]=-69.5777,[225516677]=27.9855,[225516696]=-5.77959,[225516697]=-7.57495,[225516723]=-10.6053,[225516724]=-2.04909,[225516747]=25.7534,[225517056]=9.56816,[225517057]=-57.7898,[225517058]=-3.9479,[225517059]=-14.9434,[225517080]=2.53257,[225517104]=-1.97992,[225517107]=14.6536,[225517130]=10.0891,[225517131]=-3.39682,[225517440]=-18.9108,[225517441]=22.5781,[225517442]=1.29642,[225517464]=3.33454,[225517466]=-46.4504,[225517467]=-1.66879,[225517488]=-22.4296,[225517491]=2.09682,[225517514]=1.78752,[225517515]=-29.9269,[225517516]=-6.19212,[225518208]=4.96552,[225518282]=9.51876,[225518283]=-34.7855,[225518592]=7.49414,[225518596]=11.8409,[225520128]=-19.0531,[225520129]=5.24344,[225520133]=-17.996,[225520177]=7.35605,[225520179]=-47.0361,[225520512]=42.8781,[225520513]=4.76605,[225520514]=0.876277,[225520515]=6.59207,[225520516]=5.37064,[225520517]=22.7542,[225520587]=8.40109,[225520896]=54.6425,[225520900]=15.5859,[225521280]=9.44026,[225521304]=10.4465,[225521307]=-32.5072,[225521308]=-0.304481,[225521331]=8.55067,[225521355]=-23.0708,[225521664]=40.1818,[225521666]=2.37071,[225521667]=11.3797,[225521669]=2.46782,[225521688]=16.0918,[225521690]=9.13969,[225521713]=5.12946,[225521715]=0.572059,[225521738]=-53.4229,[225521739]=-4.35383,[225521740]=-9.32817,[225522048]=-4.93772,[225522049]=5.32455,[225522051]=-4.85498,[225522053]=-5.35108,[225522097]=-3.23878,[225522099]=-0.43942,[225522122]=-13.8463,[225522123]=-25.3356,[225522816]=8.65915,[225522821]=-4.19281,[225522840]=-7.29624,[225522867]=-14.2668,[225522890]=2.77712,[225522891]=-9.27631,[225538560]=34.9446,[225538944]=37.2123,[225538948]=16.4071,[225538968]=47.437,[225539712]=17.2984,[225540096]=34.5683,[225540097]=13.7556,[225540098]=17.3205,[225540144]=37.1975,[225540145]=15.7866,[225540147]=6.32835,[225540480]=56.189,[225540530]=13.4609,[225540552]=5.31202,[225543169]=-10.6417,[225543171]=-8.01386,[225543576]=5.94686,[225543600]=8.16215,[225543936]=8.96063,[225543939]=7.78741,[225544008]=10.5126,[225544009]=13.4562,[225544320]=1.1792,[225544368]=-11.6673,[225544707]=22.6039,[225544752]=6.33713,[225544777]=7.49892,[225545088]=13.5071,[225545141]=10.551,[225545856]=6.85383,[225545905]=8.94394,[225547800]=5.51515,[225547801]=7.20403,[225548928]=6.32447,[225549360]=28.935,[225549364]=13.7564,[225549384]=18.4985,[225549696]=4.08641,[225567744]=29.5379,[225568128]=-9.56769,[225571584]=7.99536,[225572352]=11.2849,[225604224]=3.09376,[225608837]=43.0793,[225612677]=5.66412,[225621528]=-44.0463,[225621552]=-8.24312,[225621579]=-10.4473,[225621888]=-48.8173,[225621889]=-36.4557,[225621892]=-22.1112,[225621912]=-7.3487,[225621913]=-0.229189,[225621936]=-0.201214,[225621939]=-52.0312,[225622657]=-3.6729,[225622707]=3.1,[225623041]=-8.08832,[225623091]=1.91905,[225623424]=5.0647,[225623472]=4.09401,[225623498]=3.06039,[225626112]=-2.97481,[225626113]=-14.9647,[225626116]=-3.83619,[225626136]=-89.4693,[225626161]=-37.4303,[225626163]=-27.823,[225626187]=4.48779,[225626496]=-8.5935,[225626520]=-4.95012,[225626525]=-19.5497,[225626544]=-15.4305,[225626547]=0.379657,[225626570]=-20.7107,[225626571]=-6.35162,[225626884]=-9.50332,[225626904]=-0.503459,[225626955]=-22.9748,[225627264]=-2.55721,[225627288]=-9.69352,[225627289]=-55.437,[225627290]=1.98751,[225627292]=-24.0402,[225627315]=0.535472,[225627339]=-6.40692,[225627648]=-29.693,[225627649]=-51.1797,[225627650]=-0.771901,[225627651]=-7.68497,[225627653]=-11.9716,[225627672]=-43.4057,[225627673]=-30.1443,[225627674]=-12.3713,[225627675]=-1.44945,[225627696]=0.807622,[225627699]=-1.1432,[225627700]=1.48949,[225627722]=4.41414,[225628032]=-12.3166,[225628034]=10.3882,[225628035]=-0.909429,[225628056]=20.7041,[225630720]=-46.4675,[225630721]=0.93012,[225630771]=-13.4561,[225630795]=-47.0452,[225631104]=-21.9706,[225631105]=-46.9618,[225631128]=-10.2664,[225631129]=-80.7474,[225631180]=-26.6014,[225631488]=8.89624,[225631493]=-1.96637,[225631538]=1.04525,[225631872]=-54.7958,[225631873]=0.91401,[225631896]=-12.7208,[225631897]=-1.16401,[225631898]=0.438621,[225631924]=2.82878,[225631947]=-1.49545,[225631948]=1.02378,[225632256]=-17.0521,[225632257]=-3.91891,[225632330]=-5.91791,[225632331]=-3.78199,[225632640]=-14.1694,[225632642]=3.73461,[225632645]=-0.732789,[225632691]=-1.63367,[225649536]=3.38455,[225649537]=-0.344301,[225649560]=4.41496,[225649584]=-98.4044,[225649608]=-103.721,[225649992]=-77.9246,[225650690]=9.06665,[225653760]=-38.2103,[225654144]=-0.191777,[225654145]=2.97238,[225654168]=-44.2748,[225654192]=-12.3827,[225654912]=2.28278,[225654917]=-19.4995,[225655296]=-5.56342,[225655298]=2.76404,[225655299]=-21.0263,[225655344]=-11.5209,[225655347]=4.35538,[225655680]=-1.42662,[225655681]=5.20785,[225655704]=-19.9583,[225655705]=0.37986,[225658440]=4.61602,[225659136]=7.32621,[225659904]=-8.93841,[225659952]=1.84217,[225660288]=7.26485,[225660292]=-4.18487,[225678722]=4.48496,[225678724]=1.76752,[225682560]=0.492289,[225683328]=6.44081,[225686784]=5.37104,[225687936]=-8.12779,[225687941]=-0.380327,[225687960]=-3.01089,[225687961]=1.37827,[225705264]=-4.56583,[225711000]=-8.67945,[225718656]=53.5636,[225719448]=57.1886,[225719499]=25.035,[225723264]=14.5389,[225732096]=-48.145,[225732099]=-13.7893,[225732120]=-73.9354,[225732147]=-31.7236,[225732480]=-38.0992,[225732504]=-24.1798,[225732531]=-18.8392,[225733248]=13.6593,[225733323]=-1.65968,[225733632]=-1.09417,[225733635]=-9.05581,[225734016]=3.59847,[225736704]=-65.7259,[225736755]=1.53395,[225736779]=-44.7844,[225737088]=-20.6204,[225737089]=-29.0364,[225737090]=-28.9905,[225737091]=11.9507,[225737113]=-54.2648,[225737139]=-4.1483,[225737163]=1.52464,[225737472]=11.3347,[225737856]=-47.9496,[225737857]=-2.95024,[225737858]=-21.8352,[225737859]=-2.48489,[225737861]=-6.27785,[225737880]=-3.75009,[225737904]=2.99074,[225737907]=-0.0682646,[225737930]=-6.025,[225737931]=-17.3429,[225737932]=-7.56432,[225738240]=-35.1223,[225738241]=-33.9239,[225738245]=-1.26733,[225738264]=5.62541,[225738267]=-12.3665,[225738291]=-15.0569,[225738315]=9.13972,[225738624]=-9.40219,[225738625]=-6.59127,[225738627]=-9.18766,[225738648]=7.61909,[225738650]=5.14137,[225738675]=-1.24229,[225738699]=-23.0952,[225739008]=3.03377,[225739083]=2.28829,[225739392]=2.13359,[225741312]=-30.7552,[225741314]=-4.23757,[225741696]=-20.056,[225741697]=-36.4061,[225741698]=1.43796,[225741722]=-17.9343,[225742080]=-1.37181,[225742081]=-0.200765,[225742085]=-47.8611,[225742129]=0.405233,[225742464]=-63.2669,[225742465]=-14.4544,[225742466]=1.20844,[225742467]=-23.375,[225742488]=-0.934992,[225742515]=-8.78121,[225742538]=-3.94788,[225742539]=-46.5371,[225742848]=-6.98587,[225742849]=11.7354,[225742850]=5.53612,[225742872]=-2.2775,[225742873]=2.10556,[225742899]=-0.73079,[225742923]=4.54215,[225743233]=11.2447,[225743234]=-1.90232,[225743237]=2.45042,[225743283]=-4.9833,[225760896]=19.5298,[225764736]=-49.9479,[225764737]=-5.4053,[225765504]=-35.2309,[225765505]=-1.77617,[225765580]=4.78043,[225765888]=5.13892,[225765890]=26.1519,[225765893]=-4.28589,[225765912]=1.1,[225765963]=-12.1482,[225766272]=-0.347146,[225766276]=3.35367,[225769420]=4.19796,[225770112]=-27.265,[225770160]=-24.8522,[225770522]=-5.50331,[225770883]=0.363247,[225773952]=45.1297,[225792051]=7.23858,[225793920]=1.35883,[225793923]=-13.3886,[225793971]=3.94381,[225797376]=11.1781,[225797379]=-14.5955,[225798528]=8.55449,[225798529]=-0.428885,[225798603]=-2.86904,[225815808]=-13.0944,[225821592]=5.7376,[225825024]=5.44909,[225829248]=72.644,[225829632]=57.288,[225830016]=12.4955,[225833856]=6.95468,[225834624]=99.843,[225835008]=92.5873,[225842712]=-42.1458,[225842763]=-53.5565,[225843072]=-18.2435,[225843123]=-3.33774,[225843840]=26.0247,[225843845]=1.72409,[225844226]=-6.22888,[225844248]=8.12087,[225844608]=4.08592,[225844659]=4.45839,[225844992]=23.9117,[225847296]=-18.7156,[225847297]=-16.3308,[225847298]=0.98328,[225847300]=-35.7258,[225847371]=1.414,[225847680]=-52.6898,[225847681]=0.863134,[225847685]=2.02443,[225847756]=-2.18251,[225848067]=12.0927,[225848088]=3.70987,[225848090]=-2.97264,[225848138]=4.5281,[225848448]=-59.3127,[225848449]=-50.8565,[225848450]=-22.6418,[225848451]=-22.9708,[225848452]=-3.29035,[225848453]=-49.0088,[225848472]=-34.4745,[225848475]=-16.3695,[225848522]=-8.34492,[225848523]=-49.9672,[225848524]=0.805671,[225848832]=-54.0462,[225848833]=-11.5033,[225848834]=-16.8956,[225848835]=-8.78263,[225848836]=4.4423,[225848837]=-19.6886,[225848856]=-1.01605,[225848880]=-5.60576,[225848883]=-13.2216,[225848884]=-13.6553,[225848907]=-5.07814,[225848908]=-5.47827,[225849216]=-49.2311,[225849217]=-10.4718,[225849218]=0.0909828,[225849219]=-5.6941,[225849220]=-7.56202,[225849221]=-4.0046,[225849240]=-0.745317,[225849291]=-5.41407,[225849600]=-26.0093,[225849601]=-3.53339,[225849651]=-19.5709,[225851904]=1.38788,[225851907]=4.86174,[225851909]=-10.3244,[225852288]=-22.8395,[225852289]=-44.7606,[225852290]=4.2828,[225852291]=-29.4902,[225852292]=-16.8776,[225852293]=-26.6434,[225852336]=-29.1585,[225852339]=-45.1174,[225852363]=2.67877,[225852364]=2.65223,[225852672]=-2.28851,[225852673]=-22.4199,[225852723]=2.00963,[225853056]=-66.7383,[225853057]=-28.5387,[225853058]=4.21103,[225853083]=-35.9,[225853132]=2.7824,[225853440]=-7.77871,[225853441]=5.68179,[225853442]=-18.4726,[225853443]=-2.06893,[225853445]=5.58986,[225853464]=-28.0844,[225853465]=-1.91618,[225853515]=11.758,[225853824]=-84.8015,[225853825]=7.98921,[225853826]=-27.7035,[225853828]=2.12294,[225853898]=1.9843,[225853900]=0.0978342,[225854208]=2.20307,[225854592]=5.06781,[225854616]=-13.4311,[225854976]=3.85912,[225870720]=-9.92592,[225871104]=-17.3173,[225871536]=24.9241,[225876096]=-46.8202,[225876097]=-3.48573,[225876480]=-5.63795,[225876552]=-7.02234,[225876864]=1.97174,[225876869]=-0.401095,[225876888]=-16.1259,[225876889]=1.47765,[225876912]=0.811363,[225881088]=0.542909,[225904513]=-4.2507,[225907584]=-13.6255,[225939456]=83.0703,[225939840]=108.94,[225940992]=39.4638,[225944448]=9.50196,[225944832]=12.3753,[225945600]=24.0674,[225953280]=-8.45652,[225953281]=0.460917,[225953285]=-3.70339,[225953304]=2.47813,[225953329]=-6.75612,[225953355]=-2.7743,[225953664]=-10.9276,[225953667]=0.445492,[225953688]=-46.5274,[225953715]=24.7185,[225953739]=-4.09679,[225954048]=30.6041,[225954072]=3.56833,[225954432]=8.79775,[225954434]=4.5411,[225954436]=-3.50759,[225954456]=1.22072,[225954460]=2.16013,[225954485]=-9.58174,[225954507]=-38.5081,[225954816]=-61.4092,[225954817]=-8.57812,[225954818]=-22.9181,[225954821]=-99.2041,[225954840]=-106.134,[225954841]=2.74857,[225954864]=-49.4072,[225954865]=-25.2467,[225954867]=-24.5892,[225954869]=-10.3748,[225954890]=-59.3162,[225954891]=-28.9942,[225954892]=-5.32908,[225955200]=8.01176,[225955205]=0.806014,[225955224]=9.09322,[225955251]=5.33909,[225955584]=-69.3357,[225957888]=-48.1613,[225957889]=-13.0377,[225957939]=2.11571,[225958272]=-103.903,[225958273]=0.210869,[225958296]=-2.95631,[225958320]=1.24685,[225958323]=-9.74195,[225958324]=-26.2872,[225958347]=-4.14563,[225958656]=-23.2386,[225958685]=-1.58752,[225959040]=-25.9068,[225959064]=-1.37624,[225959065]=-9.10565,[225959088]=3.67981,[225959091]=-27.7469,[225959115]=3.72289,[225959424]=-2.08483,[225959425]=-131.149,[225959426]=-15.0347,[225959427]=-56.0172,[225959428]=-12.4619,[225959429]=-22.6212,[225959448]=-0.647811,[225959449]=-57.3739,[225959453]=-42.092,[225959472]=4.61437,[225959473]=1.02527,[225959475]=-0.386963,[225959476]=-12.4029,[225959498]=0.0773809,[225959499]=-35.7436,[225959808]=-19.5517,[225959809]=9.38084,[225959812]=1.3213,[225959832]=-2.60862,[225959836]=-17.0402,[225959859]=1.88981,[225959883]=-5.91089,[225962880]=17.1791,[225963288]=0.37064,[225963648]=-10.1869,[225964032]=18.6716,[225964036]=10.9641,[225964059]=-12.6189,[225964061]=-13.4698,[225981336]=6.10664,[225982080]=7.25058,[225982104]=5.19386,[225982128]=6.83599,[225982152]=-51.1879,[225982464]=-87.0636,[225982465]=11.177,[225982488]=-17.8261,[225982489]=7.43085,[225982512]=0.942939,[225982516]=1.81551,[225982536]=5.90339,[225982848]=2.41523,[225982876]=5.64845,[225985920]=4.02488,[225985922]=-36.9198,[225986688]=4.20301,[225986760]=-25.311,[225987072]=23.0587,[225987144]=-12.0968,[225988632]=2.27993,[225991680]=2.62809,[225991728]=-12.6463,[226010496]=-37.2127,[226010497]=-7.81363,[226010547]=-1.54044,[226010570]=0.334775,[226013976]=-0.919765,[226015104]=-36.9646,[226015105]=-49.0506,[226015106]=6.90288,[226015154]=-14.3396,[226018560]=-71.8117,[226037763]=-90.8761,[226037784]=6.03327,[226038192]=-22.7701,[226041600]=16.8574,[226042752]=3.80106,[226043904]=1.70425,[226050048]=93.938,[226050432]=99.331,[226050816]=97.836,[226051200]=24.1361,[226051584]=117.062,[226051586]=71.9607,[226051587]=20.5469,[226051589]=50.3069,[226051608]=7.70658,[226052352]=9.18881,[226056192]=40.4459,[226056193]=13.1898,[226056196]=30.8398,[226056576]=32.2097,[226057344]=19.4485,[226057347]=5.5491,[226063946]=1.8052,[226063947]=51.0932,[226064256]=-30.5679,[226064257]=-9.47066,[226064640]=-27.6798,[226065024]=2.07528,[226065408]=-46.4771,[226065409]=-163.987,[226065434]=-1.5845,[226065459]=-1.21812,[226065483]=3.09902,[226065792]=5.83172,[226068480]=-47.2337,[226068864]=-3.79957,[226068865]=-6.60048,[226068866]=-62.2297,[226068868]=-7.32151,[226068888]=0.0355028,[226068889]=-8.95896,[226068890]=-13.4127,[226068891]=2.26378,[226068916]=-9.36508,[226068939]=-3.48956,[226069248]=-9.46903,[226069249]=-10.5787,[226069251]=-4.5477,[226069252]=-0.014415,[226069253]=-1.22789,[226069299]=8.90906,[226069632]=-39.0201,[226069633]=-7.70097,[226069634]=-35.5871,[226069636]=-4.34054,[226069656]=-23.4418,[226069657]=-12.7412,[226069683]=1.29825,[226070016]=-15.1892,[226070017]=-8.87871,[226070018]=-4.4272,[226070019]=-23.0954,[226070020]=18.4664,[226070021]=-14.0192,[226070040]=-59.1931,[226070041]=-6.92514,[226070067]=0.458053,[226070068]=-5.68412,[226070090]=7.6147,[226070091]=6.59971,[226070400]=4.88623,[226070424]=2.54348,[226070474]=7.91078,[226070475]=-1.79059,[226070837]=-20.9061,[226070859]=-26.5644,[226071169]=-11.71,[226071219]=-15.7419,[226071242]=2.49332,[226073472]=8.38698,[226073474]=-3.11803,[226073475]=-2.3,[226073856]=-7.52398,[226074240]=-7.69906,[226074624]=15.37,[226074626]=22.0336,[226074627]=19.4546,[226075008]=-5.67462,[226091904]=-206.68,[226093056]=-12.317,[226093104]=-54.7561,[226096587]=-27.7842,[226097280]=8.16854,[226097304]=7.0453,[226097664]=10.9664,[226098048]=3.64893,[226098120]=-2.08908,[226107264]=48.7244,[226108416]=11.9658,[226110720]=17.3493,[226111872]=20.7985,[226120728]=10.8473,[226124210]=-1.99517,[226124544]=2.80725,[226124568]=6.93177,[226125696]=9.52806,[226129152]=30.3605,[226129153]=27.7676,[226129920]=24.7868,[226130304]=29.6398,[226130306]=12.5504,[226160640]=35.0604,[226160642]=53.0763,[226161024]=153.962,[226161408]=94.3359,[226161792]=54.3543,[226161796]=5.2149,[226162176]=89.1169,[226162177]=45.9934,[226162180]=22.9641,[226162560]=6.75854,[226162564]=12.4431,[226162944]=23.6073,[226162949]=8.02093,[226163331]=20.2036,[226163713]=15.5579,[226165632]=13.3507,[226166016]=22.5202,[226166400]=77.0975,[226166401]=20.6906,[226166403]=47.3309,[226166404]=10.1991,[226166405]=61.0407,[226166784]=61.0276,[226167552]=2.13851,[226167936]=21.3092,[226174464]=-85.947,[226174488]=36.0625,[226174515]=44.658,[226174538]=-17.6831,[226174848]=-25.8065,[226175234]=-1.96239,[226175616]=-73.3581,[226175617]=-32.3507,[226175618]=4.89934,[226175667]=-153.673,[226176000]=-74.0697,[226176002]=-57.5927,[226176003]=-114.358,[226176005]=-23.0443,[226176053]=0.699947,[226176075]=0.88356,[226176384]=-32.5282,[226176386]=-27.1134,[226176387]=0.505648,[226176388]=-43.2817,[226179072]=-46.842,[226179073]=-2.02149,[226179075]=-2.27084,[226179076]=-0.337975,[226179096]=-15.8185,[226179147]=-68.9717,[226179456]=-0.392837,[226179457]=-12.4888,[226179458]=-17.1933,[226179460]=-0.282838,[226179507]=-8.34572,[226179531]=-15.1763,[226179840]=2.11038,[226179845]=0.811295,[226179864]=-15.4403,[226180224]=-3.86434,[226180227]=-33.4794,[226180229]=-7.53915,[226180275]=-5.98417,[226180299]=2.11856,[226180608]=-53.8695,[226180609]=-28.9023,[226180610]=-20.1477,[226180611]=-43.2252,[226180612]=3.41117,[226180613]=-24.7815,[226180632]=-40.3861,[226180633]=-22.0666,[226180659]=4.01458,[226180682]=-7.21413,[226180683]=-2.24373,[226180684]=-1.97741,[226180992]=-21.7726,[226180993]=3.79615,[226181016]=1.23448,[226181019]=-22.5837,[226181067]=-2.72254,[226181068]=-28.7136,[226181378]=12.0919,[226181760]=-1.82091,[226181761]=-21.1665,[226183704]=2.17397,[226184064]=16.9014,[226184065]=4.96135,[226184066]=0.428492,[226184067]=1.34358,[226184139]=2.79526,[226184448]=3.69608,[226184452]=-10.0571,[226184837]=-9.93018,[226184856]=-11.1128,[226184907]=-25.9119,[226185216]=19.8394,[226185217]=4.49431,[226185600]=35.6269,[226185602]=3.05415,[226185675]=1.7609,[226186368]=12.7446,[226202496]=-161.373,[226203312]=13.4055,[226203648]=6.27257,[226203672]=-5.65165,[226204416]=7.06175,[226208256]=17.6217,[226212480]=6.72891,[226212482]=1.12322,[226212532]=1.83359,[226212864]=2.87087,[226212916]=3.7686,[226285440]=-12.4993,[226287051]=6.89933,[226290844]=-32.8078,[226291200]=-23.5632,[226291224]=5.58581,[226291251]=-16.691,[226291275]=6.98218,[226291584]=3.54386,[226291632]=-21.3379,[226291633]=1.26304,[226291635]=11.9117,[226291659]=1.20702,[226294707]=3.53302,[226295115]=-16.5129,[226295808]=-12.4355,[226296192]=-0.270916,[226296216]=-15.2825,[226296267]=6.10137,[226318848]=-3.73989,[226318896]=-4.91025,[226346112]=-6.56799,[226346880]=-1.61991,[226349643]=0.750646,[226374600]=3.02046,[226396032]=-5.61483,[226396800]=-2.17299,[226396824]=1.7263,[226397184]=2.30952,[226400280]=-41.5043,[226400664]=9.07756,[226401408]=-20.8526,[226401437]=-9.49402,[226401461]=-11.64,[226401792]=0.112876,[226401795]=-0.79678,[226401843]=-4.84931,[226401844]=-1.28176,[226401868]=-0.652315,[226402176]=-0.987759,[226402179]=-1.63413,[226405272]=-9.80248,[226405323]=-12.4455,[226405656]=-21.9337,[226406400]=3.75546,[226406424]=-3.84002,[226406451]=-0.232523,[226406475]=4.65744,[226406810]=-60.7682,[226429107]=3.0267,[226429440]=-6.47007,[226457520]=-12.6144,[226506264]=-4.31387,[226510876]=1.35344,[226511232]=7.35322,[226511235]=-2.18242,[226511306]=-0.872168,[226511640]=-1.53982,[226512000]=-24.6719,[226512001]=-21.7778,[226512075]=-54.3702,[226512384]=-13.4911,[226512385]=-33.2738,[226512387]=-40.8505,[226512409]=-28.3643,[226512819]=-29.152,[226513587]=1.60093,[226515531]=-36.0118,[226515840]=4.14406,[226516608]=-7.41061,[226516632]=-2.98221,[226516659]=-5.61595,[226516683]=-0.314615,[226516992]=-43.6769,[226517760]=2.92495,[226540057]=5.23321,[226540416]=3.9889,[226616832]=0.849851,[226617219]=1.59644,[226617240]=1.17497,[226617988]=4.38956,[226618368]=-80.7117,[226618369]=-17.2101,[226618370]=-35.73,[226618392]=2.69299,[226618443]=-38.8971,[226618752]=-71.9989,[226618753]=-26.8645,[226618776]=-3.94314,[226621440]=-12.9448,[226621489]=-34.9002,[226621514]=-16.5864,[226621824]=-10.0498,[226621850]=-2.3609,[226622232]=-64.0534,[226622976]=-27.9055,[226622978]=-102.963,[226622980]=-41.4719,[226623001]=0.089487,[226623027]=-11.9918,[226623360]=-12.8865,[226623384]=-0.297782,[226623411]=-2.29347,[226627584]=3.95609,[226646021]=-42.505,[226646040]=-31.9479,[226672896]=0.668443,[226674048]=-4.63583,[226701696]=-72.4521,[226720896]=3.7697,[226728192]=-7.13524,[226728576]=-201.055,[226728627]=1.12049,[226729344]=-30.4761,[226729345]=2.00868,[226729368]=4.45011,[226732032]=-5.38538,[226732107]=-1.31983,[226732416]=-12.2016,[226732417]=-2.03045,[226732440]=-9.252,[226732800]=-46.3794,[226732875]=-1.62445,[226733184]=-1.17968,[226733235]=-29.2926,[226733259]=0.762296,[226733568]=-21.6971,[226733569]=-1.53326,[226733572]=-2.8558,[226733592]=-3.01769,[226733616]=-3.41728,[226733619]=-5.02534,[226733642]=3.44438,[226733643]=-4.3331,[226733976]=-16.3592,[226734771]=9.2916,[226737024]=4.27918,[226738176]=14.9759,[226755456]=-80.3642,[226756608]=-96.4275,[226760496]=-20.9479,[226761288]=-7.43151,[226784691]=1.50517,[226788096]=-5.83452,[226789272]=5.27325,[226789277]=2.75134,[226789299]=-9.76992,[226793856]=4.74531,[226812293]=-1.85113,[226825344]=33.6907,[226825368]=21.758,[226825419]=26.418,[226831104]=2.84854,[226839168]=-97.635,[226839169]=-27.8055,[226842675]=-4.47871,[226843008]=-61.6785,[226843059]=-1.09126,[226843776]=-1.67355,[226843777]=-90.5007,[226843778]=-5.72584,[226843781]=1.66736,[226843827]=-2.09589,[226843851]=-26.5812,[226844160]=-54.055,[226844161]=-45.2867,[226844162]=-10.6071,[226844184]=-0.54141,[226844235]=-68.4419,[226844544]=-9.97379,[226844568]=-3.67155,[226844592]=1.03606,[226844595]=-2.66502,[226847616]=0.0517629,[226848768]=5.12482,[226848843]=5.07173,[226849152]=-0.67088,[226871857]=-56.1639,[226899891]=-0.435479,[226950144]=12.6376,[226953989]=49.2157,[226954752]=61.9912,[227059584]=45.1689,[227060760]=37.3428,[227061195]=23.294,[227061888]=22.8681,[227063813]=13.3717,[227116416]=34.4076,[227171328]=42.3429,[227171712]=12.6594,[227174784]=16.5594,[227280768]=69.8709,[227281920]=56.9912,[227281923]=24.1588,[227281925]=9.64588,[227285376]=80.2083,[227286530]=31.4486,[227391744]=110.916,[227392512]=12.2281,[227392516]=12.8836,[227392896]=55.4205,[227392920]=33.0218,[227392971]=24.5438,[227395971]=104.676,[227397504]=34.9181,[227397555]=24.9194,[227397579]=46.9756,[227398656]=27.1706,[227447040]=69.8972,[227448192]=58.7036,[227448194]=15.5259,[227448195]=9.8167,[227448244]=9.32485,[227451652]=91.2023,[227452800]=41.4251,[227453952]=20.9482,[227501952]=125.459,[227502336]=106.761,[227503104]=47.0673,[227503106]=76.7668,[227503107]=15.5844,[227503493]=70.5985,[227504258]=29.6493,[227506176]=17.5344,[227506561]=78.0652,[227506944]=84.3877,[227507712]=57.1647,[227508096]=16.5594,[227508864]=35.2141,[227778818]=80.6539,[227778819]=35.5347,[227779968]=50.9974,[227779972]=29.3756,[227781124]=17.6222,[227783424]=52.2234,[227783426]=79.5155,[227784576]=81.0367,[227837952]=10.1899,[227944320]=75.0148,[227945472]=53.7422,[227948928]=13.9937,[227950080]=12.6265,[228054912]=51.0584,[228056448]=12.6594,[228059520]=56.3705,[228059904]=25.7676,[228110592]=93.0489,[228110595]=33.4541,[228111744]=52.3749,[228111749]=10.2514,[228115200]=45.2945,[228115205]=19.8624,[228116354]=17.4759,[228116357]=30.9589,[228165504]=64.1379,[228167040]=105.244,[228170112]=129.792,[228170114]=60.5305,[228171649]=57.1647,[228171652]=31.5043,[228719616]=12.6594,[228939312]=-5.24677,[228939315]=-94.0447,[228939339]=-6.81944,[228939648]=-25.9798,[228939696]=2.05058,[228939699]=-574.686,[228939722]=-706.868,[228940080]=1.18566,[228940464]=-94.8115,[228940466]=-6.28734,[228940467]=-176.135,[228940490]=-115.67,[228940491]=-13.4924,[228940800]=-25.4483,[228940802]=-53.8127,[228940848]=-155.083,[228940850]=-7.37372,[228940851]=-58.5757,[228940874]=-290.441,[228940875]=-33.7519,[228941186]=1.68339,[228941232]=-1.56938,[228941235]=-13.5041,[228941237]=-1.26312,[228941258]=-389.652,[228941259]=-41.7447,[228941260]=-291.939,[228944256]=3.66882,[228944307]=-66.2105,[228945408]=1.47705,[228945482]=6.70362,[228945843]=7.18205,[228945868]=1.5296,[228995402]=1.44588,[228995403]=-15.2708,[228996171]=-0.597171,[228996554]=2.54847,[229049856]=0.0514718,[229049906]=13.3375,[229049907]=-30.6526,[229049931]=-448.491,[229049932]=-22.3518,[229050240]=-176.096,[229050243]=-0.960065,[229050245]=-4.749,[229050288]=-22.762,[229050290]=-47.295,[229050291]=-133.01,[229050292]=5.21084,[229050293]=-519.017,[229050314]=-19.2895,[229050315]=-56.6516,[229050624]=11.9983,[229050672]=-26.0247,[229050675]=-66.7998,[229050698]=-1.83134,[229051008]=-225.476,[229051011]=-1.90215,[229051013]=-56.7947,[229051035]=27.18,[229051056]=-263.705,[229051058]=-129.789,[229051059]=-965.348,[229051060]=-392.535,[229051082]=-180.194,[229051083]=-648.376,[229051084]=-22.2644,[229051392]=-9.66098,[229051394]=-96.5829,[229051395]=-121.265,[229051416]=1.50436,[229051440]=-319.255,[229051442]=-881.459,[229051443]=-23.8259,[229051444]=-60.5392,[229051445]=-336.234,[229051466]=-354.781,[229051467]=-59.2871,[229051468]=-112.824,[229051776]=6.98352,[229051779]=-57.4929,[229051800]=-0.123875,[229051824]=-169.299,[229051826]=-241.672,[229051827]=-324.917,[229051828]=1.10248,[229051829]=7.59706,[229051851]=-20.2185,[229052618]=-53.5133,[229054464]=8.9095,[229054465]=-0.850808,[229054468]=8.90592,[229054512]=14.7978,[229054515]=-88.3927,[229054538]=-31.3531,[229054539]=-102.449,[229054540]=-79.9048,[229054848]=25.744,[229054851]=-1.91963,[229054896]=-7.66293,[229054899]=-36.9273,[229054923]=-0.118336,[229055232]=3.55474,[229055283]=11.2938,[229055616]=-22.0067,[229055664]=-16.8152,[229055665]=6.7894,[229055667]=-44.1987,[229056000]=-7.57111,[229056001]=-60.1052,[229056002]=2.83534,[229056004]=-12.7545,[229056048]=8.10925,[229056049]=3.24892,[229056050]=-46.765,[229056051]=-118.545,[229056053]=5.16572,[229056413]=2.61109,[229056435]=6.08751,[229056436]=-76.3312,[229056437]=3.07229,[229056458]=2.01984,[229056459]=15.0122,[229056460]=3.36135,[229077936]=40.786,[229078731]=6.62787,[229079040]=40.2263,[229079088]=4.01229,[229079116]=-4.17032,[229079424]=9.6832,[229083697]=4.42937,[229105971]=-398.057,[229105994]=3.38131,[229105995]=-9.05349,[229107072]=0.834463,[229107077]=5.18429,[229107120]=-3.60422,[229107123]=-25.3744,[229107124]=-224.262,[229107146]=3.74104,[229107147]=-27.1423,[229107148]=2.83119,[229110144]=-5.83498,[229110602]=4.90802,[229111755]=-28.0057,[229134720]=4.548,[229134792]=3.46767,[229160448]=-85.3114,[229160450]=-33.7486,[229160496]=3.56233,[229160498]=-17.5834,[229160499]=-113.149,[229160500]=-184.262,[229160832]=-34.666,[229160834]=-329.647,[229160835]=3.38906,[229160837]=-252.636,[229160856]=19.6058,[229160880]=-41.5435,[229160883]=-520.861,[229160884]=-65.9918,[229160907]=-98.0637,[229161216]=15.3486,[229161264]=-33.0757,[229161267]=-37.5869,[229161268]=-41.1942,[229161269]=-41.715,[229161600]=-16.3257,[229161602]=-426.596,[229161603]=1.45847,[229161604]=2.2139,[229161605]=3.50133,[229161624]=3.3163,[229161648]=-256.013,[229161650]=-166.453,[229161651]=-166.668,[229161652]=-349.585,[229161653]=-78.6035,[229161674]=-70.9662,[229161675]=-206.949,[229161676]=-38.5384,[229161984]=-114.787,[229161986]=-218.948,[229161987]=-85.5091,[229161988]=-110.654,[229161989]=-125.614,[229162008]=10.274,[229162032]=-314.75,[229162034]=-190.389,[229162035]=-296.037,[229162036]=-152.029,[229162037]=-141.505,[229162058]=-152.606,[229162059]=-360.518,[229162060]=-73.7507,[229162368]=-77.3832,[229162370]=-78.1054,[229162371]=2.07538,[229162372]=-8.66864,[229162373]=-19.6303,[229162392]=-55.0314,[229162416]=-64.418,[229162418]=-95.1197,[229162419]=-125.283,[229162420]=-0.279874,[229162421]=15.8372,[229162443]=-51.6298,[229163187]=-15.7175,[229165056]=10.0605,[229165059]=11.8144,[229165106]=6.02493,[229165107]=-100.605,[229165108]=-25.5126,[229165109]=5.48901,[229165131]=2.69188,[229165440]=12.8049,[229165441]=-4.65901,[229165444]=0.624535,[229165445]=8.07083,[229165464]=-15.8284,[229165488]=-25.7591,[229165489]=-4.99276,[229165490]=-2.98856,[229165491]=-20.7934,[229165493]=-18.2879,[229165515]=-2.33053,[229165824]=10.2033,[229165872]=-46.414,[229165875]=-9.42995,[229166208]=-0.878215,[229166209]=4.96108,[229166210]=-1.10035,[229166211]=1.44604,[229166256]=-56.5838,[229166258]=-111.624,[229166259]=-76.0551,[229166261]=-17.373,[229166283]=-12.9617,[229166592]=-16.4666,[229166593]=-55.2773,[229166594]=-28.5989,[229166595]=-13.345,[229166596]=-15.1533,[229166597]=-25.4609,[229166616]=-34.0987,[229166617]=-10.2265,[229166640]=-10.1591,[229166641]=0.175999,[229166642]=-39.1408,[229166643]=-79.5734,[229166644]=3.97801,[229166645]=-19.8834,[229166666]=-10.9013,[229166667]=6.06606,[229166668]=5.3101,[229166976]=4.21454,[229167025]=-28.1055,[229167027]=-50.5333,[229167029]=14.3873,[229167744]=31.4163,[229167746]=6.80956,[229188480]=15.8802,[229188528]=-337.741,[229188529]=-1.09407,[229188912]=23.514,[229188914]=7.74188,[229189277]=23.0784,[229189298]=-167.986,[229189632]=27.9828,[229189680]=-39.2496,[229189681]=10.897,[229189682]=7.43616,[229189684]=21.5407,[229189685]=-11.3906,[229190016]=5.23536,[229190066]=-13.784,[229193905]=5.42431,[229193906]=7.13585,[229194288]=7.90853,[229194672]=5.80061,[229271475]=3.62948,[229271859]=-4.83111,[229271882]=-19.0776,[229272240]=-8.31385,[229272243]=4.47642,[229272244]=-47.0391,[229272267]=-10.7337,[229272624]=-29.4381,[229272627]=-244.79,[229272628]=2.62966,[229272650]=-33.0697,[229272651]=3.03906,[229272652]=-71.1249,[229273010]=-12.2305,[229273419]=-204.753,[229275648]=10.3824,[229276108]=-14.034,[229277184]=-1.0894,[229277235]=3.97038,[229277259]=-24.8114,[229327923]=-48.005,[229328330]=1.42082,[229328331]=-2.03833,[229381680]=-112.172,[229381682]=-5.51041,[229381683]=-196.222,[229381707]=-302.828,[229382016]=3.33378,[229382018]=4.3668,[229382064]=-26.8698,[229382067]=-106.628,[229382069]=2.74685,[229382090]=6.75549,[229382091]=-126.208,[229382092]=2.42911,[229382451]=-65.0607,[229382476]=-14.4152,[229382788]=7.4395,[229382808]=1.93723,[229382832]=-19.1747,[229382834]=-50.5047,[229382835]=-45.4622,[229382837]=-5.27957,[229382858]=-7.65499,[229382859]=-155.288,[229382860]=-168.369,[229383168]=-0.358706,[229383170]=-28.6512,[229383171]=-2.61676,[229383172]=-18.0694,[229383173]=-0.453034,[229383194]=1.09887,[229383216]=-186.255,[229383218]=5.60405,[229383219]=-357.907,[229383220]=4.1427,[229383221]=-137.497,[229383242]=-433.969,[229383243]=-162.881,[229383244]=-26.8648,[229383552]=16.5782,[229383554]=3.53681,[229383600]=-0.155048,[229383603]=-20.029,[229383604]=-20.5662,[229383627]=5.26898,[229386314]=-27.6482,[229386624]=9.1022,[229386674]=-36.5351,[229386675]=-25.9846,[229387392]=5.37142,[229387441]=2.05858,[229387443]=-24.0912,[229387467]=-51.8634,[229387776]=19.3271,[229387777]=2.05982,[229387827]=-46.4449,[229387851]=2.8281,[229409712]=-2.54076,[229409736]=-1.96202,[229410816]=25.3183,[229410864]=37.548,[229410888]=8.22747,[229410892]=10.5394,[229437696]=17.6394,[229437771]=-24.1728,[229438154]=4.49952,[229438155]=2.85648,[229438539]=3.04679,[229438848]=-16.3585,[229438850]=-0.0505876,[229438899]=-15.7845,[229438923]=-59.0296,[229442379]=-24.7552,[229443456]=3.41002,[229466184]=15.8316,[229492224]=-24.5304,[229492226]=-11.6345,[229492227]=-4.94846,[229492228]=-37.854,[229492229]=-5.30702,[229492272]=-1.76827,[229492274]=-94.277,[229492275]=-503.359,[229492277]=-95.7049,[229492299]=4.25647,[229492608]=-2.65957,[229492610]=24.1347,[229492611]=17.1866,[229492656]=-5.43006,[229492658]=-183.131,[229492659]=-136.336,[229492660]=-0.489951,[229492661]=28.9633,[229492682]=6.47623,[229492683]=-0.819941,[229492992]=37.1352,[229493016]=4.87516,[229493040]=-13.3425,[229493043]=-315.471,[229493376]=-107.7,[229493378]=-204.853,[229493379]=-51.2631,[229493424]=-25.5461,[229493426]=-242.674,[229493427]=-702.233,[229493428]=-350.287,[229493429]=-129.529,[229493450]=-56.2951,[229493451]=-146.236,[229493452]=-2.75572,[229493760]=2.95812,[229493762]=-0.486795,[229493763]=0.917927,[229493764]=-46.1506,[229493765]=19.6115,[229493784]=7.22137,[229493808]=-179.547,[229493810]=-90.8616,[229493811]=-323.376,[229493812]=-261.215,[229493813]=-54.0329,[229493834]=-62.092,[229493835]=-93.5067,[229493836]=-40.3484,[229494144]=28.1626,[229494149]=26.5074,[229494192]=26.0729,[229494194]=-49.3605,[229494195]=-93.3532,[229494219]=7.4336,[229494528]=-151.336,[229494604]=-153.659,[229494912]=0.453939,[229494914]=-0.600961,[229494987]=-184.562,[229496832]=5.07903,[229496836]=1.24206,[229496837]=2.10303,[229496883]=-18.2022,[229496884]=-36.3798,[229497216]=60.111,[229497218]=-19.9265,[229497219]=8.6135,[229497220]=19.6012,[229497221]=11.8368,[229497291]=-3.56471,[229497600]=32.0636,[229497651]=-27.8082,[229497984]=8.72953,[229498032]=4.06823,[229498033]=-7.53437,[229498035]=-44.3551,[229498037]=6.43669,[229498368]=8.04991,[229498369]=16.4811,[229498371]=8.35407,[229498372]=20.3577,[229498416]=4.32994,[229498418]=6.27303,[229498419]=-137.111,[229498443]=5.5448,[229498752]=2.13239,[229498755]=1.7786,[229498756]=3.40713,[229520304]=11.8097,[229521024]=23.6116,[229521026]=-6.03555,[229521076]=-5.93761,[229521456]=24.8211,[229521459]=17.2759,[229521840]=3.19691,[229522608]=-47.0978,[229522632]=-62.7316,[229602864]=-417.158,[229602865]=-313.101,[229602891]=-24.4982,[229603200]=-0.45652,[229603248]=-2.74842,[229603249]=-25.968,[229603251]=-17.7501,[229603632]=-10.5432,[229603633]=2.09768,[229604019]=-153.689,[229604021]=-365.977,[229604042]=-67.0453,[229604400]=-253.105,[229604403]=-153.831,[229604427]=-221.282,[229604787]=1.29476,[229607856]=-6.58004,[229607859]=-30.331,[229608240]=-10.1739,[229608243]=-22.9584,[229608627]=-3.01259,[229609009]=-25.4419,[229609010]=-20.1905,[229658955]=-6.85335,[229713457]=-25.9371,[229713459]=-908.793,[229713460]=-2.46485,[229713483]=8.24719,[229713792]=-41.4129,[229713793]=-12.1356,[229713795]=-92.1979,[229713796]=-28.332,[229713840]=-57.766,[229713841]=-28.0686,[229713843]=-267.894,[229713866]=-40.1158,[229713867]=-12.719,[229714176]=-68.0228,[229714177]=-174.774,[229714224]=-17.6345,[229714227]=-262.484,[229714251]=4.52372,[229714560]=-47.0819,[229714561]=-86.8626,[229714562]=-28.115,[229714563]=-11.7187,[229714564]=-74.609,[229714608]=-106.066,[229714609]=-39.0458,[229714610]=-195.89,[229714612]=-363.825,[229714634]=-65.9704,[229714635]=-14.8171,[229714636]=0.545133,[229714944]=-45.8895,[229714945]=-48.6149,[229714946]=-49.7664,[229714947]=-139.881,[229714948]=-74.8435,[229714949]=-25.6908,[229714968]=1.12773,[229714992]=-236.101,[229714993]=-84.0408,[229714994]=-28.2645,[229714995]=-108.892,[229714996]=-39.9069,[229714997]=-30.9488,[229715018]=-220.987,[229715019]=-265.707,[229715020]=-26.7761,[229715328]=-94.116,[229715329]=-37.1383,[229715330]=-57.4491,[229715331]=-132.965,[229715332]=-3.94129,[229715333]=-11.9296,[229715352]=3.51884,[229715376]=-46.4559,[229715377]=-10.7789,[229715379]=-6.4204,[229715403]=-86.8656,[229718067]=-13.0224,[229718069]=-71.2517,[229718091]=-51.5859,[229718400]=13.39,[229718402]=9.18916,[229718403]=6.58568,[229718448]=-8.69552,[229718449]=-22.3616,[229718451]=-81.4476,[229718453]=-32.0515,[229718474]=2.79564,[229718475]=-90.6181,[229718784]=-4.20118,[229718832]=-17.2817,[229718835]=-48.8822,[229719216]=-30.4695,[229719219]=-43.213,[229719552]=-1.12386,[229719553]=9.28866,[229719554]=-4.91831,[229719555]=-3.59989,[229719556]=-1.83578,[229719600]=-8.41028,[229719603]=0.568932,[229719604]=-95.3171,[229719627]=-10.8146,[229719936]=-17.6959,[229719939]=15.8711,[229719987]=-19.1188,[229741104]=17.4095,[229741488]=22.1947,[229741512]=17.6661,[229742640]=21.442,[229742976]=0.231436,[229743024]=19.3992,[229768779]=7.64005,[229769473]=-131.237,[229769547]=6.94203,[229769931]=-37.646,[229770240]=-19.9505,[229770241]=-10.6421,[229770624]=-7.61594,[229770625]=-8.097,[229770675]=1.15635,[229770698]=12.2083,[229770699]=-60.6257,[229774080]=-3.18147,[229774155]=-22.8588,[229774899]=-11.4179,[229775236]=-2.36508,[229775237]=-19.2941,[229798344]=7.915,[229798345]=2.46032,[229824000]=-981.023,[229824001]=-26.2776,[229824002]=-25.3359,[229824003]=-23.5964,[229824004]=-168.377,[229824048]=-63.6143,[229824049]=-11.108,[229824051]=-165.332,[229824052]=2.00721,[229824384]=-2.49791,[229824385]=-19.3415,[229824386]=-24.8552,[229824389]=-233.002,[229824413]=-55.5959,[229824432]=-43.6276,[229824433]=5.97908,[229824434]=-260.567,[229824435]=-244.777,[229824768]=-22.7375,[229824816]=-32.7606,[229824819]=-410.976,[229824821]=3.87688,[229824843]=1.04161,[229825152]=-42.3918,[229825153]=-198.984,[229825154]=-35.014,[229825155]=-88.8518,[229825156]=-42.4054,[229825200]=-176.549,[229825201]=-163.02,[229825202]=-109.929,[229825203]=-454.874,[229825227]=6.73303,[229825536]=-75.9129,[229825537]=-11.9249,[229825538]=-102.272,[229825539]=-187.976,[229825540]=2.66559,[229825541]=0.441521,[229825584]=-96.4826,[229825585]=-273.985,[229825586]=-49.2753,[229825587]=-272.102,[229825588]=-165.47,[229825589]=-119.453,[229825611]=4.56571,[229825920]=-77.3787,[229825921]=-77.7704,[229825922]=-63.3102,[229825923]=-28.0988,[229825924]=-125.715,[229825944]=2.70398,[229825947]=-129.805,[229825968]=-10.159,[229825969]=5.93067,[229825970]=-7.64455,[229825971]=-226.119,[229825972]=0.51811,[229826355]=-43.951,[229826739]=-40.2076,[229827123]=-61.0621,[229828608]=-15.6001,[229828609]=-1.57345,[229828656]=-33.1595,[229828659]=-64.144,[229828992]=0.903547,[229829043]=-28.2694,[229829044]=-23.9343,[229829376]=2.28578,[229829378]=10.4207,[229829428]=0.601671,[229829760]=5.1972,[229829763]=-19.8393,[229829811]=-62.0695,[229830144]=9.09249,[229830148]=0.769831,[229830149]=-1.53771,[229830192]=9.36628,[229830195]=-18.8804,[229830219]=2.53471,[229830528]=-13.7673,[229830529]=-3.74256,[229830576]=-28.1333,[229830579]=-71.6106,[229851696]=-69.5601,[229851700]=-706.854,[229852080]=-226.056,[229852466]=10.5728,[229852848]=-530.465,[229852851]=5.21156,[229853184]=6.93135,[229853232]=-27.3521,[229853233]=6.01358,[229853616]=20.2048,[229853621]=0.135083,[229934668]=3.31388,[229934976]=3.43631,[229935024]=-157.665,[229935026]=-331.213,[229935027]=-86.0212,[229935052]=1.20938,[229935411]=-103.509,[229935792]=-128.617,[229935795]=-105.486,[229935819]=3.58047,[229935820]=4.0303,[229936176]=-19.0447,[229936179]=-39.1603,[229936180]=-0.365701,[229936202]=-27.6624,[229936203]=-126.869,[229936204]=0.923112,[229936561]=2.63643,[229936563]=-21.5768,[229936587]=-17.1339,[229941171]=-34.9031,[229990731]=0.766677,[229991856]=-28.5335,[229991882]=6.01739,[229991883]=1.95506,[230045184]=-51.0257,[230045232]=-53.3495,[230045235]=-222.94,[230045259]=-8.36491,[230045568]=7.67723,[230045569]=-7.70041,[230045571]=-0.422582,[230045616]=-53.8982,[230045617]=-5.29105,[230045619]=-615.181,[230045620]=-9.24773,[230045642]=-244.138,[230045643]=-487.312,[230045952]=-30.8252,[230046003]=-285.04,[230046336]=-17.3176,[230046337]=-6.21619,[230046340]=0.603459,[230046387]=-18.4156,[230046388]=4.60245,[230046410]=-178.456,[230046411]=-706.824,[230046412]=-14.0635,[230046720]=-43.9669,[230046721]=-25.413,[230046722]=26.9131,[230046725]=-38.0609,[230046768]=-43.0573,[230046769]=-12.3108,[230046770]=-7.48225,[230046771]=-100.338,[230046772]=-25.6521,[230046773]=-30.36,[230046794]=-2.43417,[230046795]=-138.224,[230046796]=2.20598,[230047104]=-63.1319,[230047105]=9.85695,[230047106]=6.83935,[230047107]=-13.1131,[230047128]=-0.979558,[230047152]=-11.4657,[230047153]=-268.257,[230047154]=-22.9067,[230047155]=0.874781,[230047157]=9.03436,[230047178]=-389.604,[230047179]=11.5618,[230050176]=8.0566,[230050178]=5.40799,[230050224]=-6.07796,[230050227]=-1.61651,[230050229]=-4.58964,[230050560]=-2.08027,[230050995]=-54.353,[230051328]=-39.4506,[230051329]=7.30957,[230051333]=-12.5372,[230051379]=-118.323,[230051712]=1.08873,[230051714]=3.19488,[230073290]=-7.88219,[230074368]=-21.1408,[230074440]=40.5827,[230074804]=-11.9529,[230100555]=-5.87932,[230101299]=-29.0235,[230101323]=-3.76827,[230101683]=2.7761,[230102016]=6.4257,[230102400]=-6.44578,[230102451]=-8.94275,[230102475]=-203.119,[230105472]=9.82971,[230105856]=-19.5523,[230107008]=-40.5933,[230107013]=-2.63505,[230155776]=-47.1452,[230155777]=-2.36372,[230155824]=-7.25674,[230155825]=-530.455,[230155826]=1.43174,[230155827]=-84.5118,[230155828]=4.1726,[230156160]=14.7583,[230156161]=-0.940752,[230156184]=10.1094,[230156208]=-269.11,[230156210]=-91.9047,[230156211]=-173.348,[230156235]=-27.7136,[230156544]=-25.069,[230156592]=-17.6049,[230156594]=-1.57934,[230156595]=-148.277,[230156619]=-13.8315,[230156928]=-79.823,[230156929]=-17.0249,[230156930]=-58.1996,[230156931]=-0.686913,[230156932]=-4.57617,[230156933]=-124.559,[230156976]=-133.376,[230156977]=-541.936,[230156978]=-644.42,[230156979]=-193.634,[230156980]=-81.7669,[230156981]=-34.9124,[230157003]=-110.041,[230157312]=8.73008,[230157313]=1.95294,[230157314]=-12.5266,[230157315]=-8.05493,[230157317]=1.30784,[230157338]=1.14212,[230157360]=-74.3731,[230157361]=-58.5691,[230157362]=-1.19931,[230157363]=-159.016,[230157364]=-26.7462,[230157365]=-25.5755,[230157696]=-31.9695,[230157697]=-4.1814,[230157698]=-27.4951,[230157744]=-49.3492,[230157745]=-11.9599,[230157746]=-24.3407,[230157747]=-294.35,[230157749]=4.02224,[230157771]=-19.9776,[230158080]=-204.775,[230160385]=7.96848,[230160768]=-10.0469,[230160769]=-15.2021,[230160770]=4.56772,[230160819]=-11.9599,[230161152]=-0.771016,[230161920]=14.5846,[230161921]=2.08085,[230161922]=-10.6456,[230161971]=-64.1544,[230161973]=-3.47294,[230162304]=1.71345,[230162306]=-36.1071,[230183856]=-14.5999,[230184240]=8.78778,[230184625]=24.3992,[230184960]=-15.8915,[230185008]=19.8325,[230185392]=8.72311,[230185394]=3.43939,[230266802]=-45.8569,[230266803]=3.2215,[230267188]=-77.0392,[230267570]=-125.827,[230267595]=-233.321,[230267952]=-11.0907,[230267955]=-88.1855,[230267978]=-14.3843,[230268721]=-12.8957,[230272565]=-126.901,[230377011]=-190.943,[230377012]=-7.93004,[230377344]=-35.2596,[230377345]=-0.534271,[230377349]=-0.637894,[230377779]=-0.60475,[230378112]=-2.49614,[230378160]=-39.9778,[230378163]=-150.394,[230378496]=-12.6458,[230378497]=-5.81534,[230378498]=-26.0551,[230378499]=-22.9455,[230378500]=-10.8631,[230378544]=-26.633,[230378545]=-112.743,[230378547]=-398.131,[230378571]=-6.29499,[230378572]=-6.21304,[230378880]=0.837031,[230378928]=-8.3508,[230378931]=-209.837,[230379315]=-17.1128,[230381568]=-1.87462,[230381619]=-4.32349,[230381643]=-35.2293,[230381952]=10.0857,[230381953]=2.42064,[230382000]=-7.58878,[230382003]=-82.1912,[230382336]=-0.0463873,[230382337]=-2.45945,[230382387]=-100.256,[230383104]=-0.929459,[230383106]=-39.4423,[230383108]=-6.52278,[230383178]=-33.4454,[230404656]=13.6266,[230406192]=7.66845,[230406216]=20.0601,[230432640]=6.97228,[230432715]=-1.90926,[230433098]=-8.47043,[230433099]=-210.285,[230433408]=-26.3836,[230433792]=-32.5173,[230434176]=-20.0388,[230437632]=4.61361,[230487552]=-167.243,[230487601]=-136.485,[230487603]=-77.4887,[230487936]=-41.2866,[230487986]=-102.541,[230487987]=-177.392,[230488371]=-60.1238,[230488704]=-95.6908,[230488705]=-26.175,[230488706]=-24.4678,[230488707]=-8.82195,[230488709]=-101.034,[230488753]=-706.878,[230488755]=-12.1756,[230488756]=-15.0911,[230489088]=-6.25266,[230489089]=0.122045,[230489090]=-7.11251,[230489093]=5.40694,[230489139]=-492.597,[230489523]=-1.24009,[230490291]=-65.3796,[230490293]=-49.111,[230490677]=-22.7333,[230492164]=2.03351,[230492211]=-75.3249,[230492212]=-26.4624,[230492544]=4.07509,[230492547]=12.7835,[230492979]=-5.72324,[230493312]=-3.78886,[230493696]=13.0748,[230598195]=-115.898,[230598579]=-104.916,[230598960]=-171.119,[230598961]=-118.328,[230598963]=-249.646,[230599346]=-707.033,[230599347]=-205.648,[230599371]=-224.297,[230599731]=-69.9826,[230599755]=-79.249,[230654259]=-96.2986,[230655411]=-41.2086,[230655434]=-362.767,[230655435]=-64.3222,[230708784]=-1.20197,[230708785]=-70.8072,[230708786]=-460.917,[230708787]=-508.132,[230708789]=-100.698,[230708810]=-159.113,[230708811]=-227.422,[230709120]=-1.78659,[230709144]=-2.07426,[230709168]=-86.2772,[230709169]=-116.774,[230709170]=-24.0101,[230709171]=-475.157,[230709172]=-131.308,[230709194]=-74.8714,[230709195]=-316.312,[230709552]=-248.616,[230709555]=-286.409,[230709578]=-105.951,[230709580]=-94.8364,[230709888]=2.54442,[230709917]=1.43905,[230709936]=-34.9884,[230709937]=3.15771,[230709939]=-238.87,[230709941]=-5.79185,[230709963]=-168.614,[230710272]=-19.1953,[230710273]=-50.0593,[230710274]=-18.3738,[230710275]=-7.97012,[230710277]=-0.0922608,[230710296]=-0.0984748,[230710320]=-490.312,[230710321]=-74.0472,[230710323]=-504.512,[230710325]=-61.9762,[230710347]=-76.4218,[230710348]=-13.8225,[230710657]=1.14756,[230710658]=2.20976,[230710659]=-49.9643,[230710704]=-0.18112,[230710707]=-102.075,[230713730]=-17.7217,[230714880]=0.718939,[230715268]=5.02206,[230736432]=-706.824,[230736840]=-1.52779,[230737587]=-706.861,[230737968]=13.2282,[230737992]=7.50461,[230738352]=10.3241,[230738376]=-14.4412,[230764849]=-45.9941,[230764851]=-53.5672,[230764875]=-34.2089,[230765184]=-2.32482,[230765235]=-41.7841,[230765259]=-7.64505,[230765573]=-1.61185,[230765952]=-72.8358,[230765957]=-21.1517,[230766003]=-46.9974,[230770635]=-23.088,[230793266]=-110.707,[230819328]=-0.42863,[230819329]=-3.07613,[230819378]=-149.227,[230819379]=-128.449,[230819403]=-165.958,[230819712]=4.44585,[230819762]=-17.6787,[230819763]=-626.887,[230819787]=-170.739,[230820145]=-174.246,[230820147]=-87.9693,[230820480]=-32.8431,[230820481]=2.8752,[230820482]=-204.82,[230820484]=-22.8734,[230820504]=-1.63854,[230820531]=-69.3727,[230820864]=5.69599,[230820865]=-63.4795,[230820869]=-2.84757,[230820912]=-93.6254,[230820913]=-88.8127,[230820915]=-339.693,[230820917]=-73.025,[230821248]=-5.53149,[230821252]=4.33462,[230821296]=-55.7376,[230821298]=-52.1238,[230821299]=-255.576,[230824320]=-50.6371,[230824371]=-10.0743,[230825139]=-17.3789,[230825472]=-12.2902,[230825473]=0.520121,[230825523]=-30.6968,[230848560]=-120.786};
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
