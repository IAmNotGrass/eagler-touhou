local practice_code=0;
local practice_stage=6,practice_slot=1,practice_native=true;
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
local wait_for=1493;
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
local AE_TARGET=6;
local AE_PRACTICE=false;
local AE_LAST_STAGE=7;
local AE_WIN="murasa_stage6_win";
local AE_NEXT="murasa_stage7";
local AE_ENDING="ending/murasa";
local AE_SEED=2207677;
local AE_EPSILON=0.25;
local AE_ALLOWED=0;
local AE_NEAR=120;
local AE_FAR=240;
local AE_DURATION=24;
local AE_CHARGE=96;
local AE_CAUTION=70;
local AE_CRITICAL=40;
local AE_GUARD=true;
local AE_PALETTE=[0,1,2,3,4,5];
local AE_CHECKPOINT={["stage"]=5.0,["phase"]=4.0,["ehp"]=0.0,["emax"]=84.0,["hp"]=10.0,["shield"]=1.0,["water"]=0.0,["water_max"]=1000.0,["stock"]=0.0,["energy"]=0.0,["enabled"]=0.0,["event"]="murasa_stage5_win",["continues"]=0.0,["px"]=398.385,["py"]=250.659,["ex"]=140.0,["ey"]=84.0999,["com"]=0.0,["attack"]=0.0,["frame"]=53820};
local AE_EVALUATION=false;
local AE_Q={[191112242]=-9.60351,[191112576]=-2.90693,[191112580]=-0.614083,[191112627]=-0.777214,[191112651]=3.14822,[191112960]=6.5145,[191112984]=11.8221,[191113728]=2.15903,[191114112]=6.94887,[191114116]=11.8648,[191114163]=0.644157,[191114187]=6.17457,[191168256]=17.8219,[191168261]=12.9668,[191168280]=12.6999,[191168285]=12.6013,[191168307]=-5.44881,[191168309]=0.575407,[191169408]=-1.25749,[191169459]=-5.9841,[191169483]=1.58926,[191218176]=9.63299,[191222784]=-3.92554,[191222835]=-4.19886,[191223168]=21.5729,[191223172]=1.34853,[191223192]=0.214554,[191223552]=52.444,[191223576]=10.583,[191223578]=6.3484,[191223600]=5.07797,[191223602]=3.11582,[191223603]=2.31796,[191223604]=3.48129,[191223626]=4.92683,[191223627]=-3.97995,[191223987]=0.51549,[191224320]=2.40129,[191224324]=3.31964,[191224344]=2.55165,[191224371]=-10.7287,[191224395]=0.575714,[191224704]=22.3533,[191224707]=0.879018,[191224708]=3.62512,[191224709]=7.81003,[191224728]=10.4305,[191224730]=24.5456,[191224755]=25.4293,[191224779]=-4.51777,[191224780]=24.3575,[191250481]=2.81044,[191250816]=14.6243,[191252379]=18.5644,[191278848]=39.5601,[191278850]=-0.577374,[191278872]=25.7125,[191278898]=4.21962,[191278899]=24.7907,[191278922]=-0.497886,[191278923]=8.0681,[191278924]=1.32744,[191279643]=2.98536,[191280000]=30.7361,[191280001]=18.6384,[191280002]=15.0725,[191280004]=4.44155,[191280005]=5.81492,[191280051]=5.11303,[191280052]=0.835839,[191280074]=1.78101,[191280075]=2.73576,[191306496]=18.9226,[191329152]=1.62319,[191333376]=3.19807,[191333380]=0.251108,[191333451]=-11.9432,[191333760]=30.4338,[191333761]=2.79959,[191333763]=2.21254,[191333765]=0.422035,[191333784]=7.75284,[191333788]=0.373664,[191333810]=2.33212,[191333811]=5.89734,[191333835]=1.58313,[191334144]=19.227,[191334145]=5.25411,[191334146]=1.23118,[191334168]=3.83263,[191334219]=15.1361,[191334912]=30.1633,[191334914]=5.22398,[191335296]=11.585,[191335298]=-11.4541,[191335300]=-10.2261,[191335372]=1.48054,[191361024]=-8.74299,[191361048]=-10.0652,[191361408]=-4.0571,[191361411]=1.3555,[191361432]=1.21307,[191361456]=-9.48895,[191362565]=4.83476,[191444352]=23.1747,[191444357]=-4.75622,[191444736]=2.80697,[191444760]=1.83962,[191444787]=-0.0296484,[191444788]=-0.466133,[191444811]=72.7199,[191445889]=-11.0127,[191445912]=3.34871,[191445939]=-2.08242,[191445963]=3.49276,[191445964]=4.70747,[191472384]=19.2635,[191472456]=15.3056,[191473608]=4.54269,[191500032]=6.23222,[191500033]=-10.8135,[191500056]=9.80658,[191500083]=17.1613,[191501184]=18.5091,[191501185]=-5.16927,[191501208]=2.16306,[191501233]=20.1139,[191501235]=2.16577,[191501237]=14.3471,[191501259]=6.83586,[191550003]=10.7124,[191551872]=15.6233,[191554560]=1.41322,[191554584]=-8.15437,[191554589]=-4.27072,[191554611]=1.14257,[191554944]=0.764034,[191554948]=1.16416,[191554949]=3.12287,[191554972]=2.80794,[191554995]=-5.93867,[191555019]=-2.19762,[191555328]=27.7449,[191555330]=3.40678,[191555331]=8.2656,[191555332]=0.870903,[191555352]=6.7943,[191555379]=3.02493,[191555403]=24.7059,[191555736]=4.07949,[191555763]=0.426868,[191556096]=2.41663,[191556120]=2.54429,[191556144]=-10.929,[191556147]=-9.80161,[191556148]=2.49458,[191556171]=1.34264,[191556480]=36.9723,[191556483]=1.53053,[191556485]=19.492,[191556504]=0.844688,[191556509]=-5.46808,[191556528]=16.3789,[191556530]=-1.36881,[191556531]=4.97168,[191556554]=15.3579,[191556555]=-7.72099,[191556556]=1.30631,[191607168]=23.3854,[191607169]=19.6399,[191610624]=51.8701,[191610625]=4.28552,[191610626]=8.96069,[191610627]=5.77365,[191610629]=14.35,[191610648]=-0.208217,[191610675]=32.0904,[191610676]=11.8255,[191610698]=-4.33179,[191610699]=27.2776,[191611776]=22.7784,[191611777]=-0.0302049,[191611778]=19.0757,[191611780]=-5.90693,[191611800]=4.38401,[191611802]=24.1069,[191611803]=0.936228,[191611827]=5.69599,[191611828]=0.813088,[191611850]=1.51891,[191611851]=9.13203,[191611852]=2.29152,[191660544]=13.87,[191660568]=4.5247,[191660619]=3.47814,[191661003]=4.48048,[191665152]=12.7556,[191665153]=4.57446,[191665155]=0.318918,[191665156]=2.04187,[191665157]=2.22792,[191665176]=8.01,[191665227]=0.384075,[191665536]=38.4959,[191665539]=1.73853,[191665540]=4.09369,[191665560]=3.69383,[191665584]=2.13242,[191665587]=0.395243,[191665611]=6.58113,[191665612]=0.0219503,[191665920]=18.6943,[191665923]=24.179,[191665995]=11.3055,[191666304]=9.53003,[191666688]=13.0521,[191666690]=15.5151,[191666739]=6.1764,[191666763]=-4.15499,[191667072]=4.21701,[191667074]=5.47902,[191667147]=1.94451,[191692800]=-7.08402,[191692801]=4.39247,[191692803]=0.86531,[191692804]=3.99297,[191692828]=0.704316,[191692848]=-3.47605,[191693184]=2.82891,[191693208]=-1.90219,[191694336]=-6.40279,[191694408]=3.45201,[191694720]=1.72126,[191775746]=6.03199,[191775747]=4.64513,[191775795]=-1.53808,[191776128]=1.96734,[191776179]=-10.8405,[191776181]=2.70227,[191776203]=-6.31004,[191776512]=4.97047,[191776563]=2.95585,[191777664]=1.16603,[191831812]=1.04882,[191831832]=1.26375,[191831836]=3.65838,[191831859]=2.26317,[191833012]=-6.53459,[191886336]=5.91491,[191886340]=1.51971,[191886410]=0.513624,[191886411]=0.371225,[191886720]=14.7319,[191886721]=4.4834,[191886722]=6.16193,[191886723]=2.25415,[191886795]=3.06033,[191887104]=13.8682,[191887106]=5.65414,[191887107]=3.74808,[191887179]=5.11743,[191887872]=33.1168,[191887876]=5.61328,[191888256]=14.1686,[191888257]=1.68002,[191888260]=2.07038,[191888280]=-8.56736,[191913984]=-8.2719,[191915904]=30.7763,[191942016]=5.05808,[191942400]=43.1932,[191942402]=4.53155,[191942404]=2.66972,[191942405]=2.71829,[191942787]=5.13943,[191943552]=21.4939,[191943553]=9.16058,[191943555]=5.38372,[191943556]=15.2037,[191943627]=-1.342,[191992320]=12.5137,[191992704]=1.23249,[191996928]=0.308817,[191996929]=5.79459,[191996930]=12.3213,[191997312]=30.1319,[191997314]=-4.81292,[191997315]=3.58595,[191997316]=3.74562,[191997317]=4.16953,[191997363]=23.7991,[191997387]=1.06906,[191997696]=40.3207,[191997697]=2.77173,[191997698]=25.3393,[191997699]=0.59567,[191997771]=0.801947,[191998082]=2.52822,[191998464]=24.6669,[191998466]=-13.8588,[191998467]=3.90191,[191998468]=4.91162,[191998848]=5.56421,[191998852]=1.41859,[191998923]=-3.73944,[192024576]=-8.20987,[192024960]=-1.28898,[192024963]=0.915069,[192024984]=1.03545,[192025008]=2.56994,[192025344]=4.77064,[192026184]=-4.88952,[192107520]=-8.16315,[192107904]=-2.47937,[192107908]=-6.22739,[192107928]=-2.64076,[192107952]=-5.19217,[192107955]=-2.5412,[192108288]=17.3926,[192108291]=4.60832,[192108293]=1.03655,[192108312]=0.998088,[192108339]=1.331,[192163584]=0.68801,[192163635]=0.748212,[192164736]=2.69716,[192218112]=5.25405,[192218496]=6.76499,[192218880]=18.9909,[192218883]=4.45273,[192218885]=3.17543,[192218931]=2.62106,[192219266]=0.503482,[192219268]=0.412019,[192219269]=3.79202,[192219648]=5.02229,[192219651]=1.31751,[192219723]=2.62477,[192219724]=2.88183,[192220032]=14.2935,[192220107]=2.00795,[192246144]=2.54337,[192269568]=37.2177,[192273792]=4.75427,[192274176]=30.7186,[192274177]=1.61167,[192274178]=2.178,[192274179]=3.61142,[192274180]=3.59644,[192274181]=1.58079,[192275328]=5.46293,[192275403]=6.68691,[192301824]=1.16458,[192328704]=17.3116,[192328705]=-1.27867,[192328707]=-14.4132,[192328709]=1.58263,[192328754]=13.2559,[192328755]=-9.43479,[192328779]=3.23746,[192329088]=12.495,[192329089]=0.917235,[192329090]=3.30297,[192329092]=-0.968219,[192329093]=1.71042,[192329112]=1.66558,[192329139]=1.32965,[192329163]=1.45435,[192329547]=24.3605,[192329548]=17.9461,[192330240]=7.99262,[192330243]=2.73681,[192330244]=-5.87925,[192330264]=1.04729,[192330624]=-0.499204,[192330627]=1.06247,[192330700]=2.20659,[192356356]=0.65605,[192356400]=-12.9046,[192356424]=-14.1425,[192356736]=-7.14418,[192356740]=1.94408,[192357888]=-8.39393,[192439680]=-1.78671,[192439684]=2.44655,[192439685]=0.460159,[192440064]=4.69091,[192440832]=2.27375,[192440837]=0.78307,[192441240]=2.05249,[192466944]=0.510196,[192467352]=0.792691,[192467784]=1.50602,[192468480]=2.96926,[192468528]=1.04288,[192489984]=0.696224,[192495360]=11.0224,[192496512]=1.56397,[192545280]=0.515209,[192549888]=0.44942,[192550272]=9.33366,[192550273]=0.388646,[192550275]=2.10809,[192550324]=2.64226,[192550347]=3.61626,[192550656]=3.05691,[192550680]=1.38698,[192550731]=3.6392,[192551040]=1.51929,[192551424]=15.0957,[192551428]=15.9457,[192551809]=2.68407,[192577944]=2.64497,[192578304]=1.65812,[192579504]=5.0298,[192601344]=0.930163,[192605952]=22.9586,[192605953]=4.85333,[192605954]=0.480853,[192605956]=4.82221,[192606027]=0.888786,[192607104]=10.7654,[192634752]=3.86814,[192634753]=1.37367,[192660480]=2.47311,[192660482]=-13.3666,[192660864]=17.6156,[192660866]=2.02376,[192660867]=1.02088,[192660868]=3.18472,[192660869]=1.49829,[192660939]=-4.16343,[192661248]=10.3635,[192661323]=0.827592,[192661632]=3.95275,[192662016]=1.29729,[192662019]=2.4393,[192662040]=1.55887,[192662404]=1.86386,[192688128]=-23.7944,[192688512]=23.4393,[192688584]=1.37984,[192689304]=1.98335,[192771072]=-1.77016,[192771480]=3.12582,[192771481]=1.51383,[192771531]=1.20177,[192771840]=17.9718,[192771841]=2.78624,[192771842]=5.06778,[192827136]=-1.99345,[192827160]=0.967775,[192828288]=-2.55555,[192854859]=-0.889716,[192881664]=-9.17518,[192881688]=-0.699584,[192881691]=2.07343,[192881739]=-1.36872,[192882048]=14.9676,[192882049]=2.1614,[192882050]=-0.220329,[192882052]=-7.94705,[192882072]=2.84703,[192882099]=-5.46444,[192882123]=5.69946,[192882432]=6.29685,[192882433]=1.03941,[192882507]=4.36647,[192882816]=1.49086,[192882891]=2.91131,[192883200]=5.21755,[192883275]=2.22963,[192883276]=1.91735,[192883584]=1.15114,[192883589]=-3.33861,[192883659]=1.46469,[192909744]=0.171107,[192910128]=-1.13989,[192911234]=1.7663,[192937728]=13.5031,[192937733]=2.67723,[192938880]=4.09562,[192938881]=2.80017,[192938931]=0.867334,[192965376]=1.1394,[192966528]=1.34311,[192992256]=-6.30308,[192992258]=-13.7302,[192992259]=1.58202,[192992260]=2.43203,[192992280]=0.304608,[192992640]=0.617701,[192992642]=0.784875,[192992715]=2.38713,[192993099]=0.716196,[192993792]=-5.04655,[192993797]=2.40007,[192993817]=1.8457,[192994176]=-0.633587,[192994177]=1.40407,[193019904]=-2.08102,[193020288]=-22.5923,[193020291]=-1.60498,[193020312]=-14.4611,[193021056]=1.26651,[193021061]=1.01567,[193099008]=6.24761,[193099035]=-0.180439,[193099083]=1.09038,[193099776]=23.7734,[193099779]=3.44372,[193099851]=0.00810148,[193100236]=1.75814,[193103232]=32.9421,[193103640]=6.21071,[193103691]=5.87169,[193104459]=0.095457,[193104768]=25.9243,[193104843]=4.80295,[193112115]=-0.815429,[193112907]=-0.718642,[193114059]=0.350195,[193116723]=4.23326,[193116725]=-9.06417,[193116747]=1.51605,[193117056]=1.41323,[193117107]=2.1248,[193117440]=1.17594,[193117464]=4.12257,[193117491]=-1.62673,[193117515]=2.48708,[193118592]=0.796773,[193118667]=8.7422,[193154304]=5.46673,[193158912]=13.5896,[193158914]=21.0128,[193160067]=7.65009,[193168128]=-0.572056,[193168179]=-1.04214,[193172736]=-11.3689,[193172740]=1.85091,[193172787]=0.597351,[193172811]=3.77671,[193173888]=-0.458185,[193173963]=-1.41009,[193205760]=21.0405,[193209216]=5.66639,[193209291]=23.3157,[193209600]=14.0483,[193209604]=8.41184,[193209624]=8.51373,[193209651]=0.270066,[193209675]=26.4706,[193210442]=2.30208,[193210752]=12.6715,[193213877]=16.4709,[193214208]=17.6206,[193214213]=3.62281,[193214232]=10.6335,[193214259]=8.70322,[193214976]=12.3482,[193215004]=9.59629,[193215360]=49.7341,[193215364]=8.01688,[193215384]=4.60668,[193215388]=7.86849,[193215435]=1.48346,[193222731]=0.723802,[193223040]=4.30661,[193223064]=-0.0380978,[193223091]=0.600697,[193223115]=1.88722,[193223424]=3.69187,[193223448]=17.7092,[193223450]=1.85003,[193223475]=19.6105,[193223498]=14.1271,[193223499]=10.3993,[193223859]=2.89425,[193224196]=2.66578,[193224242]=2.24002,[193224243]=4.95457,[193224267]=0.779927,[193224576]=1.87079,[193224600]=10.1903,[193224627]=6.41759,[193224650]=5.95544,[193224651]=11.9757,[193227316]=-6.89354,[193227338]=2.70445,[193227339]=4.12433,[193227648]=13.2039,[193227672]=3.92624,[193227699]=2.8835,[193227723]=5.74114,[193228032]=-4.30131,[193228034]=7.77638,[193228037]=-1.82053,[193228056]=11.7885,[193228080]=0.354709,[193228081]=2.13083,[193228082]=7.04256,[193228083]=11.2706,[193228107]=1.20011,[193228851]=2.82721,[193228874]=3.16984,[193228875]=3.14124,[193228876]=1.51925,[193229184]=26.3846,[193229185]=2.40054,[193229187]=3.4513,[193229188]=-3.78803,[193229189]=4.3188,[193229208]=5.38709,[193229210]=7.87477,[193229232]=-6.80071,[193229233]=4.01011,[193229234]=8.54777,[193229235]=5.99773,[193229259]=-1.14072,[193251072]=4.98656,[193252248]=5.72031,[193255680]=2.9386,[193255704]=16.5297,[193255728]=4.95211,[193255752]=8.29023,[193256857]=8.39517,[193256880]=1.9163,[193256904]=2.00286,[193264896]=18.8137,[193264970]=6.39889,[193264971]=9.44557,[193266048]=8.76728,[193266051]=3.48254,[193266099]=9.78415,[193266123]=22.384,[193269504]=25.0014,[193269555]=5.38136,[193270656]=21.6858,[193270658]=13.8139,[193270661]=7.17138,[193270731]=1.92838,[193278720]=8.74078,[193278724]=4.26807,[193278768]=-0.331107,[193278771]=2.50534,[193278795]=-1.86941,[193279872]=18.3522,[193279873]=4.74914,[193279875]=5.87552,[193279923]=10.5137,[193279925]=5.25533,[193279947]=8.04875,[193283328]=8.31588,[193283329]=4.05778,[193283330]=5.10491,[193283331]=5.99591,[193283332]=1.23722,[193283333]=2.66187,[193283352]=2.86151,[193283379]=6.52495,[193283402]=11.0237,[193283403]=1.05906,[193284480]=42.975,[193284481]=12.4609,[193284483]=17.2294,[193284485]=5.90878,[193284504]=4.91347,[193284528]=-0.782523,[193284529]=-7.66436,[193284530]=1.2718,[193284531]=27.7889,[193284554]=11.2536,[193284555]=11.6966,[193284556]=-2.30375,[193306368]=14.1459,[193307592]=6.33136,[193307593]=18.1947,[193311048]=7.27826,[193312176]=6.47365,[193312200]=1.86438,[193319428]=0.6207,[193319808]=32.4682,[193319832]=16.0964,[193319883]=0.456528,[193320195]=-0.241092,[193320267]=-0.268428,[193324032]=0.812831,[193324416]=42.3006,[193324419]=0.605282,[193325592]=9.61245,[193325597]=7.40382,[193325952]=2.52185,[193333248]=3.17958,[193333272]=-10.8641,[193333299]=1.31386,[193333301]=-3.52676,[193333323]=4.721,[193333632]=7.04975,[193333683]=5.69308,[193333707]=2.58331,[193333708]=-8.38966,[193334016]=3.33204,[193334090]=3.57688,[193334400]=2.63546,[193334402]=3.43566,[193334451]=1.7766,[193334784]=0.937283,[193334787]=1.06235,[193334808]=0.601046,[193334859]=2.49635,[193335243]=1.90796,[193337856]=12.4199,[193337861]=4.43139,[193337931]=10.7712,[193337932]=2.89562,[193338240]=15.7055,[193338264]=-0.809026,[193338288]=1.15275,[193338315]=4.89638,[193338625]=0.520191,[193338699]=1.4457,[193339008]=1.84512,[193339009]=2.30358,[193339012]=1.75919,[193339083]=1.34546,[193339392]=10.2104,[193339393]=-6.36053,[193339467]=-1.76756,[193339468]=2.1935,[193339776]=-5.6153,[193339777]=-3.31353,[193339779]=-1.44389,[193339780]=0.23057,[193339851]=1.9345,[193339852]=1.67315,[193357829]=17.4346,[193361280]=9.2425,[193361304]=2.68391,[193361328]=5.26523,[193361352]=-0.2425,[193361664]=5.80398,[193361712]=2.99747,[193361736]=4.26936,[193362048]=2.32641,[193362120]=-11.3159,[193362460]=-15.7772,[193362507]=4.24383,[193365576]=-22.1236,[193365888]=3.36295,[193365960]=26.6217,[193365961]=2.74035,[193365964]=26.3084,[193366728]=-17.3847,[193367040]=5.19406,[193367112]=1.1582,[193367472]=5.22458,[193430016]=2.8046,[193430475]=0.714748,[193430808]=0.864804,[193431987]=-0.0171659,[193431988]=2.72443,[193435008]=4.16369,[193435467]=3.19778,[193436544]=7.97235,[193436546]=5.79496,[193443844]=-1.36787,[193444226]=-12.525,[193444608]=3.30787,[193448499]=2.01889,[193448523]=5.50165,[193449267]=-0.283193,[193449292]=3.16667,[193449648]=0.646077,[193450368]=1.7729,[193450419]=-13.7247,[193450443]=-0.919151,[193486080]=5.2404,[193487232]=8.31864,[193490763]=10.8603,[193491840]=5.00012,[193504512]=5.53324,[193504514]=0.153895,[193505715]=-10.4542,[193540608]=6.70215,[193540609]=4.15427,[193540632]=0.953939,[193540992]=8.19227,[193541376]=51.4328,[193541377]=6.08224,[193541400]=31.6613,[193541451]=23.0963,[193542528]=8.42005,[193542581]=6.37431,[193546059]=6.74043,[193546752]=23.008,[193546776]=4.70216,[193547136]=5.45423,[193547137]=3.54077,[193547210]=3.61109,[193554432]=0.578456,[193554816]=0.0507162,[193554867]=2.7013,[193554891]=3.41308,[193555200]=39.4988,[193555204]=1.48678,[193555205]=5.33694,[193555224]=16.3319,[193555251]=21.5422,[193555275]=23.2515,[193555968]=2.73977,[193556018]=2.47656,[193556044]=0.827652,[193556355]=3.75164,[193556357]=7.82248,[193556379]=3.26906,[193556380]=5.31421,[193556401]=8.03073,[193556403]=16.6791,[193556427]=9.42613,[193556428]=-5.32859,[193559040]=10.0162,[193559043]=2.66892,[193559088]=1.77928,[193559091]=1.73737,[193559115]=-1.05625,[193559424]=5.99992,[193559425]=1.07,[193559448]=0.549664,[193559475]=3.0976,[193559499]=-2.41778,[193559808]=18.5853,[193559812]=-3.06686,[193559813]=-1.49019,[193559832]=11.1111,[193559857]=2.5795,[193559859]=15.6324,[193559861]=0.943226,[193559883]=13.0368,[193559884]=-4.33761,[193560192]=0.863754,[193560196]=0.476261,[193560216]=0.391011,[193560627]=-12.852,[193560652]=-0.217618,[193560960]=16.3056,[193560963]=0.154328,[193560984]=12.3225,[193561009]=-0.148821,[193561010]=6.0441,[193561011]=9.172,[193561034]=3.6556,[193561035]=8.90104,[193561036]=2.15121,[193582920]=5.07778,[193584000]=2.29676,[193587144]=9.25473,[193587456]=3.42104,[193587508]=2.68553,[193587528]=13.9983,[193596747]=18.4905,[193597824]=17.3756,[193602432]=7.93151,[193602433]=7.26723,[193602436]=6.34644,[193602437]=6.18683,[193610496]=10.4363,[193610524]=-0.458163,[193610547]=0.364596,[193610571]=2.78036,[193611648]=14.8743,[193611649]=0.760396,[193611651]=0.631887,[193611677]=3.50385,[193611697]=3.55602,[193611699]=2.47417,[193611723]=4.38657,[193615104]=54.287,[193615105]=2.95377,[193615106]=-0.243562,[193615107]=1.67577,[193615128]=2.95571,[193615155]=4.91062,[193615179]=14.0367,[193616256]=13.703,[193616257]=5.99822,[193616258]=-7.14967,[193616259]=1.26961,[193616261]=6.71226,[193616280]=9.89561,[193616285]=0.144667,[193616307]=0.648767,[193616309]=-8.26953,[193616331]=7.38548,[193616332]=-3.03232,[193639320]=9.10359,[193642752]=4.85723,[193642824]=4.38051,[193643904]=6.77178,[193643952]=13.4354,[193651200]=11.2986,[193651584]=3.19632,[193652019]=-0.20663,[193652736]=6.95763,[193656192]=0.649204,[193656576]=4.7118,[193656963]=17.5878,[193657344]=0.152199,[193657348]=0.769659,[193657728]=5.56486,[193665024]=0.232436,[193665025]=-0.409751,[193665026]=1.11884,[193665028]=-1.06298,[193665029]=1.12415,[193665075]=-1.83388,[193665099]=-1.93291,[193665408]=5.03281,[193665411]=17.3214,[193665432]=-3.07786,[193665459]=20.536,[193665461]=1.95276,[193665483]=-13.9244,[193665792]=3.05635,[193666176]=9.58144,[193666228]=2.39145,[193666560]=12.3907,[193666562]=5.13541,[193666564]=4.86401,[193666635]=3.47598,[193666944]=8.23079,[193669632]=-3.14457,[193669633]=1.26117,[193669683]=1.17366,[193669707]=-22.6884,[193670016]=31.3816,[193670019]=5.41299,[193670020]=5.93411,[193670021]=7.05505,[193670067]=12.8521,[193670091]=6.22324,[193670400]=2.27061,[193670451]=2.67349,[193670475]=0.673164,[193670784]=1.53452,[193671168]=15.4619,[193671170]=2.31317,[193671171]=6.84265,[193671192]=5.75052,[193671219]=4.42601,[193671242]=-0.255549,[193671552]=8.21596,[193671603]=2.56095,[193671626]=2.32276,[193692672]=3.14633,[193692675]=-5.27761,[193692722]=-8.75339,[193692744]=-6.75398,[193693056]=2.47426,[193693104]=-0.118087,[193693128]=10.6195,[193694208]=12.9116,[193694232]=3.76742,[193694256]=5.51327,[193694664]=4.68997,[193697280]=-3.76193,[193697329]=-9.08016,[193697664]=10.6199,[193697712]=4.88802,[193698434]=-13.6637,[193698816]=5.8774,[193698864]=4.42187,[193698867]=0.872562,[193775667]=0.993258,[193776051]=0.553138,[193776816]=2.21638,[193777203]=2.66674,[193780275]=2.63933,[193780608]=-1.41972,[193780659]=3.25179,[193781042]=-2.04196,[193782195]=-10.4691,[193822464]=12.7367,[193836363]=-0.417751,[193837440]=-4.4864,[193837464]=-11.8557,[193837490]=-13.7443,[193837491]=-1.22648,[193872843]=6.96002,[193873152]=8.41824,[193873227]=7.31258,[193873994]=23.8753,[193874379]=34.3836,[193877376]=29.727,[193877378]=26.2382,[193877760]=14.6665,[193878603]=3.71654,[193878912]=17.9949,[193886592]=8.66542,[193886640]=-14.4537,[193886642]=-1.48905,[193886667]=2.07531,[193886976]=16.3978,[193886981]=-0.708355,[193887051]=4.23461,[193887435]=2.32597,[193887819]=2.75529,[193888131]=3.82837,[193890816]=3.16864,[193890867]=3.32585,[193891200]=10.9765,[193891274]=1.34058,[193891275]=0.42613,[193891276]=1.01394,[193891584]=5.81529,[193891608]=1.72569,[193891635]=3.27972,[193891659]=5.26948,[193892352]=8.57939,[193892427]=1.34107,[193914240]=2.05302,[193919304]=17.5737,[193928448]=25.7543,[193933056]=30.5256,[193934208]=13.9051,[193942272]=9.87195,[193943424]=3.9144,[193946880]=13.8657,[193946881]=11.8599,[193946882]=5.22909,[193946885]=3.11077,[193946955]=6.655,[193948032]=9.64692,[193948034]=-0.483305,[193948037]=0.892127,[193974528]=5.43861,[193982976]=3.18253,[193983360]=21.0004,[193983364]=1.6321,[193983435]=16.4271,[193987968]=18.9845,[193988736]=13.5913,[193989123]=10.4973,[193996801]=-0.318983,[193997184]=0.463757,[193997259]=-10.9836,[193997568]=1.86412,[193997643]=1.80402,[193998027]=4.63291,[193998387]=1.40329,[193998411]=3.715,[193998796]=0.562985,[194001408]=7.6402,[194001412]=1.62036,[194001432]=0.842101,[194001459]=2.54987,[194001792]=15.2198,[194001793]=1.76142,[194001867]=3.86498,[194001868]=5.3857,[194002176]=4.04259,[194002251]=3.91975,[194002944]=4.46172,[194002995]=8.60837,[194003019]=9.04549,[194025288]=5.54713,[194029440]=6.1117,[194030664]=5.74357,[194093568]=5.55454,[194093952]=1.86529,[194095108]=6.22609,[194108160]=5.34194,[194108184]=-0.914792,[194108211]=-2.29689,[194109314]=1.17195,[194112000]=1.14938,[194112387]=1.53874,[194112768]=3.34213,[194112819]=0.306678,[194113152]=0.865602,[194113541]=0.926086,[194113920]=4.92849,[194113971]=0.692676,[194154240]=6.89964,[194155392]=4.19854,[194163507]=-1.76904,[194168064]=0.0436015,[194204160]=4.23977,[194204544]=22.5802,[194205701]=0.0408777,[194206081]=6.88383,[194206082]=9.2629,[194209228]=0.477871,[194210306]=2.57881,[194217984]=1.18766,[194218035]=-0.228187,[194218368]=1.98732,[194218370]=0.708185,[194218373]=3.52129,[194218419]=1.82867,[194218443]=-3.65727,[194218752]=15.7258,[194218753]=8.16402,[194218803]=-2.18703,[194219520]=2.74852,[194219523]=22.0243,[194219594]=1.03851,[194219904]=1.30049,[194219909]=14.1414,[194219979]=2.1065,[194222592]=0.893838,[194222594]=-5.1506,[194222976]=5.87083,[194223051]=-10.0387,[194223360]=10.8585,[194223384]=8.08818,[194223409]=-4.21728,[194223411]=5.93688,[194223434]=4.83477,[194223435]=4.10797,[194223744]=6.16234,[194224128]=17.9909,[194224129]=2.56918,[194224132]=7.16693,[194224179]=0.344902,[194224202]=-0.300061,[194224203]=-3.78268,[194224512]=-4.88641,[194224563]=6.56058,[194224587]=4.9154,[194246016]=5.32769,[194246402]=6.59129,[194246784]=5.1698,[194247168]=4.90024,[194247557]=2.99789,[194250624]=3.73393,[194251008]=7.26194,[194251080]=4.68141,[194251395]=4.10165,[194251776]=10.7561,[194259456]=5.50938,[194260224]=4.59683,[194260229]=14.8255,[194261376]=43.0734,[194261377]=16.173,[194261378]=8.11706,[194264834]=8.94367,[194265984]=10.3399,[194265986]=13.3875,[194265988]=8.02367,[194274048]=19.6787,[194274099]=1.24128,[194275200]=8.91712,[194275203]=1.42405,[194275205]=5.72387,[194275251]=4.86282,[194278656]=21.6858,[194278658]=1.00957,[194278659]=7.08254,[194278661]=11.1241,[194278709]=-3.14633,[194279808]=30.868,[194279810]=0.420941,[194279811]=10.6125,[194279813]=6.74113,[194279859]=2.6536,[194306304]=7.72091,[194314752]=8.1985,[194315136]=1.46027,[194316288]=10.9661,[194316289]=10.9352,[194319744]=22.7984,[194319746]=3.24092,[194320514]=22.7497,[194320896]=29.9633,[194320899]=10.8936,[194328576]=-23.0876,[194328579]=-8.2801,[194328580]=-0.606155,[194328581]=5.32312,[194328960]=-2.26844,[194328961]=5.85524,[194329011]=-1.15275,[194329035]=2.54341,[194329728]=10.464,[194329752]=3.10095,[194329777]=3.1206,[194329779]=1.12848,[194329803]=3.97795,[194330112]=2.99956,[194330113]=0.948164,[194330117]=17.0262,[194330163]=0.877441,[194330498]=6.08579,[194330500]=0.563737,[194333184]=2.16346,[194333185]=-0.833301,[194333208]=-6.1627,[194333259]=-6.33591,[194333568]=11.0573,[194333569]=9.76562,[194333570]=6.79705,[194333571]=1.0954,[194333572]=-4.70705,[194333592]=-4.8653,[194333619]=-15.2498,[194333643]=-0.51197,[194333952]=0.945482,[194333976]=6.47508,[194334336]=1.58987,[194334340]=1.01767,[194334341]=2.41472,[194334387]=0.700744,[194334720]=11.9283,[194334721]=0.434135,[194334722]=8.1929,[194334723]=0.772097,[194334725]=1.03016,[194334770]=4.62323,[194334771]=-4.05261,[194334795]=3.01991,[194335104]=1.186,[194335106]=3.33938,[194335107]=0.280493,[194335109]=1.27953,[194335152]=0.236201,[194335179]=0.519039,[194335180]=-1.71521,[194356224]=-9.67228,[194356608]=6.89739,[194357020]=1.88654,[194360832]=4.22207,[194361216]=7.24222,[194361218]=7.18888,[194361240]=-11.7601,[194361241]=7.13813,[194361264]=-8.86258,[194362056]=3.1507,[194362392]=4.52562,[194362752]=3.41944,[194362776]=10.436,[194439168]=0.745145,[194443776]=3.44102,[194444211]=-3.18982,[194536320]=11.2424,[194540544]=2.28151,[194541002]=32.3165,[194541003]=24.9616,[194541312]=10.7642,[194542515]=11.8641,[194550144]=-1.15507,[194550579]=-0.901257,[194551296]=-9.1541,[194551347]=-12.0141,[194551680]=-6.98051,[194554752]=12.7757,[194554755]=2.80944,[194555136]=0.378786,[194555184]=1.50637,[194555211]=1.89167,[194577792]=1.56488,[194578176]=1.18719,[194584008]=10.8777,[194592000]=2.28768,[194596608]=2.97901,[194610432]=1.9786,[194610433]=4.47689,[194610436]=1.31171,[194646528]=1.61714,[194651136]=3.70791,[194660403]=0.758181,[194660760]=2.43946,[194660787]=4.26351,[194660811]=3.07199,[194664960]=9.40305,[194664963]=1.94266,[194665348]=1.52064,[194771328]=-0.689186,[194771712]=1.4896,[194771736]=0.170452,[194772531]=2.18511,[194772864]=2.27397,[194775603]=2.24879,[194775627]=2.57185,[194775936]=0.408802,[194775987]=1.26322,[194776011]=0.736327,[194776320]=0.213832,[194777472]=0.197906,[194831616]=0.241819,[194869634]=0.209018,[194874240]=2.71598,[194881536]=6.16892,[194881537]=2.87825,[194881611]=0.0630926,[194881920]=-3.72555,[194881922]=1.67591,[194881924]=4.52861,[194881944]=-8.44374,[194881995]=4.29231,[194882304]=-8.96595,[194882328]=2.14243,[194882356]=1.63443,[194882379]=2.82138,[194882689]=3.1356,[194883072]=3.43556,[194883123]=0.61685,[194883147]=7.90708,[194883459]=2.13741,[194883460]=0.43105,[194883480]=1.66743,[194883507]=4.69525,[194883531]=5.01587,[194883532]=6.09667,[194886144]=2.67801,[194886195]=2.78941,[194886219]=0.356341,[194886528]=7.61679,[194886530]=1.72244,[194886552]=2.16245,[194886555]=1.41234,[194886556]=1.06887,[194886579]=2.61408,[194886603]=2.77319,[194886912]=10.2131,[194886936]=4.33723,[194886963]=0.404087,[194886964]=0.292746,[194886986]=1.21769,[194886987]=4.10926,[194887320]=0.29754,[194887680]=3.46192,[194887684]=1.80921,[194887755]=4.99811,[194888064]=0.62588,[194888088]=0.144081,[194888114]=2.50465,[194888115]=-9.75368,[194888138]=1.21265,[194909184]=3.54936,[194909568]=-0.210518,[194909952]=7.08049,[194910724]=5.07382,[194910768]=3.90367,[194914176]=12.1901,[194914253]=9.41234,[194914560]=3.59742,[194914584]=4.26957,[194915328]=2.7113,[194915329]=3.47923,[194915712]=2.08565,[194915760]=4.48074,[194924548]=0.138102,[194929536]=4.0278,[194929538]=0.57566,[194937600]=9.3727,[194937626]=4.23347,[194937651]=0.10833,[194938752]=9.02321,[194938753]=1.63041,[194938803]=3.61046,[194938827]=3.87384,[194941848]=0.141992,[194942208]=10.9637,[194942209]=-0.884668,[194942212]=2.75892,[194942213]=1.43365,[194943360]=2.39857,[194943435]=1.97733,[194965248]=9.49226,[194969856]=7.62848,[194969904]=3.28071,[194978692]=-1.07614,[194979840]=0.083271,[194984448]=0.718049,[194984452]=0.220836,[194992128]=7.89804,[194992152]=2.25061,[194992179]=-2.50139,[194992203]=-9.04945,[194992587]=-4.76728,[194993280]=3.65036,[194993333]=1.65319,[194993355]=1.84098,[194993664]=15.7966,[194993669]=10.1739,[194993715]=1.25573,[194996736]=2.38058,[194996787]=3.2437,[194997120]=8.56444,[194997195]=-18.8078,[194997555]=0.804641,[194997888]=3.76711,[194997963]=1.11369,[194998272]=-3.04965,[194998661]=-2.22606,[195019776]=-15.1417,[195019800]=-14.1371,[195019848]=0.660918,[195019851]=-11.9018,[195020160]=7.09853,[195020232]=5.28075,[195024384]=2.51538,[195024389]=3.41204,[195024432]=1.92306,[195025536]=2.00206,[195025541]=2.61724,[195025920]=0.701337,[195084672]=4.10057,[195084746]=1.73026,[195088899]=8.9715,[195089280]=7.74608,[195089664]=4.48173,[195089739]=1.74639,[195090432]=2.96375,[195090433]=8.2393,[195090507]=1.00979,[195090891]=1.39388,[195093888]=5.13245,[195093963]=2.01731,[195094272]=2.71238,[195094346]=3.85483,[195095040]=22.7916,[195095044]=13.69,[195095045]=17.6202,[195095424]=0.463291,[195098112]=0.388742,[195098163]=0.532667,[195098496]=6.13236,[195098932]=2.04788,[195100032]=10.7574,[195102720]=0.3082,[195103106]=4.07975,[195103128]=0.365356,[195103488]=3.36539,[195103512]=5.10615,[195104331]=2.1627,[195104332]=1.56571,[195104640]=5.02098,[195104643]=14.9367,[195104645]=1.26533,[195104664]=-3.48927,[195104691]=1.65004,[195104715]=2.03438,[195107712]=6.85271,[195108096]=9.40427,[195108480]=0.711101,[195108868]=0.848991,[195108940]=22.6181,[195109248]=5.04721,[195126144]=2.15399,[195130752]=3.49878,[195130824]=1.57329,[195131184]=1.19426,[195131904]=1.59978,[195132288]=2.66053,[195132339]=1.21474,[195135360]=1.92279,[195135748]=0.0886027,[195136512]=12.458,[195149568]=4.42911,[195155330]=6.06341,[195155333]=5.64474,[195155403]=11.1641,[195158784]=2.58086,[195158786]=3.73775,[195158789]=4.70907,[195159936]=11.0167,[195159939]=1.34155,[195159940]=3.29415,[195160011]=1.14777,[195163392]=0.881529,[195163393]=-0.00633759,[195163394]=7.20995,[195163421]=5.55675,[195164544]=4.78794,[195164545]=1.11326,[195164548]=0.788054,[195186096]=2.86311,[195186432]=3.81711,[195187584]=-2.09404,[195191040]=9.31283,[195195264]=1.47879,[195195648]=5.63663,[195195699]=6.97491,[195195723]=6.68022,[195199563]=4.8116,[195199872]=5.96832,[195200256]=26.6126,[195200261]=11.4905,[195200307]=25.1355,[195200330]=3.93749,[195200331]=10.876,[195201024]=5.36006,[195201029]=7.96202,[195201099]=7.85212,[195201432]=10.7825,[195201435]=3.8838,[195201460]=2.9154,[195204171]=3.55151,[195204480]=3.12969,[195204484]=3.57008,[195204864]=20.6468,[195204867]=2.19147,[195204890]=6.63113,[195204939]=26.8356,[195206090]=8.87288,[195206091]=1.00283,[195208704]=0.676226,[195209088]=12.2976,[195209093]=4.86201,[195209112]=7.61411,[195209163]=5.03554,[195209472]=-9.26988,[195209523]=0.968711,[195210624]=12.11,[195210626]=12.1859,[195210629]=7.09128,[195213312]=7.39653,[195213314]=7.47024,[195213387]=2.63362,[195213696]=1.77987,[195213699]=0.182741,[195213720]=14.4771,[195213747]=9.79429,[195213770]=1.07031,[195213771]=5.98849,[195214080]=4.84033,[195214104]=0.998061,[195214154]=3.01115,[195214155]=3.78001,[195214848]=8.47337,[195214872]=0.889702,[195214923]=3.5704,[195214924]=1.1221,[195215232]=34.6516,[195215233]=8.22986,[195215237]=9.1326,[195215281]=-5.65122,[195215283]=5.51134,[195215307]=3.61193,[195217920]=1.21696,[195218304]=7.55074,[195218330]=5.07416,[195218355]=1.87447,[195218357]=3.82451,[195218379]=28.4306,[195218688]=0.450355,[195218739]=7.17149,[195218763]=9.98209,[195219123]=5.04828,[195219456]=0.651428,[195219460]=4.33217,[195219480]=1.21561,[195219504]=1.99785,[195219505]=31.3372,[195219506]=4.35163,[195219507]=3.96464,[195219531]=19.6554,[195219532]=0.474846,[195219840]=11.5602,[195219841]=1.87259,[195219864]=24.3604,[195219867]=2.91302,[195219868]=0.531874,[195219869]=2.28054,[195219889]=0.686498,[195219914]=3.64388,[195219915]=2.02458,[195219916]=9.08326,[195237192]=3.1554,[195241344]=1.02192,[195241752]=0.309133,[195242496]=4.47946,[195242520]=0.479003,[195242544]=0.980801,[195242880]=1.42121,[195242881]=5.80662,[195242885]=4.18399,[195245977]=-0.0497849,[195246024]=1.47115,[195246336]=3.25038,[195255627]=8.10225,[195256704]=3.68936,[195256705]=4.79683,[195260235]=5.10971,[195261388]=0.143207,[195265995]=16.8563,[195269376]=-0.197019,[195269378]=0.660771,[195269401]=-0.228446,[195269427]=0.906741,[195269450]=0.925103,[195269451]=3.61113,[195269452]=1.37828,[195270528]=16.0413,[195270529]=8.90068,[195270552]=5.42677,[195270554]=6.28633,[195270579]=-1.00314,[195270580]=-1.28913,[195270603]=-7.17983,[195273984]=5.61308,[195274008]=9.33575,[195274011]=2.81096,[195274035]=4.66219,[195274058]=4.34165,[195274059]=7.41092,[195274060]=1.47833,[195275184]=1.48523,[195275185]=2.91984,[195275187]=5.97474,[195275211]=3.21357,[195275212]=3.29907,[195298204]=1.13693,[195305856]=13.7011,[195305931]=1.96393,[195306315]=3.17426,[195310155]=6.24736,[195310464]=73.3349,[195310848]=10.4881,[195310849]=10.9817,[195311232]=16.4418,[195311307]=14.2566,[195311616]=45.312,[195311619]=2.677,[195311620]=7.50587,[195314688]=4.53986,[195315147]=1.61033,[195316224]=0.780671,[195319296]=0.675526,[195319371]=-0.0330607,[195319680]=-15.5921,[195319755]=-0.0485262,[195319756]=0.450318,[195320139]=-10.8213,[195323904]=5.81026,[195323907]=5.76081,[195323928]=2.81877,[195324288]=-1.42718,[195324291]=4.02738,[195324339]=3.41413,[195324363]=-2.97616,[195324672]=4.16444,[195324720]=-0.756174,[195324747]=-6.67818,[195325056]=9.58051,[195325058]=1.80214,[195325083]=4.90758,[195325131]=1.4806,[195325440]=-1.19617,[195325443]=6.78828,[195325444]=1.45576,[195325464]=4.85566,[195325515]=2.37396,[195325848]=0.0418622,[195325875]=-13.0083,[195325877]=0.398759,[195325899]=2.42383,[195328563]=-2.85008,[195328587]=0.748679,[195328588]=0.568354,[195328896]=12.8136,[195328897]=0.280472,[195328947]=0.461175,[195328971]=4.72788,[195329280]=6.6576,[195329356]=0.373152,[195329664]=1.33581,[195329715]=0.497108,[195329739]=0.67339,[195329740]=1.01021,[195330048]=4.06681,[195330051]=2.37829,[195330099]=1.22925,[195330122]=3.20151,[195330123]=5.58479,[195330432]=8.13731,[195330507]=-1.43957,[195347328]=9.10764,[195347784]=2.46109,[195351936]=5.1701,[195352008]=1.90979,[195356616]=2.98453,[195357696]=0.645526,[195357697]=1.40682,[195357768]=4.30086,[195379968]=3.91293,[195416523]=0.490041,[195422592]=4.33531,[195422667]=8.79403,[195425664]=27.7059,[195426048]=5.90095,[195426817]=0.0814928,[195426818]=0.135872,[195426820]=0.0401642,[195430272]=2.91612,[195430656]=22.1525,[195431808]=12.065,[195434496]=0.50763,[195434880]=1.4184,[195434931]=0.25913,[195435264]=12.6953,[195435288]=4.16972,[195435315]=0.576728,[195435339]=0.363884,[195436032]=28.0722,[195436037]=13.8591,[195436416]=0.87623,[195436418]=6.81124,[195436420]=1.27001,[195436440]=4.65813,[195436467]=10.6209,[195436491]=1.99228,[195439488]=12.9947,[195439539]=15.9773,[195439563]=3.89376,[195439872]=4.37622,[195439876]=1.72241,[195439923]=4.9984,[195439947]=0.801323,[195440256]=0.602923,[195441024]=43.8048,[195441028]=0.938889,[195458376]=3.6655,[195462960]=0.503055,[195463752]=1.57187,[195464064]=2.50965,[195464136]=6.19091,[195467136]=4.22533,[195467520]=11.7079,[195467544]=3.16144,[195467592]=9.00424,[195468672]=9.61953,[195477888]=10.9341,[195477890]=4.57313,[195481344]=39.1143,[195485952]=6.55006,[195490560]=41.7406,[195490562]=4.40126,[195490564]=1.11782,[195491712]=19.8043,[195491715]=4.25716,[195491717]=3.87256,[195491763]=0.671734,[195495168]=26.627,[195495170]=2.68846,[195495173]=11.575,[195496320]=23.4482,[195496323]=1.42929,[195496325]=5.84653,[195496395]=13.5134,[195513600]=4.43024,[195513672]=2.81348,[195518210]=2.72773,[195519363]=1.67203,[195522816]=5.40151,[195522864]=3.0922,[195527115]=9.57276,[195527448]=5.56381,[195527499]=6.85077,[195531340]=6.92055,[195531723]=6.50292,[195532032]=18.4989,[195532056]=6.6437,[195532085]=22.4153,[195532107]=12.8637,[195532800]=3.49683,[195532824]=2.13864,[195532875]=5.67371,[195532876]=1.69339,[195533184]=39.2279,[195533186]=4.94569,[195533187]=4.2004,[195533208]=9.34859,[195533233]=3.67337,[195533235]=3.098,[195533236]=2.56957,[195533258]=4.40248,[195533259]=15.0884,[195533260]=0.941146,[195535872]=4.62029,[195536256]=10.7273,[195536331]=3.3521,[195536640]=20.2899,[195536642]=25.3451,[195536691]=5.71877,[195536715]=31.3606,[195537459]=1.15235,[195537792]=0.444704,[195537797]=6.52198,[195537867]=7.20751,[195540864]=1.60228,[195540915]=3.38649,[195540939]=3.31289,[195541248]=44.6648,[195541272]=11.678,[195541299]=2.92271,[195541322]=7.87756,[195542067]=2.79278,[195542400]=8.82197,[195542405]=9.66404,[195542474]=8.48536,[195545138]=1.82831,[195545164]=0.369198,[195545472]=2.72541,[195545496]=5.65134,[195545525]=3.67882,[195545546]=2.99871,[195545547]=12.9028,[195545856]=6.6003,[195545880]=4.54878,[195545884]=0.577605,[195545904]=0.631499,[195545907]=2.13647,[195545931]=16.1559,[195546624]=28.5153,[195546628]=15.9683,[195547008]=26.4957,[195547009]=7.99452,[195547011]=1.02396,[195547056]=7.63809,[195547059]=1.45545,[195547061]=1.06474,[195547083]=4.74837,[195547084]=0.127403,[195550080]=15.079,[195550104]=3.55366,[195550131]=25.0206,[195550155]=18.8153,[195550156]=0.718087,[195550464]=21.3499,[195550488]=13.3194,[195550489]=4.49352,[195550515]=2.27309,[195550538]=6.31029,[195550539]=18.9833,[195550540]=6.2074,[195550848]=2.48038,[195550901]=4.11819,[195550924]=2.00355,[195551232]=14.9236,[195551281]=3.25695,[195551283]=2.1107,[195551307]=15.3727,[195551308]=2.5919,[195551616]=44.3213,[195551618]=7.35594,[195551621]=13.1237,[195551640]=-5.07729,[195551644]=0.457448,[195551667]=8.92699,[195551690]=6.06961,[195551691]=10.0268,[195551692]=2.86996,[195568512]=2.44175,[195568896]=2.84861,[195568968]=4.76622,[195573120]=1.77988,[195573506]=3.79961,[195573552]=4.70276,[195573576]=0.892104,[195573578]=1.18296,[195573580]=0.671053,[195574272]=0.735498,[195574658]=1.98028,[195574728]=7.43783,[195577344]=1.40731,[195577728]=2.75366,[195577753]=1.88924,[195577800]=1.9338,[195578160]=6.96976,[195578885]=3.30534,[195582795]=4.23176,[195588480]=18.3676,[195591936]=30.8709,[195591987]=20.0258,[195592010]=17.8298,[195593092]=0.346296,[195597698]=9.74421,[195597771]=4.08579,[195600771]=3.41019,[195601152]=8.69683,[195601156]=2.65321,[195601157]=3.41543,[195601176]=3.00371,[195601203]=17.0204,[195601226]=0.38917,[195602304]=5.09762,[195602355]=3.76852,[195602356]=1.12534,[195602378]=4.50015,[195602380]=0.115999,[195605764]=0.601409,[195605765]=1.80879,[195605786]=1.97289,[195605835]=12.4288,[195606912]=12.3006,[195606913]=2.59132,[195606939]=0.935719,[195606961]=2.84851,[195606962]=0.526819,[195606963]=4.8074,[195606986]=4.83805,[195606987]=0.10775,[195606988]=0.625954,[195630000]=-0.602441,[195637323]=1.94008,[195637632]=2.56824,[195637656]=1.17548,[195637707]=1.47783,[195642240]=36.0802,[195642315]=0.536151,[195642699]=0.639612,[195643008]=13.5668,[195643009]=2.84768,[195643392]=27.3314,[195646464]=8.94819,[195646515]=3.93184,[195646848]=0.986581,[195647616]=0.774175,[195647620]=2.1376,[195648384]=18.0638,[195648389]=3.05652,[195651100]=-0.0127115,[195651456]=11.9473,[195651480]=0.612202,[195651507]=0.499407,[195651840]=1.90218,[195652608]=7.24639,[195652661]=20.0733,[195652992]=12.9625,[195655680]=3.41245,[195655731]=4.08217,[195655755]=-9.83639,[195656064]=29.4341,[195656068]=0.143063,[195656088]=1.04636,[195656115]=0.364823,[195656139]=9.07306,[195656140]=0.157979,[195656448]=7.16499,[195656499]=0.39309,[195656522]=2.98754,[195656523]=5.3652,[195656907]=-8.4318,[195657216]=1.84881,[195657218]=8.94357,[195657220]=1.78199,[195657240]=4.2782,[195657267]=3.54866,[195657290]=-10.1595,[195657291]=-8.38511,[195657675]=1.07643,[195657676]=0.0491898,[195660288]=2.96625,[195660292]=3.335,[195660293]=1.70737,[195660339]=-12.3725,[195660363]=-8.09826,[195660672]=5.61438,[195660675]=0.225008,[195660747]=1.75636,[195661056]=6.08367,[195661107]=0.469428,[195661131]=1.54107,[195661440]=1.49483,[195661514]=0.891865,[195661824]=12.4878,[195661825]=0.825842,[195661826]=4.0071,[195661827]=1.17943,[195661828]=2.79208,[195661829]=3.16777,[195661899]=4.7685,[195661900]=4.10727,[195662208]=9.01405,[195662209]=2.7637,[195662211]=1.04606,[195662212]=1.28651,[195662213]=3.62233,[195662282]=2.63232,[195683328]=2.26775,[195683712]=11.6998,[195683713]=3.45253,[195684864]=9.97672,[195684869]=2.11883,[195687936]=0.764849,[195688392]=2.47185,[195688704]=2.71167,[195688705]=4.19744,[195712896]=7.97524,[195712920]=3.62312,[195712922]=7.66286,[195712971]=8.25464,[195716352]=3.93941,[195716357]=0.79943,[195716402]=4.49541,[195716428]=2.65762,[195717504]=4.39573,[195717528]=2.84662,[195717579]=1.21087,[195748224]=1.38953,[195752832]=4.98594,[195761664]=2.4974,[195762048]=3.10058,[195762432]=2.61316,[195766272]=1.14525,[195766731]=1.0222,[195768192]=0.678631,[195768216]=1.12606,[195768242]=3.9567,[195771264]=2.97464,[195771648]=3.83886,[195772419]=3.53719,[195772421]=3.32924,[195789720]=2.03332,[195794328]=1.24107,[195795456]=3.55038,[195795461]=2.72472,[195795864]=4.46984,[195798916]=5.52715,[195798984]=5.37281,[195803904]=9.65895,[195808512]=6.04702,[195809664]=2.23265,[195817728]=-0.692735,[195822336]=0.230011,[195822337]=1.38942,[195822410]=2.2364,[195822411]=4.74008,[195823108]=1.66611,[195823488]=4.9374,[195823491]=0.501433,[195823493]=3.03928,[195826944]=7.55332,[195826947]=1.9328,[195827019]=3.94987,[195828096]=4.77639,[195850057]=1.29777,[195851210]=2.37911,[195859200]=11.2762,[195863424]=22.2125,[195863808]=16.9472,[195868032]=2.86213,[195869184]=2.19261,[195869187]=0.334804,[195869644]=2.40352,[195872256]=-5.39547,[195872640]=7.20324,[195876864]=0.487927,[195876866]=-0.0877134,[195877248]=0.124604,[195877249]=1.0514,[195877323]=11.1831,[195877656]=1.19881,[195877707]=7.40844,[195878400]=0.21028,[195878404]=2.28232,[195878451]=6.53397,[195878808]=1.91082,[195881856]=5.88726,[195881859]=3.9042,[195881880]=3.92804,[195882241]=3.9735,[195882629]=3.34077,[195883008]=5.6173,[195883392]=6.63,[195900288]=7.02528,[195904896]=0.937016,[195906072]=4.24085,[195906076]=0.582832,[195906120]=2.09721,[195909504]=2.22788,[195909528]=-0.034717,[195914496]=9.55645,[195918336]=11.6209,[195919104]=14.8691,[195920256]=7.45026,[195920260]=5.43709,[195924939]=1.83653,[195929474]=4.82023,[195932928]=5.14804,[195933003]=8.0849,[195934080]=2.86152,[195937536]=1.75005,[195937612]=2.94773,[195938688]=0.710174,[195938692]=2.76166,[195969024]=7.26698,[195969408]=38.5498,[195974016]=16.3405,[195974784]=20.6495,[195974788]=11.9275,[195978240]=3.48904,[195978242]=4.64283,[195978624]=1.30544,[195978699]=4.52646,[195979468]=1.6307,[195979776]=6.97247,[195979777]=2.45366,[195979850]=6.71079,[195979851]=2.08466,[195982848]=0.885705,[195982851]=1.90934,[195982923]=2.43123,[195983232]=-44.9346,[195987456]=-9.1119,[195987531]=2.43642,[195987840]=6.6767,[195987841]=0.615865,[195987867]=0.943127,[195987915]=1.97962,[195987916]=2.62617,[195988224]=0.542107,[195988272]=1.37096,[195988275]=1.03766,[195988299]=8.32623,[195988608]=2.97967,[195988992]=-6.74917,[195988994]=-13.6131,[195988997]=0.519561,[195989381]=4.25137,[195992064]=-5.61748,[195992139]=-2.18946,[195992448]=-0.175436,[195992451]=-4.29268,[195992499]=-1.30581,[195992523]=-1.68739,[195992907]=0.028509,[195993219]=1.13333,[195993600]=4.41567,[195993601]=-0.686636,[195993605]=2.12078,[195993648]=2.60649,[195993675]=0.853565,[195993984]=2.26406,[195993985]=7.59356,[195993987]=1.32821,[195994008]=-1.11747,[195994060]=0.9276,[196015104]=2.96056,[196015488]=0.701689,[196015560]=2.06295,[196016256]=2.78747,[196016692]=1.86634,[196020480]=3.18313,[196021248]=0.864727,[196021296]=1.06544,[196043520]=0.794451,[196044674]=0.302149,[196044675]=0.285114,[196085760]=16.9179,[196085763]=4.91393,[196086144]=0.26301,[196086219]=11.3922,[196089216]=16.2133,[196089218]=15.9665,[196089221]=12.3352,[196089600]=5.47218,[196093824]=9.18454,[196094208]=0.941114,[196094976]=1.99187,[196095360]=3.46785,[196098048]=4.82305,[196098432]=4.8525,[196098435]=1.56433,[196098820]=2.24399,[196099205]=3.72261,[196099584]=5.18536,[196099585]=1.13409,[196099968]=1.66561,[196099971]=2.76193,[196100019]=1.25331,[196103040]=11.9237,[196103064]=0.958429,[196103424]=24.9145,[196103427]=0.338967,[196103448]=1.02708,[196103451]=3.64864,[196103475]=0.604511,[196104192]=2.02347,[196104576]=6.01904,[196104600]=1.24356,[196125696]=2.27816,[196125720]=1.73924,[196126080]=3.44324,[196126104]=1.35435,[196126467]=0.900871,[196130304]=4.71655,[196130688]=3.04891,[196131072]=3.66946,[196131075]=2.44009,[196131840]=4.79996,[196132224]=1.97066,[196141440]=3.81795,[196149504]=14.9653,[196153728]=1.3136,[196154112]=6.6087,[196154114]=4.65147,[196154116]=2.13737,[196155264]=2.11397,[196155267]=0.946302,[196155268]=3.58111,[196158336]=0.732458,[196158337]=0.46936,[196158720]=10.359,[196158721]=2.80025,[196159872]=1.50163,[196159877]=1.80449,[196159923]=1.94975,[196181760]=2.9746,[196182912]=3.12579,[196185600]=2.26312,[196186368]=8.67949,[196187520]=3.12784,[196195200]=16.1513,[196195275]=5.19317,[196196043]=2.21854,[196196354]=-2.57341,[196196736]=4.16053,[196199424]=5.97229,[196199808]=5.55116,[196199812]=2.42564,[196200192]=19.1301,[196200576]=1.61398,[196201348]=0.24341,[196204416]=25.5042,[196204800]=1.46618,[196205568]=2.1382,[196208640]=3.50094,[196208642]=-18.3818,[196209024]=18.9436,[196209048]=5.18715,[196209408]=0.658601,[196209819]=2.85736,[196210227]=0.495782,[196210560]=3.02382,[196213248]=-13.3028,[196213632]=13.1763,[196213656]=2.36909,[196214016]=10.3722,[196214400]=2.60468,[196214402]=3.41836,[196214784]=10.7663,[196214789]=2.49741,[196215168]=4.14581,[196215219]=4.90871,[196236672]=7.41873,[196238208]=2.19165,[196241280]=-0.0204624,[196241352]=0.145539,[196242432]=0.476418,[196242485]=2.78765,[196242816]=1.68439,[196242818]=7.1045,[196246272]=4.28305,[196250880]=34.6332,[196252032]=6.41876,[196252037]=5.14591,[196252107]=17.4584,[196255488]=19.6271,[196256640]=2.11227,[196256645]=5.02382,[196264704]=19.9963,[196264779]=1.51199,[196265856]=7.18373,[196269312]=9.98846,[196269336]=3.0237,[196269387]=1.99077,[196296624]=4.22103,[196296963]=5.48501,[196301184]=11.2499,[196305792]=16.3242,[196306560]=10.9219,[196306561]=3.97706,[196306562]=8.40803,[196307330]=13.4431,[196310016]=24.6277,[196310017]=3.01999,[196310018]=6.82711,[196310400]=9.16937,[196310786]=7.10184,[196311168]=6.3066,[196311552]=0.580456,[196311555]=5.17113,[196311556]=0.450189,[196311936]=7.33203,[196311937]=3.99302,[196311938]=5.18961,[196311939]=3.97921,[196311940]=6.98362,[196314624]=0.0138502,[196315008]=5.66367,[196315392]=3.28433,[196315443]=1.88138,[196316160]=15.5159,[196316184]=2.60439,[196319232]=2.68614,[196319283]=1.09092,[196319616]=12.1664,[196319618]=1.96297,[196319621]=1.68374,[196319640]=2.31661,[196319641]=2.0568,[196319667]=-13.9448,[196319691]=1.31651,[196320000]=1.32011,[196320384]=-11.0637,[196320768]=-4.25775,[196320769]=2.9002,[196321152]=-1.45302,[196323840]=-7.71968,[196323845]=1.37934,[196323864]=-5.95494,[196323891]=0.35794,[196324224]=8.02891,[196324228]=6.58487,[196324229]=0.331806,[196324608]=1.54098,[196324683]=0.230609,[196324992]=7.82317,[196325376]=4.17676,[196325378]=3.59583,[196325400]=0.711578,[196325760]=-2.33142,[196325765]=1.67987,[196346952]=1.73152,[196348800]=-0.761896,[196351872]=7.09674,[196352257]=2.48579,[196353024]=3.38477,[196370688]=0.149832,[196375296]=-2.07181,[196375297]=-2.69528,[196375347]=-1.59798,[196379136]=0.117806,[196425600]=2.4616,[196425984]=2.67776,[196429824]=0.583598,[196430208]=3.52776,[196430212]=2.70734,[196430592]=2.08382,[196431360]=2.01516,[196435200]=1.10852,[196435973]=0.315792,[196435992]=0.801185,[196436376]=0.596643,[196452864]=2.47883,[196453248]=5.4135,[196453632]=4.16599,[196481280]=4.97243,[196485891]=0.784353,[196487040]=2.6347,[196490501]=3.05217,[196491648]=0.438326,[196491723]=2.53597,[196508928]=1.55044,[196514691]=3.4353,[196514760]=3.72693,[196522368]=0.837634,[196527360]=11.5787,[196527363]=8.90963,[196527435]=4.18778,[196531200]=8.11945,[196531968]=15.0158,[196535808]=1.6034,[196536192]=3.15335,[196540416]=0.69986,[196540800]=1.11858,[196541952]=2.49911,[196541957]=5.03293,[196542411]=1.53574,[196545408]=4.97742,[196545792]=3.30769,[196568064]=5.01209,[196568448]=1.27205,[196568832]=0.429757,[196569221]=0.983306,[196569600]=3.2591,[196569604]=0.737675,[196570061]=4.84622,[196573131]=-0.0148908,[196587264]=13.5494,[196587267]=10.4642,[196596480]=0.904457,[196628736]=0.0110581,[196628760]=0.0447798,[196632576]=6.81494,[196632960]=0.881982,[196637568]=0.587563,[196638336]=15.962,[196638411]=12.3328,[196641792]=6.26079,[196642176]=3.70847,[196642178]=1.7095,[196642180]=4.82208,[196646400]=-2.05425,[196651008]=-19.2372,[196651032]=-25.2813,[196651083]=-32.4076,[196651392]=0.789883,[196656000]=3.01243,[196656050]=0.115904,[196656051]=0.0662477,[196656389]=1.06336,[196657152]=3.25097,[196678656]=3.85567,[196683648]=7.15554,[196684036]=2.57076,[196684800]=1.14804,[196708224]=0.00892237,[196712832]=-0.872678,[196761600]=0.978052,[196761602]=0.683535,[196761984]=6.0926,[196761985]=1.50261,[196761988]=0.611742,[196762368]=7.23446,[196763136]=0.950112,[196766213]=0.657906,[196766592]=5.04865,[196766976]=9.76372,[196766981]=1.8975,[196767795]=1.19668,[196767819]=0.902835,[196768128]=6.86561,[196768131]=0.330291,[196768156]=1.0617,[196768179]=0.675369,[196768203]=7.42221,[196785792]=3.34033,[196789251]=0.542393,[196789632]=3.74544,[196789656]=5.92443,[196790400]=-25.7233,[196790784]=5.68726,[196790785]=2.11963,[196790808]=2.76939,[196791168]=1.54825,[196791216]=4.37034,[196794240]=5.5421,[196794672]=1.78412,[196795392]=1.62807,[196795393]=2.134,[196813056]=3.58385,[196817664]=5.96655,[196817666]=1.34617,[196818816]=1.25889,[196822272]=17.0282,[196822276]=0.7785,[196823424]=5.68955,[196823427]=1.53046,[196823499]=7.7059,[196841856]=2.60649,[196845312]=3.85979,[196846464]=3.4674,[196849536]=0.0327192,[196849920]=6.87669,[196849921]=1.88194,[196858752]=2.27739,[196863360]=4.49764,[196864512]=0.345137,[196867973]=2.7495,[196869504]=6.81699,[196872192]=1.51494,[196872576]=8.13957,[196872580]=0.536126,[196873728]=3.29082,[196873731]=1.23846,[196873803]=1.60112,[196874114]=3.22648,[196874117]=0.934704,[196874187]=1.21527,[196876800]=5.30413,[196876804]=2.72568,[196877184]=39.7368,[196877189]=3.01145,[196877259]=1.9616,[196877568]=2.91708,[196877643]=1.49352,[196877955]=3.39599,[196878336]=2.19984,[196878338]=4.83078,[196878720]=5.88742,[196878794]=3.71088,[196895616]=4.12343,[196895621]=3.16793,[196896024]=6.95245,[196899840]=0.396259,[196900224]=2.77475,[196901376]=1.99158,[196904448]=1.72793,[196904832]=1.91025,[196904880]=2.99075,[196904904]=0.00381757,[196906368]=-14.391,[196915584]=11.1474,[196919040]=2.63889,[196928256]=1.71321,[196929410]=3.21871,[196932864]=5.60807,[196934016]=12.4128,[196951296]=5.35782,[196955904]=3.61592,[196969344]=1.73921,[196970112]=4.37967,[196970496]=8.153,[196970497]=2.58773,[196970499]=3.36573,[196970501]=2.93511,[196973952]=4.40505,[196978176]=0.0481734,[196978560]=0.81651,[196978565]=1.08534,[196982784]=2.11856,[196983168]=-7.26396,[196983192]=0.193124,[196983552]=-0.964176,[196983938]=-14.5267,[196984320]=-1.20766,[196984321]=1.22509,[196984323]=0.359752,[196984704]=0.266808,[196984707]=-2.16499,[196987392]=11.8745,[196987395]=0.350259,[196987396]=0.926563,[196987776]=12.5053,[196987778]=6.43196,[196987780]=0.833742,[196988160]=1.84474,[196988545]=1.47722,[196988548]=1.93935,[196988929]=0.971212,[196988930]=2.20096,[196988933]=1.80954,[196989312]=1.38239,[196989315]=-10.9605,[197010816]=1.73626,[197011968]=-2.10181,[197012040]=3.73127,[197012424]=2.86326,[197015040]=2.19461,[197015425]=3.24281,[197016577]=2.59576,[197016960]=1.98514,[197034240]=0.0925246,[197034291]=1.43266,[197038848]=0.280303,[197075379]=3.88785,[197075403]=6.80045,[197075712]=0.0685354,[197076864]=4.6838,[197088843]=-0.0508624,[197089152]=3.04036,[197089176]=1.08134,[197089536]=-14.9804,[197089611]=-4.85645,[197089920]=4.40541,[197089970]=-2.52312,[197089994]=-19.2603,[197090328]=5.44359,[197090355]=-1.76144,[197090379]=-1.49854,[197090688]=8.56359,[197093427]=-0.543031,[197093760]=-0.354839,[197093811]=-13.6228,[197093835]=-10.8486,[197094528]=-2.08197,[197094552]=-0.0389398,[197094912]=-2.09135,[197132160]=11.6371,[197144832]=-5.21915,[197144883]=0.932015,[197145675]=-88.6862,[197145984]=8.16102,[197146032]=-28.329,[197146035]=-16.6146,[197149440]=-8.2683,[197149491]=-0.312996,[197154051]=-0.053734,[197185536]=5.05407,[197185971]=8.81704,[197186304]=27.7199,[197186306]=12.1742,[197186355]=5.08002,[197186379]=6.42876,[197187075]=4.66944,[197187456]=17.361,[197187458]=24.7192,[197187459]=9.27918,[197187507]=-17.1221,[197187531]=-13.1548,[197192069]=-4.87673,[197192114]=-6.38596,[197199411]=-28.5736,[197199413]=3.4382,[197199744]=5.04815,[197199746]=-50.2055,[197199768]=7.59941,[197199795]=-34.1484,[197199796]=0.254986,[197199819]=-5.73156,[197200128]=-8.89932,[197200131]=-6.02613,[197200152]=5.9428,[197200176]=-10.6547,[197200179]=-14.7156,[197200203]=-23.9386,[197200512]=0.703752,[197200563]=-22.2188,[197200898]=-28.8076,[197200901]=-7.10605,[197200920]=-60.976,[197200944]=-29.1395,[197200946]=7.06263,[197200947]=-1.7454,[197200949]=-5.0347,[197200970]=-29.2025,[197200971]=-3.41242,[197200972]=-3.79758,[197201280]=-9.86671,[197201284]=-13.7163,[197201328]=-2.56648,[197201331]=-126.176,[197201332]=-0.0715489,[197201333]=-53.3794,[197201355]=-85.1664,[197201356]=-3.2535,[197203968]=-6.30731,[197204016]=2.15273,[197204019]=-10.0828,[197204352]=-7.69529,[197204403]=-32.8112,[197204427]=-0.494356,[197204736]=-29.3024,[197204760]=-0.305337,[197204785]=-7.24076,[197204787]=-36.0037,[197204811]=-16.6503,[197205171]=0.279215,[197205555]=-0.893031,[197205579]=0.398992,[197205939]=-4.0033,[197205963]=1.9213,[197208627]=-3.29941,[197209008]=-0.419927,[197209011]=-7.7455,[197209348]=-0.0217279,[197209419]=-1.81708,[197227392]=-14.2186,[197227824]=1.42393,[197228234]=5.29839,[197228928]=5.44709,[197232384]=4.88279,[197232456]=2.53708,[197233224]=1.48183,[197241600]=10.4161,[197241624]=3.45365,[197242752]=10.8729,[197242805]=-39.2356,[197242826]=1.90315,[197242827]=-4.69458,[197254707]=-4.01063,[197255424]=0.644439,[197255428]=-15.8982,[197255429]=-25.5583,[197255475]=-35.1077,[197255499]=-62.8384,[197255500]=0.939575,[197256576]=0.0303277,[197256581]=-0.0226316,[197256626]=-16.6029,[197256627]=-151.725,[197256650]=-204.805,[197256651]=-338.118,[197256652]=-0.0625717,[197259723]=2.32247,[197260032]=-0.198092,[197260033]=-0.363247,[197260036]=-0.390317,[197260081]=-4.04542,[197260082]=-17.6941,[197260083]=-44.488,[197260106]=0.678315,[197260107]=-15.3144,[197260108]=-1.25643,[197261189]=-15.7037,[197261210]=-0.726149,[197261235]=-29.8251,[197261236]=-3.65558,[197261258]=-0.970755,[197261259]=-18.154,[197264691]=-28.8036,[197264715]=-12.5705,[197265792]=-0.211874,[197265793]=-0.0642379,[197265797]=-0.086403,[197283072]=7.43145,[197283120]=1.01838,[197284224]=1.41499,[197284229]=5.48843,[197284248]=3.64405,[197284274]=0.229603,[197287752]=3.41493,[197296203]=0.862029,[197296512]=2.60421,[197296514]=1.3751,[197296587]=7.35073,[197296896]=1.99129,[197298048]=3.05256,[197298123]=-33.2837,[197309976]=-0.0361347,[197310000]=0.402408,[197310003]=-137.314,[197310004]=2.63825,[197310027]=2.31783,[197310336]=-50.655,[197310364]=-2.16601,[197310384]=0.225107,[197310386]=5.92033,[197310387]=-80.4643,[197310388]=5.43223,[197310411]=-10.8349,[197310720]=-11.4103,[197310723]=-118.335,[197310771]=-0.447701,[197310795]=2.69207,[197311104]=0.475606,[197311108]=-0.970284,[197311109]=0.439192,[197311152]=-5.03848,[197311155]=-47.8752,[197311156]=-11.1136,[197311157]=6.02429,[197311179]=-23.0138,[197311488]=-0.863232,[197311491]=5.06861,[197311493]=-7.23883,[197311539]=-26.8052,[197311541]=-4.65278,[197311562]=5.61001,[197311563]=-26.7552,[197311876]=-0.314345,[197311925]=4.25636,[197314560]=-20.6746,[197314608]=-5.09086,[197314609]=-20.5101,[197314610]=-38.2468,[197314611]=-30.3006,[197314635]=-2.8426,[197314636]=-27.8357,[197314944]=-4.70149,[197314949]=-0.0862539,[197314968]=1.83275,[197314992]=-4.66827,[197314995]=-58.453,[197315018]=-13.7743,[197315019]=-5.05883,[197315328]=-3.27286,[197315403]=-0.195759,[197315712]=-17.9767,[197315760]=-7.96116,[197315761]=-1.43769,[197315763]=-28.4933,[197315765]=-10.6581,[197315787]=-5.43151,[197315788]=-7.37915,[197316096]=1.60706,[197316145]=-1.54081,[197316147]=-3.17842,[197316170]=0.850389,[197316171]=-7.36135,[197316172]=-2.45138,[197319219]=-30.1378,[197319243]=-5.75699,[197319552]=-6.42763,[197319603]=-20.3947,[197319626]=-9.93092,[197319627]=-10.4692,[197319628]=-4.39871,[197320011]=-1.24365,[197320705]=-3.00428,[197337600]=16.4599,[197337603]=-0.118442,[197337624]=-7.715,[197337648]=5.96232,[197337672]=-7.28128,[197337673]=5.74863,[197337984]=7.53451,[197337986]=9.92699,[197338008]=7.66023,[197338032]=5.22517,[197338056]=6.15398,[197338061]=3.98544,[197339136]=15.1044,[197339160]=4.16495,[197339184]=6.62964,[197339208]=9.20006,[197342208]=2.15251,[197342209]=-9.69627,[197342211]=2.81113,[197342256]=-10.1845,[197342260]=-12.7275,[197342285]=2.4817,[197342592]=5.20774,[197343744]=2.2586,[197343816]=2.69584,[197407104]=8.39962,[197407179]=5.40899,[197407488]=3.57184,[197407490]=-0.129638,[197407563]=4.16305,[197408256]=13.2711,[197408260]=-1.04198,[197408691]=3.27852,[197413248]=3.45961,[197420928]=-20.5753,[197420952]=2.54231,[197421003]=-28.3749,[197421312]=-4.04785,[197421315]=-8.2047,[197421340]=-10.7532,[197421387]=-0.0447243,[197421388]=-21.8687,[197421696]=-14.7219,[197421699]=1.57163,[197422080]=11.9318,[197422084]=2.289,[197422464]=6.0629,[197425536]=-1.25531,[197426688]=5.46857,[197426714]=7.09568,[197427072]=0.51516,[197427147]=-5.53086,[197450160]=-3.47047,[197462784]=1.21598,[197462788]=0.508648,[197463936]=-23.0045,[197463941]=8.9247,[197468544]=23.4372,[197468547]=9.14756,[197476608]=1.59911,[197476659]=-0.799535,[197477760]=2.78435,[197477765]=5.16519,[197481216]=-1.12631,[197485824]=0.294089,[197517696]=7.69162,[197517771]=7.27523,[197518080]=57.8865,[197518082]=12.8066,[197518104]=14.8034,[197518131]=4.2175,[197518154]=8.43001,[197518155]=6.67386,[197518848]=23.9348,[197518853]=7.51216,[197518923]=10.0356,[197518924]=3.12615,[197519232]=5.89634,[197519234]=3.97446,[197519235]=3.05362,[197519260]=0.500421,[197519306]=-6.77833,[197519307]=6.08057,[197523840]=1.65205,[197523845]=7.31301,[197531136]=-4.45533,[197531186]=-101.904,[197531187]=-0.358424,[197531520]=-13.184,[197531571]=-5.50989,[197531595]=-29.7339,[197531596]=-5.90474,[197531904]=-31.502,[197531908]=0.377086,[197531909]=-8.56294,[197531928]=1.92975,[197531931]=2.27087,[197531952]=-35.6046,[197531955]=-65.8032,[197531956]=-7.78285,[197531979]=-98.2907,[197531980]=-0.782829,[197532288]=-16.2678,[197532293]=-0.282813,[197532338]=0.614226,[197532339]=-83.3331,[197532362]=-100.601,[197532672]=-16.141,[197532677]=0.380556,[197532696]=-69.1642,[197532722]=6.242,[197532723]=5.68589,[197532724]=15.7872,[197532725]=-1.18675,[197532747]=0.392594,[197533056]=-70.729,[197533058]=-192.388,[197533060]=-6.38389,[197533080]=2.88061,[197533104]=10.394,[197533107]=-7.36311,[197533108]=1.42187,[197533131]=-176.513,[197535744]=-1.87789,[197535792]=-8.46209,[197535795]=-3.09663,[197536128]=-5.37595,[197536152]=-4.75082,[197536179]=-22.0298,[197536203]=-10.1294,[197536512]=-1.00211,[197536516]=5.02581,[197536536]=2.13332,[197536560]=1.40596,[197536563]=-17.4995,[197536587]=-21.2423,[197536896]=-1.2157,[197537331]=-13.494,[197537664]=-1.32062,[197537715]=-17.1686,[197537738]=-26.0752,[197537739]=-0.155323,[197540352]=-8.16717,[197540403]=-14.1543,[197540787]=0.448102,[197540811]=-4.67258,[197541125]=-2.06876,[197541144]=-0.167733,[197541171]=1.23757,[197541195]=-0.393852,[197541912]=-1.25133,[197542323]=-15.182,[197559245]=-2.53872,[197559600]=4.52519,[197559984]=8.89464,[197560320]=2.70751,[197560325]=8.95913,[197560704]=5.80805,[197560779]=3.75551,[197564184]=3.87857,[197564232]=4.785,[197573376]=13.2637,[197573400]=9.83471,[197573451]=10.9397,[197574528]=-28.1866,[197574530]=-1.24724,[197574531]=-35.897,[197574533]=2.85337,[197574552]=-0.0553066,[197574576]=-3.06784,[197574579]=7.88458,[197574603]=-29.1314,[197579136]=11.5072,[197586840]=-8.56811,[197587200]=4.36741,[197587248]=-6.8015,[197587251]=-108.362,[197587252]=5.58899,[197587253]=-27.0451,[197587274]=-25.9622,[197587275]=-44.6841,[197587276]=1.86464,[197588352]=-4.48159,[197588354]=-2.69848,[197588355]=-7.1159,[197588376]=-14.3098,[197588402]=-10.5989,[197588403]=-18.931,[197588405]=0.0828144,[197588426]=-48.3661,[197588427]=-227.077,[197588428]=-200.697,[197591808]=-6.2811,[197591856]=-5.54017,[197591859]=-27.249,[197591860]=0.754151,[197591882]=-7.954,[197591883]=-32.6958,[197591884]=3.68067,[197592960]=-2.22548,[197592961]=-0.507787,[197592964]=-0.884786,[197592987]=-1.47995,[197593011]=-58.5007,[197593034]=-12.9745,[197593035]=-30.4215,[197593036]=-4.72019,[197596416]=0.410121,[197596467]=2.88706,[197596491]=-3.59458,[197597568]=-1.91398,[197597595]=-0.977887,[197597617]=-1.2559,[197616048]=21.7343,[197619504]=2.15446,[197619509]=5.4904,[197620637]=10.8334,[197620680]=0.570829,[197628288]=16.4149,[197628672]=6.53054,[197629131]=7.93493,[197629440]=3.97425,[197629514]=6.56429,[197629515]=6.11776,[197629824]=5.86379,[197641776]=-0.990576,[197641779]=-261.033,[197641781]=0.319667,[197641803]=-155.648,[197642112]=-94.1064,[197642163]=-15.2605,[197642186]=4.9249,[197642187]=-19.2001,[197642188]=0.22386,[197642496]=-1.37785,[197642547]=1.90081,[197642571]=-6.13489,[197642880]=-30.2557,[197642928]=-4.64709,[197642931]=-145.086,[197642933]=-50.9547,[197642954]=-25.3026,[197642955]=-75.8919,[197643264]=-182.607,[197643266]=2.74576,[197643315]=-35.5228,[197643316]=-2.82004,[197643339]=-162.479,[197643648]=-88.6822,[197643696]=-8.50322,[197643699]=-0.0515417,[197643701]=-21.3602,[197646387]=-45.5677,[197646388]=-2.60313,[197646389]=-9.84158,[197646411]=-16.1177,[197646720]=-3.99655,[197646723]=-0.307168,[197646724]=-0.392729,[197646768]=-4.25195,[197646769]=-14.1527,[197646771]=-8.40365,[197646794]=-30.4731,[197646795]=-24.7662,[197646796]=-7.503,[197647104]=-12.7321,[197647155]=4.22683,[197647488]=-2.69102,[197647492]=-3.51003,[197647539]=-19.1981,[197647563]=-9.37068,[197647872]=0.175619,[197647876]=-2.94518,[197647923]=-3.23504,[197647948]=-3.6627,[197648306]=-5.94666,[197648307]=-0.837098,[197650946]=-7.54419,[197650995]=-53.2909,[197650997]=-12.8951,[197651019]=-23.5231,[197651328]=-5.97867,[197651379]=-3.42712,[197651403]=-3.6051,[197651712]=-4.97754,[197651763]=-1.55912,[197651787]=-2.56359,[197669376]=15.8696,[197669760]=9.7998,[197669762]=-3.37378,[197669784]=-18.6779,[197669832]=2.12454,[197670577]=-6.59879,[197670912]=7.31429,[197670936]=4.11288,[197670960]=-5.5615,[197670984]=5.34422,[197670986]=-7.38523,[197671344]=0.768308,[197674752]=4.44153,[197675520]=1.31663,[197753856]=5.14091,[197753880]=-1.18631,[197754240]=-12.3648,[197757312]=-0.77004,[197757696]=-0.982422,[197758464]=4.20906,[197762304]=-0.0399132,[197794560]=9.26028,[197808386]=-6.50968,[197809536]=-6.14629,[197812992]=-4.23075,[197849472]=7.01853,[197849856]=10.6771,[197850624]=5.05553,[197851008]=7.76802,[197862912]=2.65501,[197862960]=-21.2185,[197862963]=-35.1173,[197862987]=-34.5125,[197863296]=-42.4361,[197863297]=3.31595,[197863320]=-3.67871,[197863347]=-28.0736,[197863680]=-1.17297,[197863728]=-3.89862,[197863731]=-57.3035,[197863733]=4.13495,[197863755]=-23.9194,[197864064]=-22.449,[197864113]=-49.2444,[197864115]=-88.7675,[197864139]=-0.54757,[197864448]=-59.6233,[197864450]=2.98826,[197864452]=-17.4136,[197864499]=-62.0329,[197864832]=-15.1816,[197864833]=-10.2347,[197864883]=-204.132,[197864884]=-117.528,[197864885]=-165.5,[197867520]=5.10329,[197867571]=-46.7205,[197867904]=-15.6545,[197867955]=-53.6676,[197867979]=-0.623761,[197868288]=-20.5985,[197868290]=-0.482785,[197868339]=-64.8116,[197868363]=-27.9777,[197868747]=-0.470535,[197869131]=0.243899,[197869440]=-15.1737,[197869491]=-1.44995,[197872128]=-10.464,[197872896]=0.222478,[197874048]=-0.604005,[197890564]=-0.125056,[197890944]=3.32967,[197891328]=5.74365,[197891376]=3.91203,[197892096]=3.15975,[197892480]=4.3877,[197892530]=-4.57989,[197892531]=2.42199,[197895173]=3.23628,[197905152]=21.466,[197906304]=25.4576,[197906305]=19.1124,[197906308]=2.11985,[197918976]=-14.6253,[197918978]=-0.0175226,[197919027]=-29.7421,[197919411]=18.5084,[197920128]=-52.2924,[197920132]=-22.7347,[197920152]=0.346709,[197920177]=4.34763,[197920179]=-198.477,[197923584]=6.04947,[197923585]=-0.0993992,[197923588]=-15.8431,[197923633]=-22.3452,[197923635]=-32.6853,[197924736]=-10.5804,[197924784]=-1.87704,[197928242]=-15.0206,[197928267]=0.148839,[197929344]=-0.0890663,[197929345]=-0.482444,[197929349]=-0.0910904,[197946624]=4.98179,[197946626]=5.08366,[197946629]=4.31284,[197947776]=-6.88498,[197959680]=15.609,[197960064]=-0.35727,[197960067]=-0.738641,[197960139]=2.64903,[197960832]=21.8622,[197973504]=-39.054,[197973555]=-20.746,[197973579]=-26.2529,[197973580]=-22.1796,[197973888]=-21.9132,[197973890]=-204.803,[197973892]=-9.12019,[197973912]=-2.81922,[197973936]=0.231202,[197973937]=2.13714,[197973939]=-16.2426,[197974322]=-1.37982,[197974323]=-0.341742,[197974656]=-0.799338,[197974706]=-14.5923,[197975040]=-36.409,[197975044]=-18.2282,[197975064]=-0.106484,[197975067]=-10.649,[197975090]=0.969625,[197975092]=-23.9597,[197975115]=-0.125482,[197975424]=-21.1308,[197975475]=-150.725,[197978112]=5.28441,[197978117]=1.80139,[197978163]=-3.73443,[197978496]=-16.9142,[197978544]=-3.53322,[197978547]=-42.1989,[197978572]=-4.48277,[197978880]=-0.969324,[197978931]=-9.01513,[197979264]=-6.07388,[197979648]=-45.2734,[197979701]=-1.19441,[197979723]=-4.15135,[197980107]=-1.57618,[197982720]=-6.08522,[197982771]=-15.4884,[197983104]=-6.40255,[197983488]=-1.06918,[197983872]=-9.8099,[197984331]=-3.51823,[197984664]=-1.40487,[198001152]=2.21581,[198001224]=-29.1529,[198001536]=2.06246,[198001560]=2.55308,[198002688]=-1.93283,[198005760]=1.65196,[198005810]=-11.3204,[198005832]=-13.3698,[198070656]=11.1733,[198072192]=4.90594,[198084147]=-0.0620554,[198084480]=0.384325,[198084483]=-0.0705621,[198084864]=-7.43417,[198085251]=-2.04573,[198086016]=-4.31475,[198089090]=-0.460499,[198090240]=-1.61283,[198127488]=10.2578,[198127493]=5.72431,[198132098]=14.3154,[198141312]=-2.66096,[198144768]=-0.942515,[198145920]=-1.34615,[198149376]=-4.53333,[198180864]=6.56082,[198180869]=-3.36016,[198181248]=14.2613,[198181632]=24.587,[198182475]=7.25806,[198182859]=7.54377,[198194688]=-6.87485,[198194738]=-20.9015,[198194739]=-36.7772,[198195072]=-88.6118,[198195074]=-12.0498,[198195096]=4.29281,[198195123]=-171.179,[198195456]=-96.8044,[198195507]=-511.478,[198195840]=-4.14007,[198195888]=5.94143,[198195893]=5.94069,[198196224]=0.522046,[198196275]=-29.9523,[198196276]=12.1979,[198196299]=3.39554,[198196608]=-3.4469,[198196609]=-16.6805,[198196611]=-0.250206,[198196659]=-56.1247,[198196660]=-10.9359,[198196661]=-6.9697,[198196683]=3.5799,[198199345]=-1.93369,[198199347]=-5.59923,[198199680]=-0.434355,[198199685]=1.23074,[198199731]=-20.437,[198199732]=1.43801,[198199733]=-29.4783,[198200064]=4.69161,[198200066]=-1.53541,[198200115]=-17.0325,[198200138]=-19.6238,[198200140]=-21.4318,[198200448]=-4.58767,[198200832]=-1.46053,[198201219]=0.128933,[198203953]=-9.69493,[198204288]=0.900075,[198204339]=1.35652,[198204672]=-0.981127,[198204723]=1.62907,[198204747]=2.7817,[198205440]=-0.974413,[198205824]=-0.763954,[198222410]=-14.9076,[198222720]=6.29937,[198223152]=4.63692,[198223488]=4.5907,[198223872]=-14.3586,[198223900]=3.52911,[198227376]=1.8881,[198228864]=3.26363,[198236928]=31.3954,[198236929]=10.1065,[198236930]=6.60562,[198236932]=4.02352,[198238080]=1.15956,[198250752]=-42.86,[198250803]=-87.8262,[198250827]=-4.86483,[198251904]=-27.2749,[198251906]=-9.96679,[198251908]=-12.7001,[198251954]=-33.7329,[198251955]=-26.1282,[198251979]=-0.0790414,[198255360]=-0.759795,[198255364]=1.37836,[198255411]=1.95662,[198255744]=0.0762776,[198256512]=-4.06513,[198256514]=-10.3262,[198256517]=-6.00562,[198256563]=-40.265,[198259968]=-0.600633,[198260019]=-14.0086,[198260044]=-0.239038,[198261122]=-1.00902,[198278400]=5.19177,[198278424]=2.37989,[198278448]=0.34799,[198284160]=4.24632,[198291456]=9.91669,[198291457]=0.939335,[198291459]=2.6931,[198291840]=22.3333,[198292992]=-1.34023,[198305331]=-84.4543,[198305355]=-1.24965,[198305664]=-38.229,[198305666]=0.548099,[198305715]=-61.2714,[198305739]=-1.95947,[198306048]=1.31904,[198306051]=1.58134,[198306124]=-1.5126,[198306433]=-30.077,[198306480]=-19.4957,[198306481]=-9.0789,[198306483]=-32.4932,[198306816]=-117.939,[198306819]=-6.54656,[198306867]=2.00831,[198306868]=-2.16663,[198307200]=-13.4824,[198307203]=-1.77046,[198307249]=-0.0528474,[198307251]=-0.698661,[198307253]=-0.0521055,[198307275]=0.607397,[198309888]=-0.788673,[198309893]=-16.0214,[198309939]=-5.22473,[198309940]=-2.47978,[198309941]=-2.54968,[198310272]=-12.658,[198310274]=-19.3712,[198310276]=-12.1997,[198310277]=-7.07127,[198310322]=-5.74627,[198310323]=-18.7108,[198310347]=-1.84954,[198310731]=-0.268024,[198311043]=-0.0205559,[198311045]=-0.692003,[198311091]=-8.66906,[198311424]=-4.39056,[198311474]=-13.9536,[198311475]=-3.998,[198311857]=-8.10076,[198311859]=-15.6944,[198314547]=-27.1774,[198314880]=-10.0198,[198314931]=-6.03103,[198315264]=0.540505,[198315315]=-3.98973,[198316033]=-3.92221,[198333312]=13.4595,[198333384]=-18.2482,[198337922]=6.21137,[198339123]=0.9957,[198339461]=1.91389,[198417408]=-0.924995,[198417483]=-12.7728,[198417867]=3.00014,[198422016]=-0.962756,[198422091]=3.23414,[198422400]=-0.755094,[198471936]=-23.5349,[198473088]=-12.0812,[198477696]=-0.597272,[198477700]=-9.65671,[198513029]=9.0977,[198514176]=6.56193,[198526464]=-22.8735,[198526848]=-3.44187,[198526849]=0.299054,[198526899]=-13.9168,[198527232]=-0.532817,[198527281]=-0.624579,[198527283]=-19.2783,[198527308]=-0.784269,[198527616]=-28.4847,[198527621]=-0.185703,[198527640]=-29.4145,[198527667]=-37.4491,[198528000]=-104.446,[198528051]=-15.0084,[198528075]=-21.6718,[198528384]=-4.58642,[198528389]=-29.8832,[198528408]=-0.0182365,[198528435]=-12.8318,[198531096]=-9.38109,[198531456]=-4.40738,[198531840]=-7.75227,[198531891]=-15.8526,[198532608]=-9.50429,[198532609]=-7.24666,[198532683]=-12.0753,[198533043]=2.47953,[198554496]=4.41759,[198554501]=2.38953,[198554880]=2.59096,[198559104]=3.49507,[198559488]=1.24098,[198568704]=7.02124,[198568709]=12.7111,[198569856]=5.98903,[198582528]=-35.8812,[198582531]=-22.2015,[198582578]=2.79152,[198582579]=-18.8089,[198583680]=-3.52952,[198583683]=-7.79146,[198583731]=-258.063,[198587136]=-13.0646,[198587189]=-13.5956,[198588288]=-2.70865,[198610248]=6.29555,[198611328]=0.486932,[198623616]=-0.926056,[198637056]=-5.7329,[198637060]=-12.8647,[198637061]=-9.80061,[198637131]=-5.33126,[198637440]=-71.5325,[198637491]=-14.7537,[198637824]=-155.673,[198637876]=1.63062,[198638208]=8.57608,[198638257]=11.0497,[198638259]=14.3045,[198638592]=-91.3584,[198638596]=-8.11666,[198638977]=-39.2893,[198638981]=-51.6656,[198639025]=-204.768,[198641664]=-15.2198,[198641665]=-7.15303,[198641739]=-2.6513,[198642048]=-9.73096,[198642072]=-9.51316,[198642432]=-0.13106,[198642480]=-5.47068,[198642483]=-2.73758,[198642816]=-5.85664,[198642890]=-20.8347,[198642891]=-3.19471,[198643200]=-10.3901,[198643203]=-4.49557,[198643275]=-15.8578,[198643584]=-27.7964,[198646272]=-7.97608,[198646656]=-1.77977,[198646707]=-5.71532,[198647043]=-1.37602,[198647884]=-2.30665,[198648268]=-1.77646,[198666312]=2.10199,[198666696]=1.60318,[198748032]=2.03551,[198753029]=0.695754,[198753867]=-3.74309,[198754201]=-2.89901,[198754251]=-4.22686,[198844800]=9.7467,[198845188]=-0.763222,[198858240]=-3.07269,[198858291]=-155.296,[198858315]=-1.81597,[198858624]=-38.0862,[198858648]=-21.5445,[198858675]=-222.486,[198858699]=-29.823,[198859008]=2.48228,[198859032]=-16.3972,[198859059]=-158.849,[198859083]=-22.6889,[198859392]=-0.43235,[198859776]=-10.9282,[198859777]=-2.92848,[198859827]=-21.6401,[198859851]=0.666973,[198860160]=-25.6551,[198860165]=-5.62378,[198860211]=-18.2962,[198860234]=-0.298428,[198863232]=0.904627,[198863234]=-8.09398,[198863235]=-0.218604,[198863283]=3.29569,[198863616]=-5.74343,[198863667]=3.23827,[198863691]=-0.176689,[198864024]=-18.5483,[198864384]=-8.43977,[198864387]=-4.89433,[198864408]=-6.43763,[198864435]=-4.916,[198864459]=-14.1201,[198864768]=-4.90825,[198864770]=-0.0295131,[198864819]=-3.75956,[198864842]=-14.5405,[198869377]=-11.5617,[198886272]=0.344313,[198886275]=-1.74471,[198886320]=-24.3981,[198886656]=0.957613,[198886657]=-1.0312,[198886659]=-0.85175,[198890880]=2.4695,[198891314]=-1.7589,[198900480]=20.9455,[198914304]=-69.3931,[198914309]=-4.01223,[198914355]=-299.562,[198915456]=-33.1539,[198915507]=-2.33254,[198915531]=-2.15053,[198918912]=-4.99816,[198918916]=1.9236,[198918963]=-13.2894,[198920115]=-14.2336,[198924676]=-8.81031,[198943176]=-1.68596,[198946560]=3.22052,[198946608]=5.64127,[198947712]=-2.55569,[198955008]=9.56058,[198955392]=-2.63214,[198956544]=-1.73268,[198968832]=-55.8649,[198968883]=-109.114,[198968906]=-1.61349,[198968907]=-2.35865,[198969216]=-30.1403,[198969240]=-0.00630776,[198969267]=-3.23845,[198969292]=-22.1129,[198969651]=-14.4716,[198969984]=-1.2228,[198970033]=-39.5442,[198970059]=-0.952725,[198970368]=-6.82688,[198970370]=-3.96702,[198970443]=0.892117,[198970826]=-8.36907,[198973440]=-1.59149,[198973491]=-2.94172,[198973493]=-3.8399,[198973515]=-0.622792,[198973824]=-14.2457,[198973829]=-9.27352,[198974208]=-0.557589,[198974592]=-23.5164,[198974594]=-32.0414,[198974597]=0.00369604,[198974979]=-2.25928,[198975027]=-2.25911,[198978099]=-6.30829,[198978432]=-0.623884,[198978483]=-4.8177,[198978867]=-2.82389,[198979584]=-6.71923,[198979589]=-5.13002,[198996480]=-11.3532,[198996556]=-8.65182,[198996888]=-18.5659,[198996893]=-2.26488,[198996914]=-1.19218,[198998016]=-41.3772,[198998020]=-4.35693,[198998088]=-32.5847,[199001472]=-24.5887,[199003013]=2.50285};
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
