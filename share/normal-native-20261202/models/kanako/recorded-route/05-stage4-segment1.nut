local practice_code=0;
local practice_stage=4,practice_slot=1,practice_native=true;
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
local wait_for=1498;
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
local AE_TARGET=4;
local AE_PRACTICE=false;
local AE_LAST_STAGE=7;
local AE_WIN="kanako_stage4_win";
local AE_NEXT="kanako_stage5";
local AE_ENDING="ending/kanako";
local AE_SEED=2085008;
local AE_EPSILON=0.5;
local AE_ALLOWED=0;
local AE_NEAR=155;
local AE_FAR=300;
local AE_DURATION=30;
local AE_CHARGE=96;
local AE_CAUTION=70;
local AE_CRITICAL=40;
local AE_GUARD=true;
local AE_PALETTE=[0,1,2,3,4,5];
local AE_CHECKPOINT={["stage"]=4.0,["phase"]=1.0,["ehp"]=97.0,["emax"]=260.0,["hp"]=70.0,["shield"]=0.0,["water"]=980.0,["water_max"]=1000.0,["stock"]=0.0,["energy"]=2.0,["enabled"]=1.0,["event"]="kanako_stage4",["continues"]=0.0,["px"]=813.829,["py"]=154.653,["ex"]=950.75,["ey"]=193.9,["com"]=0.0,["attack"]=0.0,["frame"]=31860};
local AE_EVALUATION=false;
local AE_Q={[127408181]=5.06058,[127411200]=8.05968,[127411251]=-39.1233,[127411584]=50.4414,[127411587]=5.68565,[127411608]=56.7184,[127411635]=32.4632,[127411636]=11.4299,[127411644]=2.35754,[127411645]=6.29932,[127411647]=21.8112,[127411649]=4.3039,[127411968]=-21.5556,[127412031]=10.4551,[127412352]=66.7368,[127412354]=19.6007,[127412355]=2.82856,[127412403]=43.3309,[127412405]=-6.87683,[127412415]=54.8977,[127412736]=85.8269,[127412737]=54.3184,[127412738]=24.0042,[127412740]=12.7896,[127412762]=-0.370442,[127412785]=-8.38774,[127412786]=-4.5493,[127412787]=21.8526,[127413120]=116.179,[127413125]=-0.307199,[127413171]=11.4801,[127413177]=67.0233,[127413183]=2.08068,[127413195]=7.63962,[127440048]=16.1042,[127440400]=9.98323,[127440435]=12.6372,[127466880]=28.4929,[127467264]=15.3657,[127467699]=9.57027,[127468416]=8.65883,[127468466]=20.3312,[127518720]=16.3967,[127518771]=1.37305,[127521793]=6.91042,[127521796]=67.4953,[127521816]=38.0303,[127521856]=2.28332,[127521857]=12.3783,[127522176]=80.6167,[127522180]=7.52276,[127522181]=65.6725,[127522200]=7.4177,[127522226]=-19.8303,[127522228]=93.9861,[127522236]=10.2588,[127522238]=5.58281,[127522239]=34.1828,[127522240]=4.66275,[127522251]=69.7167,[127522263]=21.4139,[127522264]=5.43511,[127522560]=133.529,[127522561]=10.4354,[127522623]=17.6274,[127522944]=20.1527,[127522945]=0.270374,[127522946]=44.14,[127522947]=19.282,[127522948]=39.9022,[127522949]=138.551,[127522992]=90.5857,[127522995]=49.1052,[127523031]=68.2933,[127523328]=49.4823,[127523329]=97.1033,[127523330]=50.9508,[127523353]=70.4376,[127523357]=31.9594,[127523376]=-18.6583,[127523377]=66.7156,[127523387]=3.80796,[127523391]=0.720022,[127523403]=60.6699,[127523712]=37.1887,[127523714]=112.496,[127523736]=9.45331,[127523763]=5.44952,[127523786]=51.8944,[127523787]=0.578493,[127546392]=16.8076,[127549528]=31.1618,[127549853]=12.316,[127549872]=97.2471,[127550592]=29.9878,[127550616]=-4.26361,[127550981]=-0.54326,[127551024]=35.9807,[127551363]=32.0581,[127551444]=12.9043,[127574400]=22.0301,[127577856]=9.74445,[127577931]=12.1744,[127579009]=35.1941,[127579035]=33.846,[127600896]=33.8427,[127604760]=48.7962,[127606656]=15.3238,[127628160]=75.7317,[127628544]=42.7864,[127629312]=22.3907,[127629316]=21.2423,[127629375]=9.36615,[127629387]=0.749642,[127632384]=93.7193,[127632385]=59.8919,[127632386]=13.9233,[127632387]=27.007,[127632388]=105.821,[127632390]=19.0423,[127632408]=5.15767,[127632442]=24.9542,[127632447]=15.0287,[127632449]=9.96261,[127632768]=121.452,[127632769]=143.587,[127632771]=0.927204,[127632772]=11.1512,[127632774]=76.3366,[127632775]=16.5946,[127632792]=159.501,[127632794]=12.4584,[127632796]=3.228,[127632819]=126.117,[127632821]=48.8866,[127632831]=4.34965,[127632843]=29.7964,[127633152]=150.36,[127633155]=-2.31007,[127633156]=29.8641,[127633176]=32.8135,[127633203]=57.3404,[127633209]=6.27406,[127633536]=124.769,[127633537]=43.424,[127633538]=32.5765,[127633539]=4.40898,[127633540]=23.3724,[127633541]=84.4666,[127633542]=24.7282,[127633544]=-5.86233,[127633560]=52.7268,[127633566]=3.24175,[127633586]=29.5038,[127633588]=146.473,[127633593]=36.3127,[127633594]=-1.88713,[127633599]=-2.44527,[127633920]=75.1871,[127633921]=68.3065,[127633923]=107.574,[127633924]=112.766,[127633925]=-14.0416,[127633926]=36.0032,[127633928]=16.2852,[127633945]=53.3755,[127633948]=13.632,[127633968]=33.6935,[127633970]=-34.8157,[127633971]=30.8257,[127633977]=3.3837,[127633979]=1.95963,[127633995]=52.7324,[127634307]=26.9854,[127634309]=104.438,[127634328]=4.8122,[127634379]=17.9169,[127655424]=26.7255,[127660056]=0.435518,[127660080]=6.49183,[127660416]=44.2196,[127660422]=108.987,[127660464]=60.1611,[127660800]=62.5597,[127660848]=103.961,[127661184]=21.1848,[127661190]=9.7564,[127661234]=-17.0526,[127661568]=127.604,[127661571]=13.9916,[127661572]=16.2363,[127661592]=77.523,[127661952]=31.0977,[127661958]=142.163,[127662000]=50.2037,[127662024]=17.0561,[127712690]=6.66092,[127739136]=72.5219,[127739907]=8.26119,[127742976]=14.1392,[127743027]=-5.90969,[127743360]=86.3431,[127743361]=8.01736,[127743362]=53.9776,[127743363]=8.97929,[127743364]=29.3674,[127743365]=3.38093,[127743384]=39.2303,[127743410]=28.0909,[127743411]=35.9596,[127743420]=8.17001,[127743421]=17.2963,[127743422]=20.9008,[127743423]=38.8606,[127743424]=11.4116,[127743435]=61.9309,[127743744]=14.5649,[127743747]=27.3987,[127743749]=77.4262,[127743768]=14.3453,[127743807]=38.2316,[127743808]=6.44405,[127744128]=119.04,[127744133]=20.0449,[127744179]=8.36157,[127744512]=73.2369,[127744514]=11.8142,[127744515]=14.4857,[127744516]=13.643,[127744517]=19.776,[127744538]=18.1945,[127744560]=-7.88043,[127744563]=-10.4638,[127744896]=70.9623,[127744900]=14.4459,[127744947]=2.25898,[127770636]=39.4121,[127770663]=18.9599,[127771009]=35.0513,[127771020]=90.8366,[127771056]=68.1051,[127771059]=5.9649,[127771421]=23.984,[127771440]=61.1176,[127771442]=16.6748,[127771445]=4.05795,[127771776]=20.4676,[127772160]=10.0753,[127772162]=22.6064,[127772196]=1.30617,[127772201]=4.38254,[127772208]=37.0895,[127772220]=45.1332,[127772556]=11.1982,[127772604]=-6.09673,[127795200]=7.28078,[127798658]=6.67489,[127798719]=2.18632,[127799040]=107.908,[127799808]=45.0755,[127800194]=14.9071,[127800195]=15.8424,[127800216]=44.252,[127849344]=100.961,[127849348]=-3.69114,[127849728]=127.691,[127850112]=64.8617,[127850520]=4.90602,[127850547]=6.45862,[127850570]=9.43673,[127850880]=72.7564,[127850885]=98.3833,[127853568]=75.8474,[127853573]=2.6056,[127853592]=13.313,[127853619]=22.678,[127853622]=28.1882,[127853625]=-34.7422,[127853642]=8.372,[127853643]=16.7788,[127853952]=75.8562,[127853953]=24.5874,[127853954]=42.8691,[127853955]=46.2793,[127853956]=19.2489,[127853957]=25.4385,[127853976]=61.7041,[127853977]=-10.3577,[127853978]=-36.0382,[127853979]=6.25767,[127853980]=0.27824,[127854003]=75.1829,[127854009]=43.461,[127854010]=10.9604,[127854013]=3.74797,[127854015]=46.5526,[127854016]=10.2581,[127854017]=5.29344,[127854026]=27.1826,[127854027]=61.1411,[127854028]=7.50699,[127854033]=4.04358,[127854336]=153.052,[127854337]=12.7005,[127854341]=21.1022,[127854360]=66.6662,[127854385]=14.8634,[127854386]=-3.46373,[127854387]=9.70362,[127854399]=55.8456,[127854412]=10.0533,[127854720]=64.3939,[127854746]=48.7194,[127854774]=3.69925,[127854777]=-13.7988,[127854783]=1.9256,[127855104]=88.3415,[127855105]=109.834,[127855106]=128.606,[127855107]=-3.95325,[127855108]=21.9344,[127855109]=16.3696,[127855113]=17.7636,[127855128]=28.494,[127855131]=35.47,[127855152]=29.7809,[127855155]=34.6208,[127855156]=7.0576,[127855158]=134.716,[127855161]=-22.4518,[127855162]=-0.927272,[127855166]=18.1296,[127855167]=44.6226,[127855169]=27.2068,[127855179]=37.629,[127855180]=9.89418,[127855185]=-4.70749,[127855190]=4.94151,[127855191]=-4.44046,[127855488]=15.1011,[127855489]=118.59,[127855490]=6.64237,[127855491]=16.4106,[127855512]=72.1478,[127855539]=13.1729,[127855574]=17.4345,[127855575]=13.5184,[127855923]=-3.73229,[127881264]=20.2051,[127881606]=52.2728,[127881607]=14.7147,[127881612]=5.42822,[127881634]=29.8784,[127881984]=13.3323,[127882032]=9.10126,[127882033]=3.81979,[127882416]=19.6917,[127882422]=7.45437,[127882752]=29.6678,[127882755]=7.66941,[127882757]=59.2318,[127882758]=76.3108,[127882764]=0.92901,[127882777]=47.1853,[127882782]=19.2052,[127882785]=22.9266,[127882790]=34.6164,[127882800]=70.6341,[127882812]=3.32055,[127882830]=25.1673,[127883136]=13.2233,[127909683]=37.2688,[127910784]=20.3027,[127910808]=10.3934,[127910859]=20.9709,[127938072]=6.11937,[127938486]=17.245,[127959936]=84.537,[127959938]=-8.2405,[127959960]=42.6943,[127959987]=40.6471,[127960320]=58.1413,[127960344]=45.3538,[127960767]=19.062,[127960791]=34.4311,[127961092]=1.8356,[127961093]=6.70419,[127961472]=129.16,[127961547]=21.6401,[127964160]=136.268,[127964162]=33.5742,[127964163]=4.88082,[127964165]=66.5915,[127964166]=15.1514,[127964184]=25.8844,[127964186]=9.6634,[127964211]=99.4266,[127964217]=31.4919,[127964223]=8.67843,[127964235]=32.4623,[127964544]=26.2754,[127964546]=-49.8774,[127964547]=54.2418,[127964548]=42.1629,[127964549]=13.2728,[127964550]=76.2445,[127964568]=31.0706,[127964569]=23.6942,[127964595]=120.664,[127964599]=108.611,[127964600]=45.3,[127964601]=13.0025,[127964602]=7.93609,[127964603]=78.0788,[127964607]=64.0839,[127964618]=17.917,[127964619]=84.0105,[127964928]=119.975,[127964929]=58.0878,[127964931]=7.1078,[127964933]=25.2971,[127964952]=46.5995,[127964979]=27.6212,[127964985]=-14.3848,[127964986]=18.5699,[127965312]=88.9654,[127965314]=79.2906,[127965315]=36.4907,[127965316]=2.41624,[127965318]=17.7722,[127965323]=2.98203,[127965336]=-1.00393,[127965340]=97.5722,[127965360]=6.98561,[127965363]=108.733,[127965364]=14.6946,[127965366]=14.3612,[127965369]=-14.1125,[127965375]=-26.4437,[127965387]=-14.5712,[127965388]=21.8525,[127965393]=5.70556,[127965696]=54.9937,[127965697]=84.0235,[127965698]=32.635,[127965699]=7.10626,[127965700]=82.2105,[127965701]=25.0479,[127965702]=51.1294,[127965720]=76.7609,[127965722]=-1.77505,[127965723]=-0.76008,[127965724]=22.662,[127965725]=113.951,[127965747]=72.728,[127965750]=8.96816,[127965751]=53.1452,[127965752]=186.987,[127965753]=68.489,[127965755]=9.90765,[127965759]=2.67721,[127965771]=80.5704,[127965777]=15.5277,[127965784]=2.02685,[127966080]=19.8601,[127966083]=14.1065,[127966084]=27.0009,[127966085]=94.4105,[127966104]=12.523,[127966131]=12.3445,[127966137]=10.2391,[127966464]=37.3804,[127987590]=17.017,[127988364]=12.2953,[127991808]=-19.378,[127991809]=14.5035,[127991814]=13.3339,[127991832]=18.6536,[127991856]=15.1515,[127992192]=14.269,[127992198]=88.5903,[127992199]=59.753,[127992200]=15.3437,[127992201]=28.6838,[127992240]=11.0557,[127992251]=19.2541,[127992583]=94.3091,[127992604]=18.7745,[127992606]=72.5047,[127992624]=10.5056,[127992630]=72.3431,[127992960]=-7.12766,[127992968]=4.27698,[127992990]=9.79348,[127993008]=17.7572,[127993345]=35.025,[127993350]=132.261,[127993351]=15.8359,[127993355]=22.9895,[127993368]=10.4409,[127993392]=45.6116,[127993398]=16.1606,[127993404]=26.9015,[127993734]=94.0285,[127993754]=5.51879,[127993758]=78.2794,[127993776]=6.69428,[127993782]=73.8374,[127993786]=10.6313,[127994112]=20.477,[127994136]=15.6198,[128020281]=96.1647,[128020298]=54.3157,[128021433]=2.1326,[128047878]=24.7936,[128049030]=75.0413,[128074752]=7.1631,[128075136]=9.41091,[128075160]=1.78182,[128075186]=13.1817,[128075187]=42.1193,[128075520]=-5.34091,[128075571]=7.39754,[128075904]=21.7539,[128075955]=35.2274,[128075979]=16.2249,[128076288]=21.7949,[128076290]=10.0857,[128076291]=5.5162,[128076293]=6.06783,[128076312]=-27.7475,[128076336]=29.6576,[128076339]=-19.9194,[128076363]=4.92826,[128076672]=-10.206,[128076673]=33.4691,[128076676]=1.39405,[128076688]=7.18528,[128076724]=6.69071,[128076747]=1.12193,[128103984]=13.0854,[128104012]=25.8649,[128104334]=1.45137,[128131251]=8.13222,[128131634]=9.16631,[128132017]=-0.778792,[128185347]=17.6984,[128185356]=5.44501,[128185728]=-7.07922,[128186115]=41.5306,[128186116]=36.5469,[128186496]=60.573,[128186520]=3.16482,[128186553]=-0.573738,[128186880]=39.9299,[128186883]=-12.0543,[128186884]=4.61249,[128186904]=3.95928,[128186908]=7.39856,[128186955]=-0.407628,[128186956]=-21.1942,[128187269]=14.7595,[128187327]=9.32573,[128210357]=12.8157,[128213040]=0.303381,[128213376]=9.38294,[128213425]=-9.396,[128213808]=27.609,[128214150]=1.19316,[128214151]=1.69563,[128214534]=-0.487089,[128214539]=-0.444944,[128293248]=10.1203,[128293251]=13.2814,[128295936]=35.6058,[128295938]=53.8352,[128296011]=44.4667,[128296320]=5.17124,[128296370]=-13.7832,[128297088]=4.17763,[128297089]=16.3465,[128297091]=4.41209,[128297092]=13.6769,[128297096]=6.17943,[128297114]=-8.84544,[128297139]=7.08807,[128297141]=-11.6961,[128297145]=-4.61593,[128297472]=-10.3762,[128297473]=38.9524,[128297523]=11.6508,[128297526]=3.65656,[128297529]=-0.389594,[128297856]=-10.0155,[128297857]=69.2826,[128297861]=-0.406831,[128297905]=-1.39787,[128297913]=-0.35533,[128323608]=49.534,[128323612]=4.11185,[128323633]=38.7577,[128323968]=74.2954,[128323971]=15.2227,[128324016]=46.9094,[128324352]=5.4196,[128324742]=2.33969,[128325120]=24.5312,[128325122]=62.8387,[128325144]=-48.5244,[128325145]=-2.29842,[128325146]=2.44637,[128325168]=27.9625,[128325192]=3.64807,[128325504]=38.2831,[128325528]=15.2842,[128325576]=47.5504,[128406528]=51.4641,[128406540]=-4.4162,[128406541]=4.92742,[128406585]=-32.8556,[128406912]=56.0068,[128406963]=-10.273,[128406987]=54.5682,[128407296]=7.80511,[128407320]=32.8978,[128407347]=6.78883,[128407683]=20.9837,[128408064]=45.0489,[128408065]=17.2899,[128408068]=8.25545,[128408069]=42.5602,[128408088]=4.85387,[128408115]=24.8811,[128408139]=35.6274,[128408449]=37.3837,[128408452]=5.18151,[128408499]=18.3484,[128430768]=5.9097,[128431104]=13.3991,[128434560]=1.99047,[128434572]=54.5966,[128434573]=13.8613,[128434574]=8.21581,[128434575]=14.9482,[128434576]=11.8169,[128434596]=35.0555,[128434610]=19.6987,[128434620]=54.2062,[128434622]=18.1536,[128434625]=14.0639,[128434992]=44.0651,[128435006]=15.0851,[128435328]=1.15358,[128435340]=15.5083,[128435345]=-4.60373,[128435712]=25.8838,[128435748]=19.8173,[128435763]=20.3371,[128435764]=6.60181,[128436100]=2.35289,[128436108]=16.5934,[128461824]=-2.51291,[128462208]=8.267,[128462592]=21.5717,[128463435]=-0.429248,[128463744]=28.8987,[128512518]=8.92935,[128512569]=11.5543,[128512953]=5.89485,[128513664]=3.23326,[128513715]=51.4795,[128517120]=50.9201,[128517121]=34.8349,[128517123]=17.5135,[128517171]=10.9771,[128517177]=17.9697,[128517183]=-12.32,[128517201]=3.74806,[128517504]=-7.49964,[128517506]=23.6884,[128517508]=46.344,[128517510]=-10.1502,[128517528]=48.335,[128517555]=12.5921,[128517558]=1.03985,[128517561]=-24.7316,[128517578]=20.7961,[128517579]=1.57325,[128517888]=39.0546,[128517889]=47.0028,[128517890]=11.7398,[128517891]=6.05666,[128517892]=40.1877,[128517893]=17.6913,[128517912]=16.2679,[128517945]=35.925,[128517963]=58.1485,[128518272]=43.2208,[128518274]=2.80948,[128518275]=33.8522,[128518276]=14.0367,[128518296]=10.6066,[128518328]=36.1532,[128518335]=12.1038,[128518347]=9.05484,[128518656]=37.6371,[128518657]=32.3328,[128518658]=-1.7087,[128518661]=3.65494,[128518680]=-41.3327,[128518681]=-2.0954,[128518707]=6.43836,[128518711]=-46.3389,[128518713]=-1.54571,[128518730]=8.76068,[128518731]=29.4494,[128518737]=13.1499,[128519040]=78.4625,[128519041]=19.8828,[128519042]=18.3275,[128519043]=36.3655,[128519045]=13.0498,[128519064]=4.95522,[128519115]=6.55872,[128540544]=-0.952307,[128542083]=10.2098,[128544768]=36.5165,[128544816]=35.6961,[128544820]=4.72804,[128545152]=91.5498,[128545158]=65.3657,[128545163]=16.7284,[128545164]=45.0723,[128545165]=8.01132,[128545167]=12.1885,[128545168]=4.36772,[128545169]=18.9125,[128545200]=11.3687,[128545201]=-18.4085,[128545202]=6.10292,[128545212]=9.54803,[128545536]=34.8215,[128545542]=10.6566,[128545586]=3.14517,[128545590]=13.9569,[128545920]=1.03908,[128546304]=34.621,[128546310]=22.1476,[128546312]=10.5096,[128546334]=18.5696,[128546353]=22.0181,[128546356]=28.3197,[128546358]=43.074,[128546363]=12.0223,[128546383]=57.4924,[128546700]=3.27337,[128546718]=75.8922,[128546736]=6.58476,[128546740]=-4.33232,[128546743]=78.6792,[128546769]=41.9025,[128546772]=4.32164,[128568657]=7.75314,[128572800]=-14.6605,[128573184]=-0.67762,[128573241]=22.9342,[128573243]=-4.54183,[128573266]=6.59778,[128574336]=3.56118,[128596302]=24.6437,[128601988]=79.113,[128624261]=2.44098,[128627712]=35.877,[128627713]=12.2947,[128627714]=-0.702297,[128627715]=-6.49658,[128627717]=16.9643,[128627718]=-40.2837,[128627719]=8.2421,[128627763]=32.597,[128627766]=-9.34296,[128627767]=-26.5696,[128627768]=-24.5422,[128627769]=-55.8526,[128627792]=45.387,[128628096]=30.9531,[128628099]=84.9526,[128628102]=-44.4215,[128628106]=-7.97662,[128628147]=30.5127,[128628153]=51.081,[128628176]=19.8069,[128628480]=78.374,[128628485]=14.6752,[128628534]=-7.64512,[128628537]=-17.1481,[128628864]=46.0232,[128628865]=-2.70139,[128628867]=6.12266,[128628870]=-26.5614,[128628874]=4.30066,[128628888]=48.3384,[128628890]=14.481,[128628912]=-2.72972,[128628915]=-38.228,[128628918]=-25.3072,[128628921]=28.3722,[128628940]=2.06709,[128629248]=56.7225,[128629249]=-2.08696,[128629250]=11.1628,[128629251]=23.7856,[128629252]=18.0925,[128629257]=3.0046,[128629302]=-8.70073,[128629303]=4.82549,[128629305]=-7.32273,[128629632]=19.7523,[128629635]=-3.21427,[128629686]=7.70828,[128629689]=21.3148,[128629696]=4.92772,[128651526]=12.9747,[128651550]=19.1548,[128651568]=31.6661,[128651574]=23.2216,[128652297]=3.71949,[128655360]=1.84923,[128655408]=4.17112,[128655750]=-24.8061,[128655792]=-24.3997,[128655804]=12.3961,[128656134]=4.94396,[128656158]=11.387,[128656176]=3.08939,[128656187]=8.67241,[128656512]=-4.45303,[128656542]=5.66676,[128656560]=13.1944,[128656896]=2.90196,[128656945]=-5.73501,[128656950]=52.7661,[128657286]=8.91733,[128657334]=48.7811,[128735667]=9.76467,[128738354]=22.4875,[128738688]=17.3547,[128738693]=16.9338,[128739123]=7.14115,[128739456]=-4.58346,[128739457]=5.88654,[128739532]=7.95486,[128739842]=15.1258,[128739868]=1.507,[128739891]=8.8739,[128740224]=-35.6655,[128740225]=6.92856,[128740227]=-3.72285,[128740248]=2.70982,[128740275]=-26.3876,[128767500]=12.0699,[128767505]=1.0794,[128767572]=15.5869,[128767932]=20.0931,[128849280]=13.766,[128850048]=13.9481,[128850052]=13.6369,[128850444]=0.980972,[128850816]=26.5236,[128959872]=-4.03662,[128960640]=-12.5336,[128960715]=-14.8453,[128987520]=21.6443,[128988676]=7.83861,[128988696]=2.75838,[128988750]=-0.413321,[129070080]=43.2434,[129070464]=30.7187,[129070467]=55.3287,[129070515]=-4.35521,[129070848]=-12.4072,[129070850]=11.5854,[129070905]=-35.5169,[129070923]=13.4052,[129071232]=-12.8769,[129071233]=2.06197,[129071616]=-3.64944,[129071617]=-17.0016,[129071624]=-13.1375,[129072000]=-5.4979,[129072003]=1.58378,[129072006]=-7.82504,[129093515]=-0.587322,[129094325]=7.7724,[129095075]=2.11984,[129097734]=1.18059,[129097740]=19.13,[129098124]=2.80152,[129098502]=-4.10948,[129180672]=15.4701,[129180673]=-13.2812,[129180674]=24.8389,[129180677]=6.32049,[129180678]=-6.81913,[129180753]=16.3799,[129181056]=1.47998,[129181057]=-24.6329,[129181058]=27.5587,[129181110]=-10.592,[129181137]=10.6509,[129181440]=-5.76551,[129181825]=-0.599574,[129181829]=-4.21663,[129181848]=-3.11894,[129181878]=-4.64818,[129181881]=-7.83621,[129181905]=-5.9005,[129182208]=18.1231,[129182211]=4.70551,[129182212]=3.41021,[129182214]=-10.39,[129182238]=9.52327,[129182265]=3.65907,[129182283]=0.683904,[129182288]=1.08065,[129182289]=-0.538447,[129182592]=26.9941,[129182596]=11.3792,[129182673]=-26.1311,[129204102]=-0.743782,[129204510]=-0.469927,[129205257]=1.59037,[129205663]=2.81275,[129208326]=-9.45959,[129208704]=1.58496,[129208716]=2.05812,[129208758]=13.7631,[129209142]=38.1162,[129209147]=-15.0068,[129209479]=5.2335,[129209860]=-7.60447,[129209862]=1.76912,[129209904]=5.29614,[129209910]=6.78568,[129209913]=10.3075,[129210250]=-0.559382,[129264390]=23.1886,[129291264]=26.9174,[129291270]=25.0705,[129291288]=21.6481,[129291294]=-33.3548,[129291318]=-8.61947,[129291321]=-20.4913,[129291339]=6.05632,[129291345]=29.658,[129291648]=17.5732,[129291654]=-26.7693,[129291655]=-36.0844,[129291706]=-5.14576,[129291729]=-7.93114,[129292089]=-4.59636,[129292091]=-24.9072,[129292416]=12.669,[129292421]=-5.90889,[129292446]=-33.6227,[129292473]=3.97015,[129292800]=15.0792,[129292806]=-9.88653,[129292807]=-7.37673,[129292809]=-13.8283,[129292830]=-19.7269,[129292854]=7.79139,[129292857]=-7.44728,[129292881]=9.7377,[129293238]=-10.4049,[129293241]=-5.58082,[129318966]=-13.997,[129319302]=-3.20379,[129319350]=18.2198,[129319374]=-11.1833,[129319686]=-47.1755,[129319710]=14.2816,[129320118]=-2.05618,[129320838]=13.3279,[129320886]=18.4433,[129393792]=9.99672,[129393794]=-3.57611,[129394176]=51.5146,[129394180]=58.8809,[129394181]=75.6283,[129395328]=31.3022,[129395333]=19.1139,[129397248]=11.7471,[129397632]=23.8819,[129397633]=79.0063,[129397635]=14.3858,[129398400]=47.2193,[129398784]=101.557,[129398786]=39.2936,[129398787]=19.7872,[129398788]=38.8796,[129398789]=37.6376,[129398835]=20.0581,[129398859]=8.23904,[129399168]=20.8454,[129401856]=3.41365,[129403012]=4.91953,[129403392]=151.718,[129403394]=63.5844,[129403396]=13.5415,[129403776]=21.5465,[129406488]=-27.1875,[129406848]=-95.7701,[129406853]=-83.2844,[129406872]=-23.9129,[129406899]=-20.5196,[129407232]=-97.4942,[129407616]=-98.1874,[129407618]=2.86888,[129407640]=6.38876,[129407664]=-70.1661,[129407666]=-49.9342,[129407667]=-3.14012,[129407691]=8.04272,[129408000]=-80.0928,[129408002]=-45.2139,[129408003]=-2.93646,[129408004]=-82.926,[129408005]=-175.044,[129408024]=10.6604,[129408027]=9.04683,[129408050]=-13.5481,[129408051]=-60.9001,[129408053]=3.0762,[129408074]=-181.165,[129408075]=-64.0272,[129408076]=4.1609,[129408384]=-10.6104,[129408386]=15.5677,[129408388]=-17.9086,[129408408]=-28.3866,[129409536]=4.18556,[129409539]=5.23108,[129411072]=24.1967,[129411096]=24.1729,[129411099]=5.69732,[129411147]=17.3214,[129411456]=58.2537,[129411480]=-10.5788,[129411504]=-46.4165,[129411507]=-6.09044,[129411531]=17.0572,[129411532]=-1.67751,[129411840]=38.706,[129411845]=10.7555,[129411915]=10.258,[129412224]=-16.1108,[129412225]=5.48011,[129412227]=21.1878,[129412229]=-20.4498,[129412248]=-54.5486,[129412249]=-3.66809,[129412272]=-6.33948,[129412275]=2.25943,[129412277]=-0.412029,[129412298]=-5.51135,[129412299]=-28.171,[129412300]=6.91428,[129412608]=-28.6407,[129412609]=-57.9123,[129412610]=-4.91573,[129412611]=-23.0365,[129412612]=6.30008,[129412613]=-9.12998,[129412632]=-42.6143,[129412633]=1.92505,[129412635]=-37.9992,[129412656]=-46.1676,[129412657]=9.45212,[129412658]=-88.6284,[129412659]=-43.2844,[129412682]=-99.985,[129412683]=14.4575,[129412684]=-23.6737,[129412992]=71.6139,[129412993]=11.293,[129412994]=15.2887,[129412995]=21.5898,[129412996]=14.7848,[129412997]=15.2307,[129413016]=13.6551,[129413043]=-7.53599,[129413068]=6.47445,[129413760]=-8.66536,[129413765]=0.147383,[129414144]=6.01488,[129415680]=6.55368,[129415681]=1.63545,[129415731]=21.2295,[129415755]=-4.91222,[129416064]=-17.8766,[129416065]=-27.1472,[129416066]=-5.90374,[129416067]=-13.9536,[129416068]=24.9159,[129416088]=10.2017,[129416089]=0.137259,[129416114]=-4.45371,[129416115]=18.7094,[129416138]=4.47804,[129416139]=-8.22127,[129416140]=-3.35991,[129416448]=34.5866,[129416499]=13.1843,[129416523]=4.15316,[129416832]=-2.88209,[129416834]=6.48539,[129416836]=4.97026,[129416837]=19.9832,[129416856]=-56.3298,[129416857]=-36.8273,[129416858]=-9.40908,[129416880]=3.73807,[129416882]=3.38728,[129416883]=-16.12,[129416907]=-6.31219,[129416908]=7.41569,[129417216]=-5.91915,[129417217]=-9.2141,[129417218]=0.2993,[129417219]=7.43394,[129417220]=-1.30523,[129417221]=-18.3409,[129417240]=-8.73168,[129417241]=-42.1746,[129417242]=2.61091,[129417243]=-2.6474,[129417264]=-9.10386,[129417265]=-16.6816,[129417266]=14.4928,[129417267]=-55.3387,[129417269]=3.17827,[129417290]=-43.5486,[129417291]=1.45113,[129417292]=7.12361,[129417600]=48.9255,[129417601]=6.45428,[129417604]=20.2562,[129417650]=-8.17316,[129417675]=3.77416,[129418752]=1.67002,[129434496]=-93.921,[129435648]=-5.85002,[129435649]=-241.185,[129435650]=-8.12757,[129435672]=-7.65545,[129435673]=-8.58541,[129435674]=-5.78473,[129435696]=-180.801,[129435700]=14.0792,[129436032]=-138.973,[129438720]=15.8713,[129438722]=-4.92263,[129439104]=25.2771,[129439128]=-59.6687,[129439129]=13.3594,[129439152]=-26.6461,[129439512]=5.33286,[129439872]=-62.2175,[129439873]=-1.05199,[129439874]=-1.36516,[129439896]=-0.818576,[129439921]=1.43626,[129440256]=-76.5284,[129440257]=41.6241,[129440259]=-39.3385,[129440261]=-33.6314,[129440280]=-8.07387,[129440285]=-25.4837,[129440304]=-9.62234,[129440305]=0.890501,[129440307]=-4.52402,[129440309]=-37.5761,[129440330]=-17.2429,[129440331]=-49.9899,[129440332]=2.5058,[129440640]=0.739184,[129440641]=16.3798,[129441410]=-5.51868,[129443712]=17.5795,[129443715]=4.38446,[129443784]=16.6094,[129444480]=24.6487,[129444528]=-38.7061,[129444864]=-0.864179,[129444868]=-16.2328,[129444912]=30.7126,[129444937]=-38.9704,[129444940]=1.50199,[129445248]=16.2911,[129445249]=12.5868,[129445296]=21.597,[129446400]=-1.28971,[129454464]=79.4454,[129457925]=0.22687,[129461763]=-14.7499,[129462912]=-45.715,[129462987]=4.24757,[129463296]=32.3725,[129463320]=-3.666,[129463348]=-5.26985,[129463371]=-13.5489,[129463680]=-20.9114,[129463682]=-55.3981,[129463683]=6.79602,[129463707]=5.64006,[129463731]=17.798,[129463754]=-47.5719,[129463755]=-16.2636,[129466371]=2.99643,[129466752]=37.4023,[129467930]=31.6631,[129468288]=9.7685,[129468289]=6.89008,[129468292]=5.18236,[129468293]=-8.18287,[129468363]=8.93114,[129468364]=4.35946,[129469056]=5.26281,[129471744]=5.91168,[129471747]=3.86991,[129472563]=6.15842,[129472896]=-2.80532,[129472897]=10.0588,[129474123]=-0.996938,[129491328]=12.3057,[129495936]=8.00709,[129504384]=27.3974,[129504386]=13.6124,[129504388]=9.00155,[129504435]=21.3726,[129504768]=115.645,[129504772]=37.6424,[129504773]=8.99859,[129504843]=100.998,[129505152]=50.409,[129505154]=8.24309,[129505920]=20.532,[129507840]=22.1616,[129507842]=35.3885,[129507843]=17.6708,[129508224]=65.6726,[129508225]=6.86893,[129508229]=6.2876,[129508248]=16.815,[129508992]=122.439,[129508993]=70.1114,[129509016]=48.7259,[129509067]=82.5599,[129509376]=132.948,[129509377]=33.0132,[129509378]=31.208,[129509379]=7.62788,[129509380]=91.5746,[129509400]=45.8854,[129509424]=46.8553,[129509427]=97.054,[129509428]=101.648,[129509451]=44.6784,[129509760]=51.9992,[129512836]=0.335171,[129513600]=88.3249,[129513603]=6.15085,[129513605]=44.8898,[129513984]=139.841,[129513987]=9.23752,[129514010]=22.7932,[129514035]=24.2027,[129514059]=60.7082,[129514752]=5.48142,[129514754]=5.90143,[129515136]=3.74762,[129515141]=4.9424,[129515187]=6.50566,[129517440]=85.1962,[129517445]=-32.2257,[129518208]=32.1316,[129518210]=-41.9627,[129518211]=6.31829,[129518232]=6.52795,[129518259]=-65.0409,[129518284]=-53.9114,[129518592]=-74.4468,[129518594]=-1.00933,[129518595]=-121.253,[129518596]=-139.269,[129518597]=-133.025,[129518616]=-8.48279,[129518620]=-481.133,[129518640]=6.72471,[129518643]=-35.173,[129518644]=-101.702,[129518667]=35.9165,[129518976]=-39.6409,[129519051]=0.708648,[129520128]=6.23611,[129520133]=5.13746,[129520152]=5.5159,[129521664]=35.2209,[129521715]=4.68764,[129522048]=68.3689,[129522051]=7.49993,[129522053]=35.1854,[129522072]=92.2438,[129522096]=12.3592,[129522099]=30.8335,[129522123]=44.7105,[129522432]=5.44381,[129522816]=-57.6868,[129522817]=0.571151,[129522819]=23.2942,[129522820]=-41.5821,[129522821]=-45.9757,[129522840]=13.914,[129522844]=-78.9628,[129522864]=2.20658,[129522869]=-10.9094,[129523200]=54.0677,[129523201]=37.3917,[129523202]=80.5955,[129523203]=20.8984,[129523204]=8.12193,[129523205]=33.8708,[129523224]=19.2899,[129523225]=80.116,[129523227]=5.01178,[129523228]=9.58244,[129523248]=22.5112,[129523249]=27.8257,[129523251]=17.6776,[129523252]=-0.982124,[129523253]=7.02088,[129523274]=4.66229,[129523275]=2.0408,[129523276]=11.0026,[129523584]=102.07,[129523588]=11.8904,[129523589]=4.6082,[129523632]=40.5049,[129523635]=-19.0479,[129523659]=11.8857,[129523969]=5.23118,[129524019]=5.79275,[129524352]=16.4739,[129524355]=-26.8425,[129524376]=-16.3859,[129524377]=6.92555,[129524381]=3.63183,[129524400]=-12.1252,[129524426]=4.72826,[129526272]=21.506,[129526273]=-10.0068,[129526276]=-6.65334,[129526296]=-1.59343,[129526298]=-4.01683,[129526320]=1.2804,[129526321]=4.14383,[129526323]=-9.30569,[129526347]=-5.59526,[129526656]=24.2992,[129526657]=9.30063,[129526658]=30.8003,[129526659]=-7.14212,[129526660]=8.23734,[129526680]=24.9088,[129526685]=0.604795,[129526705]=8.47715,[129526707]=9.53776,[129526731]=4.69608,[129526732]=-8.35386,[129527041]=6.52634,[129527044]=35.0208,[129527045]=8.39634,[129527424]=-13.0525,[129527425]=-20.7961,[129527426]=4.44799,[129527427]=10.0889,[129527428]=10.121,[129527429]=27.7524,[129527448]=-16.0331,[129527449]=28.7399,[129527452]=-2.55797,[129527473]=-2.84117,[129527475]=-4.6084,[129527498]=-26.0773,[129527499]=-15.2611,[129527500]=-7.66783,[129527808]=43.5765,[129527809]=-5.12931,[129527810]=52.4199,[129527811]=18.3876,[129527812]=14.6457,[129527813]=41.1225,[129527832]=36.3917,[129527835]=5.48408,[129527856]=14.3322,[129527858]=38.1844,[129527859]=-14.2445,[129527861]=4.73577,[129527882]=4.38404,[129527883]=5.43114,[129527884]=8.75023,[129528192]=53.2244,[129528194]=11.825,[129528195]=7.21897,[129528196]=9.27468,[129528197]=6.74889,[129528241]=4.08564,[129528243]=-1.06645,[129528266]=-18.7646,[129528267]=10.3232,[129528576]=-8.60645,[129528581]=7.0702,[129528600]=5.54592,[129528627]=-15.4023,[129528651]=6.93371,[129529011]=-2.06154,[129529035]=1.05258,[129545904]=12.9405,[129546240]=-230.413,[129546243]=10.3957,[129546244]=-9.82197,[129546245]=-6.1275,[129546288]=7.96215,[129546626]=35.637,[129547392]=9.04868,[129549696]=-13.9387,[129549744]=22.3469,[129549749]=21.5086,[129549768]=19.2539,[129550080]=5.49547,[129550464]=-25.9711,[129550491]=-2.08589,[129550512]=27.2494,[129550516]=-16.2193,[129550848]=27.0067,[129550853]=21.9243,[129550872]=25.8615,[129550896]=37.2636,[129550923]=7.10149,[129551233]=11.8903,[129552002]=7.90893,[129553920]=-5.18175,[129554304]=12.2808,[129554305]=7.54329,[129554307]=5.95221,[129554352]=14.3445,[129554688]=5.77564,[129555076]=10.0388,[129555096]=10.9662,[129555144]=-12.446,[129555456]=2.12457,[129555457]=6.01241,[129555460]=3.5847,[129555461]=30.4345,[129555480]=10.4515,[129555508]=2.72832,[129555840]=4.04819,[129560450]=10.732,[129565056]=6.67473,[129565131]=55.3504,[129569664]=21.1675,[129582336]=3.67929,[129582387]=5.48537,[129583490]=20.5432,[129583491]=2.41003,[129583492]=8.459,[129583493]=5.14472,[129583513]=2.84491,[129583539]=8.36612,[129583563]=1.56218,[129614976]=34.4473,[129614978]=15.4397,[129614980]=22.325,[129615362]=13.8392,[129615363]=35.4527,[129615364]=19.5318,[129615365]=4.91966,[129615744]=-1.96813,[129615746]=6.68563,[129616128]=-7.20759,[129616130]=-7.53058,[129616133]=-4.45023,[129618432]=20.8839,[129618436]=16.2256,[129618816]=77.4195,[129618819]=43.762,[129618820]=13.1944,[129619200]=13.3664,[129619584]=119.224,[129619587]=70.7162,[129619588]=39.8883,[129619589]=27.6791,[129619968]=119.677,[129619969]=42.4808,[129619970]=66.3858,[129619971]=71.8446,[129619972]=45.6185,[129619973]=28.1487,[129620352]=43.1821,[129620353]=47.0102,[129620355]=62.7273,[129620357]=37.6478,[129623044]=0.0325126,[129623424]=-0.0325696,[129623425]=25.8073,[129623427]=-0.00442425,[129624192]=102.117,[129624194]=8.19132,[129624196]=24.7484,[129624576]=172.928,[129624577]=64.2312,[129624578]=15.8353,[129624579]=18.1712,[129624581]=36.0862,[129624960]=87.3788,[129625344]=7.21079,[129628032]=78.6195,[129628800]=-55.087,[129628802]=50.3125,[129628851]=-18.2716,[129629184]=43.9408,[129629188]=-205.868,[129629189]=-196.275,[129629208]=11.4393,[129632256]=46.4259,[129632640]=-8.20204,[129632641]=101.578,[129632642]=-6.78421,[129633409]=-8.09802,[129633410]=4.24409,[129633412]=15.4529,[129633432]=-16.4356,[129633433]=-27.0132,[129633437]=-6.03205,[129633456]=-1.11866,[129633459]=-21.7444,[129633792]=57.7277,[129633793]=21.9433,[129633794]=36.0127,[129633795]=-34.5846,[129633796]=-6.87739,[129633797]=2.25004,[129633816]=-3.70712,[129633820]=8.22275,[129634176]=34.8199,[129634177]=8.68523,[129634178]=12.3061,[129634560]=4.74827,[129634565]=6.11817,[129634584]=4.98245,[129634944]=16.4242,[129634968]=-6.5789,[129634995]=-0.0151374,[129636864]=-12.1328,[129636865]=14.7099,[129636888]=15.5451,[129637248]=48.9004,[129637250]=-23.651,[129637251]=10.932,[129637253]=13.1034,[129638016]=6.2777,[129638017]=-22.8818,[129638019]=-12.5662,[129638020]=4.93787,[129638021]=-9.81902,[129638040]=2.09702,[129638067]=-23.6623,[129638090]=-13.2026,[129638400]=50.505,[129638401]=24.1957,[129638402]=-4.81513,[129638403]=26.251,[129638404]=14.1169,[129638405]=31.1229,[129638424]=2.45512,[129638427]=-24.0259,[129638448]=7.26555,[129638451]=-3.29177,[129638475]=13.7359,[129638784]=26.7852,[129638785]=-16.0626,[129638789]=4.71842,[129638808]=2.52747,[129639168]=-9.24583,[129639170]=7.75904,[129639576]=4.41115,[129659905]=16.4391,[129661445]=3.3977,[129661464]=-18.7174,[129664512]=-22.4564,[129665664]=12.9642,[129665736]=-0.366839,[129666072]=13.9715,[129692928]=9.57582,[129694080]=11.2468,[129694085]=16.1166,[129724416]=76.429,[129725955]=80.4009,[129726336]=33.7009,[129729408]=34.8096,[129729792]=16.8376,[129729796]=8.57519,[129730176]=79.8194,[129730178]=20.9936,[129730179]=22.4425,[129730180]=36.5441,[129730560]=49.6364,[129730561]=84.3766,[129730564]=31.8512,[129730565]=153.279,[129730635]=13.1289,[129730945]=46.855,[129731328]=6.73288,[129733632]=52.7099,[129733656]=35.8576,[129734017]=0.144102,[129734784]=15.1147,[129735168]=161.376,[129735169]=48.409,[129735171]=30.675,[129735172]=25.48,[129735552]=11.7041,[129738240]=-176.557,[129738624]=31.9205,[129738675]=-53.0859,[129738699]=-132.553,[129739008]=-99.5364,[129739011]=-31.7645,[129739083]=-39.9516,[129739392]=-12.8945,[129739394]=-39.7434,[129739395]=-4.09423,[129739396]=10.9515,[129739397]=-122.855,[129739443]=50.2133,[129739466]=0.320836,[129739467]=-81.7288,[129739776]=12.1032,[129739778]=-112.512,[129739779]=-47.6746,[129739780]=-30.0672,[129739781]=-3.95079,[129739800]=-50.6126,[129739802]=-29.8374,[129739803]=-15.338,[129739824]=-39.0264,[129739827]=-47.0562,[129739828]=-0.378925,[129739850]=15.7119,[129739851]=-91.169,[129740160]=-39.3665,[129740162]=-2.98878,[129740163]=5.00263,[129740165]=-11.1766,[129740184]=-25.616,[129740211]=0.615395,[129740235]=-53.0927,[129741363]=3.183,[129742848]=-42.9045,[129742849]=-5.10936,[129742899]=8.23764,[129743232]=46.2558,[129743234]=8.65126,[129743237]=-40.7533,[129743256]=-44.5145,[129743281]=12.1616,[129743285]=-54.5618,[129743307]=-5.13676,[129743616]=1.36322,[129743617]=23.2779,[129743667]=13.8056,[129744000]=-7.86836,[129744001]=20.8618,[129744002]=4.66034,[129744005]=12.0162,[129744024]=-17.5631,[129744025]=10.7505,[129744050]=5.94009,[129744052]=-12.2869,[129744075]=31.0313,[129744384]=0.0600359,[129744385]=-8.28899,[129744386]=-19.626,[129744387]=-17.8772,[129744388]=6.91108,[129744389]=-4.39356,[129744408]=-13.6336,[129744409]=79.7744,[129744412]=-3.9693,[129744432]=-45.7976,[129744433]=-75.7922,[129744434]=-12.1633,[129744435]=-30.7069,[129744436]=11.5178,[129744458]=-35.3359,[129744459]=-68.7998,[129744460]=12.5444,[129744768]=52.2549,[129744771]=-8.97085,[129744772]=-6.92092,[129744773]=20.3165,[129744792]=0.10194,[129744818]=23.8479,[129744843]=-50.9924,[129745152]=-7.27103,[129745536]=-17.4793,[129745540]=2.25846,[129747456]=-12.2258,[129747460]=12.2624,[129747507]=-16.0848,[129747840]=-2.06425,[129747841]=-57.1878,[129747842]=4.80337,[129747845]=18.9851,[129747864]=-8.7624,[129747891]=-15.0372,[129747914]=-10.5146,[129747915]=-17.5962,[129747916]=-38.6156,[129748224]=24.1821,[129748608]=-21.5085,[129748609]=-10.2319,[129748610]=-0.776368,[129748612]=-14.7806,[129748613]=2.69123,[129748632]=-21.3497,[129748633]=2.70847,[129748659]=14.402,[129748682]=-0.168393,[129748683]=-27.1131,[129748992]=-4.99926,[129748993]=18.8964,[129748994]=-23.0946,[129748995]=-0.589119,[129748996]=-7.49966,[129748997]=2.33554,[129749016]=12.956,[129749017]=0.678377,[129749021]=1.53036,[129749040]=1.26506,[129749042]=3.11488,[129749043]=-3.92329,[129749045]=15.1924,[129749066]=-22.3642,[129749067]=-11.8473,[129749068]=13.6712,[129749376]=27.2215,[129749377]=-1.65031,[129749378]=12.6269,[129749379]=5.57196,[129749381]=-23.4822,[129749427]=3.30372,[129749451]=1.92113,[129749764]=1.49139,[129750144]=2.79952,[129750145]=3.55719,[129750146]=0.526398,[129750195]=0.217624,[129750531]=2.36189,[129766320]=-125.015,[129766344]=-6.01803,[129767040]=42.1007,[129767065]=12.5978,[129767088]=37.5563,[129767424]=22.8491,[129767426]=3.50311,[129767448]=0.440828,[129767450]=-26.944,[129767453]=-0.313564,[129767472]=44.1232,[129767473]=-7.39971,[129767880]=20.7625,[129770496]=22.7052,[129770880]=-24.6537,[129770881]=6.60941,[129770904]=3.08862,[129771648]=-95.8017,[129771649]=13.8741,[129771672]=-51.121,[129771676]=11.6206,[129771696]=-1.98823,[129771697]=2.16044,[129772032]=42.1365,[129772035]=-14.7915,[129772036]=15.3931,[129772056]=-5.70224,[129772057]=-4.49973,[129772058]=-107.547,[129772059]=-1.26176,[129772080]=15.656,[129772104]=17.4305,[129772416]=41.875,[129772421]=7.20762,[129772488]=-42.479,[129775920]=-0.689158,[129776256]=-12.0646,[129776304]=-3.75229,[129776640]=-55.1879,[129776641]=45.5577,[129776664]=28.0679,[129776667]=-2.84466,[129776688]=17.1252,[129776712]=5.87778,[129777096]=3.41352,[129777792]=-1.6799,[129779712]=55.2111,[129798912]=18.2619,[129799680]=18.2914,[129799731]=-8.84669,[129800064]=34.5188,[129800067]=8.60419,[129800117]=7.16223,[129800139]=29.0121,[129801216]=2.99401,[129803136]=-12.3003,[129803520]=12.3971,[129803595]=-0.59868,[129804672]=27.522,[129804676]=19.9587,[129804677]=3.31159,[129826224]=2.11946,[129826560]=14.4502,[129835008]=55.3547,[129835032]=60.7852,[129836160]=49.8383,[129836162]=21.2333,[129836210]=2.17574,[129836544]=98.8027,[129836547]=2.74174,[129836548]=22.9773,[129836549]=64.0646,[129836594]=8.00307,[129836595]=23.3234,[129836619]=18.1215,[129836928]=5.87692,[129839616]=5.03119,[129840000]=19.0693,[129840002]=11.8969,[129840051]=8.3296,[129840075]=2.93528,[129840408]=11.6632,[129840768]=133.938,[129840771]=37.3897,[129840773]=42.247,[129841152]=146.391,[129841153]=48.0001,[129841156]=29.1069,[129841157]=6.3702,[129841176]=120.001,[129841203]=129.197,[129841227]=75.9821,[129841536]=35.7871,[129841539]=7.64012,[129841920]=6.80743,[129842306]=21.6206,[129842307]=6.527,[129844224]=7.51214,[129844229]=4.38726,[129844608]=25.6578,[129845376]=29.4519,[129845760]=153.973,[129845761]=36.4208,[129845764]=17.4606,[129845765]=62.4233,[129845835]=40.0495,[129846144]=70.5749,[129848832]=78.6431,[129848856]=32.5449,[129849216]=-45.4477,[129849267]=-27.2697,[129849984]=15.0858,[129849987]=-3.32979,[129849989]=27.7216,[129850008]=-2.2048,[129850035]=9.97484,[129850368]=30.6965,[129850370]=26.8012,[129850373]=-37.747,[129850392]=-84.9447,[129850394]=3.35927,[129850396]=-64.6093,[129850416]=-2.61217,[129850419]=-24.3342,[129850442]=-20.9163,[129850443]=-72.525,[129850752]=0.742747,[129850803]=66.9705,[129853440]=8.07078,[129853491]=2.26083,[129853824]=64.7363,[129853848]=19.1325,[129853850]=-4.76938,[129853875]=43.228,[129853899]=6.79782,[129854208]=5.48189,[129854209]=7.21238,[129854212]=-22.2753,[129854213]=-16.793,[129854232]=8.45617,[129854593]=38.4501,[129854595]=9.52459,[129854616]=-12.9779,[129854640]=6.6956,[129854643]=-15.2323,[129854644]=6.86485,[129854666]=-6.73016,[129854667]=6.18675,[129854668]=4.89601,[129854976]=43.6233,[129854977]=10.7963,[129854978]=-26.5924,[129854979]=31.5998,[129854980]=-5.60033,[129854981]=54.4632,[129855000]=55.0801,[129855004]=-3.97176,[129855005]=32.3801,[129855024]=65.5926,[129855027]=-26.9623,[129855029]=32.2484,[129855050]=37.7149,[129855051]=1.57909,[129855052]=-9.85795,[129855360]=68.048,[129855363]=-1.65156,[129855364]=4.67863,[129855365]=8.52788,[129855384]=1.21606,[129855385]=18.6262,[129855411]=8.05166,[129855434]=10.6882,[129855435]=-25.4743,[129855744]=4.81185,[129856180]=-2.32601,[129856203]=14.3828,[129858048]=6.915,[129858072]=-3.32095,[129858098]=-2.64818,[129858099]=-17.2747,[129858123]=-45.3824,[129858432]=-15.98,[129858433]=5.66788,[129858435]=-26.1282,[129858437]=4.67137,[129858456]=19.9567,[129858480]=18.3002,[129858483]=-8.17643,[129858506]=7.19829,[129858507]=-5.88347,[129858816]=30.2157,[129858817]=5.82816,[129858818]=17.8401,[129858819]=3.67385,[129858844]=9.48113,[129858867]=4.78163,[129859200]=-32.9615,[129859201]=8.24467,[129859202]=3.36387,[129859203]=0.32357,[129859204]=-11.082,[129859224]=-24.0092,[129859225]=-0.124329,[129859226]=-37.6187,[129859227]=-7.78695,[129859248]=-3.59081,[129859249]=5.06187,[129859250]=-2.17887,[129859251]=-7.26544,[129859253]=-12.7507,[129859274]=-2.91895,[129859275]=-48.2848,[129859276]=1.37383,[129859584]=23.3361,[129859585]=2.00102,[129859586]=15.5895,[129859587]=15.4435,[129859589]=0.29237,[129859608]=43.9622,[129859612]=-1.37893,[129859632]=-8.06763,[129859633]=4.5513,[129859634]=64.0803,[129859635]=-5.31115,[129859637]=15.3812,[129859658]=11.1157,[129859659]=0.0157112,[129859660]=13.3162,[129859968]=44.8866,[129859973]=3.63954,[129859992]=-37.4177,[129859993]=-0.73183,[129860019]=-2.12787,[129860043]=24.5896,[129861120]=10.3757,[129861171]=3.88632,[129877680]=7.11973,[129878019]=8.87385,[129878020]=-45.6359,[129878021]=39.1504,[129879600]=3.18275,[129881088]=10.5998,[129881160]=17.8818,[129881520]=13.1394,[129882240]=-4.24072,[129882288]=-5.09732,[129882290]=4.27115,[129882624]=61.0762,[129882672]=37.5004,[129882696]=84.7449,[129883008]=19.5285,[129883032]=-2.7117,[129886080]=0.229225,[129886848]=-20.6698,[129886849]=-11.1948,[129886872]=-10.2714,[129886874]=-4.96196,[129886920]=-4.39007,[129887232]=-66.4687,[129887233]=42.0585,[129887256]=4.10267,[129887280]=38.8694,[129887304]=26.1749,[129887305]=19.8066,[129887309]=18.6356,[129888000]=0.985119,[129896834]=15.7986,[129897984]=8.57892,[129909579]=17.8832,[129910656]=9.83845,[129910704]=14.9675,[129914112]=14.6189,[129914163]=12.1088,[129914187]=10.8946,[129915264]=-1.71695,[129915267]=21.822,[129915315]=3.24495,[129915339]=8.35801,[129916416]=4.6932,[129945984]=111.509,[129946752]=71.485,[129946754]=49.5803,[129946757]=26.4733,[129947136]=47.5011,[129947138]=64.6744,[129947139]=0.634023,[129947140]=7.22157,[129947141]=3.981,[129947520]=47.1694,[129947523]=8.51393,[129947524]=6.55103,[129950208]=15.8114,[129950213]=12.054,[129950592]=77.2619,[129950976]=15.9382,[129950977]=9.64284,[129951360]=92.2552,[129951361]=25.1249,[129951362]=15.8254,[129951365]=11.6056,[129951384]=50.7036,[129951434]=12.0884,[129951435]=9.20989,[129951744]=105.275,[129951745]=45.7089,[129951746]=44.6336,[129951747]=63.304,[129951748]=62.1416,[129951749]=17.2214,[129951819]=20.3289,[129952128]=52.3883,[129952512]=6.48313,[129952517]=5.1159,[129952896]=42.5838,[129953282]=9.22238,[129954819]=9.17447,[129955200]=73.7157,[129955202]=13.052,[129955968]=39.087,[129956352]=156.588,[129956354]=17.923,[129960576]=44.0575,[129960579]=7.83592,[129960580]=-63.366,[129960960]=-35.7,[129960962]=-46.9123,[129960963]=6.6112,[129960964]=-5.12442,[129964416]=59.5456,[129964421]=7.07864,[129964800]=8.80803,[129965184]=-16.9933,[129965185]=28.6052,[129965187]=-4.33988,[129965188]=-45.3913,[129965189]=11.9064,[129965208]=-4.67352,[129965210]=-8.94731,[129965568]=44.0941,[129965569]=29.0643,[129965570]=81.7304,[129965573]=-14.649,[129965594]=15.006,[129965952]=18.9188,[129966336]=-14.2921,[129966720]=9.07035,[129968640]=-43.7653,[129968641]=-7.97317,[129969024]=35.1851,[129969029]=0.111453,[129969792]=-24.9673,[129969793]=0.469083,[129969794]=-19.6102,[129969843]=-33.0792,[129970176]=52.6909,[129970178]=14.7803,[129970179]=24.9152,[129970180]=5.99799,[129970181]=7.47809,[129970200]=7.66819,[129970226]=1.38842,[129970252]=33.6919,[129970560]=-4.99428,[129970634]=3.081,[129988224]=40.1321,[129992880]=8.75639,[129996288]=-27.3405,[129997440]=-0.126718,[129997824]=25.8195,[129997829]=16.1762,[129997896]=9.41009,[129998208]=-4.10069,[129998640]=0.723447,[130007424]=6.00007,[130057344]=9.57269,[130057728]=6.48316,[130058880]=15.814,[130061184]=25.3118,[130061952]=7.86513,[130061976]=12.2987,[130062027]=15.3631,[130062336]=63.7036,[130062339]=24.433,[130062720]=4.36257,[130065408]=2.992,[130070451]=0.533942,[130071168]=-0.94934,[130071169]=-657.123,[130071193]=-55.5962,[130071216]=-41.5491,[130071219]=2.14491,[130071220]=-15.2949,[130071243]=-766.687,[130071552]=-23.9149,[130071553]=40.0306,[130071556]=-97.4846,[130071557]=-44.4687,[130071577]=-6.02477,[130071603]=-72.1198,[130071627]=-5.04733,[130071936]=-102.002,[130071937]=7.4196,[130074624]=9.98738,[130074653]=6.75111,[130074699]=22.3519,[130075008]=3.13898,[130075035]=10.5041,[130075059]=-2.47713,[130075060]=-34.766,[130075083]=-24.9571,[130075392]=36.8188,[130075467]=8.18762,[130075776]=-22.1276,[130075777]=-11.6174,[130075778]=-14.032,[130075779]=9.94372,[130075800]=-15.7455,[130075827]=-49.9707,[130075828]=10.2087,[130075850]=-48.1345,[130075851]=-99.349,[130075852]=2.908,[130076160]=-12.8679,[130076161]=-3.7082,[130076163]=18.2595,[130076164]=1.32886,[130076165]=0.119045,[130076189]=32.1057,[130076211]=-0.842926,[130076234]=21.4876,[130076544]=31.1938,[130076546]=3.46686,[130076595]=8.16066,[130077003]=4.56725,[130077312]=0.0334426,[130077313]=-1.66863,[130079232]=23.7792,[130079280]=5.02984,[130079283]=-6.63489,[130079307]=3.87011,[130079616]=23.3333,[130079617]=-3.04567,[130079640]=3.29471,[130079641]=0.0534341,[130079691]=15.8239,[130080000]=-24.0468,[130080001]=1.22123,[130080051]=15.255,[130080384]=-7.3476,[130080385]=-3.84708,[130080386]=-43.2018,[130080387]=14.5327,[130080388]=9.0583,[130080389]=19.019,[130080408]=-70.3532,[130080432]=1.22681,[130080435]=-13.4083,[130080459]=-12.115,[130080768]=2.26388,[130080769]=7.08057,[130080770]=-4.05393,[130080771]=23.4452,[130080773]=-0.769434,[130080792]=-23.2113,[130080793]=-16.1825,[130080816]=5.37613,[130080817]=2.76131,[130080818]=-14.5746,[130080819]=-20.4162,[130080842]=-10.8877,[130080843]=6.88872,[130081152]=4.4698,[130081153]=13.1403,[130081154]=5.67275,[130081156]=27.1439,[130081176]=-8.46971,[130081201]=4.70419,[130081227]=5.32512,[130081587]=-11.1641,[130098816]=-28.7581,[130098817]=-93.3808,[130098818]=-79.4825,[130098864]=9.71716,[130099200]=-38.0715,[130099224]=4.84088,[130099251]=-23.6924,[130099272]=11.1026,[130100740]=6.88471,[130102320]=-26.2059,[130103043]=4.27744,[130103427]=-52.2688,[130103472]=0.85224,[130103477]=-132.296,[130103808]=-7.96991,[130103809]=22.5775,[130103810]=-25.601,[130103832]=-6.08721,[130103856]=-6.6091,[130104192]=-13.6643,[130107264]=-2.52938,[130108032]=6.00601,[130108080]=-52.9075,[130108081]=-10.8762,[130108416]=-9.30241,[130108421]=-3.32389,[130108440]=-3.23941,[130113408]=9.70977,[130116864]=18.6688,[130122624]=12.9181,[130127232]=-62.1886,[130127233]=4.28016,[130131456]=3.3176,[130131840]=5.23612,[130131842]=-121.29,[130135680]=19.4687,[130136064]=7.00214,[130136448]=-1.87263,[130167936]=14.4953,[130168320]=24.4161,[130169472]=13.2257,[130171776]=69.5998,[130172544]=104.904,[130172547]=63.2242,[130172928]=75.7348,[130172931]=14.9763,[130176005]=-0.0536875,[130176386]=20.2036,[130177152]=68.588,[130177153]=10.859,[130177156]=12.9317,[130177536]=35.9649,[130177540]=18.5401,[130177541]=10.246,[130180992]=4.31724,[130181760]=-323.674,[130181761]=-9.36011,[130181763]=-132.166,[130181784]=3.76899,[130181788]=-20.7682,[130181811]=-485.964,[130181835]=-136.114,[130182144]=-68.3087,[130182145]=-2.75543,[130182146]=41.6175,[130182147]=0.917398,[130182148]=-21.4903,[130182149]=-2.13197,[130182171]=-31.4161,[130182196]=1.88864,[130182528]=5.91944,[130185216]=-14.964,[130185217]=-3.26246,[130185267]=-13.3776,[130185600]=29.3265,[130185624]=20.499,[130185651]=16.9438,[130185675]=20.7115,[130185984]=32.5316,[130185988]=13.3142,[130186059]=8.99272,[130186368]=-38.6251,[130186369]=6.32532,[130186370]=-57.863,[130186371]=-1.50553,[130186392]=10.7116,[130186416]=8.31433,[130186419]=-91.1014,[130186443]=-11.4301,[130186752]=21.4587,[130186753]=12.8144,[130186755]=6.73212,[130186778]=38.4352,[130186779]=-1.61891,[130186800]=7.33557,[130186803]=-6.98587,[130186826]=-2.77911,[130186827]=-33.2183,[130187138]=29.7685,[130187139]=4.1593,[130187524]=-39.9058,[130187569]=-1.28064,[130189824]=3.95332,[130189848]=-56.041,[130189899]=-0.793213,[130190208]=21.6196,[130190210]=15.6263,[130190213]=1.20737,[130190232]=-0.600479,[130190282]=-14.0238,[130190283]=-36.6528,[130190593]=7.624,[130190595]=1.97521,[130190976]=-9.95343,[130190977]=-8.63319,[130190978]=-55.6572,[130190979]=4.56958,[130190980]=-39.73,[130190981]=-10.3571,[130191000]=3.95324,[130191024]=2.99129,[130191027]=-31.4488,[130191050]=2.99616,[130191051]=-7.11772,[130191360]=-24.2527,[130191361]=7.42944,[130191362]=-5.54808,[130191363]=3.82701,[130191364]=11.4652,[130191384]=-1.90647,[130191385]=8.5352,[130191386]=-33.7711,[130191387]=-2.64016,[130191388]=-27.5718,[130191411]=-3.47974,[130191413]=-16.8446,[130191434]=-6.40022,[130191435]=-21.6438,[130191744]=29.1618,[130191746]=-6.23362,[130191747]=16.0963,[130191748]=-1.52812,[130191749]=18.8138,[130191768]=-9.67244,[130191795]=-11.2665,[130192152]=-6.48847,[130192203]=-8.40588,[130209408]=4.66307,[130209411]=3.56064,[130209456]=-14.1781,[130209792]=-0.914677,[130209793]=-8.87453,[130209794]=6.37274,[130209816]=-0.806676,[130209817]=-6.68796,[130212864]=-19.7831,[130214016]=-37.9637,[130214017]=-17.2037,[130214018]=5.56299,[130214043]=-4.02524,[130214064]=7.93309,[130214400]=17.636,[130214448]=-9.17599,[130214813]=8.63235,[130214832]=-12.7829,[130217856]=-0.520532,[130218626]=7.46713,[130218648]=-41.9086,[130218672]=-44.4632,[130218697]=-8.18982,[130219008]=2.9009,[130219010]=3.57067,[130227456]=5.88925,[130241280]=6.49131,[130245888]=12.4249,[130247041]=8.19654,[130278528]=52.2364,[130278530]=18.293,[130278912]=37.5188,[130279299]=15.0924,[130281984]=29.4918,[130281988]=6.52939,[130282011]=10.4616,[130282368]=57.4108,[130282752]=57.1457,[130283136]=90.8874,[130283139]=59.8759,[130283141]=29.9852,[130283520]=88.5485,[130283904]=89.2888,[130283906]=18.2633,[130286592]=0.0808493,[130287744]=67.7703,[130287746]=7.85652,[130287749]=11.7913,[130288128]=62.2511,[130288512]=8.04189,[130288514]=10.5622,[130291971]=-19.4978,[130292352]=-2.49583,[130292353]=-3.32603,[130292376]=-41.8351,[130292428]=-76.739,[130292739]=-11.7887,[130295808]=-5.7041,[130296192]=10.2809,[130296576]=7.16233,[130296960]=-55.8585,[130296961]=8.48984,[130296963]=-34.7751,[130296984]=-68.2984,[130297011]=0.79072,[130297035]=-7.23905,[130297344]=-23.8844,[130297345]=27.247,[130297346]=-31.2412,[130297348]=-11.1292,[130297368]=-3.09289,[130297369]=-31.561,[130297370]=-28.0906,[130297418]=-2.66095,[130297419]=-54.9912,[130300416]=27.376,[130300418]=20.3796,[130300419]=11.3794,[130300421]=7.16804,[130300800]=11.5264,[130300801]=7.11834,[130300802]=7.20021,[130301184]=9.79412,[130301568]=10.5147,[130301569]=-16.696,[130301570]=5.96215,[130301573]=-11.3013,[130301619]=3.46347,[130301642]=-33.6901,[130301643]=-68.886,[130301644]=-12.3646,[130301952]=-9.47598,[130301953]=-3.38005,[130301954]=0.848233,[130301955]=4.16503,[130301956]=7.11142,[130301957]=5.27426,[130301976]=-25.0807,[130302027]=0.291451,[130302336]=22.6607,[130323841]=28.9856,[130324608]=31.8125,[130324632]=-55.413,[130324992]=5.07565,[130325066]=-76.7328,[130329240]=-39.8178,[130329603]=11.7433,[130329675]=-6.96995,[130356480]=5.92746,[130356484]=-10.6795,[130357633]=5.85766,[130357634]=17.9968,[130389195]=18.6498,[130389504]=21.9589,[130389506]=-7.02623,[130389508]=12.0691,[130392960]=56.2732,[130393728]=3.58563,[130393729]=16.609,[130394112]=84.918,[130394496]=38.7795,[130394881]=2.78952,[130398336]=38.3222,[130398720]=7.42238,[130398725]=54.8203,[130399104]=43.1621,[130401792]=-265.342,[130402180]=-402.933,[130402181]=-42.2289,[130402560]=-313.368,[130402944]=-29.4761,[130402945]=-11.5376,[130402972]=-84.5292,[130402993]=-4.27741,[130402995]=-17.281,[130403018]=-5.919,[130403019]=-21.8657,[130403328]=-87.9239,[130403329]=-16.7143,[130403330]=-10.9385,[130403331]=-12.5197,[130403332]=-18.7242,[130403333]=-20.0269,[130403352]=-4.27952,[130403376]=7.53995,[130403380]=-34.229,[130403381]=-22.6221,[130403402]=-37.3753,[130403403]=-74.9203,[130403712]=-121.373,[130403713]=-21.5255,[130403717]=-2.03583,[130403763]=-9.52234,[130403786]=-2.8641,[130403788]=-21.2017,[130406400]=1.05277,[130406424]=-39.3051,[130406451]=-16.2001,[130406474]=-6.53761,[130406475]=-72.4651,[130406784]=-25.0327,[130406785]=2.33078,[130407168]=10.6774,[130407169]=-18.8921,[130407553]=-47.7731,[130407556]=21.0291,[130407576]=-18.0739,[130407577]=2.06267,[130407601]=-2.21629,[130407626]=-28.2917,[130407627]=-31.3974,[130407628]=1.0424,[130407936]=-26.6068,[130407937]=-10.22,[130407938]=25.4707,[130407939]=3.07535,[130407940]=-19.6009,[130407941]=7.32133,[130407960]=26.3871,[130407963]=-36.4748,[130407984]=-23.4787,[130407987]=-20.398,[130408010]=-2.94014,[130408011]=-13.1345,[130408012]=-5.63679,[130408320]=-5.94386,[130408321]=20.1862,[130408344]=-5.64797,[130408346]=9.61862,[130408707]=10.653,[130409472]=13.5991,[130409474]=17.5255,[130411008]=3.15556,[130411011]=12.3041,[130411032]=-44.232,[130411392]=2.0091,[130411443]=6.58724,[130411776]=-21.7107,[130411777]=14.506,[130411779]=4.03805,[130412160]=-13.3032,[130412161]=-0.17745,[130412184]=-7.97732,[130412208]=-31.4267,[130412213]=6.20668,[130412234]=4.16094,[130412235]=4.78832,[130412544]=-4.52321,[130412545]=8.99521,[130412548]=2.13717,[130412549]=-45.4131,[130412568]=-3.00706,[130412569]=-28.717,[130412570]=2.54933,[130412594]=-44.3432,[130412595]=22.4089,[130412596]=13.1174,[130412619]=2.64747,[130412928]=35.4958,[130412979]=-21.3184,[130413312]=0.421574,[130413696]=0.171257,[130429443]=-556.381,[130429488]=-109.141,[130429512]=14.3483,[130430595]=-26.0367,[130430597]=-92.2486,[130430640]=-34.662,[130430664]=-20.9613,[130430665]=-7.19052,[130430976]=-83.0855,[130431000]=-89.4451,[130431024]=-1.39367,[130431360]=-21.961,[130434121]=11.3511,[130434432]=-14.054,[130434480]=-18.5703,[130434481]=-34.4112,[130435200]=-133.255,[130435201]=-2.54394,[130435202]=-6.79302,[130435203]=-125.894,[130435224]=-26.0176,[130435225]=20.8591,[130435272]=-24.7227,[130435273]=-5.12617,[130435584]=18.1612,[130435589]=4.7652,[130435656]=2.29035,[130435659]=2.88231,[130435968]=21.2524,[130436016]=5.17984,[130438656]=-51.3054,[130439424]=-0.637466,[130439808]=1.37633,[130439809]=-66.83,[130439811]=-10.2356,[130439885]=-13.6028,[130440192]=0.0434729,[130440216]=28.173,[130440264]=7.39366,[130440576]=27.2006,[130440648]=6.41122,[130453251]=8.98201,[130458240]=-14.4879,[130459008]=-8.27796,[130459010]=-22.3155,[130463234]=26.6677,[130463283]=3.81045,[130463616]=16.8827,[130463619]=7.07401,[130463620]=4.92675,[130467072]=8.98586,[130468224]=-0.845382,[130468225]=9.11335,[130468228]=-2.66859,[130468229]=2.74533,[130469451]=1.7756,[130485912]=-60.5532,[130495944]=16.6944,[130499713]=7.4274,[130500096]=33.539,[130500099]=4.46195,[130500480]=43.7205,[130503170]=24.0971,[130503552]=62.0673,[130503936]=16.4934,[130504320]=5.1021,[130504323]=47.2738,[130504325]=27.9678,[130504704]=18.4502,[130504705]=82.7958,[130505090]=12.5727,[130505092]=39.0582,[130505472]=6.6014,[130507776]=6.22417,[130508160]=15.0207,[130508928]=52.7514,[130508929]=32.372,[130509312]=79.2309,[130509696]=31.1718,[130512384]=-82.0104,[130513536]=-45.5135,[130513537]=-22.4168,[130513539]=-1.6479,[130513561]=-7.62251,[130513587]=-2.89952,[130513920]=-7.4102,[130513924]=-70.8058,[130513968]=23.1457,[130513971]=22.047,[130514304]=-16.0284,[130514307]=-23.1624,[130514309]=-30.1875,[130517043]=-5.69936,[130517376]=-20.8212,[130517400]=23.5255,[130518144]=-16.3509,[130518145]=-58.5368,[130518147]=-47.5091,[130518168]=-1.5212,[130518194]=-82.4187,[130518219]=-33.7204,[130518528]=-25.7974,[130518529]=-38.7734,[130518530]=-67.3565,[130518531]=-5.69968,[130518552]=-51.8406,[130518553]=-10.6752,[130518579]=31.0235,[130518581]=-37.731,[130519296]=12.4172,[130519298]=16.286,[130519347]=8.22916,[130521600]=-15.7785,[130521675]=-20.6344,[130521987]=2.24368,[130522059]=-5.83273,[130522370]=5.1271,[130522752]=-18.069,[130522753]=-10.434,[130522755]=-17.9155,[130522778]=-35.7549,[130522780]=-36.116,[130522800]=-0.873962,[130522801]=-0.522622,[130522802]=0.903294,[130522803]=-29.7509,[130522826]=4.91311,[130522827]=-18.1558,[130523136]=-3.05188,[130523138]=-35.2668,[130523160]=-0.435801,[130523188]=5.25103,[130523211]=-3.20015,[130524288]=0.0203081,[130541184]=-91.2968,[130541232]=-100.704,[130541568]=-53.2471,[130541592]=17.3914,[130541619]=-6.41539,[130541643]=-69.336,[130544688]=3.47072,[130545408]=19.7238,[130545456]=15.5395,[130545792]=-19.0349,[130545796]=-25.3302,[130545816]=-30.1496,[130546176]=-1.31956,[130546177]=-15.9004,[130546178]=-35.1199,[130546179]=10.5133,[130546200]=-20.7052,[130546560]=21.2404,[130549248]=-51.6233,[130549320]=-12.0015,[130550400]=0.15775,[130550784]=-48.7936,[130550785]=-3.04999,[130550787]=-17.0405,[130550808]=-49.0298,[130550837]=-3.09579,[130560384]=47.1773,[130564992]=45.1109,[130610304]=22.7479,[130610309]=4.33231,[130610688]=22.3821,[130610691]=28.4048,[130611072]=42.4446,[130611076]=22.5379,[130611077]=4.61429,[130614912]=26.5684,[130614913]=8.40842,[130614915]=35.4504,[130614916]=84.9164,[130614917]=5.79523,[130615296]=26.0197,[130615298]=25.1853,[130615300]=54.8616,[130615680]=81.7358,[130616064]=6.33963,[130616068]=4.81514,[130618368]=13.3172,[130618752]=39.7732,[130620288]=57.8524,[130624128]=-53.879,[130624130]=6.13734,[130624512]=-60.1287,[130628376]=24.9762,[130628736]=-44.6755,[130628737]=-22.7873,[130629120]=-18.601,[130629121]=22.1836,[130629124]=-3.58609,[130629144]=-40.2084,[130629145]=-24.004,[130629939]=-33.3995,[130632192]=-9.03417,[130632216]=-64.5862,[130632576]=-7.59303,[130633344]=-21.8271,[130633345]=-36.3603,[130633347]=-39.3348,[130633348]=-27.4035,[130633368]=-27.076,[130633395]=-35.9802,[130633728]=28.5252,[130633776]=23.5876,[130633779]=-30.5762,[130634112]=1.19239,[130635264]=2.69971,[130652187]=31.7818,[130656384]=-41.8069,[130656768]=-21.0856,[130657536]=-18.9422,[130657539]=-25.1397,[130660992]=-13.0882,[130660993]=-6.04891,[130661376]=-22.5506,[130661377]=1.97,[130734725]=2.84527,[130734771]=-706.824,[130734772]=4.55686,[130735104]=7.96754,[130735179]=8.72244,[130735491]=11.8554,[130735512]=4.86156,[130738200]=-19.2599,[130739403]=-16.0296,[130739715]=14.429,[130742833]=-5.5092,[130743168]=1.99995,[130743170]=2.80951,[130743936]=-12.2916,[130743941]=5.20018,[130744010]=-2.99943,[130744011]=-10.2779,[130744012]=10.5203,[130744344]=-1.73784,[130744394]=-12.2092,[130744704]=9.1579,[130762392]=-15.5487,[130766976]=16.1659,[130767360]=-1.43867,[130770816]=1.06651,[130771584]=4.72788,[130771587]=1.56,[130772357]=2.10468,[130795396]=-43.4093,[130818432]=5.40868,[130834944]=15.1501,[130845312]=11.1558,[130848768]=-11.2334,[130848843]=-14.5305,[130849920]=6.7052,[130849995]=-32.6911,[130850304]=-1.27037,[130850688]=-21.2579,[130850689]=5.60403,[130851073]=-0.0540663,[130851096]=-0.120039,[130853760]=8.11133,[130853811]=-9.82458,[130854528]=3.23293,[130854530]=-54.8142,[130854533]=2.76425,[130854576]=-20.2706,[130854579]=-34.5842,[130854603]=0.868783,[130854604]=-17.2266,[130854916]=8.04205,[130855296]=1.54441,[130877952]=-57.6942,[130881024]=-13.0549,[130881050]=2.09293,[130947072]=19.9829,[130956312]=4.19457,[130960921]=-117.168,[130964352]=6.29055,[130965120]=5.11403,[130965504]=6.27267,[130965506]=3.38221,[130965888]=9.61858,[131052672]=9.83136,[131053440]=-4.69289,[131056512]=42.4316,[131056514]=13.8219,[131056896]=14.0338,[131057664]=20.2303,[131057665]=-2.03095,[131057667]=9.86386,[131057740]=10.5796,[131058048]=20.2649,[131062272]=6.7984,[131066570]=-6.36877,[131066571]=-38.016,[131066572]=-6.33147,[131067314]=-26.0232,[131067339]=-12.1467,[131069952]=-11.1044,[131070027]=-14.079,[131071104]=2.53235,[131071128]=14.1978,[131071488]=9.81033,[131071563]=-10.2814,[131071872]=1.51835,[131071896]=3.77049,[131074635]=-43.7938,[131075019]=6.86888,[131075328]=5.10314,[131075712]=6.73623,[131075716]=11.0586,[131075763]=-9.18292,[131075787]=-5.4639,[131076096]=9.72304,[131076149]=-23.0012,[131076170]=-29.2203,[131076480]=12.7224,[131076484]=22.5944,[131094144]=-50.5321,[131094528]=-8.44432,[131094532]=-24.7631,[131094576]=-67.2131,[131094917]=-19.5549,[131099189]=4.65607,[131102208]=-68.6417,[131103435]=-12.1328,[131104128]=-16.0751,[131131779]=10.2857,[131163265]=3.93202,[131166720]=3.28779,[131167105]=11.9379,[131168256]=14.9872,[131177163]=-125.397,[131181696]=7.74372,[131181697]=1.13131,[131181723]=-13.6638,[131186328]=-10.0001,[131186355]=-45.1163,[131186379]=-53.9376,[131209392]=6.00793,[131213952]=-17.3376,[131273856]=4.64807,[131278466]=9.40227,[131278848]=17.0629,[131292672]=-56.6369,[131296896]=-40.5907,[131319940]=-55.5586,[131383680]=-50.8409,[131384448]=3.95024,[131384453]=14.3675,[131384832]=21.0951,[131388288]=24.8438,[131389441]=2.70265,[131389442]=4.74641,[131394048]=-0.333813,[131397120]=-33.9574,[131397123]=-0.395204,[131397126]=-252.902,[131397168]=-0.615358,[131397171]=-112.068,[131397177]=-332.11,[131397195]=11.2384,[131397504]=-87.1758,[131397506]=-1.59117,[131397507]=4.34788,[131397508]=5.60869,[131397510]=-234.129,[131397513]=-19.071,[131397514]=-8.59719,[131397528]=3.39346,[131397552]=1.0907,[131397555]=-93.6576,[131397558]=-47.9184,[131397561]=-167.524,[131397562]=-37.1446,[131397888]=8.22956,[131397894]=2.81252,[131397940]=-0.781148,[131397945]=-12.8974,[131397951]=-16.0684,[131397953]=-90.2483,[131398272]=-900.99,[131398274]=-183.155,[131398275]=-35.7459,[131398276]=-573.715,[131398277]=-113.628,[131398278]=-162.426,[131398280]=-202.496,[131398281]=-292.421,[131398282]=-67.7393,[131398296]=-4.19834,[131398302]=-55.9551,[131398320]=-60.1758,[131398322]=-18.8939,[131398323]=-2.51553,[131398325]=-191.943,[131398326]=-257.05,[131398329]=-97.3279,[131398330]=-118.293,[131398331]=-100.807,[131398335]=1.25835,[131398347]=-125.129,[131398656]=-226.336,[131398658]=-14.2439,[131398659]=-65.2919,[131398660]=-51.0035,[131398661]=-49.6954,[131398662]=-425.168,[131398664]=-53.4457,[131398665]=-155.571,[131398666]=-21.7906,[131398667]=-6.58203,[131398680]=-0.584646,[131398682]=-1.3408,[131398684]=-96.2395,[131398704]=-267.922,[131398706]=-75.6974,[131398707]=-454.138,[131398708]=-16.4911,[131398709]=-10.5454,[131398710]=-182.438,[131398712]=-473.706,[131398713]=-182.668,[131398714]=-286.937,[131398715]=-331.487,[131398719]=-102.203,[131398720]=3.05827,[131398730]=-1.43224,[131398732]=-1.73804,[131399040]=-30.0131,[131399042]=-27.653,[131399043]=-20.0315,[131399044]=-42.9435,[131399045]=-79.1526,[131399046]=-143.081,[131399048]=-91.4481,[131399049]=-105.554,[131399050]=-99.5369,[131399051]=-214.553,[131399066]=-2.68945,[131399088]=-6.8933,[131399090]=-0.70807,[131399091]=-83.8954,[131399092]=-16.194,[131399093]=-56.5356,[131399094]=-179.496,[131399096]=-389.656,[131399097]=-171.671,[131399098]=-20.996,[131399424]=-8.28936,[131399428]=-40.9758,[131399808]=-166.094,[131399811]=-16.2062,[131399859]=-219.406,[131399860]=1.84792,[131399864]=-34.7829,[131400192]=-10.9737,[131400194]=-4.79697,[131400240]=1.39253,[131400242]=-54.5811,[131401728]=-21.2699,[131401734]=-10.6783,[131401785]=-57.0201,[131402113]=-30.1591,[131402114]=-8.8067,[131402118]=-6.37187,[131402122]=-6.91915,[131402160]=-11.944,[131402161]=-16.8476,[131402163]=-22.6743,[131402164]=-22.4244,[131402166]=-40.7776,[131402167]=-7.67511,[131402169]=-74.3596,[131402496]=-3.68256,[131402497]=-42.3679,[131402553]=-9.03598,[131402880]=-23.5872,[131402881]=-3.65373,[131402882]=2.47493,[131402886]=-9.44953,[131402887]=-6.58822,[131402888]=-11.2778,[131402928]=-0.320939,[131402931]=-75.5238,[131402934]=-28.6862,[131402935]=-26.8669,[131402937]=-18.1073,[131402955]=-0.389223,[131403264]=-68.8858,[131403265]=-57.7355,[131403266]=-13.5439,[131403267]=-22.0585,[131403268]=-13.7123,[131403269]=-74.9537,[131403270]=-63.1653,[131403271]=-92.6875,[131403272]=-25.2108,[131403273]=-69.5695,[131403274]=0.194412,[131403275]=-20.1496,[131403295]=-6.96569,[131403312]=-3.81794,[131403314]=-0.223957,[131403315]=-87.5951,[131403316]=-29.5663,[131403318]=-106.572,[131403319]=-34.161,[131403320]=-31.9643,[131403321]=-77.9229,[131403322]=-26.5406,[131403323]=-9.88235,[131403324]=-13.6745,[131403327]=-11.0251,[131403648]=-35.1198,[131403649]=-12.0959,[131403650]=-21.6716,[131403651]=-0.209372,[131403652]=-8.80714,[131403654]=-22.6237,[131403655]=-1.82901,[131403656]=-26.6466,[131403672]=-84.9011,[131403699]=-4.62323,[131403702]=3.2589,[131403704]=12.0095,[131403705]=-37.3012,[131403706]=-16.0681,[131404032]=-21.1194,[131404041]=-21.9697,[131404086]=-30.0402,[131404416]=5.2264,[131404418]=-58.6945,[131404467]=2.8787,[131404470]=-6.43996,[131404473]=-30.5263,[131404474]=-13.1587,[131404479]=-18.8134,[131404806]=-12.4608,[131407488]=-26.4657,[131407494]=-10.052,[131407495]=-12.2232,[131407498]=-5.62775,[131407499]=-2.33731,[131407545]=-23.161,[131407547]=-9.40407,[131407563]=-0.48482,[131407872]=-2.10746,[131407873]=-15.1172,[131407874]=-1.24726,[131407876]=-27.3426,[131407877]=-1.41325,[131407878]=-22.4232,[131407880]=-14.2943,[131407881]=1.67469,[131407882]=-3.09193,[131407883]=-4.91321,[131407923]=-24.8719,[131407926]=-20.1544,[131407927]=-6.2916,[131407928]=-35.6545,[131407929]=-28.4632,[131407930]=-19.8813,[131408256]=2.08105,[131408262]=-4.58548,[131408263]=-9.89458,[131408264]=-19.0779,[131408305]=-19.183,[131408313]=-9.2752,[131408645]=-2.89068,[131409028]=-36.1589,[131409029]=-19.633,[131409408]=-27.2101,[131409459]=-14.7866,[131409460]=-11.1503,[131424773]=3.33644,[131424792]=3.29181,[131425152]=2.11292,[131425156]=-38.181,[131425200]=-661.794,[131425201]=3.71944,[131425584]=14.2247,[131425920]=-8.64768,[131425921]=18.1425,[131425968]=-21.3834,[131426304]=-27.9311,[131426305]=-10.5423,[131426306]=-174.196,[131426307]=-20.3516,[131426308]=-46.7002,[131426309]=-26.5168,[131426329]=-6.63205,[131426352]=-75.6586,[131426353]=-22.2524,[131426356]=-82.5695,[131426688]=-118.186,[131426690]=-138.868,[131426691]=-18.9346,[131426693]=-5.56506,[131426713]=12.981,[131426736]=-88.7125,[131426737]=-28.4306,[131427072]=0.529804,[131427456]=2.63776,[131427841]=-204.77,[131429424]=-21.0868,[131429760]=-16.2694,[131430528]=-79.7934,[131430529]=0.610066,[131430553]=-33.2774,[131430912]=-84.4528,[131430913]=-115.357,[131430914]=-19.8946,[131430960]=-13.2488,[131430964]=-17.6187,[131430965]=-5.90466,[131431344]=-34.717,[131431346]=-123.408,[131431347]=-46.2994,[131432448]=4.65622,[131435186]=-40.2161,[131435188]=-28.2754,[131435520]=7.99672,[131435568]=-40.6053,[131435952]=-26.2831,[131494272]=-73.7033,[131494274]=19.0518,[131494277]=14.5316,[131494296]=-67.5989,[131494656]=3.64247,[131495040]=8.54335,[131495424]=49.3538,[131495426]=1.29562,[131495427]=3.85825,[131495428]=3.44552,[131495429]=3.52511,[131495475]=16.4677,[131495499]=5.0866,[131495832]=5.14865,[131499264]=32.2053,[131500416]=10.9825,[131504691]=-0.370729,[131507712]=-7.88616,[131507714]=-6.46879,[131507763]=-556.371,[131508096]=-142.172,[131508099]=-46.0348,[131508100]=-86.5762,[131508147]=-115.347,[131508480]=-0.895429,[131508483]=-34.6202,[131508484]=-254.956,[131508531]=-87.8179,[131508864]=-53.4671,[131508866]=-29.2093,[131508867]=-360.611,[131508868]=-50.1991,[131508869]=-47.3358,[131508888]=-15.7823,[131508915]=-40.387,[131508918]=-210.416,[131508920]=-243.192,[131508921]=-22.5389,[131508922]=-14.2909,[131508927]=0.673501,[131508939]=-112.917,[131509248]=-318.424,[131509250]=-266.551,[131509251]=-74.2605,[131509252]=-198.401,[131509253]=-12.6004,[131509272]=-153.614,[131509296]=-105.841,[131509298]=-389.541,[131509299]=-109.688,[131509300]=-20.1179,[131509301]=2.02726,[131509302]=-17.5931,[131509304]=-157.882,[131509305]=-115.088,[131509306]=-30.0711,[131509307]=-26.4956,[131509308]=-147.807,[131509310]=2.99785,[131509311]=-188.753,[131509312]=-23.9333,[131509322]=-9.87695,[131509329]=-56.6984,[131509632]=-42.4208,[131509634]=-33.5368,[131509635]=-42.4141,[131509636]=-43.8158,[131509637]=-30.6486,[131509680]=-26.0425,[131509683]=-169.559,[131509686]=-152.043,[131509688]=-253.7,[131509689]=-109.855,[131510016]=-14.166,[131510091]=0.375541,[131510400]=-180.582,[131510426]=2.40671,[131510448]=2.59028,[131510451]=-56.6823,[131510465]=-11.409,[131510475]=1.95048,[131510787]=-1.2459,[131510808]=1.52037,[131512320]=-11.4586,[131512704]=-1.41553,[131512705]=-2.21259,[131512706]=-0.180119,[131512731]=-38.9991,[131512754]=-55.1814,[131512755]=-38.8623,[131512761]=7.67857,[131512779]=-74.2553,[131513088]=-17.947,[131513089]=5.0269,[131513472]=-8.41704,[131513473]=-6.12322,[131513474]=-22.7337,[131513475]=-1.06223,[131513526]=-1.34932,[131513529]=-29.5325,[131513553]=-7.42553,[131513856]=-6.98599,[131513857]=-23.5274,[131513858]=-20.6162,[131513859]=-7.05416,[131513860]=-3.68365,[131513880]=-8.31654,[131513881]=-12.9193,[131513904]=4.04759,[131513907]=-40.4989,[131513911]=9.40062,[131513913]=9.1404,[131513919]=-1.99759,[131513943]=-87.4088,[131514240]=-10.1351,[131514241]=-31.1444,[131514242]=-5.89961,[131514243]=-12.7239,[131514291]=-49.3857,[131514296]=-32.6722,[131514303]=-0.522009,[131514315]=-17.5867,[131514681]=-9.39853,[131515008]=-10.3677,[131518080]=-5.82542,[131518104]=-7.68978,[131518128]=-8.18424,[131518131]=-0.339521,[131518137]=-7.35617,[131518155]=-1.57636,[131518464]=-5.30421,[131518465]=-25.3691,[131518466]=1.2197,[131518467]=-0.407325,[131518469]=4.31519,[131518488]=-0.283557,[131518491]=-6.19642,[131518512]=-27.2728,[131518513]=-18.1318,[131518515]=-45.2904,[131518527]=-0.196002,[131518848]=-0.649341,[131518850]=-0.722562,[131518905]=-12.8936,[131519232]=-2.22457,[131519236]=-5.26177,[131519680]=-1.72478,[131535408]=12.3254,[131535792]=-48.7914,[131536152]=4.34635,[131536512]=-3.32898,[131536896]=-103.124,[131536897]=-0.808551,[131536898]=-39.2306,[131536901]=-88.1747,[131536920]=12.4441,[131536944]=-27.9207,[131536945]=-32.094,[131537304]=-2.35132,[131537328]=-18.5144,[131537352]=13.1951,[131539993]=-28.0749,[131540016]=-0.260119,[131540400]=-15.8707,[131540760]=0.25239,[131541120]=3.08839,[131541168]=-17.164,[131541504]=11.1267,[131541531]=-60.65,[131541552]=-27.7673,[131541888]=6.51282,[131541939]=-106.771,[131542704]=6.09533,[131543088]=-29.737,[131546160]=-7.56128,[131546544]=-18.7435,[131549952]=6.20665,[131551108]=28.1772,[131563827]=-0.999756,[131564931]=-15.3388,[131565002]=-32.7987,[131568384]=-0.375725,[131568459]=-0.431841,[131569536]=-3.32579,[131569537]=-1.62795,[131569538]=-3.61063,[131574144]=-0.588185,[131574145]=-3.21117,[131604480]=4.58147,[131604864]=-47.0448,[131604867]=28.1674,[131605248]=12.8891,[131606016]=47.7357,[131606018]=20.2491,[131606019]=36.9721,[131606020]=15.8074,[131606021]=21.3637,[131606400]=59.5883,[131606404]=18.9267,[131609472]=14.7203,[131610240]=14.0874,[131610624]=45.1619,[131610625]=1.89229,[131610627]=16.2796,[131610629]=12.0114,[131611008]=31.4041,[131615619]=-0.28533,[131618304]=-45.514,[131618306]=-67.6811,[131618307]=-153.692,[131618308]=-22.9809,[131618331]=-1.95988,[131618367]=-10.9642,[131618379]=-53.2965,[131618688]=-114.615,[131618690]=-24.6938,[131618691]=-55.7338,[131618692]=-148.126,[131618693]=-30.5328,[131618712]=-72.8331,[131618714]=-8.40426,[131618715]=-45.0026,[131618717]=-59.904,[131618736]=-204.463,[131618739]=-280.383,[131618762]=-91.4123,[131618763]=-59.5259,[131618764]=-474.612,[131619072]=-443.275,[131619074]=-15.2517,[131619075]=-30.5967,[131619076]=-8.02299,[131619077]=-6.1876,[131619120]=-17.6607,[131619122]=-101.353,[131619123]=-54.194,[131619456]=-405.068,[131619458]=-652.357,[131619459]=-57.3011,[131619460]=-145.663,[131619461]=-189.155,[131619480]=-842.769,[131619482]=-526.156,[131619483]=-77.0507,[131619506]=-18.7023,[131619507]=-98.9251,[131619508]=-30.3322,[131619513]=-36.2963,[131619515]=-184.047,[131619519]=-43.0994,[131619530]=-36.9414,[131619532]=-2.81693,[131619543]=-153.703,[131619840]=-208.348,[131619842]=-197.697,[131619843]=-230.155,[131619844]=-290.321,[131619845]=-146.389,[131619864]=-43.3681,[131619866]=-21.3738,[131619888]=-65.4846,[131619890]=-141.732,[131619891]=-146.996,[131619892]=-595.687,[131619893]=-122.189,[131619894]=-3.53597,[131619897]=-18.813,[131619900]=-9.85935,[131619902]=-28.2518,[131619903]=-105.104,[131619904]=-0.963836,[131619914]=-32.2875,[131619915]=-632.495,[131619916]=-35.11,[131619927]=3.04022,[131620224]=-208.488,[131620226]=-542.721,[131620227]=-213.652,[131620228]=-108.393,[131620229]=-219.81,[131620248]=-13.3546,[131620250]=-63.0546,[131620253]=-30.9118,[131620272]=-7.70395,[131620275]=-86.569,[131620276]=-42.2308,[131620281]=-14.3538,[131620298]=-7.01089,[131620299]=-228.553,[131620300]=-30.9933,[131620608]=-3.00086,[131620659]=-556.376,[131620992]=-575.402,[131620994]=-34.9048,[131620995]=-6.7596,[131620996]=-2.84499,[131620997]=-12.164,[131621016]=-1.09365,[131621040]=-29.8066,[131621043]=-24.2257,[131621067]=-330.993,[131621376]=-176.556,[131621378]=1.43647,[131621380]=-25.8282,[131621381]=-2.7011,[131622912]=-103.424,[131622913]=-75.543,[131622915]=-10.9923,[131622916]=-0.272513,[131622936]=-50.8893,[131622963]=-74.6618,[131623296]=-28.157,[131623297]=-34.7211,[131623298]=-2.12222,[131623299]=1.0531,[131623300]=-1.83243,[131623301]=-30.8019,[131623320]=-21.8066,[131623323]=-109.642,[131623344]=-53.907,[131623345]=-12.5466,[131623347]=-1.48667,[131623372]=-0.221067,[131623680]=-2.30291,[131623681]=-54.0652,[131623682]=-16.074,[131623683]=-25.2749,[131623685]=-0.477971,[131623692]=-8.05776,[131623728]=-0.396865,[131623731]=-14.3363,[131624064]=-49.6075,[131624065]=-63.4553,[131624066]=-61.7604,[131624067]=-12.5935,[131624068]=-49.7311,[131624088]=-4.245,[131624089]=-4.87871,[131624090]=-27.83,[131624092]=-22.8367,[131624093]=-16.4805,[131624112]=-78.4917,[131624115]=-1.14597,[131624117]=-63.4949,[131624121]=-3.19198,[131624139]=-43.4763,[131624140]=-20.9369,[131624448]=-59.1574,[131624449]=-45.9284,[131624450]=-52.8959,[131624451]=-54.7336,[131624452]=-58.4678,[131624453]=-58.7145,[131624472]=-109.343,[131624473]=-32.454,[131624474]=-12.6278,[131624475]=-2.30084,[131624476]=-14.9649,[131624496]=-51.1584,[131624497]=-69.8392,[131624498]=-74.1268,[131624499]=-62.6052,[131624500]=-50.5005,[131624501]=-98.5845,[131624522]=-4.96675,[131624523]=-2.51493,[131624832]=-66.4771,[131624833]=-22.5366,[131624834]=-47.5643,[131624835]=-22.931,[131624836]=-39.7529,[131624837]=-35.3116,[131624856]=-62.0824,[131624857]=-3.8355,[131624880]=-44.9264,[131624881]=-38.7281,[131624883]=-7.31292,[131624884]=-1.57669,[131624888]=-19.5702,[131624895]=-4.44738,[131624906]=-2.11858,[131624907]=-3.39259,[131625216]=-22.4411,[131625240]=-29.8346,[131625267]=-2.60547,[131625600]=-23.1637,[131625602]=5.49512,[131625624]=-8.99019,[131625627]=-0.476403,[131625663]=-42.4914,[131625984]=-10.6889,[131625989]=-39.5618,[131628672]=-50.3327,[131628673]=-2.23144,[131628674]=-15.8462,[131628675]=-9.64611,[131628676]=-1.23842,[131628696]=-23.8686,[131628727]=-4.46214,[131628747]=-30.5823,[131629056]=-26.7807,[131629057]=-13.659,[131629058]=-25.6596,[131629059]=-62.8736,[131629060]=-24.7886,[131629061]=-16.4931,[131629080]=-1.24615,[131629104]=-27.2477,[131629105]=-9.22012,[131629106]=-0.703351,[131629107]=-12.768,[131629131]=-1.5754,[131629440]=-29.9007,[131629441]=-10.5,[131629442]=-22.0637,[131629443]=-32.428,[131629444]=-0.538048,[131629445]=-15.4408,[131629464]=-33.1972,[131629488]=-2.03567,[131629489]=-12.8686,[131629491]=-1.15795,[131629516]=-1.52854,[131630208]=1.24713,[131630235]=-20.4956,[131630592]=-15.4577,[131645952]=15.5971,[131646336]=-0.92623,[131646340]=-2.49041,[131646341]=6.19289,[131646388]=-107.093,[131646389]=4.90629,[131646720]=-8.14775,[131647104]=-30.725,[131647106]=-4.27633,[131647107]=-2.57669,[131647152]=-13.568,[131647488]=-24.8185,[131647489]=-45.8567,[131647490]=-19.4942,[131647491]=-64.7936,[131647492]=-10.0997,[131647493]=-33.0547,[131647512]=-117.411,[131647536]=-3.21905,[131647872]=-3.37405,[131647873]=8.11268,[131647874]=-11.8556,[131647877]=-12.3708,[131648640]=6.66251,[131650944]=-4.31187,[131650948]=-10.2061,[131650968]=-31.5604,[131651328]=0.993681,[131651712]=3.9895,[131652096]=-27.3879,[131652097]=-12.6054,[131652098]=-16.7259,[131652144]=-35.8014,[131652145]=-7.83057,[131652147]=-60.1635,[131652480]=0.360312,[131652483]=-0.525686,[131652506]=-30.1825,[131652864]=-16.8936,[131653248]=6.86726,[131653253]=7.95564,[131656704]=-11.1087,[131656752]=-59.0856,[131656755]=-25.2607,[131656757]=-13.6744,[131657088]=-16.5312,[131661698]=39.2869,[131675139]=-49.7441,[131675520]=-56.5656,[131675522]=-10.1617,[131678980]=-2.53061,[131679744]=-35.2661,[131680128]=-1.51526,[131680129]=-1.46312,[131715456]=80.2861,[131715508]=33.276,[131716224]=16.63,[131716608]=11.0931,[131719680]=-0.182036,[131721216]=16.5142,[131728896]=-70.7827,[131728898]=6.85737,[131728899]=5.78138,[131728902]=-49.4663,[131728906]=-19.7713,[131728920]=6.83627,[131728946]=-0.958932,[131728947]=8.2609,[131728953]=-55.0381,[131728955]=-102.631,[131729280]=-28.8733,[131729283]=2.56902,[131729285]=1.89119,[131729286]=-48.155,[131729289]=-99.2083,[131729290]=-45.8046,[131729304]=0.138812,[131729330]=10.3488,[131729331]=-12.1667,[131729334]=-70.2225,[131729337]=-114.862,[131729338]=-78.4706,[131729339]=-35.6742,[131729355]=1.21957,[131729664]=6.62468,[131729666]=-1.53358,[131729667]=-8.32112,[131729688]=5.99308,[131729715]=-53.0371,[131729718]=-21.8717,[131729721]=-38.7195,[131730048]=-67.0983,[131730050]=-24.7012,[131730051]=-33.9993,[131730053]=-25.0051,[131730054]=-425.399,[131730056]=-114.877,[131730058]=-20.2961,[131730059]=-122.942,[131730072]=-42.2917,[131730096]=-1.80706,[131730098]=-32.9006,[131730099]=-44.619,[131730101]=-536.349,[131730102]=-121.263,[131730104]=-122.382,[131730105]=-474.628,[131730106]=-79.0283,[131730107]=-179.813,[131730111]=-1.27858,[131730123]=6.20619,[131730129]=-48.4417,[131730432]=-80.9679,[131730434]=-57.2553,[131730435]=-63.608,[131730436]=-55.4675,[131730437]=-44.0301,[131730438]=-145.351,[131730440]=-455.064,[131730441]=-66.3729,[131730442]=-167.922,[131730443]=-177.442,[131730456]=-2.62529,[131730458]=-26.1846,[131730459]=-74.554,[131730480]=-71.0364,[131730482]=-34.1202,[131730483]=-375.065,[131730484]=-76.866,[131730485]=-5.5918,[131730486]=-213.97,[131730488]=-212.95,[131730489]=-170.094,[131730490]=-350.752,[131730491]=-295.833,[131730495]=-92.2193,[131730506]=1.21106,[131730508]=-1.47625,[131730816]=-220.658,[131730818]=3.97489,[131730819]=2.51878,[131730820]=-17.3031,[131730822]=-123.049,[131730824]=-95.4467,[131730825]=-17.9218,[131730826]=-76.3191,[131730827]=-66.1032,[131730864]=-158.29,[131730866]=-10.2615,[131730867]=-54.0705,[131730870]=-127.194,[131730872]=-107.521,[131730873]=-65.2067,[131730874]=-28.3844,[131730875]=-4.07547,[131731200]=2.45633,[131731205]=-4.79332,[131731206]=-19.9388,[131731257]=-95.212,[131731584]=-6.54824,[131731586]=-9.10121,[131731590]=-44.3203,[131731608]=-60.5201,[131731634]=-1.09709,[131731635]=-289.133,[131731638]=-35.0515,[131731640]=-11.2275,[131731641]=-64.9267,[131731647]=-1.04804,[131731970]=-194.523,[131732019]=-17.044,[131733504]=0.442738,[131733510]=-26.6627,[131733512]=-7.66914,[131733555]=-30.1137,[131733558]=-9.14748,[131733561]=-14.1864,[131733585]=-28.8724,[131733888]=-0.653136,[131733889]=-23.5565,[131733890]=1.98859,[131733891]=-15.6017,[131733893]=-12.2288,[131733894]=-9.03223,[131733942]=-10.3667,[131733943]=-7.18374,[131733945]=-38.6559,[131733946]=-9.62372,[131733969]=-15.8774,[131734272]=-0.312028,[131734273]=-11.8527,[131734275]=-0.389856,[131734278]=-15.0963,[131734279]=-5.81441,[131734327]=-1.81529,[131734656]=-1.18664,[131734659]=-29.2692,[131734660]=2.22556,[131734662]=-33.1711,[131734663]=-10.0504,[131734664]=-25.3005,[131734665]=2.14669,[131734666]=-14.6427,[131734704]=1.33079,[131734707]=-66.3363,[131734710]=-29.441,[131734711]=-20.7735,[131734712]=-10.9168,[131734713]=-27.2964,[131734731]=-49.1153,[131735040]=-1.85464,[131735041]=-43.7194,[131735042]=-10.5359,[131735043]=-22.8607,[131735044]=-14.08,[131735045]=-2.95921,[131735046]=-65.0392,[131735047]=-18.9755,[131735048]=-68.7403,[131735050]=-6.34074,[131735064]=0.868294,[131735065]=-36.7804,[131735070]=3.39022,[131735090]=-3.45325,[131735091]=-13.5503,[131735094]=-71.5952,[131735095]=-16.3188,[131735096]=-55.8448,[131735097]=-42.395,[131735098]=-22.8358,[131735099]=-18.9584,[131735424]=-7.81576,[131735425]=-10.5521,[131735427]=-10.1455,[131735430]=-54.2921,[131735433]=-11.626,[131735448]=-14.1197,[131735475]=-13.9969,[131735478]=3.7028,[131735481]=-67.3152,[131735808]=3.03864,[131735813]=4.00421,[131735814]=-17.4634,[131735856]=-26.6416,[131735859]=3.79633,[131735865]=-8.14884,[131735889]=-22.3678,[131736192]=3.09602,[131736198]=-0.208353,[131736244]=2.31415,[131736248]=4.52509,[131736249]=-23.6125,[131736582]=-6.14264,[131739264]=-27.3534,[131739270]=-8.04614,[131739294]=-7.43724,[131739315]=1.36773,[131739321]=-10.3787,[131739345]=-21.3602,[131739648]=-0.588756,[131739649]=-11.8917,[131739650]=-5.70046,[131739654]=-40.9521,[131739655]=-6.60433,[131739659]=-10.1469,[131739672]=-26.9047,[131739681]=-4.30207,[131739702]=-13.1461,[131739703]=-17.245,[131739704]=-2.36312,[131739705]=-43.5439,[131739706]=-0.339836,[131739707]=-4.98459,[131740032]=-0.489067,[131740037]=-0.228351,[131740038]=-22.7797,[131740848]=-26.0921,[131740851]=-15.6872,[131741184]=-7.81545,[131756544]=10.1307,[131756547]=-61.4704,[131756592]=-70.0721,[131756616]=-333.547,[131756928]=-11.8547,[131756929]=-65.8882,[131756932]=-204.771,[131756952]=9.68042,[131756976]=-475.069,[131757312]=-19.0309,[131757696]=-55.216,[131757697]=-42.0018,[131757698]=-151.737,[131757699]=-2.42103,[131757701]=-75.2015,[131757720]=-0.314387,[131757768]=-134.194,[131757770]=-102.447,[131758080]=-121.419,[131758081]=-79.3773,[131758082]=-6.78703,[131758083]=-21.7891,[131758084]=-8.22264,[131758085]=-291.721,[131758104]=-185.168,[131758128]=-321.479,[131758129]=-51.3359,[131758131]=-6.58104,[131758464]=-4.622,[131758488]=-2.20989,[131758512]=-165.209,[131758848]=-46.8977,[131759232]=-41.4998,[131759234]=-11.2694,[131759256]=-103.381,[131759304]=-31.7588,[131761224]=-36.9982,[131761589]=-11.9637,[131761968]=-65.4851,[131761971]=-12.1173,[131762328]=-16.2979,[131762352]=-29.3247,[131762353]=-22.7768,[131762688]=9.49063,[131762690]=-1.05026,[131762691]=1.93391,[131762692]=-27.389,[131763072]=-12.0512,[131763073]=2.8327,[131763075]=-6.1748,[131763120]=-40.3514,[131763122]=-32.0726,[131763840]=0.734873,[131764224]=5.25285,[131766912]=-22.0201,[131766988]=-22.2509,[131767344]=-38.2055,[131767349]=-7.58171,[131767680]=5.7877,[131767728]=-1.84134,[131786112]=-2.99104,[131786115]=-21.519,[131789568]=-0.354498,[131790720]=-0.822644,[131790724]=-1.6705,[131795332]=-0.374277,[131825714]=-4.69835,[131826048]=58.6263,[131826052]=48.7378,[131826072]=-1.6273,[131826483]=-1.25024,[131827200]=64.3798,[131827204]=17.0018,[131827205]=16.9277,[131827250]=34.346,[131827251]=27.8292,[131831424]=1.29172,[131831808]=14.0926,[131831810]=29.9252,[131832192]=64.4047,[131836416]=7.7341,[131836800]=-0.419931,[131839488]=-31.8026,[131839490]=-16.9277,[131839512]=-2.16826,[131839539]=0.696377,[131839872]=-29.5058,[131839876]=4.54865,[131839877]=-18.7607,[131839896]=0.908493,[131839923]=-30.8874,[131839926]=-67.3285,[131839929]=-77.1259,[131839930]=-44.5837,[131839947]=-7.65364,[131840256]=-37.3736,[131840259]=-19.7058,[131840280]=1.94064,[131840284]=2.58369,[131840307]=-82.8163,[131840308]=0.664847,[131840640]=-13.7376,[131840642]=-342.184,[131840644]=-71.2739,[131840664]=-20.5633,[131840690]=-44.2225,[131840691]=-112.933,[131840694]=-15.6589,[131840696]=-22.2863,[131840697]=-54.6317,[131841024]=-58.9465,[131841026]=-69.7156,[131841027]=-39.7248,[131841028]=-53.7965,[131841029]=-46.8611,[131841050]=-0.670548,[131841074]=4.15758,[131841075]=-94.6371,[131841078]=-59.682,[131841080]=-55.9913,[131841081]=-62.558,[131841082]=-38.7665,[131841083]=-11.5735,[131841087]=-14.5219,[131841105]=-45.6846,[131841408]=-107.17,[131841410]=-237.07,[131841411]=-207.102,[131841412]=-14.8416,[131841432]=4.19262,[131841456]=-31.0213,[131841458]=-389.685,[131841459]=-373.103,[131841461]=-78.5083,[131841468]=-4.75201,[131841471]=-0.103105,[131841483]=-37.6171,[131841792]=2.23178,[131841796]=1.42766,[131842176]=-12.5874,[131842178]=3.78063,[131842180]=-10.2908,[131842228]=-218.658,[131842233]=-73.4351,[131842560]=-9.10878,[131842617]=-6.47164,[131844096]=-7.48059,[131844097]=-25.5923,[131844120]=-9.96923,[131844147]=-29.5888,[131844153]=-51.8165,[131844171]=-4.15022,[131844480]=-1.32386,[131844531]=-20.8779,[131844537]=-10.5128,[131844915]=1.89526,[131845249]=-9.2081,[131845305]=-15.5238,[131845307]=9.20146,[131845632]=-6.13037,[131845633]=-7.73827,[131845634]=-11.7563,[131845635]=-19.7629,[131845636]=-8.41272,[131845637]=-5.13024,[131845656]=-17.0782,[131845660]=-5.04979,[131845686]=-3.0091,[131845687]=-1.25836,[131845688]=-5.88566,[131845689]=-7.2957,[131845691]=-17.0598,[131845694]=-42.0418,[131845695]=-6.33433,[131845697]=-24.6571,[131845707]=-22.3847,[131846016]=-2.22196,[131846017]=-3.16685,[131846064]=-46.479,[131846067]=-1.59147,[131846070]=-8.08065,[131846073]=-8.29546,[131846074]=-0.662417,[131846451]=-7.10752,[131846786]=0.815121,[131847192]=-69.2252,[131849856]=2.01614,[131850240]=-12.0338,[131850288]=-9.85371,[131850289]=-3.30738,[131850291]=-34.0616,[131850624]=-4.90928,[131850627]=-0.50633,[131850675]=-3.76727,[131851443]=-10.342,[131851777]=-8.84139,[131867136]=3.34912,[131867140]=-81.9277,[131867520]=-37.4615,[131867521]=12.5928,[131867596]=-8.65956,[131868288]=-41.1155,[131868293]=-100.12,[131868337]=-1.95056,[131868723]=-33.8369,[131868744]=2.11863,[131869056]=-3.18769,[131869080]=9.15832,[131869104]=-6.79493,[131870208]=-354.428,[131872512]=-0.93585,[131873280]=4.16749,[131873328]=-30.0885,[131873329]=2.57014,[131873664]=-35.849,[131874460]=1.02223,[131877528]=-17.6933,[131877888]=-0.479209,[131877936]=-30.2192,[131877965]=7.56702,[131878320]=-29.2736,[131878344]=-25.6365,[131881731]=5.25439,[131882880]=19.7777,[131896704]=-34.8914,[131896752]=-7.11678,[131901313]=-3.75589,[131901360]=-1.29508,[131901363]=-0.952547,[131901386]=-1.13722,[131905920]=-3.76299,[131936640]=53.0956,[131937024]=34.434,[131937411]=-3.06468,[131937792]=65.7461,[131937794]=33.152,[131937795]=12.7986,[131937796]=-0.053892,[131937797]=29.0755,[131938181]=59.1673,[131940864]=-0.07425,[131940865]=-0.0511431,[131941248]=14.0057,[131941249]=11.3199,[131942016]=21.7923,[131942018]=20.0716,[131942020]=18.3797,[131942401]=13.6136,[131942404]=35.9849,[131942405]=8.45418,[131942784]=40.0624,[131942789]=15.6843,[131943169]=-0.806649,[131947008]=27.6827,[131947011]=-0.269736,[131947012]=-0.0414801,[131947392]=-0.306113,[131950080]=-17.107,[131950082]=-30.0647,[131950083]=-3.01215,[131950084]=-64.9741,[131950128]=-24.9411,[131950131]=0.503196,[131950155]=-4.45537,[131950464]=-272.661,[131950466]=-9.67198,[131950467]=-114.928,[131950468]=-46.1359,[131950469]=-71.9905,[131950488]=-501.102,[131950491]=-2.41095,[131950512]=-330.094,[131950515]=-213.183,[131950539]=-122.207,[131950848]=-412.835,[131950850]=-35.825,[131950851]=-77.7691,[131950852]=-90.4948,[131950853]=-92.8286,[131950899]=-584.278,[131950901]=-842.733,[131951232]=-97.8766,[131951234]=-316.063,[131951235]=-122.177,[131951236]=-260.23,[131951237]=-124.745,[131951256]=-23.1575,[131951258]=-67.5937,[131951260]=-13.7942,[131951280]=-101.079,[131951282]=-56.4442,[131951283]=-832.379,[131951284]=-75.7008,[131951285]=-252.836,[131951289]=-12.7022,[131951306]=-59.1147,[131951307]=-177.72,[131951308]=-45.6428,[131951616]=-293.125,[131951618]=-220.921,[131951619]=-163.071,[131951620]=-129.26,[131951621]=-281.742,[131951640]=-40.262,[131951642]=-14.8577,[131951643]=-59.944,[131951645]=-131.146,[131951664]=-33.9333,[131951666]=-266.247,[131951667]=-9.92283,[131951668]=-253.513,[131951673]=-3.63673,[131951674]=-89.2275,[131951691]=-96.2307,[131951692]=-348.909,[131952000]=-157.194,[131952002]=-128.726,[131952003]=-281.474,[131952004]=-233.613,[131952005]=-67.4649,[131952024]=-30.2149,[131952026]=-842.697,[131952027]=-23.1526,[131952028]=-70.294,[131952048]=-19.2567,[131952050]=-102.89,[131952051]=-89.5791,[131952052]=-17.5068,[131952053]=-156.644,[131952063]=-16.7932,[131952074]=-3.8238,[131952075]=-31.8468,[131952384]=-25.1264,[131952386]=-60.8401,[131952408]=-8.96415,[131952459]=-11.873,[131952768]=-38.7973,[131952770]=-44.9311,[131952772]=-22.5541,[131952773]=-20.2648,[131952819]=-15.6977,[131953152]=-177.438,[131953154]=-388.224,[131953155]=-8.60847,[131953157]=-3.56096,[131953176]=-18.021,[131954688]=-71.6336,[131954689]=-6.97813,[131954690]=-2.94029,[131954691]=-7.55969,[131954693]=-3.91104,[131954736]=-12.4492,[131954739]=-99.2506,[131954763]=-50.5431,[131955072]=-26.2968,[131955073]=1.44496,[131955074]=-11.2726,[131955077]=-23.0275,[131955120]=-0.203568,[131955121]=-0.805907,[131955122]=-34.5078,[131955123]=-8.36958,[131955147]=-34.7931,[131955456]=-48.9499,[131955457]=-1.87769,[131955459]=-0.351698,[131955460]=-7.88392,[131955461]=-1.98677,[131955480]=-16.553,[131955504]=-0.626085,[131955507]=-0.990679,[131955840]=-33.038,[131955841]=-37.5841,[131955842]=-58.7852,[131955843]=-9.38921,[131955844]=-5.2126,[131955845]=-5.60812,[131955864]=-15.3387,[131955888]=-88.3261,[131955892]=-3.13637,[131955894]=2.77035,[131955897]=-6.26694,[131955914]=-5.60927,[131955915]=-93.4405,[131956224]=-43.3357,[131956225]=-36.483,[131956226]=-25.4362,[131956227]=-31.8237,[131956228]=-45.7836,[131956229]=-37.6894,[131956248]=-2.11272,[131956260]=-51.0642,[131956272]=-5.26128,[131956273]=-92.895,[131956274]=-29.7595,[131956275]=-3.37099,[131956276]=-21.0011,[131956277]=-22.873,[131956281]=-19.2816,[131956287]=-4.0567,[131956298]=-1.28408,[131956299]=-56.9612,[131956300]=-11.9122,[131956608]=-25.2039,[131956609]=-33.304,[131956610]=-24.6205,[131956611]=-14.016,[131956612]=-35.8883,[131956613]=-9.42646,[131956632]=-42.7422,[131956633]=-34.9296,[131956635]=-72.822,[131956656]=-6.76115,[131956657]=-1.688,[131956658]=-22.3921,[131956659]=-2.82131,[131956660]=-13.364,[131957376]=-29.5674,[131957377]=-0.3306,[131957403]=-8.07315,[131957427]=-3.89149,[131957452]=-51.9964,[131957761]=-2.22255,[131960448]=-30.6104,[131960449]=-18.8379,[131960450]=-10.8599,[131960452]=-0.772135,[131960500]=-6.7547,[131960832]=-37.5044,[131960833]=-14.1417,[131960834]=-63.4116,[131960835]=-27.6972,[131960836]=-27.9434,[131960837]=-82.7188,[131960856]=-7.08705,[131960880]=-8.6805,[131960883]=-18.6252,[131960907]=-40.0465,[131960919]=-15.6795,[131961216]=-55.8757,[131961217]=-2.38394,[131961218]=-1.34461,[131961219]=-3.3013,[131961220]=-9.58599,[131961221]=-1.51224,[131961244]=-17.4849,[131961264]=-12.3791,[131961267]=-35.2333,[131961291]=-0.965251,[131961651]=-10.2294,[131962368]=-11.6776,[131977728]=-50.8379,[131977729]=3.75303,[131978112]=-28.7082,[131978113]=-10.0009,[131978114]=-184.608,[131978116]=-123.296,[131978136]=-64.9888,[131978501]=4.55056,[131978880]=-30.3084,[131978882]=-3.66841,[131978956]=-19.0075,[131979264]=-102.86,[131979265]=-76.9173,[131979266]=-9.33927,[131979267]=-3.01676,[131979268]=-14.5525,[131979269]=-52.2979,[131979312]=-48.8169,[131979313]=-35.0826,[131979648]=-323.969,[131979650]=-17.0482,[131979651]=-1.08699,[131979652]=-9.84296,[131979653]=-57.5057,[131979674]=-55.8729,[131980416]=-108.214,[131980419]=-56.1654,[131982720]=-1.17311,[131983489]=10.5466,[131983512]=-4.05033,[131983872]=-9.39811,[131983873]=5.54582,[131983875]=-3.44691,[131983876]=-1.07703,[131984258]=24.5977,[131984259]=5.50713,[131984260]=3.21475,[131984305]=-30.3172,[131985024]=1.0453,[131985028]=-0.236957,[131988480]=3.56093,[131988481]=-19.8914,[131988484]=9.86972,[131988528]=-2.37992,[131993472]=-6.93714,[132006144]=-68.3505,[132007296]=-9.5044,[132007298]=-44.441,[132007301]=-5.87212,[132007347]=-19.1871,[132011520]=-3.57824,[132011908]=-1.44998,[132011979]=-2.06239,[132016512]=-0.650446,[132047232]=-55.4212,[132048000]=6.53033,[132048004]=2.93282,[132048389]=-9.91947,[132048768]=-7.49839,[132051840]=16.6432,[132060672]=-0.0187619,[132060678]=-12.899,[132060679]=-25.3113,[132060729]=-9.79874,[132060732]=-842.668,[132061060]=1.17987,[132061062]=-141.339,[132061113]=-142.812,[132061119]=0.860524,[132061824]=-615.12,[132061825]=-77.4896,[132061826]=-30.5297,[132061827]=-16.8133,[132061831]=-125.233,[132061848]=-34.4319,[132061849]=3.33822,[132061872]=-46.8667,[132061875]=-105.7,[132061879]=-17.9138,[132061886]=10.7607,[132061899]=-1.47903,[132062208]=-268.561,[132062209]=-248.739,[132062210]=-59.7315,[132062212]=-8.67192,[132062214]=-163.164,[132062215]=-61.7969,[132062216]=-204.835,[132062219]=-13.8606,[132062232]=-0.410843,[132062256]=-67.2644,[132062257]=-361.342,[132062259]=-105.058,[132062260]=-30.2324,[132062262]=-343.638,[132062263]=-64.0923,[132062264]=-111.385,[132062265]=-133.478,[132062267]=-33.9676,[132062270]=-1.16564,[132062271]=2.06703,[132062592]=-19.9927,[132062593]=-9.23766,[132062594]=-98.1596,[132062596]=-6.07997,[132062598]=-115.389,[132062599]=-56.9625,[132062643]=-33.7082,[132062645]=-2.68612,[132062649]=-89.0387,[132062651]=-6.74444,[132063039]=-3.09396,[132063360]=-123.61,[132063744]=-92.8025,[132065286]=-53.8753,[132065337]=-65.049,[132065726]=-0.221857,[132066054]=-66.9783,[132066432]=-17.2304,[132066433]=-0.444579,[132066438]=-7.65715,[132066512]=-6.76938,[132066816]=-44.237,[132066817]=-0.802295,[132066818]=-0.103512,[132066822]=-23.0711,[132066823]=-30.588,[132066824]=-19.3964,[132066864]=-0.104458,[132066867]=-5.85317,[132066873]=-13.6154,[132066879]=-6.75285,[132067206]=-10.2451,[132067208]=-29.3768,[132067275]=-7.72677,[132067590]=-29.2064,[132067642]=-39.9625,[132068025]=-14.6226,[132068358]=-38.8513,[132068360]=-53.1867,[132071040]=-0.101071,[132071046]=-2.03976,[132071115]=0.895524,[132071424]=-3.67949,[132071425]=-11.6831,[132071475]=-23.0226,[132071481]=-7.42357,[132071808]=1.24836,[132071817]=-9.72992,[132072192]=-8.42189,[132089088]=-33.6283,[132089472]=-167.582,[132089523]=-6.47451,[132089856]=-1.59594,[132089857]=-417.543,[132089880]=-8.73308,[132090240]=-3.32969,[132090264]=-23.836,[132090288]=-2.21201,[132092928]=-126.884,[132094080]=-38.1263,[132094128]=-7.19392,[132095616]=-19.4144,[132098688]=-14.1592,[132157440]=11.14,[132157824]=-64.0223,[132157825]=4.71365,[132158592]=11.4497,[132158976]=6.84306,[132158979]=0.931297,[132162432]=-0.366275,[132171264]=-20.8699,[132171315]=-19.1989,[132171650]=-29.4926,[132171699]=-417.534,[132172032]=-0.852459,[132172033]=0.0180403,[132172035]=-176.554,[132172080]=-69.7119,[132172081]=-46.2156,[132172083]=-15.1085,[132172084]=-22.8997,[132172095]=0.685345,[132172416]=-30.1614,[132172417]=-26.0609,[132172419]=-16.4219,[132172466]=-57.3339,[132172467]=-66.1842,[132172469]=-15.6667,[132172473]=-48.8002,[132172503]=-18.0592,[132172800]=-40.2424,[132172801]=-99.79,[132172802]=-67.4488,[132172803]=-142.537,[132172804]=-364.744,[132172805]=-7.7434,[132172848]=-61.0492,[132172849]=-72.6658,[132172850]=-43.0492,[132172851]=-6.15808,[132172852]=-9.55757,[132172853]=-95.8108,[132172857]=-36.6448,[132172860]=-0.885426,[132172863]=-4.53578,[132172864]=-9.40744,[132173184]=-25.2171,[132173185]=-69.2495,[132173186]=-166.337,[132173187]=-279.873,[132173188]=-18.6818,[132173190]=-5.08972,[132173208]=-4.89606,[132173232]=-14.5261,[132173233]=-82.5541,[132173234]=-5.87494,[132173235]=-8.92873,[132173259]=-14.6,[132173568]=-2.21995,[132173569]=-22.6246,[132173573]=-30.7741,[132173955]=-45.705,[132174001]=-5.31871,[132174003]=-417.537,[132174005]=-6.9827,[132174015]=-52.3429,[132174336]=-1.62152,[132174337]=-4.13736,[132174389]=-23.7621,[132175872]=-2.25419,[132175923]=-14.0935,[132176256]=-13.1406,[132176257]=-4.82085,[132176259]=-1.58983,[132176304]=-1.86972,[132176307]=-15.4481,[132176640]=-10.597,[132176693]=-1.35712,[132177024]=-14.6033,[132177025]=-14.0502,[132177026]=-0.202667,[132177072]=-3.32781,[132177075]=-2.58664,[132177105]=-5.77454,[132177408]=-1.49449,[132177409]=-51.4054,[132177410]=-4.28171,[132177411]=-7.2181,[132177412]=-4.53644,[132177413]=-8.7167,[132177414]=-7.64148,[132177456]=-29.1106,[132177457]=-49.7825,[132177458]=-20.5642,[132177459]=-33.8619,[132177460]=-29.2111,[132177461]=-62.2507,[132177471]=-22.4373,[132177792]=-4.51266,[132177793]=-26.2019,[132177795]=-2.52704,[132177816]=-13.3227,[132177842]=-1.63611,[132177843]=-35.2255,[132177849]=-5.85391,[132178560]=-45.6563,[132178995]=-0.365605,[132181632]=-7.53615,[132181633]=-0.990096,[132181683]=-1.28513,[132181689]=-3.40367,[132182016]=-0.938641,[132182067]=-1.41143,[132182091]=-0.367366,[132182400]=-2.02676,[132182402]=-0.467642,[132182403]=-0.571988,[132182451]=-40.614,[132199320]=-44.7129,[132200448]=-93.5933,[132200449]=-153.71,[132200832]=-277.282,[132200834]=-3.36837,[132204288]=-61.9365,[132204289]=-28.0297,[132204672]=-9.51368,[132205057]=-40.6064,[132205440]=-106.186,[132210048]=-18.7968,[132227328]=-0.759824,[132228480]=-16.109,[132231936]=-8.05208,[132268032]=16.1109,[132269184]=17.8488,[132269573]=5.89674,[132273796]=3.67983,[132274176]=2.42319,[132281856]=-138.936,[132281857]=-57.1106,[132281908]=-4.80159,[132282240]=-157.559,[132282241]=-86.3894,[132282242]=-100.773,[132282243]=-1.57689,[132282244]=-77.5234,[132282264]=-119.826,[132282288]=-270.8,[132282289]=-23.4381,[132282291]=-53.5669,[132282624]=-302.624,[132282625]=-62.7916,[132282627]=-24.6203,[132282672]=-25.5136,[132282673]=-69.5983,[132282675]=-70.9347,[132283008]=-647.983,[132283009]=-190.048,[132283010]=-103.833,[132283011]=-59.0329,[132283012]=-52.8932,[132283013]=-71.7034,[132283020]=-80.2995,[132283032]=-206.494,[132283033]=-5.58955,[132283056]=-36.887,[132283057]=-32.3138,[132283058]=-7.86252,[132283059]=-15.8031,[132283065]=-73.1471,[132283083]=-28.3854,[132283392]=-146.412,[132283393]=-112.691,[132283394]=-114.45,[132283395]=-94.7992,[132283396]=-57.7833,[132283397]=-243.45,[132283404]=-48.3484,[132283416]=-141.622,[132283417]=-7.9014,[132283418]=-188.037,[132283432]=-1.51809,[132283440]=-86.0539,[132283441]=-139.534,[132283442]=-262.346,[132283443]=-158.28,[132283444]=-40.0978,[132283445]=-96.4574,[132283466]=-91.2426,[132283467]=-109.163,[132283468]=-17.4763,[132283776]=-246.914,[132283777]=-155.396,[132283778]=-261.794,[132283779]=-58.767,[132283780]=-48.6126,[132283781]=-177.392,[132283788]=-6.95789,[132283800]=-3.48274,[132283801]=-5.55306,[132283824]=-6.64266,[132283827]=-88.9032,[132283839]=-0.337513,[132283851]=-236.317,[132284160]=-2.37709,[132284161]=-0.083585,[132284235]=-2.86241,[132284544]=-494.889,[132284545]=-0.0575984,[132284568]=-78.5092,[132284592]=0.833238,[132284593]=-356.248,[132284595]=-46.8987,[132284928]=-9.02129,[132284929]=0.299734,[132284979]=-44.3378,[132286464]=-20.3569,[132286465]=-0.402885,[132286469]=-8.27698,[132286488]=-0.649025,[132286513]=-9.37013,[132286848]=-32.3342,[132286849]=-55.8239,[132286850]=-0.6776,[132286851]=-8.14531,[132286852]=-55.8923,[132286853]=-0.221937,[132286872]=-0.220465,[132286896]=-13.3767,[132286897]=-16.6063,[132286899]=-35.9167,[132286900]=-18.367,[132286923]=-35.5729,[132287232]=-16.4175,[132287616]=-62.8263,[132287617]=-3.30176,[132287618]=-2.44589,[132287619]=-12.4791,[132287620]=-16.9197,[132287621]=-7.66307,[132287645]=0.206561,[132287664]=-24.1312,[132287665]=-16.71,[132287667]=-67.4445,[132287691]=-3.26513,[132288000]=-57.3742,[132288001]=-59.4557,[132288002]=-71.5603,[132288003]=-54.7615,[132288004]=-58.7109,[132288005]=-37.258,[132288024]=-7.09925,[132288025]=-63.1779,[132288027]=-0.868347,[132288048]=-49.8322,[132288049]=-87.6132,[132288050]=-43.7195,[132288051]=-49.7246,[132288052]=-24.6151,[132288053]=-23.2394,[132288075]=-1.86505,[132288384]=-25.3158,[132288385]=-3.2136,[132288386]=-35.0776,[132288387]=-26.7329,[132288388]=-33.1144,[132288389]=-36.3096,[132288408]=-66.1883,[132288409]=-1.08486,[132288433]=0.387837,[132288434]=-3.05216,[132288435]=-28.4426,[132288437]=-22.2186,[132288459]=-9.31396,[132288471]=-10.4987,[132289200]=0.0613907,[132289203]=-104.985,[132289536]=-13.544,[132289537]=-0.137994,[132292224]=-2.60947,[132292225]=-0.409137,[132292226]=-2.3802,[132292228]=-0.155308,[132292248]=0.00664731,[132292275]=-30.5528,[132292608]=-17.7872,[132292609]=-1.09798,[132292610]=-0.986993,[132292611]=-13.0586,[132292613]=-1.17099,[132292658]=-2.18374,[132292659]=-13.1664,[132292671]=-2.97662,[132292673]=-17.3299,[132292683]=-3.16146,[132292684]=-3.37697,[132292992]=-7.58617,[132292993]=-35.6641,[132292994]=-11.6074,[132292996]=-0.990652,[132293040]=-1.60687,[132293067]=-0.525221,[132310656]=-4.37112,[132310658]=-109.972,[132311040]=-556.384,[132311041]=-15.0228,[132311472]=-11.3275,[132314496]=-82.3868,[132315648]=-0.626452,[132316032]=-50.7077,[132316036]=-44.6934,[132339072]=-184.908,[132339073]=-5.53523,[132342532]=-0.109584,[132342533]=-0.562357,[132343680]=-5.93001,[132343681]=-15.679,[132343682]=-11.0722,[132343685]=-2.15887,[132379776]=28.4052,[132380160]=-6.90623,[132380161]=-3.6221,[132384768]=-7.30672,[132384769]=0.108866,[132392448]=3.40613,[132392450]=-3.08586,[132392452]=9.54948,[132392454]=-168.154,[132392499]=7.15097,[132392503]=-19.557,[132392505]=-128.891,[132392832]=-0.779836,[132392843]=-69.6234,[132392856]=-117.064,[132392883]=-54.9642,[132392886]=-50.6381,[132392887]=-39.1143,[132392889]=-242.306,[132392890]=-46.4588,[132392907]=5.32861,[132393216]=9.16688,[132393222]=-43.6306,[132393223]=-48.2865,[132393270]=-22.1595,[132393271]=-28.7187,[132393273]=-51.4438,[132393275]=-38.1149,[132393600]=-448.274,[132393601]=-31.3601,[132393602]=-272.31,[132393603]=-169.951,[132393606]=-324.135,[132393607]=-90.642,[132393608]=-133.594,[132393610]=-10.9927,[132393611]=-139.484,[132393625]=-2.04437,[132393648]=-62.9979,[132393649]=-204.377,[132393651]=-93.0931,[132393652]=-20.5788,[132393654]=-97.9362,[132393655]=-71.9785,[132393657]=-180.435,[132393658]=-83.2358,[132393984]=-47.5361,[132393985]=-124.897,[132393986]=-8.94312,[132393987]=-2.06889,[132393988]=-8.40678,[132393989]=-17.3621,[132393990]=-172.608,[132393991]=-336.573,[132393992]=-362.978,[132393993]=-48.6685,[132393994]=-118.224,[132393995]=-23.8445,[132394008]=-1.31251,[132394013]=-36.4108,[132394032]=-7.90567,[132394034]=-0.167548,[132394035]=-43.9945,[132394036]=-48.4883,[132394038]=-77.1253,[132394039]=-80.1248,[132394040]=-512.773,[132394041]=-135.734,[132394042]=-115.668,[132394043]=-120.518,[132394059]=4.34181,[132394368]=-209.702,[132394371]=-121.059,[132394373]=-345.852,[132394374]=-28.2665,[132394375]=-100.618,[132394376]=-144.201,[132394416]=-55.5313,[132394418]=-30.1138,[132394419]=-90.9126,[132394420]=-41.7217,[132394421]=-83.8559,[132394422]=-9.69484,[132394423]=-25.2746,[132394425]=-55.0017,[132394443]=-22.0628,[132394752]=-386.032,[132394758]=-34.641,[132394803]=-25.6869,[132394809]=-144.983,[132395136]=-110.17,[132395137]=1.61069,[132395144]=8.20703,[132395187]=-8.26719,[132395190]=-0.0913014,[132395193]=-142.243,[132395520]=-34.1605,[132395525]=-8.48088,[132395526]=-0.0977549,[132395571]=-19.1555,[132397107]=-40.0288,[132397137]=-68.899,[132397440]=-1.06724,[132397824]=-0.28398,[132397899]=-0.323428,[132398208]=4.65715,[132398214]=-6.39443,[132398215]=-18.1726,[132398216]=-7.85295,[132398217]=-25.6241,[132398234]=-0.513624,[132398262]=-41.1185,[132398263]=-10.117,[132398264]=-3.36312,[132398265]=-79.6741,[132398283]=1.86095,[132398592]=-8.03642,[132398593]=-4.55318,[132398594]=-8.48586,[132398597]=0.597038,[132398598]=-45.1425,[132398599]=-41.5527,[132398600]=-16.604,[132398616]=0.824772,[132398641]=-14.4308,[132398643]=-30.2531,[132398646]=-15.5764,[132398647]=-3.16071,[132398649]=-16.6477,[132398976]=-15.3454,[132398977]=-28.9103,[132398982]=-12.5849,[132399027]=1.87193,[132399028]=-44.1566,[132399030]=-19.4411,[132399032]=-6.49523,[132399033]=-11.4479,[132399360]=3.27862,[132399368]=-10.7978,[132399369]=-0.420418,[132399411]=4.98269,[132399744]=-0.211979,[132399750]=-0.573766,[132399798]=1.15207,[132399801]=-0.69841,[132400128]=0.27599,[132400130]=6.5162,[132400152]=0.244502,[132402822]=-30.6866,[132402823]=-21.2895,[132402871]=-0.356559,[132402875]=-23.1041,[132403206]=-35.6496,[132403209]=-12.4942,[132403211]=-7.54005,[132403224]=3.26348,[132403257]=-6.24474,[132403258]=-5.40638,[132403588]=1.3983,[132403635]=2.46373,[132404019]=-43.8575,[132420096]=-322.778,[132420100]=-46.1385,[132420552]=-68.4024,[132421248]=-134.216,[132421249]=-137.321,[132421251]=-60.6078,[132421272]=-112.363,[132421632]=-301.856,[132421633]=-56.5572,[132421634]=-3.51917,[132421658]=-348.082,[132421680]=-8.47907,[132422016]=-632.41,[132422017]=-31.4838,[132422018]=-80.108,[132425092]=-0.384404,[132425856]=-22.0272,[132425904]=-106.027,[132425905]=-1.92588,[132426240]=-12.9019,[132426242]=-0.51496,[132426624]=-15.4558,[132430848]=-53.6113,[132430850]=-54.2608,[132449664]=-7.80006,[132449667]=-4.79563,[132450816]=-6.85804,[132453120]=-0.408185,[132453121]=-1.10834,[132454272]=-0.829664,[132454273]=-8.7259,[132454275]=-2.40386,[132454277]=-1.67173,[132489600]=-1.08174,[132489601]=10.3034,[132489603]=3.83885,[132490752]=13.2319,[132490757]=23.2787,[132491139]=19.7578,[132493824]=-0.168446,[132493829]=-0.150334,[132495360]=0.0278971,[132495746]=23.9868,[132499584]=0.0186497,[132499968]=0.0959023,[132499971]=0.198862,[132500352]=0.492981,[132503040]=-5.77755,[132503041]=-160.241,[132503091]=-474.648,[132503115]=-8.77074,[132503424]=-9.43143,[132503425]=-61.2479,[132503427]=0.242543,[132503428]=-10.6584,[132503472]=-41.0599,[132503475]=-93.1786,[132503481]=-57.9892,[132503482]=-12.4095,[132503865]=-13.8865,[132504192]=-5.97321,[132504193]=-242.847,[132504194]=-5.07477,[132504195]=-397.152,[132504196]=-7.5387,[132504197]=-41.6338,[132504198]=-57.1582,[132504218]=-3.17672,[132504240]=-49.6564,[132504242]=-0.313525,[132504243]=-1.50296,[132504244]=-29.5145,[132504246]=-26.7768,[132504249]=-49.6908,[132504267]=-11.8519,[132504576]=-40.5315,[132504577]=-342.406,[132504578]=-421.513,[132504579]=-127.541,[132504580]=-40.2933,[132504581]=-61.5219,[132504582]=-88.7824,[132504600]=-40.3041,[132504624]=-341.715,[132504625]=-48.4167,[132504626]=-64.5123,[132504627]=-765.646,[132504628]=-2.46963,[132504629]=-476.969,[132504630]=-79.673,[132504631]=-61.9522,[132504632]=-37.031,[132504633]=-38.8153,[132504634]=-26.8445,[132504651]=-4.14699,[132504652]=-1.99243,[132504657]=-60.813,[132504960]=-54.5589,[132504961]=-274.792,[132504962]=-2.08724,[132504963]=-23.3849,[132504964]=-43.3476,[132504965]=-2.40252,[132504966]=-29.2442,[132504967]=-4.91022,[132504984]=-18.392,[132505009]=-3.40965,[132505011]=-8.93122,[132505014]=-62.8794,[132505016]=-26.9759,[132505034]=-2.49396,[132505035]=0.459455,[132505368]=-13.0766,[132505419]=-16.7418,[132505776]=-291.346,[132505779]=-421.327,[132505785]=-55.4266,[132506112]=0.200024,[132506188]=-0.899569,[132507648]=0.166155,[132508032]=-0.210594,[132508033]=-23.8851,[132508418]=-10.4322,[132508800]=-24.871,[132508801]=-0.402952,[132508802]=-2.62718,[132508804]=6.74354,[132508848]=-62.0913,[132508849]=-42.6348,[132508851]=-122.12,[132508854]=1.55039,[132508857]=-38.4911,[132508875]=-18.9659,[132509184]=-50.9403,[132509185]=-11.5628,[132509186]=-17.2616,[132509187]=-7.69794,[132509208]=-0.426212,[132509232]=-12.9822,[132509235]=-2.60116,[132509238]=-51.784,[132509241]=-19.3471,[132509259]=-12.404,[132509265]=-13.7147,[132509568]=-19.3943,[132509569]=-11.0275,[132509570]=-5.44603,[132509619]=-5.59627,[132509622]=-54.5969,[132509625]=-14.6368,[132510720]=-2.06698,[132513408]=-26.6976,[132513459]=-21.7483,[132513483]=-13.903,[132513792]=-0.517016,[132513793]=-0.459841,[132513797]=-0.568903,[132513843]=-36.5114,[132514176]=-11.6675,[132514177]=-40.685,[132514968]=0.908479,[132531456]=-91.0043,[132531840]=-81.1883,[132532224]=-147.702,[132532225]=-238.707,[132532226]=-19.4725,[132532227]=-76.647,[132532248]=-8.73204,[132532272]=-33.2516,[132533376]=-40.4137,[132536453]=-2.49259,[132536472]=-36.3974,[132536832]=-141.149,[132536833]=-35.7978,[132537216]=-25.8364,[132546432]=2.90867,[132560256]=-3.13554,[132564866]=-4.86495,[132569472]=-1.10552,[132569477]=-5.31386,[132600192]=-3.64471,[132600576]=31.0767,[132600965]=9.34507,[132601344]=36.5353,[132601728]=19.6428,[132604416]=-0.126194,[132605568]=-4.25194,[132605569]=4.28254,[132606336]=21.0018,[132606722]=-1.00091,[132610560]=0.983398,[132613632]=-437.059,[132613633]=-6.8796,[132613634]=-4.1513,[132613635]=-196.485,[132613636]=-4.88289,[132613656]=-33.9434,[132613658]=-204.798,[132613680]=-12.7568,[132613683]=-124.025,[132613686]=-16.3786,[132614016]=-98.2814,[132614017]=-48.1146,[132614018]=-37.7424,[132614019]=-22.9669,[132614020]=-15.7367,[132614021]=-27.0072,[132614040]=-666.083,[132614045]=-7.19694,[132614067]=-306.656,[132614068]=0.355484,[132614079]=0.179933,[132614090]=-95.9324,[132614091]=-82.7122,[132614092]=-102.727,[132614400]=-509.403,[132614401]=-48.6097,[132614403]=-5.25448,[132614404]=-1.23881,[132614424]=-158.808,[132614425]=0.949012,[132614451]=-153.652,[132614474]=1.19385,[132614475]=-0.327972,[132614784]=-409.69,[132614785]=-82.0801,[132614786]=-45.1954,[132614787]=-106.713,[132614788]=-86.5592,[132614789]=-109.091,[132614832]=-234.341,[132614835]=-29.7234,[132614837]=-18.1383,[132614858]=-23.1114,[132614859]=-202.451,[132615168]=-202.16,[132615169]=-74.4852,[132615170]=-94.4439,[132615171]=-108.087,[132615172]=-60.9983,[132615173]=-108.949,[132615192]=-126.443,[132615194]=-18.762,[132615197]=-7.34029,[132615216]=-508.749,[132615217]=-501.422,[132615218]=-57.1842,[132615219]=-847.105,[132615220]=-194.461,[132615221]=-268.701,[132615231]=-5.96101,[132615242]=-5.22176,[132615243]=-331.399,[132615244]=-53.3047,[132615552]=-87.2122,[132615553]=-183.32,[132615554]=-158.734,[132615555]=-30.1411,[132615556]=-39.8599,[132615557]=-31.4675,[132615569]=-8.0172,[132615576]=0.613963,[132615600]=-26.9445,[132615601]=-5.11327,[132615602]=-8.41343,[132615603]=-450.719,[132615604]=-85.3563,[132615614]=1.6427,[132615626]=-3.70644,[132615937]=0.123765,[132615987]=-20.8473,[132616320]=-142.798,[132616344]=-11.8339,[132616371]=-28.7714,[132616704]=-57.4839,[132616708]=-6.49217,[132616752]=-56.3787,[132618240]=-13.2291,[132618243]=-0.76275,[132618264]=-6.98396,[132618314]=-6.84657,[132618315]=-51.305,[132618624]=-4.78469,[132618625]=-28.8193,[132618626]=-16.9209,[132618648]=-46.2108,[132618672]=-3.99778,[132618675]=-1.54527,[132619008]=-0.977587,[132619059]=-0.208388,[132619392]=-14.1142,[132619393]=-20.6975,[132619394]=-7.26533,[132619395]=-44.7638,[132619396]=-34.2804,[132619397]=-18.6193,[132619446]=4.45133,[132619467]=-44.1556,[132619776]=-25.507,[132619777]=-12.9446,[132619778]=-52.7739,[132619779]=-27.422,[132619780]=-16.9273,[132619781]=-15.4715,[132619800]=-1.42052,[132619801]=-14.2396,[132619802]=-71.4101,[132619824]=-43.8679,[132619826]=-28.0585,[132619827]=-80.6674,[132619828]=-74.0441,[132619850]=-56.6367,[132619851]=-18.5836,[132620160]=-60.8304,[132620161]=-53.8941,[132620162]=-15.5531,[132620163]=-28.3914,[132620164]=-11.899,[132620165]=-1.49208,[132620184]=-1.15146,[132620208]=-45.93,[132620209]=-19.1134,[132620210]=-20.1865,[132620211]=-9.73324,[132620235]=-49.1427,[132620928]=-5.06325,[132620979]=-4.96071,[132621314]=-6.53732,[132624000]=-38.4681,[132624001]=-0.186399,[132624002]=-49.8512,[132624003]=-0.725867,[132624384]=-8.11035,[132624385]=-4.45377,[132624386]=-33.2309,[132624387]=-4.96188,[132624388]=-1.12381,[132624408]=-9.37125,[132624435]=-41.6374,[132624459]=-15.1275,[132624768]=-11.3037,[132624769]=-5.23777,[132624773]=-0.40756,[132624819]=-28.7886,[132641280]=-42.8803,[132641305]=-61.453,[132641664]=-411.146,[132642432]=-180.107,[132642433]=-46.8882,[132642816]=-11.1402,[132642817]=-44.2109,[132642818]=-11.5988,[132642840]=-154.727,[132643200]=-62.417,[132643584]=-62.4297,[132645888]=-0.406404,[132646656]=-0.474802,[132647041]=-1.36127,[132647424]=-27.1024,[132647425]=-27.3628,[132647427]=-1.46135,[132647808]=-1.5419,[132647832]=-34.3599,[132670851]=-5.53679,[132670853]=-10.2588,[132724614]=-63.9649,[132724992]=-36.2214,[132725376]=-0.739398,[132725377]=-45.7839,[132725382]=-143.187,[132725427]=-106.1,[132725760]=-24.0086,[132725766]=-387.894,[132725767]=-115.368,[132725771]=-153.72,[132726144]=-201.626,[132726145]=-45.9479,[132726147]=-11.3994,[132726150]=-42.8213,[132726528]=-69.6869,[132730368]=-18.4077,[132730374]=-24.4838,[132730419]=-13.8911,[132734667]=-5.06377,[132735360]=-6.67468,[132759552]=-25.8007,[132825600]=0.0809465,[132834816]=-100.714,[132834819]=-13.9118,[132834821]=-76.0764,[132834867]=-68.7772,[132835200]=-1.77879,[132835206]=-48.1143,[132835248]=-2.91255,[132835249]=-68.8642,[132835251]=-7.43503,[132835633]=-72.0283,[132835968]=-37.2954,[132835969]=-207.215,[132835970]=-86.5487,[132835972]=-128.194,[132835973]=-15.5624,[132836016]=-77.9168,[132836017]=-32.1461,[132836018]=-25.5668,[132836019]=-74.4863,[132836020]=-39.3896,[132836021]=-4.48351,[132836352]=-57.0461,[132836353]=-80.5924,[132836354]=-50.8493,[132836355]=-24.1754,[132836356]=-3.19428,[132836400]=-328.945,[132836401]=-4.82805,[132836402]=-39.5764,[132836403]=-127.575,[132836405]=-156.879,[132836427]=-76.3083,[132836736]=-5.89632,[132836737]=-48.9113,[132836738]=-74.2994,[132836739]=-110.438,[132836784]=-7.19783,[132836785]=-3.68333,[132836787]=-96.5402,[132837171]=-24.202,[132837173]=-30.5133,[132837504]=-474.637,[132837507]=-13.6763,[132837555]=-13.4287,[132839859]=-41.0617,[132840243]=-17.0501,[132840576]=-60.7482,[132840577]=-27.7311,[132840578]=-21.0713,[132840627]=-109.947,[132840960]=-1.47589,[132840961]=-24.8035,[132840962]=-33.8441,[132840964]=-2.74678,[132840965]=-7.93695,[132840966]=-10.0239,[132841008]=-24.9596,[132841011]=-2.03135,[132841013]=-0.930395,[132841344]=-14.227,[132841394]=-1.80658,[132841396]=-18.2832,[132841397]=-37.6526,[132842112]=-1.72327,[132842163]=-0.302316,[132845235]=-0.44973,[132845619]=-1.04373,[132846003]=-0.693774,[132846004]=-0.0678731,[132863616]=-8.55487,[132867072]=-168.946,[132937344]=1.80686,[132945408]=-126.043,[132945409]=-40.4816,[132945412]=-2.62798,[132945413]=-632.388,[132945456]=-3.42832,[132945459]=-56.116,[132945483]=-63.7779,[132945792]=-97.092,[132945793]=-65.1864,[132945794]=-75.4082,[132945795]=-27.4725,[132945797]=-43.9629,[132945840]=-109.507,[132945841]=-85.6566,[132945843]=-16.6367,[132945867]=-1.72686,[132946176]=-99.3034,[132946177]=-235.2,[132946178]=-38.4733,[132946179]=-18.5023,[132946181]=-26.1573,[132946227]=-3.25519,[132946560]=-81.9766,[132946561]=-75.5042,[132946562]=-162.141,[132946563]=-31.3523,[132946564]=-62.642,[132946565]=-9.1027,[132946584]=-154.991,[132946608]=-82.0407,[132946609]=-55.1984,[132946611]=-11.9777,[132946613]=-50.1567,[132946623]=-175.617,[132946635]=-178.533,[132946636]=-96.2421,[132946944]=-268.488,[132946945]=-329.57,[132946946]=-312.472,[132946947]=-102.509,[132946948]=-108.355,[132946949]=-76.2081,[132946968]=-120.569,[132946969]=-455.8,[132946973]=-26.4825,[132946992]=-309.377,[132946993]=-107.826,[132946994]=-165.344,[132946995]=-347.918,[132946996]=-45.283,[132946997]=-86.3177,[132947018]=-63.4021,[132947019]=-530.89,[132947020]=-19.4943,[132947328]=-41.6632,[132947329]=-347.181,[132947330]=-25.5759,[132947331]=-124.646,[132947332]=-156.029,[132947333]=-189.71,[132947352]=-3.76738,[132947353]=-109.048,[132947354]=-38.4976,[132947376]=-49.7553,[132947378]=-387.482,[132947379]=-55.2627,[132947380]=-24.0691,[132947402]=-556.379,[132947403]=-32.0248,[132947712]=-33.1753,[132947760]=-18.1884,[132947763]=-33.3469,[132948096]=-9.29761,[132948145]=-3.92329,[132948147]=-34.3488,[132948149]=0.4301,[132948170]=-5.07366,[132948480]=-235.202,[132948484]=-32.2167,[132950016]=-12.9133,[132950017]=-10.1404,[132950019]=-0.903128,[132950020]=-17.7769,[132950021]=-11.3334,[132950064]=-1.09774,[132950065]=-9.03026,[132950067]=-6.1695,[132950400]=-17.1041,[132950401]=-6.08196,[132950404]=-4.74946,[132950405]=-28.0209,[132950448]=-0.188153,[132950449]=-0.979837,[132950450]=-15.6601,[132950451]=-14.7944,[132950452]=-8.03169,[132950475]=-6.43162,[132950784]=-8.06209,[132950835]=-22.5644,[132951168]=-42.5984,[132951169]=-19.0635,[132951170]=-13.3216,[132951171]=-32.8836,[132951172]=-13.7474,[132951173]=-4.58668,[132951192]=-31.4676,[132951216]=-12.0579,[132951219]=-36.7432,[132951221]=-8.65953,[132951243]=-84.6053,[132951552]=-25.5631,[132951553]=-90.1936,[132951554]=-54.2095,[132951555]=-10.5246,[132951556]=-44.8225,[132951557]=-10.2394,[132951576]=-35.3878,[132951600]=-27.7933,[132951601]=-4.25982,[132951602]=-74.7595,[132951603]=-31.5175,[132951604]=-39.5079,[132951605]=-42.5998,[132951936]=-18.9708,[132951937]=-11.8159,[132951938]=-15.0528,[132951941]=-39.2165,[132951960]=-2.18134,[132951984]=-8.21423,[132951987]=-28.3212,[132952011]=-2.34471,[132952371]=-0.328751,[132952704]=-23.6276,[132952752]=0.125523,[132955778]=-1.3431,[132955780]=-0.895467,[132955827]=-0.147056,[132956160]=-13.9478,[132956161]=-0.352209,[132956164]=-1.28059,[132956208]=-1.17228,[132956211]=-20.8339,[132956235]=-0.395586,[132956592]=-0.544054,[132956595]=-0.818723,[132988032]=5.53974,[133042561]=7.91294,[133043712]=-5.44759,[133043713]=-2.74697,[133047936]=-5.56094,[133056000]=0.661535,[133056006]=-69.2309,[133056007]=-26.026,[133056384]=2.95375,[133056435]=3.636,[133057152]=-11.1016,[133057153]=-2.43882,[133057156]=-3.86946,[133057158]=-222.261,[133057159]=-190.856,[133057160]=-147.609,[133057161]=-26.1735,[133057162]=-14.3652,[133057181]=-17.2514,[133057209]=-87.1583,[133057233]=-21.2883,[133057536]=-19.9215,[133057537]=-6.14734,[133057539]=-4.12632,[133057542]=-103.683,[133057543]=-135.089,[133057544]=-93.0162,[133057545]=-267.668,[133057546]=-168.872,[133057547]=-32.2059,[133057566]=-15.3649,[133057593]=-134.563,[133057920]=-4.44289,[133057926]=-172.049,[133057927]=-35.4741,[133057928]=-3.80519,[133057929]=-3.71347,[133057995]=-1.18178,[133058304]=-43.8469,[133058310]=-142.501,[133058385]=-30.3288,[133058694]=-143.634,[133058763]=-32.9785,[133058769]=-11.3224,[133059078]=-84.5276,[133060614]=-13.1026,[133060992]=-0.355512,[133061376]=-0.367897,[133061760]=-0.630652,[133061762]=-11.2688,[133061765]=4.28303,[133061835]=-0.296442,[133062144]=2.42629,[133062150]=-67.5992,[133062151]=-4.25549,[133062152]=-13.3753,[133062168]=-0.517392,[133062174]=-67.2323,[133062219]=3.08097,[133062918]=-0.486154,[133063302]=-3.46774,[133066368]=-3.69237,[133066374]=-13.3904,[133066758]=-26.0896,[133066763]=-0.386265,[133066809]=-24.9636,[133066827]=-2.41244,[133067142]=-9.43022,[133084416]=-92.1629,[133084800]=-27.6941,[133084801]=-10.8611,[133085184]=-110.943,[133085185]=-248.912,[133085186]=-13.2142,[133085568]=-8.11883,[133085572]=-116.123,[133089412]=-0.920107,[133089456]=-29.1967,[133089480]=-0.74602,[133089792]=-95.8806,[133090585]=-0.856654,[133154304]=-4.14306,[133166592]=-51.8601,[133166643]=-0.483455,[133166976]=-54.4115,[133166978]=-23.8191,[133166980]=-27.1094,[133166982]=-13.0184,[133167024]=-14.1663,[133167027]=-169.785,[133167052]=-106.058,[133167057]=-16.634,[133167360]=-0.704511,[133167361]=-75.6409,[133167363]=-36.593,[133167384]=-24.7737,[133167411]=-50.5281,[133167744]=-60.4217,[133167745]=-35.3314,[133167746]=-69.007,[133167747]=-96.6594,[133167748]=-46.3181,[133167768]=-31.8859,[133167774]=-76.0442,[133167794]=-164.623,[133167795]=-96.7714,[133167819]=-78.0125,[133168128]=-311.579,[133168129]=-64.3541,[133168130]=-90.5085,[133168131]=-95.4031,[133168132]=-0.941498,[133168133]=-6.94463,[133168152]=-27.0515,[133168176]=-476.092,[133168177]=-41.2659,[133168178]=-177.21,[133168179]=-204.945,[133168181]=-25.1606,[133168203]=-21.4512,[133168512]=-224.934,[133168513]=-51.9013,[133168514]=-256.751,[133168518]=-34.7228,[133168519]=-66.6943,[133168522]=-5.46046,[133168536]=-10.1041,[133168560]=-436.925,[133168561]=-123.486,[133168562]=-42.3234,[133168563]=-180.36,[133168564]=-140.797,[133168565]=-79.6658,[133168587]=-12.9116,[133168920]=1.76276,[133168945]=-27.8198,[133168947]=-109.702,[133168972]=2.194,[133169280]=-283.836,[133169331]=-31.8372,[133169669]=-1.12475,[133169688]=-28.5942,[133169691]=-36.8576,[133169713]=-41.4315,[133171200]=-68.2174,[133171201]=-0.601638,[133171202]=-0.752818,[133171251]=-144.774,[133171584]=-4.95275,[133171585]=-0.526884,[133171587]=-3.0183,[133171635]=-102.686,[133171968]=-6.44044,[133171972]=-5.97108,[133171992]=-61.4279,[133172352]=-15.1883,[133172353]=-19.0102,[133172357]=-42.508,[133172400]=-5.49433,[133172401]=-13.7563,[133172403]=-28.2793,[133172426]=-17.9785,[133172427]=-55.8479,[133172736]=-65.6107,[133172737]=-41.6571,[133172738]=-67.4477,[133172786]=-32.2272,[133172787]=-28.1898,[133172793]=-25.6248,[133173120]=-26.9821,[133173121]=-2.16367,[133173125]=-7.38438,[133173144]=-20.9637,[133173168]=-3.61613,[133173169]=-26.2219,[133173170]=-37.5445,[133173171]=-28.9556,[133173504]=-0.256417,[133173555]=-16.313,[133176960]=-20.9876,[133176964]=-10.8336,[133177008]=-4.13063,[133177009]=-9.05533,[133177011]=-71.4172,[133177344]=-3.38421,[133177345]=-0.52209,[133177346]=-4.62047,[133177350]=-4.11214,[133177392]=-73.0669,[133177395]=-0.368548,[133177396]=-2.51314,[133177419]=-1.042,[133177728]=-15.0196,[133177732]=-1.9413,[133177734]=-3.14106,[133177752]=-31.2107,[133177778]=-25.3423,[133177779]=-22.5906,[133194242]=-430.028,[133195392]=-165.186,[133195443]=-123.998,[133201157]=-1.06756,[133263744]=6.06315,[133277184]=-28.1624,[133277185]=-33.1666,[133277186]=-6.57152,[133277187]=-41.2222,[133277188]=-2.62418,[133277233]=-10.1291,[133277235]=-0.642903,[133277236]=-45.0784,[133277568]=-1.35199,[133277569]=-84.0722,[133277571]=-50.8284,[133277572]=-798.702,[133277573]=-56.7838,[133277592]=-43.699,[133277616]=-44.1293,[133277619]=-52.456,[133277643]=-1.74726,[133277952]=-85.8578,[133277953]=-99.5344,[133277955]=-12.9833,[133278003]=-13.4607,[133278336]=-179.967,[133278337]=-82.7632,[133278338]=-43.2972,[133278339]=-25.0752,[133278340]=-206.853,[133278341]=-55.6509,[133278344]=-10.6846,[133278384]=-7.12159,[133278385]=-53.434,[133278386]=-14.2884,[133278387]=-22.4712,[133278410]=-114.322,[133278411]=-42.9326,[133278412]=-141.91,[133278720]=-161.867,[133278721]=-216.561,[133278722]=-497.927,[133278723]=-152.613,[133278724]=-151.88,[133278725]=-338.216,[133278744]=-68.5498,[133278745]=-98.0394,[133278746]=-21.2279,[133278748]=-19.2572,[133278768]=-171.294,[133278769]=-125.546,[133278770]=-293.367,[133278771]=-432.017,[133278772]=-108.491,[133278773]=-327.292,[133278794]=-164.892,[133278795]=-50.4228,[133278796]=-104.95,[133279104]=-321.555,[133279105]=-337.505,[133279106]=-143.028,[133279107]=-492.815,[133279108]=-110.294,[133279109]=-165.004,[133279132]=-28.8651,[133279152]=-10.2194,[133279153]=-48.1285,[133279154]=-281.803,[133279155]=-195.46,[133279179]=-0.843007,[133279488]=-5.96602,[133279539]=-109.816,[133279872]=-842.713,[133279873]=-102.113,[133279923]=-271.236,[133279925]=-55.1446,[133279947]=0.597542,[133280256]=-198.502,[133280280]=-556.318,[133280307]=2.90982,[133281792]=-2.37056,[133281793]=-0.594102,[133281843]=-0.507067,[133281867]=-1.89905,[133282176]=-9.86933,[133282177]=-2.06177,[133282178]=-41.7619,[133282180]=-0.601554,[133282224]=-3.67842,[133282227]=-187.609,[133282560]=-6.37569,[133282564]=-0.340386,[133282944]=-18.3046,[133282945]=-52.142,[133282946]=-53.1727,[133282947]=-39.9616,[133282948]=-22.299,[133282949]=-19.5476,[133282971]=-58.6889,[133282992]=-57.6647,[133282993]=-17.1509,[133282995]=-39.2357,[133282996]=-0.156338,[133283328]=-62.2746,[133283329]=-24.469,[133283330]=-65.2932,[133283331]=-55.9504,[133283332]=-32.7266,[133283333]=-33.4535,[133283352]=-223.769,[133283353]=-22.7817,[133283354]=-4.30556,[133283355]=-10.2553,[133283376]=-47.7892,[133283377]=-37.2697,[133283378]=-7.67196,[133283379]=-121.204,[133283380]=-14.5922,[133283381]=-29.7931,[133283402]=-53.6744,[133283403]=-55.4546,[133283404]=-0.55732,[133283712]=-61.6701,[133283713]=-72.7071,[133283714]=-34.1984,[133283715]=-99.3404,[133283716]=-9.43871,[133283717]=-14.8965,[133283760]=-77.0937,[133283763]=-66.9387,[133283765]=-62.7779,[133283786]=0.799085,[133283787]=-13.6843,[133284096]=-0.241643,[133284480]=-25.3993,[133284481]=-3.77486,[133284482]=-68.5965,[133284483]=-14.6018,[133284531]=-21.4609,[133284864]=-14.3449,[133287552]=-3.42068,[133287553]=-86.9167,[133287578]=-15.8715,[133287601]=-19.0704,[133287603]=-17.0436,[133287626]=-43.3398,[133287627]=-47.3222,[133287936]=-6.54119,[133287937]=-31.8486,[133287938]=-0.652299,[133287939]=-25.2522,[133287941]=-1.48376,[133287960]=-0.330421,[133287961]=-31.2969,[133287984]=-1.90334,[133287987]=-68.627,[133288010]=-27.6186,[133288011]=-29.9759,[133288320]=-45.7352,[133288321]=-63.7567,[133288322]=-8.11169,[133288325]=-5.55484,[133288344]=-17.0665,[133288368]=-24.0842,[133288370]=-33.8197,[133288371]=-0.356,[133288395]=-13.6791,[133289472]=0.646548,[133305216]=-16.8076,[133305984]=-50.5052,[133309440]=-0.435724,[133311052]=-11.1707,[133485387]=26.5197,[133499523]=-33.7912,[133499904]=-68.4393,[133499955]=-5.81656,[133500339]=-103.946,[133500696]=-21.4418,[133501131]=-16.1438,[133555659]=-115.991,[133609346]=-3.09295,[133609728]=-5.87069,[133610112]=-54.132,[133610115]=-76.4828,[133610116]=-369.149,[133610136]=-25.4336,[133610496]=-18.4257,[133610498]=5.28666,[133610499]=-21.4609,[133610570]=-362.771,[133610880]=-16.0553,[133610883]=1.42104,[133611315]=-30.4807,[133613952]=-0.644389,[133638216]=-556.344,[133707264]=15.5533,[133721088]=-37.9474,[133722240]=-8.35356,[133724549]=-1.55282,[133724928]=-8.64903,[133748736]=5.65488,[133816704]=29.6964,[133817472]=16.5518,[133817523]=20.5771,[133817856]=26.8007,[133817859]=20.1944,[133817861]=18.6417,[133818240]=57.3106,[133818245]=26.59,[133830528]=-7.75012,[133830531]=-31.8758,[133831296]=34.858,[133831680]=-130.895,[133831684]=-57.2997,[133831731]=-154.906,[133831755]=13.4591,[133831756]=10.3493,[133832064]=-158.557,[133832068]=4.68115,[133832832]=10.4772,[133832907]=-10.6847,[133834752]=-2.58523,[133835136]=-14.3523,[133835139]=-1.99539,[133835595]=-11.0636,[133836288]=-3.43885,[133836677]=-1.01311,[133858992]=10.3969,[133859328]=-2.95516,[133859400]=11.4132,[133886208]=-217.179,[133886259]=-289.376,[133927296]=35.9129,[133928448]=45.0707,[133940736]=-259.216,[133940810]=-188.438,[133941124]=-10.255,[133941171]=-389.554,[133941888]=-458.179,[133941890]=7.15093,[133941892]=0.149919,[133941912]=-335.106,[133942272]=-184.548,[133942274]=-3.66588,[133942275]=-60.5175,[133942276]=9.23908,[133942277]=6.06437,[133942296]=-119.844,[133942323]=-23.2035,[133942346]=-236.638,[133942347]=-117.584,[133942656]=-31.0589,[133942661]=-21.8757,[133942708]=-138.431,[133943040]=-113.822,[133943066]=-72.7907,[133943115]=-108.094,[133945728]=-0.971601,[133945803]=-17.9117,[133946112]=-7.6765,[134274048]=-9.113,[134274432]=-12.0714,[134277888]=-0.539144,[134384256]=-89.6415,[134384258]=3.9074,[134384259]=0.319936,[134384640]=-12.4129,[134385408]=-10.0564,[134388480]=-31.982,[134411210]=-1.24223,[134411904]=6.09597,[134412289]=-1.63312,[134412672]=10.7398,[134494080]=-59.796,[134494084]=-56.4473,[134494848]=-51.5864,[134495232]=-7.05967,[134498688]=-22.9393,[134522520]=7.97015,[134526384]=-42.5504,[134526408]=-56.6358,[134591618]=26.1951,[134604288]=-18.0427,[134604292]=-13.5934,[134605056]=-2.40016,[134605440]=-82.2824,[134605469]=1.67321,[134605515]=-748.25,[134605824]=-9.36922,[134605828]=1.23512,[134606208]=-5.97057,[134606209]=-2.61961,[134606259]=0.896947,[134606283]=0.635939,[134608896]=-31.6432,[134608923]=-6.54516,[134608971]=-4.96659,[134609281]=-11.6402,[134609331]=-23.7981,[134609664]=-5.81545,[135051268]=-4.41908,[135158400]=-389.542,[135161856]=-3.37135};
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
