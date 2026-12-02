local practice_code=0;
local practice_stage=2,practice_slot=1,practice_native=true;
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
local wait_for=1452;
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
local AE_TARGET=2;
local AE_PRACTICE=false;
local AE_LAST_STAGE=7;
local AE_WIN="murasa_stage2_win";
local AE_NEXT="murasa_stage3";
local AE_ENDING="ending/murasa";
local AE_SEED=2152275;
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
local AE_CHECKPOINT={["stage"]=2.0,["phase"]=1.0,["ehp"]=165.0,["emax"]=300.0,["hp"]=70.0,["shield"]=2.0,["water"]=20.0,["water_max"]=1000.0,["stock"]=0.0,["energy"]=1.0,["enabled"]=1.0,["event"]="murasa_stage2",["continues"]=0.0,["px"]=786.133,["py"]=101.599,["ex"]=908.204,["ey"]=143.65,["com"]=0.0,["attack"]=0.0,["frame"]=13620};
local AE_EVALUATION=false;
local AE_Q={[63707520]=-0.232228,[63707521]=9.7906,[63707523]=7.55488,[63710595]=0.0251153,[63710976]=-0.0264961,[63710979]=-0.00407377,[63712128]=21.4054,[63720192]=-14.4394,[63720576]=17.574,[63720960]=-1.72909,[63721035]=1.11968,[63721344]=11.0944,[63721345]=8.03056,[63721368]=2.42105,[63721395]=7.53319,[63721419]=0.843214,[63724032]=-0.216283,[63724416]=8.6287,[63724491]=0.281111,[63724800]=32.4115,[63724801]=19.0001,[63724802]=-1.09147,[63724804]=2.48914,[63724824]=2.36672,[63724851]=0.203062,[63724875]=5.50424,[63725184]=1.76265,[63725185]=2.30903,[63725568]=2.83227,[63725569]=0.262078,[63725572]=-0.0426139,[63725592]=-5.72083,[63725595]=0.642401,[63725952]=18.2397,[63725953]=0.670201,[63725954]=1.85507,[63725955]=-2.19276,[63725956]=30.1329,[63725957]=-2.68107,[63725976]=0.390916,[63726003]=7.74522,[63726026]=-1.42512,[63747456]=11.9268,[63748995]=1.35635,[63752448]=1.11265,[63752496]=2.90879,[63752837]=0.488851,[63753216]=0.249916,[63753600]=1.61568,[63753653]=19.7294,[63762816]=21.5963,[63766272]=7.47306,[63767424]=19.1788,[63767426]=3.1994,[63767427]=-1.09516,[63776640]=21.0375,[63780096]=7.81653,[63780097]=-10.6214,[63780099]=0.544288,[63781248]=28.8387,[63781249]=0.608998,[63781250]=4.37574,[63781251]=-2.75198,[63781253]=4.83431,[63804288]=7.80477,[63807744]=31.0636,[63807745]=4.55917,[63807748]=0.257732,[63808896]=8.92545,[63817804]=-0.0611341,[63818112]=14.1303,[63818114]=7.32486,[63821568]=1.12646,[63822720]=34.4498,[63822722]=0.196936,[63830400]=13.2431,[63831192]=-0.205954,[63831552]=5.96719,[63831556]=1.37994,[63831576]=0.0940558,[63831603]=-0.509671,[63831936]=15.4313,[63831937]=0.496516,[63831938]=7.57891,[63831960]=2.07769,[63831987]=0.361881,[63832011]=7.84464,[63832012]=0.0925046,[63834624]=0.535208,[63834699]=-0.549501,[63835008]=12.4545,[63835012]=0.227158,[63835059]=0.429535,[63835392]=19.3335,[63835394]=0.642615,[63835397]=6.18559,[63835416]=1.44085,[63835421]=0.896509,[63835443]=13.5349,[63835467]=15.2027,[63835827]=-8.77001,[63835851]=6.15848,[63836160]=2.53785,[63836187]=0.434498,[63836211]=-0.00726691,[63836235]=-2.79059,[63836544]=25.3308,[63836545]=16.4109,[63836547]=-2.38168,[63836548]=-1.04694,[63836549]=-0.578608,[63836573]=0.0482272,[63836592]=5.34,[63836595]=3.45639,[63836619]=-0.253584,[63836620]=-5.57518,[63837312]=1.47138,[63837696]=-1.43253,[63837698]=-3.65018,[63837747]=4.5626,[63859200]=1.78224,[63859202]=3.79764,[63859632]=4.21679,[63863856]=4.51597,[63864192]=2.94068,[63864195]=0.268007,[63864264]=-3.22233,[63876864]=8.07178,[63878016]=18.1216,[63886104]=-2.46473,[63887232]=12.1473,[63890688]=15.5947,[63890689]=4.3595,[63890712]=3.65327,[63890737]=1.8401,[63890739]=0.362929,[63890763]=0.141188,[63891072]=1.98404,[63891840]=38.0437,[63891842]=0.981647,[63891843]=-2.1398,[63891844]=0.806032,[63891845]=3.36874,[63891864]=2.57094,[63891891]=2.0569,[63891915]=1.11078,[63918336]=50.2924,[63919488]=13.0937,[63927936]=0.0158451,[63928320]=-0.0496501,[63928395]=0.178253,[63928704]=0.0529699,[63928706]=0.653526,[63928709]=-1.86319,[63928779]=1.88014,[63932160]=0.59955,[63932163]=0.440165,[63932928]=-0.260957,[63933004]=-0.316191,[63933312]=0.00732273,[63933313]=0.87332,[63933314]=0.0462896,[63941784]=-0.179925,[63941835]=0.458101,[63942144]=-0.41075,[63942219]=4.44187,[63942528]=25.548,[63942552]=0.415621,[63942603]=1.06503,[63945216]=-16.7743,[63945600]=-3.35538,[63945651]=0.661268,[63945984]=13.4743,[63945985]=0.98164,[63946008]=6.95837,[63946059]=1.73614,[63946368]=-15.7271,[63946370]=-14.6923,[63946371]=-9.27638,[63946392]=-5.04316,[63946397]=0.99118,[63946419]=-17.9012,[63946443]=-14.7295,[63946752]=-5.45953,[63946776]=-2.21351,[63946803]=-0.658097,[63946804]=2.15905,[63946827]=-11.2111,[63947136]=-4.72101,[63947138]=0.0454194,[63947160]=3.12592,[63947187]=1.36289,[63947210]=-14.5601,[63947211]=-1.70567,[63970180]=2.23247,[63970248]=2.66826,[63972864]=0.129091,[63973248]=3.1006,[63974400]=-0.0715919,[63974405]=0.435916,[63974453]=1.90592,[63974784]=-0.377754,[63974832]=0.456699,[63974835]=2.0491,[63984000]=7.40399,[63984002]=-13.6028,[63987456]=6.52345,[63987460]=0.319031,[63988608]=0.349505,[63988609]=0.479863,[63988611]=0.651387,[63996672]=-10.9974,[64001280]=14.9582,[64002432]=-1.03027,[64002434]=1.29788,[64003584]=-1.11213,[64030085]=0.189867,[64038144]=2.95904,[64038912]=-0.0705638,[64039296]=1.06912,[64039300]=-0.0770285,[64043520]=0.359227,[64051968]=23.3107,[64052736]=0.694202,[64052787]=1.47683,[64052811]=-0.0281521,[64053120]=55.9414,[64053123]=22.6093,[64055808]=-0.284387,[64055811]=1.70818,[64056192]=2.1198,[64056576]=13.5743,[64056577]=0.140412,[64056578]=-12.3482,[64056579]=2.44985,[64056581]=0.523927,[64056600]=1.93589,[64056651]=2.79177,[64056962]=-0.109688,[64057344]=15.8234,[64057728]=22.79,[64057729]=0.0679397,[64057752]=25.1353,[64079616]=21.9178,[64080000]=2.04211,[64080768]=6.05027,[64084296]=3.78819,[64085379]=-4.37717,[64085380]=4.77102,[64085381]=1.92093,[64099200]=0.494296,[64108416]=19.1526,[64111872]=42.2444,[64111873]=8.00397,[64111876]=1.1298,[64111897]=7.12886,[64113024]=27.0655,[64113026]=0.617483,[64113027]=-0.775268,[64113028]=-0.373124,[64113029]=-3.4592,[64113050]=0.897276,[64134912]=15.438,[64136064]=25.9969,[64148738]=-0.101404,[64149890]=-0.169027,[64149939]=-1.43077,[64154112]=6.92331,[64154113]=1.81466,[64154161]=6.30348,[64154186]=6.66173,[64162251]=3.82218,[64162635]=2.93432,[64162944]=15.1724,[64162968]=-0.0385715,[64163018]=-0.794255,[64163019]=7.59572,[64163328]=1.90707,[64163377]=1.29429,[64163402]=-2.00306,[64163403]=-1.54573,[64163712]=12.326,[64163717]=-7.43793,[64163741]=2.08465,[64163763]=4.47095,[64163788]=-1.93479,[64166451]=-0.990522,[64166475]=-0.187775,[64166784]=1.72222,[64166788]=2.58754,[64166808]=-0.738042,[64166835]=1.94341,[64167168]=5.89966,[64167169]=0.246197,[64167172]=-1.01386,[64167192]=18.6867,[64167219]=21.2786,[64167243]=6.6666,[64167552]=-2.72456,[64167553]=0.767251,[64167627]=-0.106763,[64167936]=1.97348,[64167938]=0.0610221,[64167940]=-4.40813,[64167941]=-4.94472,[64167960]=-1.0626,[64167987]=-2.90992,[64168011]=2.56828,[64168320]=15.1855,[64168321]=1.04804,[64168322]=4.27414,[64168323]=11.4212,[64168325]=0.108666,[64168344]=7.50091,[64168345]=2.34082,[64168346]=0.911448,[64168349]=0.322167,[64168371]=-0.311323,[64168373]=0.952939,[64168394]=-4.36131,[64168395]=-1.22423,[64168396]=2.1649,[64169139]=1.70027,[64169163]=2.26751,[64169496]=4.09338,[64169547]=2.90167,[64191360]=3.50812,[64191364]=22.4172,[64191384]=4.03745,[64191432]=17.3304,[64194432]=1.75475,[64194816]=0.511361,[64195586]=-11.1715,[64195589]=-6.49386,[64195968]=7.94149,[64195972]=3.22891,[64209840]=-1.05621,[64209867]=-2.63841,[64217856]=-14.0546,[64219008]=22.0171,[64219011]=-1.49384,[64219012]=-3.66273,[64219056]=-0.444244,[64219059]=-3.17438,[64219083]=0.400268,[64222464]=28.7022,[64222469]=-4.2282,[64222488]=-0.730805,[64222490]=0.202068,[64222515]=0.566535,[64222538]=0.849233,[64222539]=3.76136,[64223616]=23.9005,[64223617]=-7.79012,[64223618]=-11.7347,[64223619]=-0.0523385,[64223621]=-1.25014,[64223640]=6.47471,[64223643]=0.812013,[64223667]=0.383018,[64223691]=2.21689,[64251312]=8.99511,[64259712]=0.232765,[64260096]=0.168517,[64260099]=0.474728,[64260101]=-0.0430454,[64260480]=-0.183708,[64260483]=0.343858,[64260484]=0.0959697,[64260485]=-0.158356,[64264704]=-2.56906,[64264706]=-0.631904,[64273536]=5.76972,[64273539]=4.66699,[64273540]=3.58786,[64273920]=1.82493,[64273944]=3.46433,[64274304]=9.0154,[64274306]=12.2535,[64274308]=2.65751,[64276992]=-9.991,[64277043]=-1.45233,[64277067]=-0.246544,[64277376]=11.6219,[64277381]=-4.86957,[64277760]=0.435441,[64277811]=0.349732,[64277835]=3.08895,[64278144]=-1.68895,[64278145]=3.1045,[64278146]=0.251774,[64278147]=-10.3019,[64278148]=-12.8938,[64278149]=9.75092,[64278168]=6.10804,[64278170]=-12.8793,[64278195]=-9.50511,[64278219]=-13.9033,[64278528]=1.5855,[64278529]=2.23803,[64278533]=-2.49705,[64278603]=-2.38604,[64278912]=-6.30742,[64278913]=1.99415,[64278915]=-0.444183,[64278916]=0.986469,[64278917]=2.60192,[64278936]=1.00112,[64278963]=0.499624,[64278986]=-14.1591,[64278987]=-1.04987,[64278988]=-5.9074,[64301616]=2.91532,[64305024]=2.37619,[64306176]=0.937042,[64306560]=5.34601,[64306584]=6.93813,[64306608]=-24.9387,[64306632]=0.620829,[64315776]=-0.328904,[64315780]=-0.139088,[64333056]=1.39997,[64334208]=11.6241,[64334236]=3.11951,[64357272]=0.720714,[64361856]=0.626319,[64370379]=0.0322815,[64371072]=2.00599,[64371074]=2.62312,[64374528]=1.41662,[64375680]=25.0046,[64375684]=27.6812,[64384896]=6.94496,[64387968]=3.85944,[64388043]=6.40282,[64388352]=4.74385,[64388356]=2.36878,[64388740]=-1.74103,[64389120]=1.71858,[64389124]=0.36379,[64389125]=-1.31993,[64389504]=8.20038,[64389505]=1.63604,[64389506]=11.855,[64389507]=0.0572402,[64389508]=0.0903173,[64389555]=3.33449,[64389578]=-2.22054,[64389579]=2.65006,[64412544]=6.53795,[64412548]=13.3921,[64412549]=5.05241,[64416000]=20.6502,[64416388]=0.56272,[64416768]=0.208551,[64416771]=0.732474,[64417152]=8.22466,[64417153]=1.65938,[64417157]=0.532109,[64426368]=25.9126,[64429824]=5.27269,[64430976]=24.0647,[64430977]=9.49661,[64443648]=3.27169,[64443650]=1.18637,[64443652]=1.04298,[64444800]=13.4143,[64444805]=4.37989,[64467840]=13.0536,[64471296]=35.3426,[64471298]=1.30205,[64472448]=14.0443,[64472449]=-13.0226,[64472452]=0.460864,[64472453]=3.05083,[64481664]=0.351524,[64481665]=0.24836,[64485120]=0.805636,[64485506]=-0.753006,[64485888]=-1.97588,[64486272]=8.00259,[64486273]=-1.06421,[64486276]=-5.53539,[64493952]=13.3062,[64495104]=2.37657,[64495492]=9.03066,[64495512]=4.10164,[64498560]=6.94995,[64498944]=18.3415,[64498968]=0.211054,[64499328]=0.0566113,[64499712]=7.83614,[64499714]=3.18446,[64499787]=2.07405,[64500096]=16.6398,[64500099]=1.37425,[64500101]=1.25762,[64500120]=0.475189,[64500170]=-9.58101,[64500172]=-7.30497,[64523184]=1.70402,[64526592]=4.00492,[64527360]=1.76804,[64527361]=0.351216,[64527432]=0.252853,[64527744]=16.1573,[64527745]=3.75791,[64527768]=0.664524,[64536960]=64.4463,[64540416]=22.4255,[64541568]=26.0871,[64541569]=15.8124,[64541573]=4.55477,[64550784]=52.6928,[64550808]=-11.4765,[64554240]=16.2529,[64554291]=0.56631,[64555392]=39.2052,[64555396]=1.02903,[64555397]=2.69857,[64555416]=-2.81713,[64578457]=8.51234,[64578480]=6.56192,[64581888]=44.5736,[64581889]=1.37997,[64581890]=1.49488,[64583040]=17.0419,[64583043]=1.8456,[64592256]=-3.17052,[64592258]=0.072179,[64595328]=0.0629258,[64595712]=1.0721,[64596100]=-0.595684,[64596484]=-0.503647,[64596939]=-0.406172,[64605696]=-10.8946,[64605697]=-0.33557,[64606080]=2.19636,[64606081]=0.770261,[64608792]=-0.106876,[64609152]=-5.90689,[64609155]=-0.104626,[64609536]=12.4153,[64609539]=0.536781,[64609541]=-1.18169,[64609920]=5.85543,[64609924]=0.882164,[64609925]=-5.39922,[64610304]=6.61164,[64610305]=2.21805,[64610307]=1.26573,[64610308]=-5.65625,[64610379]=-0.915247,[64610688]=4.70485,[64610693]=0.614555,[64610763]=4.26333,[64636800]=4.03651,[64636850]=1.43083,[64637184]=0.496663,[64637952]=2.31304,[64637957]=0.644765,[64637976]=1.0476,[64638000]=0.78687,[64638336]=-12.2801,[64638338]=0.44277,[64638360]=-10.3542,[64647552]=4.3392,[64651008]=0.404002,[64652160]=12.3,[64661376]=-1.20663,[64664832]=3.03337,[64665984]=4.50808,[64692867]=0.12344,[64702848]=0.037374,[64706688]=4.65259,[64707072]=3.58751,[64707456]=4.17651,[64707459]=4.70346,[64716363]=-1.3443,[64716672]=22.1836,[64716723]=3.89875,[64716746]=-12.6524,[64716747]=-1.05546,[64719360]=9.09666,[64719744]=2.98804,[64719819]=2.50991,[64720128]=10.9966,[64720203]=1.91833,[64720896]=6.32455,[64721280]=-4.18113,[64721281]=2.42174,[64721283]=3.62734,[64721285]=1.15426,[64721305]=0.419142,[64721331]=2.7879,[64721355]=0.0124123,[64744320]=2.76814,[64744324]=2.52201,[64747392]=0.841155,[64747776]=8.86884,[64748544]=0.189413,[64748928]=7.84319,[64748930]=0.322458,[64748933]=-6.61102,[64770816]=0.443717,[64770820]=0.386539,[64771968]=30.3065,[64771970]=17.2208,[64771972]=1.80793,[64775424]=27.5142,[64775475]=0.679663,[64776576]=18.1784,[64776577]=6.98349,[64776604]=-0.0637127,[64776627]=0.300617,[64804224]=1.14724,[64813058]=-0.0963121,[64813440]=-0.388915,[64818048]=6.97901,[64818051]=5.42334,[64818053]=0.527069,[64826496]=12.3311,[64826571]=-0.803662,[64826880]=6.4291,[64827264]=8.2966,[64827265]=2.1684,[64827288]=2.3149,[64827291]=1.06703,[64827339]=-1.48039,[64830336]=0.936881,[64830338]=1.92555,[64830720]=7.32987,[64830723]=1.0585,[64830771]=0.874165,[64830795]=-3.58975,[64831104]=-10.557,[64831107]=-3.21606,[64831178]=0.0230431,[64831488]=1.45829,[64831491]=0.574111,[64831492]=1.56021,[64831512]=2.85895,[64831563]=0.134457,[64831872]=-3.4547,[64831873]=-1.81204,[64831876]=0.770939,[64831947]=2.93791,[64853760]=2.12714,[64854532]=1.18206,[64854912]=1.61655,[64854960]=2.119,[64857984]=1.81549,[64858008]=-1.30323,[64858752]=1.34043,[64858776]=3.61134,[64859208]=-8.51376,[64859520]=-6.74055,[64868736]=-0.0398022,[64868739]=2.35528,[64872192]=2.92409,[64872194]=2.80033,[64873344]=0.429733,[64873345]=-0.110929,[64882560]=7.20662,[64882561]=18.6042,[64882565]=0.956183,[64886016]=9.84611,[64886017]=5.25272,[64886018]=0.388309,[64886019]=2.45864,[64886020]=1.16194,[64886021]=1.70728,[64886400]=1.80814,[64887168]=4.19336,[64887171]=3.61673,[64887172]=1.7147,[64887173]=1.18814,[64887192]=-11.8633,[64887219]=2.51557,[64913664]=2.61602,[64914816]=2.01604,[64914817]=1.54022,[64923265]=0.899371,[64923648]=0.190967,[64923652]=-0.0289394,[64924032]=2.49779,[64928260]=-0.221727,[64928640]=0.343182,[64928642]=-1.28515,[64928644]=-0.191912,[64937088]=3.33324,[64937091]=6.06141,[64937472]=3.82672,[64937477]=-3.8758,[64937547]=6.45436,[64937856]=5.13639,[64937931]=4.97187,[64940544]=-4.24649,[64940549]=-1.12717,[64940568]=-16.2067,[64940619]=-20.7561,[64940928]=6.37322,[64940952]=1.40688,[64940979]=-1.6607,[64941312]=0.610447,[64941314]=-0.0421589,[64941387]=0.312325,[64941696]=-22.9009,[64941698]=-14.5322,[64941720]=-3.91658,[64941747]=-14.084,[64941771]=-0.107755,[64942080]=-0.854426,[64942082]=-7.49827,[64942083]=-1.77399,[64942084]=0.386006,[64942104]=1.30527,[64942155]=2.93962,[64942464]=-12.6832,[64942469]=4.71727,[64942539]=-1.91197,[64964352]=2.71595,[64964376]=0.954571,[64964400]=0.715157,[64964739]=1.55734,[64965120]=0.666635,[64965144]=0.891532,[64969368]=2.7718,[64969728]=1.62728,[64969732]=-0.0760912,[64969752]=0.489377,[64970112]=-3.78849,[64970160]=0.2612,[64970184]=0.828235,[64970187]=1.10114,[64970188]=0.355038,[64979328]=-0.293884,[64979329]=-0.0041624,[64983936]=-2.24559,[64992000]=-6.00327,[64993152]=1.31964,[64996608]=25.8704,[64997760]=1.43805,[65020800]=0.880865,[65024261]=3.40992,[65025408]=7.19392,[65025411]=2.54988,[65048064]=-8.97952,[65048068]=0.212004,[65051520]=5.04492,[65051904]=7.1914,[65051909]=1.4641,[65052288]=0.0397868,[65052696]=-1.70596,[65052746]=-2.19329,[65053056]=-9.66517,[65053057]=3.14198,[65053059]=0.119859,[65053061]=4.7777,[65053084]=-1.01693,[65075712]=4.52292,[65075786]=-0.107824,[65076096]=2.21878,[65078787]=0.704749,[65079168]=6.1574,[65079552]=2.85552,[65079556]=0.885033,[65079557]=0.686592,[65079576]=1.87421,[65079600]=-7.65187,[65080320]=0.572222,[65080704]=6.2745,[65080705]=1.97174,[65080728]=-2.65795,[65080756]=0.446484,[65080776]=-4.565,[65081856]=-10.4697,[65103744]=0.789191,[65103748]=0.354554,[65107200]=2.34299,[65108352]=3.52068,[65131393]=0.87663,[65131395]=10.3492,[65131396]=0.991682,[65134848]=51.7065,[65136000]=3.95577,[65158656]=0.247392,[65159040]=0.323952,[65161729]=0.715541,[65162112]=7.26603,[65162136]=3.932,[65162496]=7.41564,[65162498]=-6.06012,[65162499]=1.28325,[65162501]=0.931827,[65163264]=2.22666,[65163340]=2.17293,[65163648]=-23.8587,[65163650]=-0.756235,[65163652]=0.186426,[65163653]=0.842935,[65163677]=8.35586,[65163723]=0.721157,[65186304]=-0.105346,[65186692]=0.00200929,[65186693]=-0.0218539,[65189376]=0.521324,[65189760]=25.2699,[65190144]=-1.95235,[65190145]=0.154845,[65190168]=-7.93452,[65190216]=1.06675,[65190528]=0.0314183,[65190912]=0.832108,[65190913]=0.299835,[65190915]=0.0149053,[65190937]=0.0497461,[65191296]=1.07846,[65191298]=-5.74571,[65191300]=0.169396,[65214336]=5.86484,[65214340]=0.0388374,[65217792]=12.2632,[65217794]=2.81963,[65217795]=-2.57478,[65217797]=-1.12597,[65218944]=-14.4067,[65218945]=9.83351,[65218946]=0.909459,[65218949]=2.70083,[65218972]=0.0503215,[65220096]=4.36108,[65220097]=3.1451,[65220099]=3.386,[65241989]=0.0330205,[65245440]=7.7259,[65258880]=0.111843,[65259649]=-0.47612,[65259652]=-0.385251,[65260417]=1.16047,[65269248]=-0.235009,[65269272]=-0.278433,[65269632]=-0.0422618,[65269635]=-0.202007,[65272704]=1.06444,[65272709]=0.868283,[65272779]=0.530095,[65273088]=13.3812,[65273090]=2.25198,[65273093]=1.36176,[65273139]=0.650654,[65273472]=6.43639,[65273473]=1.78433,[65273475]=-4.09901,[65273546]=0.780163,[65273856]=-15.1965,[65273859]=3.39837,[65273860]=-2.16473,[65273861]=0.767556,[65273880]=-13.3842,[65274240]=-3.78035,[65274243]=2.50707,[65274264]=-14.3259,[65274315]=1.979,[65296896]=-0.103463,[65299968]=0.620535,[65299971]=0.190224,[65300736]=1.26686,[65300760]=-10.539,[65301120]=0.785404,[65301122]=1.11175,[65301124]=-0.0187389,[65301192]=-0.0335705,[65301504]=0.413492,[65301508]=0.629685,[65301552]=0.357591,[65301579]=-0.0565033,[65301888]=-4.53114,[65303040]=-11.9642,[65303088]=1.1671,[65328384]=3.96129,[65329536]=-10.6773,[65329540]=-0.0134241,[65379840]=10.7814,[65380224]=1.7843,[65383296]=1.60505,[65383680]=11.2115,[65383755]=2.52815,[65384068]=0.292378,[65384448]=-2.32741,[65384499]=0.0304955,[65384501]=0.0699379,[65384832]=-0.222365,[65384833]=3.96677,[65384834]=-8.36446,[65384836]=0.315945,[65384837]=2.66075,[65384856]=3.15936,[65384907]=-1.29727,[65384908]=3.06292,[65406720]=0.529894,[65407104]=-1.70616,[65407876]=0.357791,[65410944]=2.40587,[65411016]=-0.359622,[65412480]=-20.3772,[65412552]=-13.9342,[65435520]=17.7761,[65435525]=0.597629,[65438976]=6.53286,[65440128]=-8.06545,[65440133]=-2.85443,[65440156]=-6.32564,[65463168]=-16.1991,[65466624]=6.11285,[65466628]=0.654966,[65467776]=-10.7138,[65467778]=0.698979,[65467781]=0.0153302,[65481216]=4.51785,[65481217]=-0.314539,[65490048]=-1.32008,[65490123]=-1.02666,[65490816]=0.971152,[65490821]=-2.10009,[65490840]=0.802439,[65493888]=8.03201,[65494272]=-10.4366,[65494273]=0.234712,[65494276]=1.16932,[65494296]=4.44191,[65494298]=1.93846,[65494323]=1.20419,[65494347]=1.00833,[65494656]=-7.7242,[65494660]=1.37524,[65494707]=0.149067,[65495040]=0.311617,[65495042]=2.99974,[65495043]=-6.50206,[65495091]=-5.28888,[65495424]=-6.76755,[65495426]=0.943509,[65495427]=0.963176,[65495428]=0.891577,[65495429]=-5.94889,[65495499]=0.874297,[65518080]=0.492546,[65518464]=0.126872,[65521920]=-14.1904,[65522304]=0.880401,[65522309]=0.99512,[65523072]=-10.9353,[65532288]=-0.0714829,[65536896]=3.81017,[65546112]=-4.50264,[65546114]=2.97443,[65546115]=1.81833,[65549568]=6.20506,[65549570]=-8.15327,[65549572]=0.14403,[65550720]=-7.0872,[65550721]=0.738256,[65550722]=-3.56609,[65550724]=-0.0116569,[65550725]=1.68012,[65573760]=-29.7081,[65577216]=-10.0069,[65577217]=1.50476,[65577218]=3.95759,[65578368]=-16.0658,[65578371]=2.22642,[65586818]=0.502834,[65586821]=0.365463,[65587200]=1.25272,[65600640]=1.17869,[65600643]=2.76771,[65600715]=0.889512,[65601024]=10.8021,[65601027]=2.11805,[65601048]=0.221656,[65601099]=0.664658,[65601408]=-5.96259,[65601483]=-2.9304,[65604096]=-13.3417,[65604120]=-16.0889,[65604480]=8.66583,[65604481]=0.513759,[65604484]=1.73392,[65604555]=-7.24402,[65604868]=0.217329,[65605248]=-13.7606,[65605250]=-0.145024,[65605252]=-11.2179,[65605253]=-18.4779,[65605277]=-6.94859,[65605323]=-9.10985,[65605632]=-0.445085,[65605684]=-3.75745,[65605707]=-3.69042,[65606016]=-5.07648,[65606017]=-9.38175,[65606019]=0.411258,[65606020]=1.66914,[65606091]=-0.0744196,[65632512]=-8.19109,[65633665]=0.0952808,[65633668]=0.153597,[65642880]=1.11339,[65642882]=1.46908,[65647488]=-0.94389,[65656704]=4.22471,[65656707]=3.2927,[65660160]=14.7821,[65660161]=2.23336,[65660163]=3.06112,[65660164]=1.9545,[65660165]=2.04975,[65661312]=-11.0669,[65661313]=1.27576,[65661315]=1.21499,[65661317]=2.79028,[65661336]=-14.9433,[65684352]=0.285021,[65687808]=0.113642,[65687810]=0.177506,[65692416]=0.580193,[65692420]=0.490577,[65693189]=0.831358,[65693568]=-0.473874,[65694336]=7.50828,[65694720]=10.0277,[65694722]=12.9844,[65694723]=4.39987,[65697024]=2.32446,[65705856]=0.00608929,[65706240]=2.53601,[65706242]=0.342138,[65706244]=-2.84748,[65706264]=-4.92164,[65706624]=0.428809,[65706698]=-8.44105,[65707008]=-21.9024,[65707012]=-4.26376,[65707013]=4.08268,[65707060]=-4.91674,[65707083]=-4.96073,[65707084]=0.308361,[65707392]=-1.70753,[65707394]=0.00534299,[65707395]=2.65077,[65707396]=0.0161507,[65707397]=-0.283527,[65707418]=13.5458,[65707466]=-2.6109,[65707467]=0.224259,[65708160]=1.55782,[65708235]=-0.485718,[65710080]=0.604923,[65710464]=-7.30724,[65710515]=1.22393,[65710848]=-0.770735,[65710872]=3.68428,[65711232]=-0.667319,[65711616]=-7.59676,[65711617]=-6.12848,[65711618]=-4.31548,[65711640]=2.22624,[65711667]=-1.94309,[65711690]=2.98312,[65711691]=-1.67044,[65712000]=24.4807,[65712002]=-0.104126,[65712003]=-0.0488236,[65712005]=5.15545,[65712024]=5.27601,[65712051]=-4.01417,[65712075]=-8.58363,[65712076]=-1.15043,[65715072]=-3.8726,[65715456]=10.8419,[65715460]=-2.96657,[65715480]=-2.19565,[65716224]=2.88068,[65716608]=4.95118,[65716609]=2.84777,[65716612]=-0.140502,[65716659]=-0.83318,[65733888]=3.63768,[65733892]=1.33053,[65734656]=1.15033,[65734657]=2.40279,[65735040]=-7.70932,[65735114]=-38.9896,[65735856]=2.74253,[65736193]=-8.25196,[65738568]=-0.858563,[65739312]=1.49041,[65743104]=2.93205,[65743128]=0.619617,[65748864]=-60.1378,[65761536]=25.3254,[65761539]=0.690118,[65761540]=2.17241,[65761920]=0.165613,[65762688]=-14.3524,[65762690]=-10.4435,[65762691]=-6.60239,[65762692]=-1.94613,[65762693]=-20.074,[65766144]=-3.62571,[65766148]=-17.133,[65766168]=-28.5782,[65767296]=13.8821,[65767299]=-4.50009,[65767301]=3.71138,[65770752]=15.6776,[65770776]=-13.7545,[65770827]=-0.174009,[65771904]=9.20343,[65771906]=0.576638,[65790336]=12.3941,[65790341]=12.0228,[65793792]=5.09004,[65794944]=17.9117,[65795017]=-5.67087,[65803013]=0.664538,[65803776]=1.78991,[65804162]=14.7334,[65807616]=-0.733279,[65816115]=0.670671,[65816448]=-0.0187143,[65816832]=33.9004,[65816856]=1.53163,[65816858]=1.29687,[65816885]=-0.0562363,[65817216]=1.73924,[65817267]=-29.6812,[65817291]=2.15863,[65817600]=7.07275,[65817605]=1.36503,[65817651]=1.94231,[65817674]=0.26406,[65817675]=2.33952,[65817676]=0.210561,[65817984]=-63.9296,[65817986]=0.445854,[65817988]=-10.56,[65817989]=-3.38684,[65818008]=5.26761,[65818013]=16.1723,[65818034]=-204.838,[65818035]=-30.0463,[65818036]=1.13852,[65818058]=0.0623541,[65818059]=-40.6997,[65818060]=2.07138,[65820672]=6.89882,[65821056]=2.70227,[65821131]=-6.81624,[65821132]=0.908837,[65821440]=-9.34356,[65821444]=-4.628,[65821445]=-7.42939,[65821464]=3.55979,[65821491]=-1.18057,[65821515]=-3.0425,[65821824]=-1.68168,[65821829]=-0.530562,[65821848]=-10.0173,[65821877]=-1.61391,[65821899]=-0.496913,[65822208]=-13.6009,[65822283]=2.80067,[65822592]=9.45632,[65822593]=1.51586,[65822594]=2.58863,[65822596]=-2.69263,[65822616]=0.522967,[65822643]=-4.77233,[65822667]=1.29356,[65825304]=1.41552,[65826048]=-9.51924,[65826099]=-3.47894,[65826433]=-1.40504,[65826508]=-11.4123,[65826816]=0.117841,[65826844]=-3.31578,[65827200]=8.03246,[65827203]=2.99279,[65827204]=4.81287,[65827251]=1.62732,[65844508]=0.921768,[65845248]=4.482,[65845635]=-17.1341,[65845661]=1.25185,[65845704]=-22.5141,[65846837]=-14.2153,[65849088]=2.40002,[65859456]=-97.4429,[65872128]=10.9565,[65872176]=1.65233,[65873280]=-1.80277,[65873284]=-109.876,[65873285]=-29.9107,[65873304]=-2.72006,[65873331]=-4.08355,[65873332]=-1.76755,[65873355]=0.998434,[65876736]=-7.41177,[65876787]=-2.88918,[65876811]=-3.658,[65877888]=4.8625,[65877912]=4.99755,[65877939]=4.17097,[65877963]=-3.13652,[65881344]=11.0015,[65900928]=-0.0336316,[65900952]=0.149142,[65901002]=0.222647,[65905536]=0.245427,[65913218]=-0.54612,[65914059]=-0.0359451,[65914368]=-0.0652365,[65914371]=0.653843,[65914752]=-8.99324,[65914827]=0.482548,[65926707]=0.495631,[65927040]=-3.67254,[65927428]=0.0967257,[65927429]=3.69489,[65927808]=-30.6666,[65927811]=-13.3916,[65927812]=0.085207,[65927813]=5.49325,[65927856]=0.353805,[65927883]=1.17419,[65928192]=-60.1026,[65928195]=1.3468,[65928196]=0.383487,[65928197]=0.440445,[65928267]=-21.6502,[65928268]=5.20427,[65928576]=-29.923,[65928578]=-7.206,[65928579]=0.286885,[65928581]=-6.24519,[65928600]=-26.0029,[65928627]=-0.125443,[65928650]=0.573261,[65928651]=-8.45792,[65928652]=-64.7001,[65929347]=-1.62861,[65929728]=-0.203921,[65929779]=-1.26115,[65931264]=1.5713,[65931648]=-21.7887,[65931651]=-0.742334,[65931653]=-21.7428,[65931723]=3.15797,[65932032]=-5.58592,[65932056]=1.74923,[65932083]=1.08154,[65932107]=-0.485533,[65932416]=-18.8019,[65932440]=-6.46998,[65932467]=-8.48234,[65932490]=-20.1496,[65932491]=-33.8678,[65932800]=-1.72424,[65932801]=-8.30985,[65932804]=-0.566576,[65932824]=-1.32546,[65932875]=-25.8148,[65933184]=-23.0217,[65933185]=1.26145,[65933186]=-43.3498,[65933187]=1.0317,[65933189]=0.587192,[65933208]=-13.5491,[65933259]=-0.755409,[65935872]=-9.50639,[65935923]=0.931678,[65936256]=-0.238919,[65936331]=0.213396,[65936640]=-11.7129,[65936715]=-3.28825,[65937099]=-14.6597,[65937483]=-0.322029,[65937792]=4.96616,[65937816]=2.57282,[65937867]=-3.43276,[65954308]=0.791027,[65955840]=4.07738,[65956224]=-46.9324,[65959683]=-0.587574,[65960832]=0.389334,[65964672]=-5.80397,[65970050]=-133.48,[65970051]=-8.42726,[65973504]=-0.934051,[65982720]=7.49407,[65983872]=-9.01715,[65983896]=-53.2482,[65983947]=1.02528,[65987328]=-3.87367,[65987331]=-4.3324,[65987352]=-0.935063,[65987403]=-1.17907,[65988480]=-8.88098,[65988481]=1.76057,[65988482]=0.0690282,[65988554]=0.509979,[65988555]=-12.762,[65991936]=0.0362493,[66011522]=0.737109,[66025344]=50.2458,[66025346]=20.4423,[66025347]=-0.076612,[66025349]=0.39157,[66028800]=11.4896,[66037680]=-9.82351,[66038016]=-4.22925,[66038019]=2.83675,[66038020]=-17.632,[66038400]=-6.75669,[66038405]=-0.347791,[66038451]=-0.536541,[66038476]=-0.0464503,[66038784]=-12.3847,[66038789]=-59.9035,[66039168]=-48.3904,[66039170]=-187.913,[66039171]=-11.4055,[66039172]=1.37221,[66039192]=5.37087,[66039219]=0.105031,[66039243]=-21.4418,[66041856]=0.611652,[66042241]=-2.17861,[66042624]=-3.38204,[66042626]=4.91353,[66042628]=-3.2675,[66042648]=2.03896,[66042675]=0.68755,[66042699]=-6.46667,[66043010]=-2.52591,[66043059]=-7.05152,[66043392]=1.30993,[66043393]=-1.11743,[66043396]=1.45424,[66043467]=0.273328,[66043776]=3.0229,[66043778]=3.09502,[66043780]=0.378145,[66043781]=-11.1695,[66043800]=-0.011675,[66043801]=-2.63733,[66043827]=-5.31427,[66046464]=-11.2702,[66046848]=-9.35241,[66047232]=12.7795,[66047256]=8.3433,[66048000]=2.54635,[66048004]=-1.03409,[66048384]=11.7406,[66048434]=-4.26377,[66066432]=0.884995,[66066816]=-4.86984,[66066840]=0.709377,[66070272]=6.02386,[66071424]=-6.57475,[66079488]=-4.49087,[66079492]=-5.87825,[66084096]=1.88234,[66093312]=1.92318,[66093314]=-1.40571,[66093316]=-8.31144,[66093336]=14.6026,[66094464]=-5.94004,[66094466]=-0.860492,[66094467]=-29.8883,[66094468]=0.123071,[66094488]=-0.0884039,[66097920]=13.273,[66097923]=-2.48277,[66099072]=8.61733,[66099073]=-1.24777,[66099075]=0.774082,[66099077]=0.605328,[66099098]=0.978465,[66102528]=14.8199,[66102579]=-0.535728,[66103680]=8.89031,[66103681]=2.99101,[66120961]=-0.0877678,[66120987]=1.6584,[66121008]=18.8936,[66122112]=24.7753,[66122114]=0.740736,[66122160]=-32.5226,[66122184]=0.946927,[66125592]=6.60773,[66126720]=0.72177,[66130176]=2.48473,[66130248]=0.830884,[66135939]=6.6415,[66137088]=6.63253,[66139392]=24.2311,[66148608]=8.65153,[66148613]=2.87122,[66148661]=0.0285525,[66148682]=0.244316,[66148992]=-8.93997,[66148995]=-8.15833,[66148996]=-14.6358,[66149016]=-155.639,[66149045]=-15.7412,[66149067]=2.81836,[66149376]=-34.527,[66149380]=1.86417,[66149426]=5.84009,[66149427]=6.2567,[66149451]=0.0441337,[66149760]=-24.1414,[66149762]=0.204419,[66149763]=-0.0154001,[66149764]=0.544533,[66149765]=-21.0254,[66149784]=-11.7717,[66149786]=-0.0126643,[66149787]=-6.04478,[66149811]=-25.4443,[66149835]=4.49039,[66152448]=7.50861,[66152450]=1.086,[66152499]=-0.282609,[66152832]=-9.88577,[66152881]=0.679743,[66152883]=-13.5333,[66153216]=-3.06054,[66153220]=3.13202,[66153240]=-3.29904,[66153269]=-2.71432,[66153291]=-4.26855,[66153984]=-9.65284,[66153985]=-7.69282,[66153987]=-0.973376,[66153988]=-0.815552,[66153989]=-0.0176864,[66154008]=1.09616,[66154013]=-0.0344418,[66154035]=-22.7232,[66154059]=-1.41468,[66154368]=-6.4601,[66154369]=-1.99563,[66154370]=-0.188162,[66154371]=-3.85992,[66154372]=0.037328,[66154373]=1.32445,[66154392]=2.34611,[66154419]=-5.76009,[66154443]=6.75164,[66154444]=-8.18615,[66157056]=-5.65824,[66157440]=-3.98738,[66157515]=-7.36613,[66157824]=-1.94178,[66157848]=1.75864,[66157875]=0.584854,[66157899]=0.943086,[66158208]=-0.852736,[66158209]=-8.71738,[66158592]=-5.61609,[66158596]=0.182511,[66158616]=1.94737,[66158976]=7.74436,[66159000]=0.809115,[66159027]=-0.341055,[66159051]=0.957644,[66175488]=1.05202,[66176256]=-0.0753298,[66177024]=0.661527,[66177072]=3.13283,[66177408]=-13.4284,[66177480]=2.88769,[66177481]=-5.81028,[66180480]=-12.4945,[66180864]=-5.79995,[66182064]=0.533186,[66185088]=-14.3697,[66190080]=-3.43646,[66191232]=22.05,[66191307]=0.842196,[66194688]=2.91602,[66203904]=12.9475,[66203955]=0.184278,[66205056]=-58.019,[66205058]=-1.02596,[66205059]=-10.4297,[66205060]=0.0536671,[66205061]=0.110308,[66205080]=-4.54998,[66205082]=0.205818,[66205106]=8.82341,[66205107]=-15.5937,[66205130]=0.661683,[66205131]=0.42425,[66205132]=-0.127368,[66208512]=25.1985,[66208514]=-8.59346,[66208536]=2.17153,[66208563]=-11.9953,[66208587]=-10.075,[66209664]=21.8655,[66209665]=1.57445,[66209666]=0.0502845,[66209668]=1.31817,[66209669]=8.26949,[66209715]=-9.519,[66213120]=11.5535,[66213144]=0.00554233,[66213195]=0.439493,[66214272]=14.1539,[66214273]=5.18539,[66214276]=1.1667,[66214296]=4.84163,[66214323]=0.0261254,[66214347]=-3.60269,[66231580]=-0.0806507,[66231600]=-0.0846945,[66232704]=0.225363,[66232707]=-5.59815,[66232752]=0.894239,[66237312]=0.963542,[66237313]=0.336775,[66245380]=-7.70375,[66246528]=0.371379,[66246530]=-0.143136,[66249984]=2.4446,[66258816]=-10.9857,[66259200]=-6.77577,[66259204]=-7.62009,[66259274]=-0.0502545,[66259584]=-23.2079,[66259587]=-0.851004,[66259588]=0.788508,[66259659]=-41.4088,[66259968]=-12.2459,[66259970]=-27.7791,[66259971]=-68.3639,[66259973]=-28.8041,[66260042]=-36.457,[66260043]=-14.245,[66260044]=-0.217872,[66260352]=-163.124,[66260354]=-3.85369,[66260355]=0.969577,[66260356]=-21.526,[66260357]=-15.7113,[66260376]=-5.21185,[66260381]=-29.1534,[66260404]=-0.178195,[66260427]=-45.7697,[66261504]=-26.584,[66263040]=4.40706,[66263424]=-18.4595,[66263427]=-5.58573,[66263448]=-29.3127,[66263475]=-15.2172,[66263499]=1.19251,[66263808]=-9.83459,[66263832]=-19.7898,[66264192]=-16.6165,[66264194]=-6.34657,[66264195]=0.0103238,[66264197]=0.0256611,[66264243]=0.792617,[66264266]=-26.6063,[66264576]=-21.8838,[66264578]=-5.04805,[66264579]=-0.0836885,[66264580]=-2.25055,[66264600]=-15.6974,[66264603]=-0.141444,[66264651]=-0.306536,[66264960]=-22.4402,[66264963]=0.146763,[66264964]=-1.50616,[66264965]=-0.27283,[66264984]=0.0450226,[66265011]=-0.775656,[66265034]=-21.1329,[66265035]=-8.35932,[66267648]=1.11747,[66268032]=0.279869,[66268107]=0.141673,[66268416]=-18.4916,[66268440]=-5.59401,[66268467]=-2.76687,[66268491]=-10.9231,[66268800]=-7.05103,[66269184]=-0.392933,[66269187]=-5.07634,[66269568]=13.545,[66269569]=-0.193512,[66269619]=-14.1671,[66269643]=-0.227188,[66287304]=-28.9634,[66287616]=-20.1391,[66288000]=-40.4875,[66288001]=-24.7406,[66289152]=-10.8271,[66296448]=-7.60601,[66301824]=15.5837,[66314496]=6.32943,[66314500]=-7.50813,[66314571]=1.81413,[66315648]=-27.1887,[66315650]=9.16902,[66315652]=1.25562,[66315699]=1.45785,[66315722]=-14.3029,[66315723]=1.16575,[66319104]=-13.7412,[66319128]=-1.34108,[66319155]=-1.73379,[66319178]=-2.25434,[66319179]=0.214209,[66320256]=-1.61721,[66320259]=-2.68006,[66320330]=-5.26219,[66320331]=-1.42423,[66323712]=-0.10799,[66324864]=-4.79143,[66356736]=0.0970129,[66357122]=-0.101545,[66357124]=1.36539,[66357125]=1.0337,[66357888]=3.19546,[66360576]=0.201936,[66369408]=2.51407,[66369412]=1.96946,[66369792]=1.93373,[66370176]=-8.18336,[66370251]=-115.353,[66370560]=-1.49825,[66370611]=-89.9385,[66370635]=-9.00391,[66370944]=-6.95603,[66370948]=-9.73053,[66370949]=1.11153,[66370995]=-118.308,[66370996]=-2.81722,[66371019]=-3.22144,[66373707]=0.655337,[66374016]=1.68425,[66374400]=-10.7088,[66374424]=1.67764,[66374451]=1.36246,[66374475]=-0.126055,[66374784]=-4.06329,[66375168]=-14.1398,[66375171]=-0.857348,[66375243]=-0.151151,[66375552]=-2.92073,[66375557]=-4.87153,[66375627]=-10.709,[66375628]=0.836726,[66376704]=-1.11299,[66378315]=-8.58872,[66379008]=6.54155,[66397441]=1.02149,[66397443]=0.76711,[66397488]=1.60746,[66397516]=1.22098,[66398592]=2.55219,[66399744]=-6.29489,[66401664]=3.91543,[66402049]=-0.469956,[66402816]=4.5228,[66403200]=12.9874,[66406272]=2.24629,[66406656]=0.456098,[66412416]=-45.8277,[66425088]=4.67106,[66425089]=1.19181,[66425092]=1.04322,[66426240]=-10.969,[66426244]=1.14938,[66426245]=0.852963,[66426316]=6.9101,[66429696]=-9.57432,[66430848]=9.7119,[66430849]=0.1973,[66434304]=3.75931,[66435456]=3.3209,[66435457]=-4.30813,[66455040]=9.34071,[66458496]=-17.7124,[66458497]=7.43062,[66466560]=3.71605,[66466944]=2.62542,[66467712]=18.9851,[66467713]=0.781608,[66479616]=0.896811,[66480384]=10.5606,[66480768]=0.46108,[66480773]=3.95866,[66481152]=-7.90253,[66481156]=-0.799104,[66481226]=-12.1027,[66481227]=1.55605,[66481536]=-127.556,[66481537]=-0.585701,[66481539]=2.19261,[66481540]=0.925017,[66481560]=-204.752,[66481611]=-0.231152,[66484224]=1.15956,[66484299]=1.02904,[66484608]=-0.0475253,[66484659]=1.10137,[66484683]=1.80373,[66484992]=4.419,[66485043]=-7.85576,[66485066]=-29.2217,[66485376]=-0.584061,[66485451]=-3.1115,[66485760]=1.10022,[66485835]=0.278043,[66485836]=-1.17421,[66486144]=-10.4185,[66488832]=1.07229,[66489216]=-4.19466,[66489291]=1.78159,[66489600]=2.29583,[66489651]=0.108431,[66489675]=-0.307279,[66490368]=-2.3484,[66512712]=-12.7912,[66513480]=3.75895,[66521856]=-0.69447,[66521858]=-0.882986,[66523008]=1.61116,[66523009]=1.28105,[66523010]=0.675773,[66536832]=-28.2372,[66536833]=9.28347,[66536834]=-5.22987,[66538059]=-0.608313,[66540288]=-19.1028,[66541440]=-0.794248,[66541441]=0.191793,[66541442]=-0.607328,[66541443]=2.56596,[66541444]=-0.195257,[66541445]=1.30885,[66541464]=-17.005,[66544896]=1.07847,[66545281]=-1.81795,[66546048]=-3.38757,[66576768]=-0.438451,[66577152]=1.92312,[66577154]=1.51898,[66577995]=-0.106859,[66578304]=13.804,[66578306]=0.401919,[66578379]=-13.0023,[66590208]=1.20767,[66590592]=0.118106,[66590977]=2.57606,[66591360]=0.143457,[66591362]=-0.115514,[66591387]=0.119519,[66591434]=-18.3512,[66591435]=-0.030767,[66591744]=-25.1775,[66591747]=-12.4636,[66591748]=0.897402,[66591768]=-0.491366,[66591795]=-6.38137,[66591819]=-14.2335,[66592128]=-5.31349,[66592129]=-15.5157,[66592203]=-3.22346,[66592204]=-4.29731,[66592897]=2.09962,[66592949]=-2.11212,[66593280]=-0.769623,[66594816]=5.23066,[66595200]=-18.9163,[66595205]=-12.5998,[66595224]=-1.01402,[66595275]=0.829058,[66595584]=-3.29263,[66595659]=-1.94671,[66595968]=2.11333,[66595972]=4.50299,[66595973]=-2.38814,[66596352]=-1.8954,[66596354]=-0.262649,[66596376]=-0.714705,[66596736]=-23.9584,[66596737]=0.778183,[66596738]=-2.97007,[66596741]=3.34855,[66596787]=-0.0764145,[66596811]=-20.2207,[66599475]=0.210998,[66599808]=0.789786,[66599883]=1.97029,[66600216]=-14.5389,[66600267]=-4.29586,[66600651]=-0.766,[66601344]=-10.7904,[66618629]=4.8033,[66619008]=-16.7863,[66619392]=-13.8986,[66623232]=2.30561,[66624000]=1.4523,[66624001]=1.13007,[66632448]=-2.02608,[66632449]=-1.21145,[66632453]=-3.9675,[66633600]=0.493181,[66633605]=-0.0235371,[66646656]=0.140262,[66647424]=-1.02698,[66647425]=0.143156,[66647426]=0.152259,[66647429]=0.51113,[66647499]=-67.9857,[66647500]=-98.978,[66648626]=-3.48996,[66648651]=-2.67577,[66650880]=2.81299,[66650904]=-1.52062,[66652032]=-24.564,[66652034]=1.07477,[66652035]=0.0180536,[66652036]=-0.085321,[66652037]=-22.0864,[66652107]=-12.6476,[66655563]=0.0604563,[66656643]=-6.27373,[66688512]=-0.0700158,[66688896]=-0.480303,[66689664]=1.38751,[66689665]=1.82296,[66690048]=2.38548,[66700800]=-0.124446,[66701568]=-11.6249,[66701570]=-0.421404,[66701952]=-2.00036,[66701954]=7.12569,[66702336]=-88.9957,[66702341]=0.401621,[66702720]=-60.5924,[66702721]=0.818924,[66702722]=-4.18329,[66702723]=1.3474,[66702724]=2.98815,[66702725]=0.21852,[66702744]=0.0350169,[66702794]=0.750452,[66705408]=0.961382,[66705792]=0.672309,[66705795]=0.367049,[66706176]=-16.981,[66706251]=-8.47799,[66706561]=-3.77821,[66706944]=-16.8574,[66706948]=-6.87844,[66707019]=-0.0570389,[66707328]=0.275914,[66707330]=-4.65652,[66707331]=0.409834,[66710784]=-2.80106,[66710808]=1.16108,[66711552]=-7.3588,[66711936]=-3.65511,[66711937]=0.683287,[66730368]=4.39612,[66730371]=0.18245,[66733824]=-11.1245,[66733872]=-14.6067,[66734976]=2.77825,[66735024]=-1.71209,[66738120]=0.360401,[66744192]=0.0508321,[66756864]=3.51766,[66756869]=0.132546,[66758016]=-17.9466,[66758017]=1.80497,[66758018]=-48.9398,[66758019]=-37.8229,[66758020]=1.0124,[66758021]=-139.4,[66761472]=0.739498,[66762624]=10.0874,[66762625]=-7.40672,[66762627]=-11.1522,[66762628]=-4.17072,[66762629]=0.044134,[66766080]=1.36722,[66767232]=2.20629,[66767234]=-9.66217,[66784536]=2.1728,[66785664]=1.09088,[66785669]=0.955325,[66790272]=-5.0395,[66799104]=1.94838,[66799488]=-3.41228,[66811392]=-0.132955,[66811781]=0.215273,[66812160]=-0.310098,[66812544]=-135.892,[66812546]=1.62885,[66812548]=-0.39644,[66812549]=0.93314,[66812928]=-13.689,[66812930]=-0.49385,[66812932]=-19.3951,[66813312]=-53.6664,[66813316]=-89.8781,[66813317]=-107.851,[66813336]=0.304498,[66813363]=3.43996,[66814467]=-21.7948,[66816000]=8.4655,[66816384]=-14.2597,[66816435]=0.502473,[66816768]=1.79449,[66817152]=-32.4638,[66817153]=-1.04231,[66817155]=-22.309,[66817226]=-0.0274496,[66817536]=-12.6092,[66817540]=-3.48406,[66817611]=-0.0442617,[66817920]=-15.5324,[66817922]=-9.49733,[66817923]=1.71232,[66817925]=3.33945,[66817995]=-8.34855,[66820608]=-0.346678,[66820992]=-1.23412,[66821043]=-4.772,[66821376]=11.0242,[66821760]=0.69352,[66822528]=-8.82225,[66822529]=1.54295,[66822533]=-8.97439,[66840576]=-0.0703453,[66840577]=0.347902,[66840581]=2.85574,[66840960]=8.27688,[66840962]=1.40252,[66840964]=-0.0630313,[66840965]=1.5214,[66841032]=-0.000249684,[66844032]=-10.5328,[66844416]=0.42548,[66844848]=-0.204716,[66844872]=-0.0839598,[66845568]=-17.4218,[66845569]=0.602159,[66845571]=1.67462,[66849024]=2.04547,[66854784]=-12.487,[66854788]=0.1772,[66854789]=7.00684,[66858240]=2.45067,[66867456]=2.45934,[66867459]=0.798535,[66868608]=-17.8739,[66868609]=1.17418,[66868611]=10.5379,[66868612]=3.32189,[66868613]=1.4547,[66872064]=20.2725,[66872065]=-2.00243,[66873216]=16.7909,[66873217]=8.51956,[66873219]=-1.44764,[66873220]=-0.0577241,[66876672]=25.2864,[66877824]=6.76526,[66877828]=2.98834,[66896256]=11.0343,[66896260]=0.139336,[66896261]=2.02222,[66899712]=13.4449,[66900864]=0.532217,[66900892]=-12.8347,[66904320]=3.59462,[66909312]=-0.0165067,[66909696]=2.20808,[66910080]=-3.33483,[66910081]=0.654975,[66913536]=0.809383,[66922008]=-28.8899,[66922752]=7.10891,[66922753]=0.0414904,[66922757]=-0.284587,[66923136]=-18.5923,[66923137]=1.39641,[66923138]=-2.50652,[66923160]=1.48859,[66923187]=2.00539,[66923211]=2.32698,[66923520]=-213.584,[66923523]=0.302299,[66923524]=-61.5432,[66923525]=-89.9273,[66923549]=1.87462,[66923595]=-4.1666,[66923904]=-22.1601,[66923905]=0.385859,[66923906]=-1.47974,[66923907]=-0.830594,[66923908]=6.39451,[66923909]=-12.0104,[66923952]=-12.0923,[66923955]=0.155537,[66923979]=-25.8596,[66926976]=0.49812,[66927360]=-0.262924,[66927435]=-0.0436548,[66927744]=-43.5644,[66927795]=-0.155321,[66928128]=-15.5018,[66928129]=-1.71324,[66928132]=-1.83893,[66928133]=-0.541736,[66928154]=0.0385365,[66928512]=-22.5643,[66928516]=-5.52559,[66928536]=-27.7391,[66928563]=-7.674,[66928587]=-0.328198,[66931200]=-7.01744,[66931584]=0.306085,[66931968]=-2.67356,[66932736]=-0.241877,[66932740]=-0.486227,[66932741]=-13.1413,[66933120]=-11.6653,[66933121]=-2.26098,[66933144]=2.31494,[66933169]=-15.4661,[66950448]=-0.0683287,[66950784]=-22.0564,[66950788]=-22.0356,[66950808]=0.40053,[66951168]=-27.6296,[66951216]=0.0466445,[66951552]=-10.6421,[66951553]=-21.1262,[66954624]=1.41685,[66955008]=1.86089,[66955080]=-0.0421318,[66956160]=-21.5207,[66956162]=2.30617,[66956164]=1.71912,[66956208]=1.30741,[66960000]=-9.97712,[66960072]=-13.097,[66965376]=-70.7434,[66965377]=0.0530584,[66965378]=0.0302988,[66965380]=0.0413881,[66968832]=0.151562,[66978048]=-0.91407,[66978053]=1.39794,[66979200]=-67.2038,[66979201]=-8.3358,[66979202]=-17.3784,[66979203]=-13.3947,[66979204]=-1.5212,[66979205]=3.0609,[66980356]=-16.5874,[66982656]=1.9098,[66983808]=-26.5614,[66983810]=-5.04375,[66983812]=-0.0247261,[66983859]=-8.34621,[66987264]=-1.23829,[66987288]=-13.1671,[66987315]=-0.00675514,[66988416]=2.24398,[66988417]=0.275628,[66988418]=0.18608,[66988419]=2.68816,[66988467]=-0.166925,[67006848]=1.13214,[67006849]=0.308598,[67006850]=-0.0670312,[67010304]=2.43453,[67011456]=4.55156,[67014912]=1.89938,[67019140]=-0.356623,[67019520]=-0.211249,[67019525]=-0.247169,[67019904]=0.396972,[67019909]=0.543749,[67033035]=0.879859,[67033419]=0.657126,[67033728]=0.16883,[67033733]=2.31563,[67034116]=-6.42033,[67034187]=-3.89403,[67034496]=-1.87923,[67034498]=0.189357,[67034571]=-2.98286,[67038339]=-0.467286,[67038341]=-0.378538,[67038720]=-10.9206,[67038722]=0.987351,[67038795]=0.740439,[67039104]=9.16103,[67039109]=-14.6521,[67039128]=0.431962,[67039179]=-0.788405,[67042176]=0.98621,[67042200]=-5.15962,[67042251]=-5.06358,[67042560]=0.696379,[67043330]=-1.50315,[67043712]=-10.3875,[67043786]=-0.853236,[67063296]=-2.81801,[67063368]=-3.67711,[67065216]=5.05225,[67067978]=-1.43367,[67069824]=1.71539,[67069896]=1.30438,[67070208]=0.533379,[67089792]=0.42472,[67089793]=0.372029,[67090947]=-2.16508,[67093248]=-2.69591,[67094400]=-43.697,[67094403]=0.185694,[67095555]=-0.869271,[67097856]=5.29459,[67099008]=1.0103,[67099013]=-7.91794,[67130116]=-0.294433,[67144320]=1.9975,[67144704]=-18.4432,[67144707]=0.159114,[67144708]=-0.0565672,[67144709]=0.0996911,[67144778]=1.64268,[67144779]=3.382,[67145088]=-43.6961,[67145093]=0.630726,[67145112]=-21.1369,[67145163]=0.589366,[67145931]=1.21654,[67148160]=-0.0317438,[67148544]=3.05463,[67148619]=-23.4277,[67149312]=0.550674,[67149387]=-0.0432839,[67149696]=4.0582,[67149748]=-0.0562958,[67149771]=0.549394,[67153227]=0.484491,[67153920]=-2.66719,[67154304]=-13.637,[67154379]=-1.16579,[67172808]=-218.489,[67173960]=-4.80752,[67181184]=-4.43442,[67199232]=0.911335,[67201536]=-1.66886,[67201538]=6.10536,[67204992]=-8.14222,[67204997]=0.741856,[67241856]=-4.47376,[67253760]=0.441198,[67254144]=0.231841,[67254219]=0.318104,[67254528]=7.55293,[67254533]=1.89172,[67254912]=1.00902,[67254914]=3.42056,[67254916]=2.62468,[67254987]=0.690414,[67255296]=-0.167432,[67255297]=-0.630719,[67255299]=-0.0733347,[67255300]=0.137331,[67255301]=-11.8118,[67255320]=-0.0657035,[67255371]=-7.00963,[67255372]=0.517093,[67255680]=-109.374,[67255685]=0.121125,[67255754]=-204.819,[67255755]=-11.7427,[67256448]=1.60188,[67256907]=0.918232,[67259136]=-0.799299,[67259520]=8.4416,[67259595]=2.15255,[67259908]=-0.172999,[67259928]=0.495602,[67259979]=1.64224,[67260288]=-12.9101,[67260339]=-16.7613,[67262976]=-12.2531,[67263051]=0.302878,[67263360]=1.05096,[67264203]=-0.977105,[67264587]=-3.39356,[67264896]=-2.72591,[67264971]=-2.05046,[67310976]=7.1627,[67310980]=-0.0548094,[67311000]=0.76597,[67312181]=-23.6022,[67312202]=-30.0016,[67314432]=2.19182,[67315584]=-3.65031,[67315589]=-4.46104,[67315608]=-16.6108,[67319040]=2.22255,[67320193]=-8.22412,[67364738]=-28.8326,[67365120]=-1.45221,[67365124]=-21.9362,[67365504]=-12.3419,[67365555]=-155.615,[67365579]=-3.60374,[67365888]=-19.3118,[67365893]=-0.348124,[67365963]=0.223545,[67366272]=-51.4632,[67366273]=-55.9966,[67366274]=-0.850965,[67366276]=-0.658509,[67366277]=-0.511486,[67366323]=0.36089,[67366346]=-3.70389,[67366347]=-11.3925,[67367499]=-7.33618,[67369344]=1.39085,[67369419]=1.54987,[67369728]=-30.2455,[67369803]=-4.67832,[67370112]=-0.398808,[67370187]=-5.00283,[67370496]=-23.1874,[67370880]=-38.8253,[67370881]=-7.06687,[67370883]=-0.220869,[67370884]=-0.0890942,[67370885]=-37.2625,[67370955]=-10.8755,[67370956]=-14.2578,[67373952]=-10.1223,[67374336]=-0.984328,[67375105]=-10.0108,[67375178]=-1.32985,[67375488]=-9.11665,[67375490]=0.579635,[67375492]=-7.63158,[67393536]=1.86799,[67393920]=0.0905889,[67393925]=0.100068,[67393995]=1.27189,[67397376]=-12.137,[67397448]=-26.6021,[67397760]=-0.344636,[67397763]=-0.238573,[67397832]=-0.0796839,[67398216]=-0.0272341,[67398528]=-3.57479,[67398600]=-5.66063,[67398604]=-8.47629,[67401600]=0.496286,[67403136]=-8.39005,[67403208]=-6.39984,[67420417]=0.368971,[67420419]=-1.29813,[67420801]=-4.26957,[67421568]=-46.4634,[67421569]=-7.14896,[67421570]=-42.6878,[67421571]=-79.3308,[67421572]=-1.72816,[67421573]=-0.787739,[67421593]=-28.9759,[67425024]=-0.934193,[67425027]=-1.60897,[67425792]=0.133884,[67426176]=-15.7236,[67426178]=0.52597,[67426179]=-2.04369,[67426180]=-20.8287,[67426181]=2.14428,[67429632]=-21.3216,[67430784]=1.12781,[67430788]=1.01475,[67452672]=4.14396,[67453824]=-1.36938,[67457280]=0.671949,[67474945]=0.803049,[67475403]=-16.728,[67475712]=0.167823,[67475786]=-0.18876,[67476096]=-100.202,[67476101]=0.0418942,[67476480]=0.138667,[67476504]=-28.914,[67476555]=-0.0156148,[67476864]=-21.3735,[67476865]=0.0551494,[67476867]=-0.0783579,[67476868]=-16.8497,[67476869]=-9.0998,[67476915]=-51.9769,[67476939]=0.256086,[67476940]=-0.150901,[67479552]=17.2378,[67479936]=-6.3972,[67479941]=-0.945965,[67480320]=1.26186,[67480395]=-5.55293,[67480704]=-15.4693,[67480707]=-5.38256,[67481088]=1.44371,[67481091]=-3.13914,[67481092]=1.49883,[67481472]=-21.8406,[67481476]=0.889384,[67481477]=-20.5452,[67481496]=-11.2925,[67481522]=-0.370657,[67481547]=-5.32117,[67484928]=0.996768,[67485313]=0.513414,[67485696]=-0.536128,[67485701]=-0.34961,[67486080]=0.247147,[67486082]=0.109548,[67486085]=-10.858,[67504128]=2.18723,[67504512]=0.783823,[67504536]=-0.039853,[67504584]=0.206846,[67504589]=0.11718,[67507968]=0.333948,[67508352]=2.61973,[67509120]=-4.79467,[67509192]=-29.1132,[67509196]=-0.0569144,[67513728]=-11.0088,[67531008]=0.1258,[67532160]=-9.34341,[67532161]=-5.67325,[67532162]=1.00642,[67532163]=-1.23756,[67532164]=-6.76994,[67532165]=-9.36088,[67532186]=-0.0828318,[67535616]=-8.75727,[67535619]=0.714297,[67535621]=-6.34862,[67536768]=-8.34154,[67536770]=-3.16685,[67536772]=-3.42758,[67536794]=-1.36497,[67540224]=5.66848,[67541376]=-12.4776,[67541377]=1.34154,[67541378]=-0.649573,[67541380]=1.19276,[67541381]=-0.402258,[67541427]=-0.498497,[67558656]=3.69555,[67558685]=2.83726,[67559808]=2.25388,[67559809]=-28.807,[67559811]=0.338078,[67559812]=-21.8847,[67563264]=7.80049,[67564416]=-3.85245,[67567872]=0.899028,[67572480]=-10.1057,[67572555]=-12.8926,[67572864]=0.118114,[67573248]=1.12901,[67573632]=2.07424,[67585536]=-21.9797,[67585538]=-29.3247,[67585920]=-22.8707,[67585924]=-22.3102,[67585994]=-13.0761,[67585995]=0.598042,[67586304]=-18.3253,[67586307]=0.0186433,[67586353]=-16.9331,[67586354]=-14.3873,[67586379]=-12.9275,[67586688]=-188.592,[67586691]=-0.301896,[67586692]=-3.26827,[67586693]=-7.31056,[67587072]=-208.134,[67587073]=-7.17805,[67587074]=0.832471,[67587096]=-28.9429,[67587124]=-2.50729,[67587146]=-0.103744,[67587147]=-92.2904,[67587456]=-17.0855,[67587457]=-0.0781203,[67587485]=1.00437,[67587506]=-1.3072,[67587507]=0.368831,[67587531]=0.0611324,[67588608]=-12.6298,[67588659]=-9.62208,[67590144]=1.89862,[67590195]=-0.575013,[67590528]=-0.215877,[67590579]=0.362061,[67590912]=0.175261,[67590913]=0.379004,[67590963]=0.256758,[67591296]=-3.47358,[67591297]=-8.46671,[67591298]=-2.32703,[67591299]=1.04382,[67591301]=-10.7982,[67591320]=-2.42093,[67591347]=-11.1439,[67591371]=-0.102813,[67591372]=-0.173581,[67591680]=-42.9565,[67591682]=-18.8586,[67591683]=-1.86331,[67591685]=-4.9466,[67591731]=-8.97516,[67591755]=-12.4656,[67591756]=-10.6096,[67592064]=-9.86062,[67592065]=-8.53546,[67592069]=-8.2913,[67592088]=-14.8278,[67592112]=-4.85957,[67592139]=-19.0778,[67592140]=-13.513,[67594752]=-11.9964,[67594776]=0.0462272,[67595136]=-0.0937295,[67595187]=1.03881,[67595520]=0.166572,[67595544]=-16.6059,[67595904]=0.373988,[67595906]=-3.21572,[67595952]=-2.46559,[67596288]=-4.01532,[67596289]=-0.289103,[67596291]=0.266057,[67596363]=-1.89725,[67596672]=1.01362,[67596675]=-10.8248,[67596723]=-4.80321,[67596748]=-6.28923,[67613952]=-0.101069,[67614338]=0.937885,[67614340]=1.40666,[67614341]=0.531578,[67614384]=-28.9908,[67614412]=-16.7705,[67615104]=6.21655,[67615105]=1.39736,[67615109]=1.75138,[67615176]=0.0517665,[67618248]=-8.02829,[67618560]=0.212685,[67618608]=-14.6804,[67619016]=2.00437,[67619328]=-6.09187,[67619329]=-1.06077,[67619400]=-1.40576,[67619712]=-1.25385,[67619717]=-0.664834,[67619736]=-16.857,[67619784]=-35.145,[67619788]=-4.98416,[67624322]=0.250745,[67624392]=-14.4544,[67628928]=1.47006,[67641600]=-29.2454,[67641651]=-0.144152,[67642752]=-33.0688,[67642754]=-34.5733,[67642755]=0.628132,[67642756]=-0.0995706,[67642803]=0.0510163,[67646208]=-16.0175,[67646232]=-0.564373,[67646237]=-8.32265,[67647360]=-2.25828,[67647361]=0.0685673,[67647362]=0.0576314,[67647435]=0.0573933,[67650816]=2.28759,[67651637]=-2.16319,[67651968]=-1.6752,[67652019]=-2.81552,[67669249]=-0.0100617,[67669253]=-0.0310469,[67670400]=0.252595,[67670401]=1.55421,[67670402]=0.650245,[67670403]=-0.0146677,[67670405]=-16.6237,[67678464]=1.19256};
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
    return wet*12.0+stock*12.0+charge*12.0;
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
