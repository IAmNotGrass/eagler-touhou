local practice_code=0;
local practice_stage=1,practice_slot=1,practice_native=true;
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
local wait_for=1505;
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
    for(local visited=0;actor!=null&&visited<540;++visited){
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
    local score=0.0,age=n-guard_seen;
    foreach(t in [3,6,9,12,16,21,25]){
        local control=t<delay?t:delay;
        local point_x=x+dx0*control+vx*(t-control),point_y=y+dy0*control+vy*(t-control);
        if(point_x<left+24 || point_x>right-24)score+=1.35;
        if(point_y>320)point_y=320;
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
local AE_TARGET=1;
local AE_PRACTICE=false;
local AE_LAST_STAGE=7;
local AE_WIN="murasa_stage1_win";
local AE_NEXT="murasa_stage2";
local AE_ENDING="ending/murasa";
local AE_SEED=2124606;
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
local AE_CHECKPOINT={};
local AE_EVALUATION=false;
local AE_Q={[995352]=-3.743825102980268,[995382]=-1.0833946068200233,[995387]=3.263181004461887,[995496]=-10.9678413670583,[995520]=-5.164053202091785,[995523]=-8.48504355521431,[995526]=-3.920650959415712,[995532]=-25.222763539083196,[995533]=13.757821603636566,[995538]=-47.77713687286903,[995664]=14.068409294472094,[995668]=4.316433722835806,[995670]=12.585278846811903,[995672]=-85.82777230036481,[995676]=-61.67994751905977,[995682]=13.427092102469523,[997110]=-26.078530329264407,[997115]=-19.518018848786426,[997116]=3.599241477215057,[997248]=-6.598117218212876,[997251]=-3.1291788454059413,[997254]=-40.563616226072384,[997258]=0.7956614698354435,[997260]=-71.7528931155097,[997261]=11.385591670782695,[997264]=-6.4819158908708,[997265]=-2.4600461405192062,[997266]=-226.39779511077825,[997392]=13.25847515570602,[997398]=19.584711284882054,[997399]=1.079235501824276,[997403]=8.312844105528603,[997404]=15.907394068948244,[997413]=-28.52246494114686,[998838]=1.4132305909474943,[998982]=1.5498402789420893,[998988]=-16.821467027078064,[999120]=5.976749435389752,[999122]=2.8041927111224387,[999124]=27.86580737737158,[999126]=25.49014527269548,[999128]=-0.23440940752403439,[999129]=56.18031798627497,[999130]=-14.093062402246453,[999131]=23.626094820917558,[999137]=8.9153386066112,[999138]=4.609706854128679,[1000572]=4.85200527328125,[1000704]=-9.208525802413725,[1000705]=-18.476112580478585,[1000710]=-16.404003502899027,[1000712]=-76.38842791876391,[1000713]=-0.8577309768222968,[1000716]=-59.23725527253381,[1000721]=7.860226227091853,[1000722]=-202.89982788906812,[1000848]=27.115301211324308,[1000852]=4.307691544332252,[1000853]=17.276363237805025,[1000854]=26.2043353340993,[1000857]=1.2332439590625,[1000858]=-11.846575018197486,[1000859]=7.229889318653169,[1000860]=12.524032089646532,[1000861]=-83.8750668589009,[1002294]=-41.00924826633785,[1002432]=2.1225946006862433,[1002438]=-61.82026715267192,[1002450]=-62.59242076622762,[1002558]=7.904179730592518,[1002576]=21.404696257013406,[1002578]=-115.20848523183882,[1002580]=6.7486241671743,[1002581]=7.251891825467613,[1002582]=-39.35065712387649,[1002587]=11.928867449894069,[1002588]=-5.997679016513517,[1002590]=10.83490616254253,[1002594]=20.79810005334044,[1005720]=-4.729396035171405,[1005888]=30.34298522979019,[1005890]=15.757214903042842,[1005900]=13.67515412369654,[1005904]=10.335806901439407,[1006032]=19.691675526337946,[1006035]=12.023254856918234,[1006036]=10.734555100645357,[1006038]=20.393090707804248,[1006044]=-26.202214326692552,[1006050]=26.274463444109298,[1006053]=7.804578138632913,[1006054]=26.842055979057164,[1007472]=-52.05991292673309,[1007475]=-62.52209377126409,[1007478]=-141.6311135486179,[1007489]=-186.37671106303802,[1007490]=-37.08689644558234,[1007616]=28.253899651670654,[1007621]=4.993483568082948,[1007622]=12.225617077344877,[1007628]=14.970534331156355,[1007634]=6.8544242020991994,[1007637]=5.565141389321214,[1007639]=6.037178110566666,[1007760]=18.709518077544022,[1007762]=4.150792070651105,[1007766]=18.063980882022914,[1007767]=28.46160431574211,[1007768]=-24.651360063133403,[1007769]=9.461552873500656,[1007772]=-22.754530753244325,[1007777]=7.7164880478139635,[1007778]=27.39809341076248,[1007779]=11.889466402767525,[1009205]=-82.06922323028171,[1009212]=0.7649998913528614,[1009218]=-28.33552541489258,[1009344]=24.535355254725342,[1009348]=14.177909554709878,[1009350]=-29.61434858728776,[1009362]=4.8450310973794455,[1009470]=3.3021547405645455,[1009484]=9.531496906760259,[1009488]=46.02021535097569,[1009490]=-97.39043200799901,[1009492]=14.263557336512708,[1009494]=5.9347538706166825,[1009495]=13.196971542513598,[1009497]=15.060657191619082,[1009499]=41.216749353609735,[1009500]=15.977795720236092,[1009503]=3.4256611616943395,[1009506]=28.97012550795451,[1009511]=14.223782485814883,[1010928]=-25.61152308895236,[1010934]=-186.16003872679985,[1011072]=28.080934635378597,[1011073]=9.909566333166019,[1011075]=3.8021915827232724,[1011077]=24.453083484664052,[1011084]=26.087241760769842,[1011087]=5.040504182930175,[1011216]=13.999641441421275,[1011221]=19.206958056580433,[1011222]=-24.916337870393505,[1011224]=-64.48123797885341,[1011225]=11.791832880463355,[1011228]=-12.769470630362527,[1011233]=-110.16524045085643,[1011234]=23.460009132251034,[1011238]=22.56451565086939,[1012800]=12.509991649483684,[1012806]=8.259550388943651,[1012944]=8.12789176246049,[1012945]=46.896908097299864,[1012950]=22.85858050262988,[1012955]=15.669008224660967,[1012956]=-0.52537930753713,[1012962]=13.057836547914071,[1016082]=6.045071457014455,[1016087]=5.4485993016131475,[1016130]=-20.914734816208032,[1016232]=-14.234680593168818,[1016262]=0.8702290823181364,[1016264]=-5.942100083697525,[1016266]=-2.689781800840967,[1016267]=2.1439756576499898,[1016268]=-35.0523790550342,[1016270]=-44.15906574105879,[1016406]=8.00127881630401,[1017840]=-17.506345000636003,[1017846]=-22.53047491505797,[1017858]=1.2548093676379355,[1017984]=-54.307306722267604,[1017990]=-0.49067931045133006,[1017996]=-137.31176614250947,[1018134]=-22.32031275461321,[1018136]=-0.7930538020557814,[1018137]=-11.892078392372174,[1018138]=-0.6556813412207132,[1018139]=10.261899540442087,[1018140]=12.670468460066273,[1019538]=9.33189642522576,[1019544]=-46.84834876180481,[1019565]=2.815596612532697,[1019712]=6.2424628846756,[1019718]=-31.189476692318806,[1019720]=-7.969372707006622,[1019723]=2.690706874250818,[1019838]=27.381882514855437,[1019843]=17.406986175168782,[1019856]=-16.74214190506621,[1019858]=4.718703895070813,[1019862]=-0.3618615129460139,[1019863]=-16.064196017137682,[1019874]=-37.33286950644324,[1021296]=9.457855777982987,[1021440]=-26.912438428405164,[1021441]=-11.312738338191245,[1021443]=-32.67425273085396,[1021446]=13.38466723958213,[1021449]=-9.701551470261096,[1021452]=-104.11449798944457,[1021453]=-58.583770471803646,[1021584]=23.562257179528117,[1021586]=11.197117482457317,[1021589]=17.175918549535872,[1021590]=-1.785490875028155,[1021593]=0.5762322500611508,[1023018]=2.2036197599020224,[1023027]=-35.75422917522165,[1023045]=1.6881980361357494,[1023168]=-88.123552327736,[1023173]=-67.12338388532935,[1023174]=-51.163255869100304,[1023176]=3.426741970983018,[1023288]=5.270628958106947,[1023296]=9.68021615783519,[1023312]=11.587391906285637,[1023315]=6.606009970229109,[1023318]=24.687468541587716,[1023321]=-24.054778341359658,[1023323]=8.934076554786117,[1023324]=19.440402977947898,[1026456]=-189.849936507015,[1026644]=8.388329426429971,[1026774]=33.29745522977052,[1026775]=-28.734894305663193,[1026776]=-3.2369836439209734,[1026777]=0.46655094826971183,[1026789]=1.7586823301396124,[1028352]=19.083201531191087,[1028357]=13.971906441559668,[1028358]=-17.36833978861741,[1028496]=43.306200245966295,[1028497]=9.755143285877969,[1028498]=11.248545799856034,[1028502]=31.091513747523226,[1028505]=30.771120869111268,[1028507]=-8.055717718208134,[1028514]=11.38946794414465,[1028515]=13.560759509479277,[1029936]=-130.48602718259988,[1030086]=-2.913960995759958,[1030206]=0.16133347078175164,[1030207]=0.550957841198524,[1030218]=2.3110059659256033,[1030224]=60.93137878764508,[1030230]=29.009106923121475,[1030234]=-90.45879059904172,[1030236]=15.857981588630876,[1030242]=18.38931165033177,[1031664]=-16.53400068164411,[1031667]=-63.753123962919574,[1031808]=27.32229209268151,[1031810]=15.248251493041302,[1031813]=5.522851750547659,[1031818]=-22.6563890425887,[1031820]=17.87669631859697,[1031952]=63.02176886766867,[1031957]=23.111329663506822,[1031958]=0.3993700607311448,[1031959]=26.519617976074805,[1031960]=-55.75691493034059,[1031963]=9.643143338434092,[1031964]=-14.354614781219716,[1033668]=4.30863614288794,[1033680]=-18.463010871154964,[1033686]=-11.09120298743262,[1033687]=5.797497254623418,[1033690]=-20.88116340509002,[1033691]=4.663495299655048,[1033692]=21.960408399354726,[1033697]=2.2478153477217226,[1033698]=12.138069585210062,[1036824]=-126.92447957199865,[1036827]=-61.445874533624746,[1036998]=-6.638792211550489,[1037118]=6.227024220604606,[1037142]=20.314073719199502,[1037146]=7.790421836487981,[1037147]=23.210442638403528,[1037154]=-48.92550709235952,[1037156]=-64.17897760014411,[1038576]=-130.43157839219734,[1038577]=-139.1794550578591,[1038720]=3.5467948134253082,[1038724]=-53.25510271490322,[1038726]=7.507085108344317,[1038727]=-4.126371263082278,[1038728]=4.082636931794075,[1038732]=-32.424473191363504,[1038864]=-20.597217399159994,[1038870]=12.157647517679287,[1038871]=6.471068715093958,[1038873]=21.102929167150684,[1038874]=-33.25351519061282,[1038882]=-97.57604953613709,[1040304]=4.855700521794545,[1040448]=-16.157361080039397,[1040454]=-9.637941741739537,[1040455]=-1.3778586770067884,[1040456]=-69.87581394559635,[1040460]=-27.95779345871998,[1040574]=27.937680404320425,[1040576]=3.82838572629125,[1040592]=8.727404349564475,[1040598]=-35.12747313766025,[1040599]=11.113623111192869,[1040600]=-15.810688791079892,[1040601]=6.14085041946378,[1040602]=0.9094251328816381,[1040603]=12.104319742656331,[1040610]=-5.261832583732997,[1042032]=10.81506632212492,[1042033]=6.493667870141088,[1042176]=-85.98634494075318,[1042177]=-31.63099240738177,[1042178]=-73.25327868550637,[1042181]=-52.66116492113709,[1042182]=12.125232500958736,[1042184]=-6.59825729763131,[1042188]=-11.03826206189489,[1042320]=-0.7329095230937375,[1042322]=-103.15857604098304,[1042326]=-17.820827084406115,[1042327]=1.672174735948782,[1042328]=-8.386162231677007,[1042329]=7.536203059182512,[1042330]=4.135489167435512,[1042331]=-7.134489692107539,[1042338]=-11.972284115154713,[1043880]=-29.029488920512538,[1043918]=-106.31882521381331,[1044024]=-75.13002823241375,[1044030]=-37.92974685733418,[1044032]=7.722660926246645,[1044048]=-36.55069683675623,[1044050]=-67.80645913516867,[1044054]=-14.898908966897295,[1044056]=-10.12628391029599,[1047196]=-144.43543586158142,[1047219]=-109.92041537105189,[1047360]=4.958813196235631,[1047486]=5.60824284811242,[1047491]=1.6735527034803233,[1047492]=10.041630006227527,[1047498]=3.76526495969572,[1047504]=11.682645524102615,[1047510]=-57.55190376364862,[1047516]=12.944691744252461,[1049088]=14.652371775122777,[1049090]=3.9132718235116952,[1049106]=15.782541087923823,[1049232]=-15.932354208775976,[1049234]=-55.5660753533151,[1049235]=-3.3820692685219944,[1049238]=-26.047267196333234,[1049239]=-78.95970816373227,[1049240]=-40.95773819395576,[1049241]=2.0424641264167414,[1049243]=4.904453582824797,[1049244]=13.025314265919409,[1049248]=10.699114688127448,[1049250]=7.226194786087935,[1049252]=6.629248379481973,[1049254]=5.0366191167762935,[1050822]=0.05350445928009231,[1050826]=0.4676065441064709,[1050834]=10.845494551972024,[1050942]=-0.7989388646839447,[1050948]=5.364160518723504,[1050954]=2.9729394646328444,[1050960]=-7.500405840556994,[1050961]=8.989369035076182,[1050962]=-43.127576618888384,[1050963]=11.289709947786813,[1050965]=1.3778456226242772,[1050966]=-14.774468995443971,[1050969]=1.6110735387308504,[1050971]=14.020221942010314,[1050978]=6.2625772654461525,[1052544]=6.286818070895129,[1052553]=0.2433432160545419,[1052688]=-26.427372497877595,[1052689]=13.715734066814717,[1052690]=-62.23300275658453,[1052692]=-13.810705332542673,[1052693]=-29.35622547134562,[1052694]=-4.6681767433068115,[1052695]=-2.074839523414716,[1052696]=-105.56701199186476,[1052697]=11.831818314101463,[1052698]=-28.18937769001798,[1052699]=-13.407432364140197,[1052700]=10.416619807553925,[1052706]=14.878932581391936,[1054398]=-7.333030101407732,[1054416]=-4.0672900627890085,[1054417]=-25.281223528324894,[1054422]=16.519188618475884,[1054423]=-46.720270283726535,[1054424]=-21.671288242378274,[1054426]=-92.64693982743276,[1054428]=15.27739612541264,[1054429]=18.346743995360242,[1054436]=7.731107489319218,[1057584]=35.10441425543086,[1057589]=32.2511980809375,[1058016]=6.128561517524932,[1058022]=21.39715160985936,[1058032]=4.26997271908305,[1058034]=57.704517167597096,[1058036]=83.98361854649386,[1058039]=64.96324487377858,[1058160]=35.46938255891573,[1058165]=3.207689904904468,[1058170]=52.68163050474454,[1058178]=2.385063435274212,[1058280]=58.109874852340766,[1058286]=7.661038416981631,[1058304]=87.09637857369566,[1058307]=68.3012126511894,[1058308]=4.504685480683479,[1058310]=112.86893581303482,[1058313]=60.23954756821595,[1058315]=46.18543103841526,[1058322]=85.21065475031337,[1059024]=55.25762110225434,[1059036]=-48.27646788870982,[1059744]=15.25722952389819,[1059746]=-1.5412705027632545,[1059749]=5.167666703971505,[1059756]=2.104375202165173,[1059759]=2.7056212602499325,[1059762]=22.182304112765905,[1059764]=6.297391174737647,[1059888]=16.446605684492106,[1059889]=3.58498095926048,[1059894]=5.657026283810544,[1059906]=-180.3231292682375,[1060032]=98.57880282537636,[1060038]=72.9730319130897,[1060040]=-2.689523047897554,[1060044]=-3.5456041516588312,[1060050]=62.82521856700816,[1060126]=5.647120706221251,[1060608]=38.496456518080194,[1060896]=7.322052250996416,[1061040]=30.82833198453005,[1061472]=7.670016497456279,[1061480]=16.63126151112324,[1061481]=11.053515397676213,[1061482]=-42.585820370590184,[1061483]=-57.24003805210578,[1061484]=-40.28457940818375,[1061486]=2.2262513489520717,[1061490]=9.504814401204095,[1061493]=1.3635706281221451,[1061494]=2.8679294801211794,[1061598]=0.18051079708581272,[1061617]=3.030208554260101,[1061620]=19.250360862848556,[1061622]=48.536997631077526,[1061623]=58.2121444744044,[1061627]=6.75094597725573,[1061742]=-6.067713543928679,[1061760]=83.56089160325266,[1061763]=33.48444204,[1061766]=104.76975883777936,[1061768]=46.17836202433552,[1061772]=58.67242586249067,[1061782]=48.17152254878159,[1062492]=3.67073424133901,[1062624]=105.4647571403909,[1062636]=93.3652108119315,[1062773]=26.088373431931856,[1063200]=-0.17052570700899994,[1063212]=-12.406295516588468,[1063218]=7.110810232757029,[1063344]=-89.84567277457623,[1063364]=-84.61264755100001,[1063491]=36.134100066437924,[1063494]=51.39866160210469,[1064904]=8.698231004936614,[1065072]=-68.43219542492794,[1065216]=11.37613587103363,[1065230]=10.973167004800167,[1065234]=19.11913106341003,[1065306]=2.1135263533953226,[1065918]=0.9732278784049349,[1065936]=30.2897407060086,[1065954]=1.878279688110795,[1067970]=4.054744519682955,[1068096]=10.707283656561659,[1068100]=5.720786848935555,[1068108]=8.487605502017121,[1068109]=6.223981307162782,[1068112]=5.251098193761226,[1068246]=25.556034015316985,[1068250]=15.1877555218856,[1068390]=-110.95625135691658,[1068394]=-71.75143513922269,[1068396]=3.420746395259811,[1068528]=77.2097441237738,[1068534]=-32.38229072584507,[1068538]=-24.76002506789225,[1068648]=88.1430182174504,[1068672]=80.47939955080436,[1068675]=44.09296613660971,[1068676]=20.413159905591808,[1068677]=26.227869405098005,[1068678]=95.46581938909375,[1068684]=24.201939464319793,[1068690]=57.00315514483073,[1068762]=7.050798166301433,[1069248]=15.221905922515518,[1069254]=-19.94632990786894,[1069262]=-129.88939373524263,[1069368]=26.858416138157516,[1069392]=25.316964596299368,[1069394]=28.180855084276814,[1069522]=9.41726208313597,[1069536]=10.805428376622533,[1069548]=28.935855708313305,[1070115]=6.430210330942961,[1070116]=7.572083229887335,[1070118]=-2.1099517293224483,[1070120]=-188.46844210028164,[1070132]=-4.017023811981399,[1070135]=-0.8000675732539775,[1070256]=22.598644015933374,[1070261]=55.328633949935266,[1070262]=50.274743389415306,[1070400]=102.6195364686618,[1070406]=62.66443484982369,[1070412]=116.60810428190916,[1070994]=-39.385589465323704,[1071121]=4.502411986727575,[1071126]=43.9237894417347,[1071129]=-1.8816295035687467,[1071264]=80.74492234792181,[1071354]=-0.568289501682563,[1071408]=25.756206819598543,[1071410]=27.137658736218253,[1071412]=22.706255803082346,[1071414]=9.066791630589895,[1071564]=13.48930705849747,[1071702]=8.929783362238592,[1071820]=7.096103049459737,[1071852]=-320.8805402295601,[1071978]=-12.893247412335901,[1071984]=21.739508695585318,[1071990]=59.97994052660583,[1071994]=6.359934570484331,[1071995]=3.7102358419787898,[1072002]=-91.58398571798305,[1072006]=-137.19506236011048,[1072128]=94.70087815930997,[1072133]=12.242166068848642,[1072134]=77.04194062212487,[1072140]=100.69571998896635,[1072146]=78.72986967929464,[1072151]=52.73515240907776,[1072704]=35.10425302112439,[1072867]=1.394558194572308,[1072974]=-7.787143983787735,[1073004]=72.01774096354126,[1073292]=16.139638844253255,[1073568]=-0.47812176740428225,[1073580]=-11.202652923380896,[1073585]=3.926611962759718,[1073586]=-0.807959456967375,[1073721]=8.373705604148544,[1073730]=-16.76810960011303,[1073856]=74.9211066645587,[1073861]=37.471610590036775,[1073862]=62.48421141531466,[1075020]=11.228602117023351,[1075278]=2.1951420008019435,[1075305]=0.9147241398481628,[1075440]=15.909215636200992,[1075445]=-52.15795263919523,[1075446]=78.02962792822107,[1075584]=29.98104954630191,[1075596]=9.131071472819974,[1075602]=23.093424136732256,[1076162]=3.6504619719071485,[1076286]=1.3655380256209386,[1076316]=2.925391909851552,[1078752]=4.072616944929948,[1078896]=6.9535345504492945,[1078897]=4.515886548005865,[1078900]=3.6727433660155477,[1078908]=5.59302888902802,[1079021]=6.196253974790615,[1079040]=50.206775700386395,[1079054]=-4.468578993958989,[1079130]=8.27760940531922,[1079776]=-63.32497864797345,[1079904]=32.083289784806496,[1079905]=7.6274376293006085,[1079914]=77.71494778937402,[1080048]=13.385193273204447,[1080480]=15.826989284604545,[1080486]=23.79269709405271,[1080498]=61.911138968980055,[1080626]=18.01609701939863,[1080628]=3.0979987991092415,[1080630]=-146.1589420249738,[1080632]=-192.11770777463659,[1080636]=6.818903893113666,[1080768]=60.02042919439114,[1080771]=23.44775945502157,[1080774]=103.70679499645723,[1080780]=100.74573556510019,[1081632]=5.663763568503272,[1081638]=79.28461607382673,[1082215]=-75.11914991559972,[1082226]=1.7980392974704502,[1082348]=6.193735546215493,[1082352]=24.58677166770286,[1082355]=-0.00626030375773351,[1082364]=4.552333594527947,[1082374]=-84.40730870938368,[1082472]=-4.760946409635796,[1082496]=82.60726728683481,[1082502]=103.3073222162933,[1083360]=104.30603263980771,[1083504]=23.920745584801196,[1083506]=4.95166135078125,[1083941]=-0.29315428920551956,[1083948]=-25.002865457854284,[1083954]=3.084624000812008,[1084080]=3.8472906851914432,[1084102]=-64.45509625501,[1085812]=11.104362074530254,[1085813]=47.94283736594,[1086504]=10.607123884054655,[1086654]=0.8457342268122807,[1086690]=2.459725898802538,[1088832]=7.926829013020001,[1089102]=2.71807751396683,[1089106]=3.455857208436292,[1089120]=5.43922708583282,[1089126]=-3.710291152313593,[1089240]=24.5749214425075,[1089246]=9.267072682350767,[1089264]=15.4072081982286,[1089267]=22.358665752293177,[1089268]=10.602357884444718,[1089270]=-68.18928884316195,[1089272]=-95.83583326033256,[1089384]=57.42866724031835,[1089408]=74.39698978858924,[1089409]=26.872472697486344,[1089411]=27.95009506890191,[1089412]=37.77690483637202,[1089414]=14.653901132120765,[1089420]=16.925454924423033,[1089426]=30.26884219680699,[1089984]=14.784037297676727,[1089988]=10.65926601247662,[1090104]=38.46601883415962,[1090128]=26.49687925114464,[1090140]=2.2964126194624366,[1090254]=-10.049552457286493,[1090272]=8.013999552793374,[1090416]=32.25338519273069,[1090572]=0.20722247364427554,[1090848]=29.41984934990239,[1090854]=-2.2406461592665243,[1090868]=-0.8560308644789174,[1090992]=21.940361069359977,[1090996]=21.371942983251206,[1090997]=65.77859616862003,[1090999]=4.604246060522114,[1091010]=0.9928655159673268,[1091136]=81.03823334159208,[1091139]=26.238100022533885,[1091142]=12.587855544241238,[1091154]=6.751199596506622,[1091712]=35.38836157644104,[1091718]=25.611852524065544,[1091722]=-24.05043146505514,[1091724]=-219.83584496837844,[1091729]=30.481173719691828,[1091856]=19.78787993018674,[1091863]=1.5869628165268872,[1092000]=87.98503979342482,[1092006]=29.486716470833134,[1092012]=35.762568671091564,[1092015]=45.04892708876913,[1092018]=-5.940167972635989,[1092120]=8.959135290775905,[1092124]=4.5075227063068395,[1092144]=5.060696622557216,[1092145]=11.151799747729964,[1092150]=11.252250301953453,[1092163]=8.284929734178759,[1092290]=9.626185866323926,[1092300]=6.815142005081322,[1092438]=4.83954826359375,[1092558]=2.1573649461700386,[1092576]=31.15348189477757,[1092588]=-636.6398020241255,[1092590]=-1308.3908700023437,[1092720]=-29.504844756576766,[1092721]=12.87939616697947,[1092727]=7.606910209191305,[1092738]=10.68067939864532,[1092743]=18.56186489117682,[1092858]=-103.37592480587529,[1092864]=83.47635405081951,[1092866]=37.68600261762564,[1092868]=82.27432061755309,[1092870]=11.006928896514745,[1092884]=-118.45571551902556,[1093417]=21.95092170805763,[1093440]=44.20900443423017,[1093458]=-51.626454406675926,[1093460]=-67.73285564529728,[1093821]=-0.551059717674425,[1093872]=41.29887165105325,[1093876]=4.492486473201022,[1093878]=12.424229367731616,[1093890]=29.34620621825339,[1093892]=16.606069613986598,[1093894]=7.041266319258698,[1093895]=18.081891282190533,[1094016]=20.040789631699862,[1094019]=12.505362838935614,[1094031]=-0.17807715037983488,[1094033]=7.489253988519653,[1094304]=8.464991497558158,[1094316]=-93.07217604595516,[1094322]=6.693092488317057,[1094324]=3.6378891906956246,[1094327]=-185.4505310834266,[1095594]=3.753467802590267,[1095600]=13.786523825082439,[1095606]=12.874676513989586,[1095620]=10.556311362628652,[1095621]=2.950830130102676,[1096054]=7.784275557931383,[1096176]=-19.574818140631706,[1096410]=1.5515595787534577,[1097022]=1.8360009923881706,[1099506]=51.88633737184539,[1099752]=4.97592317564878,[1099776]=47.20231913796026,[1099779]=3.96033886800214,[1099866]=3.658498718881875,[1100512]=-83.12565069963613,[1100640]=61.55225796575183,[1100645]=0.8284400125287192,[1101216]=32.60917439653222,[1101222]=41.93729198432106,[1101372]=-169.71664346814296,[1101504]=104.64452628940754,[1101510]=93.95654041663616,[1101511]=87.15598348526181,[1102080]=18.773892266140393,[1102368]=77.77064307491418,[1102962]=2.3803845977279767,[1103082]=4.995976692413519,[1103106]=-37.40221681815641,[1103208]=-3.013014690805636,[1103212]=-3.767803387573205,[1103232]=56.54789873854133,[1103322]=2.8060481262938692,[1103784]=15.575487981537906,[1103973]=3.9942563989035667,[1104096]=43.77376419122793,[1104099]=-2.4393752812622833,[1104834]=-50.02637935473259,[1104835]=-37.49235564149378,[1104838]=-28.575168898048876,[1106562]=-76.60793534280485,[1107240]=12.87809401757683,[1107426]=3.1576125795946757,[1107552]=1.2251350539390857,[1109856]=24.840358668357926,[1109858]=37.01625611112402,[1109859]=5.753348280712905,[1109862]=-25.040021667388675,[1109863]=5.466148093843708,[1109864]=-107.81933438446522,[1109867]=17.947332378251037,[1109868]=5.276744041542826,[1109874]=-7.56533443777154,[1109875]=-5.598320409741705,[1109876]=-37.270854372938906,[1109982]=3.8025723573727985,[1109986]=7.862516265211836,[1110002]=39.259633981479304,[1110006]=22.237644892692426,[1110010]=1.5206240792762844,[1110012]=3.2613216156432876,[1110120]=39.746681682622835,[1110124]=33.04407565209958,[1110138]=-28.21662038120121,[1110143]=-21.59411560596292,[1110144]=24.012869183758358,[1110148]=15.074557242782674,[1110150]=29.567907138311888,[1110152]=-37.16130553374953,[1110154]=11.039488737413643,[1110156]=14.867441062031249,[1110167]=-45.7289840377299,[1110726]=21.473459055050682,[1110732]=-19.554751302046242,[1110737]=-15.020211902214921,[1110840]=32.18146191027074,[1110864]=5.210914842414714,[1110866]=10.325082475451495,[1110869]=6.435302010630803,[1110870]=-3.2886275002511107,[1110990]=-13.026405711890122,[1111002]=-12.73585321860418,[1111003]=-16.561011976781817,[1111008]=9.631867242758256,[1111012]=11.760640519027834,[1111014]=-9.030766321399724,[1111015]=21.63752231433603,[1111019]=-31.24098767863401,[1111020]=37.56513350161028,[1111029]=-9.828732562389177,[1111031]=-7.6193208636657745,[1111584]=14.242384147030494,[1111586]=-14.419157499386573,[1111587]=9.15910956055741,[1111589]=13.735203198088794,[1111590]=-11.41334692934666,[1111594]=6.648637107959045,[1111595]=-46.21804345572847,[1111596]=-28.980499996116563,[1111600]=-15.426293159210058,[1111602]=-68.34318848276493,[1111604]=-9.903713483223866,[1111606]=-23.387507193044357,[1111607]=16.18615850395194,[1111728]=38.781687239158536,[1111729]=14.984554062040042,[1111730]=10.858379529241594,[1111732]=32.82496015258085,[1111734]=-8.695874803625978,[1111740]=0.7638356807517166,[1111743]=0.010073365360447575,[1111872]=97.66961319796903,[1111873]=46.796083677066115,[1111874]=54.7713739286916,[1111878]=32.80754258314364,[1111879]=10.320220884143973,[1111884]=15.753954277202714,[1111890]=-2.5045948722495197,[1111891]=18.605178089253407,[1111892]=31.000306891627503,[1111893]=-34.90351198492472,[1111967]=0.021349129114413834,[1112448]=27.20731151025056,[1112450]=-3.9170266682101276,[1112452]=3.013294842491425,[1112460]=-146.62849691958806,[1112464]=-7.157715405271918,[1112466]=-62.46343597158747,[1112592]=18.67093574315164,[1112593]=13.995332216582234,[1112598]=-6.822561569863571,[1112602]=3.0736651752567044,[1112603]=1.1936913462007281,[1112607]=-26.079349829833532,[1112608]=-21.58378348680529,[1112609]=24.531865898451095,[1112736]=43.215093219877105,[1112737]=65.70661569532243,[1112738]=10.466187253518148,[1112742]=-13.01580097584969,[1112744]=-28.22107669237263,[1112747]=-22.09714970098706,[1112748]=1.382742156336775,[1112750]=-96.33584251449165,[1112753]=50.486680371371605,[1112874]=7.106342913819829,[1112898]=11.989334432085212,[1112902]=9.871205624546004,[1113024]=15.589327346502834,[1113036]=-0.640663099884767,[1113312]=7.393671943665118,[1113318]=5.487312095710422,[1113324]=-38.879554985026985,[1113325]=-45.947022567177946,[1113329]=-185.8709043570847,[1113330]=-13.262890793533192,[1113332]=29.40453237195595,[1113334]=26.324091777691205,[1113456]=11.582951677406667,[1113465]=3.347440638964626,[1113468]=0.3804800848437879,[1113472]=0.7031158927243129,[1113478]=15.36370139909069,[1113600]=18.76440698234985,[1113606]=12.738375332791318,[1113610]=18.090517893670174,[1113618]=-59.973026212473556,[1113621]=-78.71518696871522,[1113642]=-0.13265032794328463,[1113690]=0.1899941257054007,[1113694]=0.7262437465643243,[1114188]=-18.606452328103273,[1114302]=2.399521122007533,[1114470]=17.692019839020062,[1114475]=14.588730825803273,[1114476]=60.35821268091547,[1114506]=-0.31568771404739343,[1114509]=-0.4076643805052313,[1114533]=-0.45930904543397577,[1114626]=19.09832117642996,[1114627]=16.30314418448133,[1114628]=12.373585788901174,[1114631]=18.055800736452696,[1114752]=10.93758502511442,[1114764]=-0.4260961124478524,[1115040]=32.48064002177202,[1115041]=18.562128194327755,[1115052]=-140.85939718058322,[1115055]=4.818849545838256,[1115056]=-25.394200247758718,[1115058]=-88.87344204327104,[1115059]=16.018858489262616,[1115061]=-140.62257540752088,[1115062]=20.330611017070954,[1115063]=-75.16035842472544,[1115202]=23.67304770119466,[1115203]=15.75759290760122,[1115205]=12.674125067108099,[1115346]=-95.87283469578962,[1115349]=-68.68311332838917,[1115418]=1.0957594261137313,[1116330]=5.748759382340628,[1116334]=4.615070984755196,[1116744]=18.333215546903453,[1116762]=20.143034833001085,[1116772]=31.173383347877447,[1116774]=4.422547200341686,[1116780]=-106.09677955853596,[1116785]=22.417568077016533,[1116786]=-21.758983194752858,[1116789]=11.402854524593767,[1116790]=9.386941427627411,[1116918]=1.968197152999537,[1116919]=2.55710909210908,[1117146]=0.4288988409671959,[1117632]=37.17035656391524,[1117926]=12.230231175758515,[1117986]=-0.6769117189959584};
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
    local resource=AE_ROLE=="yorigami_js"?an(ar(p,"shion"),"mode")>0:(wm>0 && an(p,"water_pre_charge")>=wm);
    s=s*2+(resource?1:0);
    local energy=an(p,"dash_limit");
    s=s*3+(energy<1?2:(energy<2?1:0));
    s=s*4+((an(e,"com_count").tointeger() & 3));
    return s;
}
local function potential(p){
    // Signed bounded resource potential: gain/spend cycles cannot manufacture reward.
    local wm=amax(1.0,an(p,"water_charge_max",100));
    local wet=amin(1.0,amax(0.0,an(p,"water_pre_charge")/wm));
    local stock=amin(3.0,amax(0.0,an(p,"power_stock")));
    local charge=an(p,"power_charge")>0?1.0:0.0;
    return wet*12.0+stock*12.0+charge*12.0;
}
local function legal(a,p,e){
    local expert=AE_PALETTE[a],dx=aa(an(e,"x")-an(p,"x"));
    if((expert==0 || expert==1 || expert==5) && ar(p,"enable_attack")==false)return false;
    if(expert==2 && an(p,"water_reload")>0)return false;
    if(AE_GUARD && an(p,"life")<=AE_CRITICAL && an(e,"weak_time")<=0 && dx<AE_NEAR && expert==1)return false;
    return true;
}
local function choose(s,p,e){
    local options=[],best=-1,bv=-1e30;
    for(local a=0;a<AE_PALETTE.len();++a){
        if(!legal(a,p,e))continue;
        options.append(a);local v=qget(s,a);
        if(best<0 || v>bv){best=a;bv=v;}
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
            if(sh<prevsh)reward+=(prevsh-sh)*25.0;
        }
        if(st==prevstage && ph>prevph && hp>0)reward+=120.0+hp;
        reward+=pot-prevpot;
        if(hp<=0 && prevhp>0)reward-=1800.0;
    }
    local terminal=!active || hp<=0 || st!=prevstage || ph!=prevph;
    local long_charge=AE_PALETTE[qa]==2 && AE_ROLE!="flandre" && AE_ROLE!="yorigami_js";
    local duration=long_charge?AE_CHARGE:AE_DURATION;
    if(pending && (terminal || n-since>=duration)){
        notes.append("Q2TD "+qs+" "+qa+" "+reward+" "+s+" "+(terminal?1:0)+" "+amax(1,n-since)+" 0 "+(active?legal_mask(p,e):0));
        pending=false;reward=0.0;
    }
    if(active && !pending){qs=s;qa=choose(s,p,e);since=n;pending=true;}
    prevn=n;prevhp=hp;prevehp=eh;prevmx=mx;prevsh=sh;prevph=ph;prevpot=pot;prevstage=st;
    return AE_PALETTE[qa];
}
local function attack_edge(n,p,toward,vertical=false){
    local age=an(ar(::getroottable(),"_vpad1"),"button2",0),t=n-since;
    // Hold the initial X frames, then release until the native edge counter resets.
    if(t%24>=8 || age>=8)return [toward];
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
        out=dist<AE_FAR?[away]:[toward];
        if(an(p,"dash_limit")<2 && an(ar(::getroottable(),"_vpad1"),"button1")<3 && (n-since)%12<2)out.append("Z");
        return out;
    }
    if(expert==4){
        if(ar(p,"ground")==true && (n-since)%18<2)return ["UP","Z"];
        return dy< -35?[toward,"UP"]:[away];
    }
    if(expert==1)return dist<AE_FAR?attack_edge(n,p,toward,dy< -45):[toward];
    if(expert==5){
        if(dist<AE_NEAR && !weak)return [away];
        return attack_edge(n,p,toward,dy< -50);
    }
    // Role-specific default engagement range. No Murasa frame-script fallback in combat.
    if(dist>AE_FAR)return [toward];
    if(!weak && dist<AE_NEAR && an(p,"life")<AE_CAUTION)return [away];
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
