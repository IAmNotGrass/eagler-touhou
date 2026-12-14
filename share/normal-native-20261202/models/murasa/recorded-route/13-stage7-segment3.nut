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
local wait_for=1464;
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
local AE_SEED=2290897;
local AE_EPSILON=0.6;
local AE_ALLOWED=0;
local AE_NEAR=120;
local AE_FAR=240;
local AE_DURATION=24;
local AE_CHARGE=96;
local AE_CAUTION=70;
local AE_CRITICAL=40;
local AE_GUARD=true;
local AE_PALETTE=[0,1,2,3,4,5];
local AE_CHECKPOINT={["stage"]=7.0,["phase"]=3.0,["ehp"]=440.0,["emax"]=440.0,["hp"]=70.0,["shield"]=10.0,["water"]=0.0,["water_max"]=1000.0,["stock"]=0.0,["energy"]=2.0,["enabled"]=1.0,["event"]="murasa_stage7",["continues"]=0.0,["px"]=268.528,["py"]=184.443,["ex"]=96.0,["ey"]=319.0,["com"]=0.0,["attack"]=23.0,["frame"]=73860};
local AE_EVALUATION=false;
local AE_Q={[222960000]=26.0943,[222960005]=26.6547,[222963072]=97.8129,[222963456]=94.1005,[222963531]=42.9654,[222963840]=85.0101,[222964224]=118.48,[222964299]=94.0545,[222964608]=184.774,[222964610]=61.008,[222964611]=163.497,[222964637]=106.92,[222964661]=127.881,[222964682]=164.449,[222976512]=62.4461,[222976560]=42.2603,[222976896]=-8.74912,[222976944]=50.0055,[222976947]=-23.1608,[222976971]=49.6008,[222976972]=5.28831,[222977355]=25.1669,[222977715]=75.7373,[222978122]=61.0135,[222978432]=45.4523,[222978433]=71.9476,[222978456]=71.6721,[222978480]=10.181,[222978507]=19.2717,[222978508]=23.8888,[223015300]=57.1823,[223018752]=70.3256,[223019904]=183.238,[223019905]=112.483,[223019906]=148.962,[223019908]=154.46,[223019909]=122.444,[223019979]=58.0328,[223032576]=20.1306,[223032579]=42.1291,[223032627]=63.8046,[223032650]=72.2813,[223033419]=-9.007,[223033728]=91.5426,[223033731]=31.9606,[223033733]=47.3506,[223033776]=8.74236,[223033781]=18.7827,[223033803]=19.413,[223061378]=87.1893,[223069131]=53.8653,[223069440]=155.654,[223069464]=115.78,[223069515]=173.522,[223070208]=11.4368,[223070592]=52.6387,[223070596]=55.4636,[223073280]=63.0091,[223073664]=85.7528,[223073688]=99.9285,[223073739]=100.02,[223074048]=141.451,[223074072]=66.7291,[223074073]=70.3092,[223074099]=112.069,[223074122]=119.252,[223074123]=92.7018,[223074508]=144.771,[223074816]=109.809,[223074818]=154.911,[223074867]=137.406,[223074890]=176.443,[223074891]=59.7598,[223074892]=127.006,[223075200]=193.5,[223075201]=132.177,[223075202]=69.129,[223075203]=181.05,[223075204]=92.986,[223075205]=142.205,[223075224]=216.337,[223075228]=141.43,[223075251]=161.862,[223075252]=89.6757,[223075274]=146.665,[223075275]=144.213,[223075276]=137.894,[223084491]=66.5846,[223087155]=36.8496,[223087178]=50.9167,[223087179]=-66.955,[223087180]=35.8593,[223087490]=83.7928,[223087492]=58.3662,[223087513]=53.3187,[223087539]=21.5673,[223087563]=23.2984,[223087564]=26.9197,[223087873]=102.03,[223087874]=42.7868,[223087896]=73.8665,[223087899]=55.8926,[223087921]=38.0908,[223087923]=57.7383,[223087946]=59.2113,[223087947]=50.5301,[223087948]=32.9183,[223088260]=65.2732,[223088307]=36.1983,[223088330]=53.2703,[223088331]=-8.76499,[223088644]=70.3592,[223088688]=94.768,[223088691]=54.6189,[223088714]=36.5728,[223088715]=53.0291,[223088716]=63.4018,[223089026]=133.005,[223089027]=13.397,[223089028]=60.8497,[223089048]=28.0652,[223089051]=115.743,[223089053]=32.2024,[223089072]=63.582,[223089075]=60.7627,[223089077]=70.5041,[223089098]=101.104,[223089099]=54.9162,[223110912]=95.4647,[223114824]=74.4808,[223114828]=38.5928,[223115136]=57.2484,[223115209]=35.4284,[223115520]=131.548,[223115596]=46.37,[223115904]=55.261,[223115976]=101.999,[223116340]=76.276,[223116360]=78.7944,[223116673]=95.5743,[223116720]=75.7139,[223116747]=50.9023,[223116748]=110.553,[223125892]=30.7974,[223129344]=92.3377,[223129419]=56.6741,[223130496]=194.748,[223130497]=147.943,[223130498]=100.318,[223130499]=132.978,[223130500]=81.5734,[223130501]=132.864,[223130520]=130.911,[223130545]=48.9889,[223130549]=42.1559,[223130570]=89.5961,[223130571]=98.2653,[223139715]=10.7734,[223143169]=64.7629,[223143170]=69.7137,[223143173]=112.609,[223143197]=89.6533,[223143216]=94.2729,[223143219]=45.0434,[223143220]=-49.152,[223143221]=-0.0780333,[223143243]=76.3572,[223143244]=59.6635,[223144320]=97.41,[223144321]=84.4189,[223144322]=94.8542,[223144323]=112.935,[223144324]=76.8566,[223144325]=52.8332,[223144347]=51.3894,[223144369]=58.2078,[223144370]=19.4837,[223144371]=40.962,[223144372]=97.1021,[223144373]=59.8852,[223144394]=41.0199,[223144395]=35.1344,[223144396]=2.50154,[223170864]=69.9621,[223170888]=77.9391,[223170893]=36.5542,[223171968]=120.23,[223172016]=60.104,[223172042]=40.4594,[223172044]=72.9655,[223172045]=123.962,[223179648]=63.5081,[223180032]=47.9188,[223183872]=83.1785,[223183947]=42.3426,[223184256]=93.2259,[223184260]=84.2181,[223184330]=80.2279,[223184641]=84.3786,[223185025]=69.6382,[223185027]=51.2698,[223185099]=102.868,[223185408]=102.098,[223185409]=47.8425,[223185413]=140.827,[223185433]=103.467,[223185792]=180.507,[223185793]=149.827,[223185794]=51.2756,[223185866]=167.307,[223193089]=38.567,[223193547]=31.36,[223197696]=42.5161,[223197697]=53.3746,[223197698]=57.216,[223197744]=97.9264,[223197745]=20.502,[223197747]=60.6365,[223197749]=40.3101,[223197770]=123.674,[223197771]=56.0798,[223197772]=36.5119,[223198080]=90.2805,[223198083]=50.0163,[223198085]=59.383,[223198104]=73.8293,[223198131]=62.0006,[223198154]=58.4467,[223198155]=69.9662,[223198156]=34.1567,[223198464]=72.1114,[223198488]=68.934,[223198489]=44.4685,[223198491]=31.9647,[223198492]=70.9672,[223198493]=49.0687,[223198515]=52.3189,[223198538]=78.7275,[223198539]=49.5686,[223198540]=42.1055,[223198848]=55.4116,[223198850]=39.1439,[223198851]=43.4798,[223198853]=53.7906,[223198898]=77.5373,[223198924]=42.0183,[223199232]=50.4176,[223199233]=37.8925,[223199234]=-14.5416,[223199236]=84.3701,[223199256]=72.2335,[223199281]=3.42419,[223199282]=57.767,[223199283]=48.3691,[223199306]=32.4518,[223199307]=21.4351,[223199308]=46.5808,[223199616]=29.9591,[223199620]=1.53914,[223199640]=84.4632,[223199667]=75.5963,[223199690]=93.1753,[223199691]=61.9233,[223225392]=56.5828,[223225421]=-37.7147,[223225728]=57.3185,[223225731]=8.27043,[223226496]=48.9049,[223226497]=72.3773,[223226546]=119.604,[223226568]=-1.4543,[223226880]=54.7184,[223226883]=73.1106,[223226952]=82.1286,[223226956]=35.9614,[223227288]=84.3095,[223227312]=62.9498,[223227336]=127.419,[223290240]=53.4052,[223290675]=43.5907,[223294852]=50.776,[223294924]=41.7621,[223295232]=184.703,[223296002]=74.1348,[223296004]=68.2838,[223296005]=204.968,[223296384]=159.69,[223296385]=131.302,[223296387]=95.2353,[223296388]=75.5713,[223296408]=88.5069,[223296458]=153.764,[223308312]=68.8638,[223308362]=78.2495,[223308721]=67.2164,[223308747]=-14.2637,[223309080]=50.8566,[223309107]=59.9093,[223309131]=41.5661,[223309132]=-2.8051,[223309825]=0.757155,[223309877]=26.8215,[223309899]=56.0266,[223310210]=111.081,[223310257]=55.9446,[223310284]=44.1513,[223337857]=67.8075,[223347076]=67.3036,[223350528]=130.949,[223351680]=176.073,[223351681]=68.676,[223351683]=121.544,[223351684]=68.0986,[223351685]=177.511,[223364352]=29.8338,[223364402]=3.91138,[223364403]=13.9133,[223365504]=67.4024,[223365506]=44.7933,[223365508]=44.0865,[223365528]=-15.2352,[223365529]=65.4303,[223365553]=16.7318,[223365555]=8.37208,[223365557]=-22.3891,[223365578]=-42.1665,[223365579]=37.6468,[223392072]=66.8914,[223393152]=159.576,[223393225]=82.0308,[223400832]=34.3262,[223401240]=185.125,[223401291]=121.231,[223402368]=105.389,[223402372]=95.1744,[223402395]=109.067,[223402443]=52.4028,[223402444]=9.27934,[223405440]=104.767,[223405444]=82.8355,[223405467]=85.9248,[223405824]=122.186,[223405829]=127.482,[223405848]=102.436,[223405875]=97.7497,[223405898]=85.7262,[223405899]=98.6568,[223406208]=45.8642,[223406594]=203.868,[223406643]=176.537,[223406667]=113.712,[223406976]=168.02,[223406977]=180.699,[223406978]=204.91,[223406979]=106.436,[223406980]=172.179,[223406981]=138.711,[223407000]=234.934,[223407003]=129.409,[223407005]=149.077,[223407026]=77.4881,[223407027]=145.362,[223407050]=139.735,[223407052]=122.109,[223415064]=90.1257,[223418880]=47.7866,[223418885]=38.5469,[223418955]=73.0534,[223419264]=16.9505,[223419266]=-45.3042,[223419267]=37.5911,[223419269]=44.0432,[223419317]=78.6476,[223419338]=39.5209,[223419339]=24.3675,[223419340]=18.1269,[223419648]=107.143,[223419649]=44.2302,[223419650]=-6.16454,[223419652]=37.724,[223419672]=14.8164,[223419675]=5.65769,[223419677]=-22.3146,[223419697]=83.1188,[223419698]=49.1021,[223419699]=73.5943,[223419722]=22.9793,[223419723]=71.3627,[223419724]=49.5051,[223420036]=47.5064,[223420083]=42.6109,[223420416]=86.212,[223420418]=70.8866,[223420440]=60.949,[223420466]=-28.0187,[223420467]=115.062,[223420491]=83.034,[223420492]=44.0129,[223420800]=82.5137,[223420801]=55.4883,[223420802]=68.7086,[223420803]=91.4448,[223420804]=75.4028,[223420805]=72.6379,[223420825]=61.6455,[223420826]=71.6391,[223420828]=138.698,[223420829]=4.99426,[223420848]=25.4157,[223420849]=59.8716,[223420850]=105.328,[223420851]=77.4637,[223420852]=76.5729,[223420874]=27.8892,[223420875]=97.949,[223420876]=81.7733,[223446912]=68.5115,[223447300]=47.4961,[223447344]=211.673,[223447368]=203.325,[223447728]=58.0233,[223448064]=82.6076,[223448115]=47.5602,[223448449]=120.654,[223448453]=223.824,[223448472]=90.2502,[223448524]=28.2141,[223457664]=67.0369,[223461120]=178.412,[223461121]=110.259,[223461125]=117.193,[223461169]=55.4923,[223461195]=47.1895,[223462272]=181.391,[223462275]=109.746,[223462276]=115.83,[223462277]=170.792,[223462296]=49.0742,[223462321]=119.357,[223462323]=71.4658,[223462347]=117.671,[223470387]=50.4341,[223470411]=64.6492,[223474944]=95.4174,[223474945]=94.3537,[223474946]=60.2561,[223474947]=75.7334,[223474948]=40.3878,[223474949]=78.3377,[223474968]=59.7225,[223474971]=31.6706,[223474995]=25.6382,[223474997]=135.726,[223475019]=64.709,[223475763]=43.7178,[223476096]=130.019,[223476097]=65.0339,[223476098]=106.358,[223476099]=78.2552,[223476100]=62.1419,[223476101]=127.595,[223476120]=162.214,[223476144]=83.4111,[223476145]=92.4614,[223476147]=75.0418,[223476148]=102.277,[223476149]=171.376,[223476170]=83.24,[223476171]=49.8042,[223476172]=49.9278,[223502592]=88.3135,[223502596]=26.9473,[223502597]=74.9116,[223502616]=90.8332,[223503744]=172.703,[223503746]=100.911,[223503768]=173.205,[223503792]=80.1041,[223503797]=186.533,[223503820]=26.8439,[223511040]=179.496,[223511424]=142.463,[223511808]=57.455,[223512576]=168.041,[223515648]=124.145,[223516032]=127.212,[223516800]=101.021,[223517184]=130.517,[223517185]=103.429,[223517187]=34.0854,[223517189]=92.0643,[223517235]=69.9809,[223517259]=114.941,[223517568]=140.132,[223517592]=51.1125,[223517621]=55.6185,[223524864]=33.0331,[223526400]=58.4255,[223526859]=59.9086,[223529475]=53.0414,[223529476]=20.1838,[223529477]=39.0872,[223529496]=40.8598,[223529522]=80.4617,[223529523]=10.7929,[223529546]=75.0735,[223529856]=66.3111,[223529857]=61.0654,[223529858]=-20.5113,[223529859]=33.0326,[223529860]=43.3158,[223529861]=66.3965,[223529905]=26.3059,[223529909]=47.5668,[223529931]=28.7603,[223529932]=31.6069,[223530291]=54.5768,[223530315]=92.179,[223530624]=63.8853,[223530625]=33.1446,[223530626]=40.3203,[223530627]=97.8426,[223530628]=36.1829,[223530629]=-21.9214,[223530648]=63.3715,[223530675]=13.6912,[223530676]=56.7199,[223530698]=27.4077,[223531008]=74.9008,[223531009]=58.5714,[223531010]=141.042,[223531011]=40.5349,[223531032]=43.3943,[223531056]=74.0072,[223531059]=56.3685,[223531082]=29.7609,[223531083]=21.4059,[223531084]=34.5661,[223531392]=95.4743,[223531393]=20.4959,[223531394]=92.6646,[223531416]=-5.84538,[223531443]=55.0304,[223531467]=11.2307,[223531468]=59.3261,[223552512]=190.085,[223552536]=155.383,[223552896]=132.35,[223554048]=107.655,[223557120]=60.0051,[223557123]=34.3712,[223557504]=94.8883,[223557505]=71.9527,[223557509]=40.4563,[223557578]=50.4225,[223558273]=65.7504,[223558275]=69.4514,[223558276]=50.035,[223558344]=-28.2121,[223558656]=94.1585,[223558680]=44.9959,[223558709]=58.7151,[223558729]=91.4331,[223558730]=20.5508,[223559040]=87.2649,[223559041]=68.5356,[223559064]=-20.0539,[223559088]=95.77,[223559112]=108.548,[223559114]=107.034,[223622016]=46.1376,[223626624]=87.9887,[223627083]=82.5731,[223627396]=66.5893,[223627781]=177.026,[223628164]=119.047,[223628165]=130.82,[223640834]=55.4232,[223641984]=79.3254,[223642059]=14.7098,[223669248]=32.1805,[223683456]=191.517,[223683458]=131.602,[223683459]=129.347,[223683460]=98.8172,[223697280]=58.5977,[223732608]=89.1081,[223732997]=94.4547,[223733376]=60.3656,[223736832]=70.7022,[223737604]=65.568,[223737984]=88.2589,[223738059]=124.889,[223738368]=103.169,[223738369]=123.186,[223738443]=143.319,[223738752]=126.547,[223738753]=117.713,[223738754]=140.67,[223738756]=48.4216,[223738757]=80.1897,[223738827]=122.816,[223751040]=98.0728,[223751424]=94.94,[223751426]=49.2302,[223751808]=89.338,[223751883]=57.843,[223752192]=43.9349,[223752194]=42.6453,[223752195]=78.3706,[223752196]=33.2576,[223752240]=53.1645,[223752243]=-26.8616,[223752267]=64.671,[223752576]=45.1889,[223752579]=37.2641,[223752581]=78.9594,[223752600]=7.18745,[223752625]=7.24356,[223752650]=29.0764,[223752651]=37.48,[223752652]=82.0936,[223773696]=47.3438,[223778688]=71.255,[223779072]=97.3293,[223779912]=65.1064,[223780272]=46.3007,[223780296]=85.0236,[223788288]=118.867,[223789440]=117.366,[223792896]=116.927,[223792897]=132.991,[223792900]=90.7623,[223792901]=81.5808,[223794048]=209.696,[223794049]=135.127,[223794050]=84.5678,[223794051]=196.569,[223794052]=151.985,[223794053]=180.849,[223794122]=185.745,[223794123]=144.452,[223803264]=76.4777,[223806720]=66.9306,[223806721]=53.377,[223806723]=93.5825,[223806745]=19.9297,[223806795]=54.684,[223807128]=27.1515,[223807872]=79.365,[223807874]=78.9626,[223807875]=87.26,[223807877]=52.5205,[223807921]=7.90207,[223807924]=27.7381,[223807946]=57.1239,[223807947]=-36.7096,[223807948]=68.9988,[223829760]=58.0176,[223834368]=70.1946,[223835568]=93.9722,[223843968]=53.6888,[223848576]=132.124,[223848580]=57.5553,[223848651]=79.102,[223848960]=89.9004,[223848964]=93.9585,[223848965]=111.789,[223849344]=116.88,[223849348]=46.4901,[223849418]=122.993,[223857024]=25.4501,[223858564]=13.4145,[223861248]=57.8087,[223861322]=-83.5061,[223861324]=31.9954,[223861632]=21.3516,[223861683]=136.087,[223861708]=-0.00650528,[223862400]=37.3826,[223862404]=17.8751,[223862452]=120.484,[223862475]=15.8658,[223862476]=22.1743,[223862784]=39.3376,[223862786]=78.6952,[223862787]=53.3084,[223862788]=58.7689,[223862833]=48.6361,[223862834]=73.7624,[223862837]=8.93261,[223862858]=-34.0849,[223862860]=58.6999,[223863171]=27.899,[223863173]=36.102,[223863193]=29.9187,[223863219]=49.6254,[223863242]=147.735,[223863243]=-72.7765,[223889280]=58.4521,[223890434]=96.6407,[223953792]=40.0658,[223959552]=142.886,[223972224]=30.2071,[223972299]=51.9402,[223973376]=45.1732,[223973762]=44.7667,[223973808]=-22.5413,[223973834]=35.529,[224001408]=56.5914,[224015232]=186.205,[224015307]=92.4898,[224027906]=43.3684,[224027909]=47.2333,[224029059]=31.7237,[224029061]=61.6256,[224029107]=28.8535,[224056704]=23.6301,[224056707]=70.321,[224064384]=134.534,[224068613]=64.8146,[224068995]=101.011,[224068997]=72.8818,[224069376]=80.6033,[224069760]=141.519,[224070146]=234.182,[224070147]=129.708,[224070149]=126.549,[224070528]=217.631,[224070529]=112.066,[224078208]=81.9475,[224082432]=95.8026,[224082435]=79.6615,[224082816]=64.0985,[224082817]=33.9873,[224082867]=45.0764,[224082892]=56.81,[224083200]=67.9732,[224083201]=63.9404,[224083202]=50.8914,[224083203]=62.6309,[224083204]=57.8193,[224083205]=66.218,[224083251]=79.0984,[224083586]=66.4898,[224083968]=51.1157,[224083969]=73.848,[224083973]=73.5341,[224083992]=46.437,[224084018]=81.9101,[224084021]=46.7107,[224084042]=26.8206,[224084352]=79.749,[224084353]=58.8395,[224084354]=36.6855,[224084355]=64.0779,[224084356]=101.601,[224084357]=76.409,[224084376]=32.3822,[224084402]=77.0034,[224084403]=82.8302,[224084427]=59.6376,[224110080]=35.5311,[224110848]=101.713,[224110850]=56.6649,[224111616]=83.3672,[224111618]=134.316,[224111619]=62.0065,[224111621]=47.7192,[224112000]=115.052,[224112002]=32.4612,[224112003]=64.5444,[224112005]=149.748,[224112076]=1.032,[224120068]=91.1721,[224121218]=94.5939,[224124672]=109.991,[224124674]=102.64,[224124675]=32.8269,[224124677]=81.7752,[224125056]=124.026,[224125824]=201.118,[224125825]=162.307,[224125826]=180.634,[224125827]=170.8,[224125828]=144.689,[224125829]=91.6934,[224133888]=97.1945,[224138112]=41.8024,[224138496]=82.7248,[224138497]=67.8972,[224138499]=51.8414,[224138500]=62.2071,[224138501]=74.4896,[224138545]=103.824,[224138546]=103.209,[224138547]=50.7356,[224139648]=103.928,[224139649]=95.5843,[224139650]=83.6912,[224139651]=63.533,[224139652]=76.6625,[224139653]=72.0499,[224139698]=105.409,[224139700]=39.7506,[224139722]=30.3215,[224139723]=60.3666,[224166147]=118.46,[224167296]=158.295,[224167299]=137.218,[224167301]=68.8087,[224174592]=208.548,[224175746]=37.3645,[224176128]=149.496,[224176131]=30.562,[224179200]=114.485,[224179275]=154.258,[224179584]=113.041,[224180352]=152.982,[224180736]=187.256,[224180739]=38.95,[224180740]=52.9004,[224180741]=99.6095,[224181120]=154.351,[224181125]=107.638,[224189235]=58.8896,[224193024]=72.9258,[224193026]=37.6426,[224193028]=39.8384,[224193029]=49.8939,[224193075]=50.3373,[224193408]=85.8172,[224193409]=71.3108,[224193410]=70.1017,[224193411]=64.1498,[224193412]=47.5225,[224193458]=51.2658,[224193482]=11.4958,[224193483]=12.691,[224193792]=117.271,[224193797]=53.9823,[224193842]=77.7531,[224194176]=78.5749,[224194181]=67.2521,[224194226]=25.866,[224194228]=60.0891,[224194229]=75.62,[224194251]=-38.3056,[224194252]=27.3862,[224194560]=62.0828,[224194563]=49.5835,[224194565]=44.7493,[224194612]=56.6693,[224194946]=84.1644,[224194969]=26.5,[224194993]=107.711,[224216112]=138.006,[224220744]=1.95155,[224220748]=36.4577,[224221056]=70.8616,[224221057]=38.3232,[224221058]=42.4625,[224221440]=57.029,[224221824]=44.7016,[224221827]=68.3165,[224221872]=59.2653,[224222208]=155.604,[224222210]=133.051,[224222211]=71.1398,[224222212]=60.9361,[224222213]=90.3069,[224222232]=15.2114,[224222236]=-9.79891,[224222280]=124.711,[224222595]=74.5209,[224222597]=121.22,[224305536]=-3.7133,[224305539]=26.3983,[224333184]=13.9593,[224333186]=84.9932,[224360837]=8.59414,[224388480]=69.7437,[224388481]=53.2015,[224396160]=74.3375,[224400771]=58.9033,[224401541]=57.4683,[224401922]=41.7406,[224402304]=171.882,[224415050]=30.2503,[224415051]=23.8241,[224415360]=55.818,[224415744]=62.3074,[224415796]=58.4258,[224415819]=20.004,[224416130]=50.8975,[224416133]=4.71101,[224416202]=48.4191,[224416203]=-12.3054,[224442240]=82.3473,[224443777]=66.8178,[224443780]=80.5397,[224451840]=73.6441,[224456448]=105.59,[224457600]=129.272,[224457605]=64.4925,[224470272]=199.398,[224471426]=73.026,[224471429]=86.963,[224471473]=42.1411,[224471475]=42.5673,[224471498]=-0.206929,[224471499]=20.4523,[224471500]=-60.9061,[224497924]=75.7926,[224499072]=89.3966,[224510976]=96.852,[224511051]=55.24,[224511361]=47.5241,[224511363]=84.2777,[224512128]=84.0097,[224512177]=38.9751,[224512203]=59.6877,[224512587]=66.642,[224520627]=20.6097,[224521011]=16.6501,[224524801]=43.2093,[224525184]=170.221,[224525957]=65.3172,[224526002]=50.9478,[224526026]=33.9351,[224526336]=5.9327,[224526341]=10.2954,[224526384]=73.1718,[224526387]=-3.01144,[224526389]=30.1566,[224526412]=82.1991,[224552880]=41.7072,[224553601]=56.6898,[224553986]=73.5616,[224635828]=-18.7344,[224636211]=61.487,[224636928]=54.0768,[224636979]=36.093,[224637312]=40.2368,[224637364]=30.303,[224664960]=109.979,[224691456]=61.4374,[224691457]=50.3452,[224691458]=25.9416,[224691459]=53.4675,[224691460]=57.0676,[224691461]=57.7619,[224692608]=9.26847,[224719488]=43.3573,[224720328]=96.1538,[224732549]=60.26,[224732928]=30.4831,[224733699]=171.595,[224733771]=91.2858,[224733772]=46.2411,[224734080]=103.34,[224734085]=103.206,[224734156]=74.689,[224745984]=47.5949,[224746368]=37.9491,[224746369]=57.9829,[224746370]=65.5542,[224746373]=57.4174,[224746392]=59.9612,[224746752]=67.3883,[224746753]=12.4084,[224746754]=32.7235,[224746757]=37.5508,[224746803]=31.389,[224747137]=94.9877,[224747210]=159.214,[224747520]=46.7731,[224747521]=41.6971,[224747522]=109.628,[224747525]=35.4973,[224747569]=7.51515,[224747572]=62.4007,[224747594]=125.342,[224747595]=121.462,[224747596]=32.7905,[224747904]=61.7125,[224747906]=34.5562,[224747907]=27.0284,[224747955]=25.5882,[224747979]=105.92,[224747980]=43.0868,[224773632]=53.0645,[224774018]=82.5551,[224774404]=62.3898,[224774784]=56.9844,[224774789]=110.516,[224775168]=39.7905,[224775173]=64.532,[224775216]=88.1539,[224775552]=81.7141,[224775553]=152.733,[224775554]=93.0984,[224775576]=58.5733,[224784768]=90.1327,[224788224]=54.899,[224789378]=116.036,[224802048]=54.4166,[224802049]=56.6527,[224802050]=52.1687,[224802051]=50.7635,[224802052]=29.2583,[224802053]=53.9447,[224802099]=19.737,[224802123]=15.7822,[224803201]=56.2753,[224803202]=44.5145,[224803203]=60.8799,[224803205]=143.144,[224803251]=94.0087,[224803275]=48.1623,[224829696]=82.3599,[224830849]=81.7031,[224830853]=142.403,[224843136]=53.4613,[224843904]=83.3891,[224843979]=35.3114,[224851971]=123.128,[224852352]=95.2031,[224852403]=108.07,[224852427]=95.0156,[224852787]=76.9743,[224853504]=58.2599,[224856578]=71.3317,[224856579]=43.1106,[224856627]=49.0704,[224856651]=61.0769,[224856960]=66.571,[224856961]=62.6848,[224856962]=60.8798,[224856964]=58.477,[224856965]=2.89828,[224857011]=65.5784,[224857012]=29.559,[224857728]=52.458,[224857731]=122.806,[224857803]=8.3685,[224858112]=97.0721,[224858117]=11.1694,[224858136]=70.9206,[224858163]=74.7124,[224858164]=33.0984,[224858186]=50.1208,[224858187]=24.4617,[224858496]=46.4182,[224858501]=61.3846,[224884224]=28.6578,[224884611]=43.5689,[224884613]=85.9397,[224885376]=119.991,[224885377]=51.9228,[224885379]=53.4503,[224885760]=107.97,[224885762]=59.3509,[224885808]=80.8071,[224885832]=83.8246,[224944896]=72.8622,[224945666]=76.829,[224945669]=41.5994,[224946048]=109.521,[224946052]=36.3714,[224949121]=88.7927,[224949123]=21.1829,[224949504]=56.3556,[224949528]=99.2432,[224949579]=62.4853,[224950272]=116.792,[224950277]=92.1019,[224950346]=18.6005,[224950347]=63.25,[224950656]=176.582,[224950657]=95.4795,[224950659]=26.5109,[224950731]=41.0126,[224951424]=17.9113,[224951811]=14.401,[224953803]=70.7901,[224957952]=-5.10237,[224958336]=-12.7165,[224958339]=-66.0513,[224958341]=-3.25027,[224958387]=1.50987,[224958723]=-55.3119,[224958796]=-120.468,[224959104]=8.02581,[224959128]=-2.33308,[224959490]=-17.5166,[224959492]=-58.5938,[224959493]=-129.848,[224959538]=-25.5941,[224959872]=13.3109,[224959875]=4.82059,[224959899]=21.7836,[224962560]=5.80022,[224962561]=-37.97,[224962565]=-3.3968,[224962589]=10.7575,[224962608]=-99.8425,[224962611]=-2.21636,[224962635]=-37.3515,[224962945]=-5.59152,[224962948]=51.1108,[224962969]=-10.3732,[224962972]=46.4677,[224962992]=-50.252,[224962993]=10.1268,[224962995]=3.34026,[224963018]=13.2986,[224963019]=-49.628,[224963020]=-0.772071,[224963328]=22.8731,[224963329]=0.27308,[224963332]=30.1053,[224963333]=17.3007,[224963352]=18.8184,[224963377]=-87.6516,[224963380]=5.12133,[224963403]=-7.71982,[224963712]=0.452838,[224963713]=-9.42248,[224963736]=27.6487,[224964096]=38.2032,[224964097]=-12.0449,[224964099]=2.1537,[224964100]=0.743632,[224964120]=56.8077,[224964122]=-50.6364,[224964125]=1.39709,[224964144]=-5.42674,[224964145]=-7.713,[224964146]=94.1943,[224964147]=-10.0459,[224964171]=26.5241,[224964172]=20.3401,[224964480]=62.7399,[224964481]=29.1838,[224964482]=7.3239,[224964484]=20.6779,[224964505]=50.8547,[224964509]=0.807414,[224964529]=37.7051,[224964554]=46.4731,[224964555]=-102.078,[224964915]=18.624,[224965248]=-55.4837,[224965632]=28.4251,[224965633]=-10.0875,[224965635]=11.3184,[224967168]=-40.8757,[224967173]=15.107,[224967192]=-102.359,[224967193]=3.71064,[224967553]=11.9046,[224967556]=-10.3666,[224967576]=14.3156,[224967605]=13.3316,[224967936]=43.3128,[224967937]=7.70084,[224967939]=-21.0145,[224967965]=33.6362,[224967984]=18.5611,[224968010]=38.9747,[224968321]=-6.21503,[224968704]=-0.523171,[224968705]=-5.24977,[224968706]=-16.2771,[224968707]=-20.6104,[224968708]=-11.8347,[224968728]=-33.2192,[224968729]=0.273947,[224968730]=-4.79923,[224968752]=-3.28733,[224968753]=-9.23775,[224968754]=14.1022,[224968757]=-9.19816,[224968778]=0.49599,[224968779]=-31.5032,[224969088]=0.179492,[224969089]=-21.9172,[224969090]=12.5705,[224969091]=-31.9676,[224969092]=-45.8023,[224969093]=-8.71092,[224969112]=32.6516,[224969113]=-26.7363,[224969114]=-70.2049,[224969115]=-24.5448,[224969117]=-2.04499,[224969136]=-20.6328,[224969137]=-14.2564,[224969139]=-20.5394,[224969141]=-12.5806,[224969162]=24.7587,[224969163]=-67.4421,[224969164]=-73.4064,[224969496]=-19.791,[224969858]=57.12,[224970240]=21.3982,[224987136]=68.5501,[224987520]=62.1198,[224990597]=3.08586,[224990616]=1.55967,[224990640]=40.7455,[224991024]=54.8067,[224991744]=32.0083,[224991748]=18.9199,[224991749]=55.157,[224991768]=-17.0075,[224991816]=-58.776,[224992128]=23.113,[224992129]=45.6129,[224993284]=-3.70558,[224995200]=22.0194,[224995584]=102.132,[224995608]=16.5869,[224995656]=8.98455,[224996812]=12.6156,[225000192]=54.8541,[225001347]=88.5742,[225004800]=96.8727,[225004803]=26.4773,[225005953]=190.34,[225005954]=93.3069,[225005955]=29.6544,[225015168]=-16.9892,[225015170]=55.2448,[225015173]=63.4305,[225015194]=34.9967,[225015242]=-38.7193,[225015244]=-29.7821,[225016320]=40.0605,[225018624]=30.5067,[225018627]=-27.7124,[225018629]=47.2016,[225018648]=66.6933,[225018672]=39.5684,[225018674]=-5.23198,[225018699]=11.2705,[225019776]=35.5605,[225019777]=17.1257,[225019778]=0.414354,[225019779]=-17.016,[225019780]=8.14513,[225019781]=73.5981,[225019800]=-0.535257,[225019801]=-58.9319,[225019803]=45.1162,[225020928]=35.2339,[225020932]=12.8818,[225023232]=44.539,[225023233]=25.9773,[225023235]=12.055,[225023236]=54.2614,[225023237]=48.9829,[225023256]=86.1214,[225024384]=4.03173,[225024385]=1.22324,[225024386]=18.7418,[225024387]=-17.8516,[225024388]=5.41013,[225024389]=13.1856,[225024408]=22.2615,[225024433]=17.6493,[225024458]=33.5333,[225024459]=-2.77803,[225025539]=17.8053,[225042888]=-14.3878,[225046274]=-20.29,[225046276]=56.7067,[225047424]=62.4987,[225052032]=20.9345,[225052057]=30.8247,[225055155]=63.6798,[225055538]=61.5084,[225055564]=85.8561,[225056258]=89.9999,[225056307]=102.767,[225056640]=158.624,[225056645]=77.7953,[225056664]=99.9741,[225056691]=90.2284,[225056716]=73.7311,[225059712]=116.703,[225060096]=159.175,[225060097]=103.433,[225060147]=43.8592,[225060171]=63.8249,[225060480]=68.7254,[225060864]=78.2962,[225060915]=80.6047,[225060939]=70.605,[225061248]=229.569,[225061249]=177.95,[225061250]=44.0674,[225061252]=102.64,[225061253]=113.997,[225061272]=232.098,[225061274]=116.424,[225061299]=79.1882,[225061323]=132.956,[225062400]=75.0462,[225062403]=49.0469,[225064011]=81.3862,[225064395]=86.9465,[225068568]=35.2482,[225068931]=-16.6136,[225068978]=-5.76841,[225069003]=1.39169,[225069312]=57.0278,[225069363]=-20.5062,[225069386]=25.7961,[225069696]=35.3691,[225069699]=17.2478,[225069720]=63.9901,[225069748]=-131.555,[225070080]=-41.579,[225070082]=-44.8815,[225070083]=-47.104,[225070085]=-6.72997,[225070131]=-62.193,[225070155]=44.1508,[225070466]=-85.8145,[225070467]=-19.22,[225070468]=-27.662,[225070469]=10.01,[225070488]=-48.413,[225070512]=-87.6316,[225070514]=53.4514,[225070515]=-25.104,[225070539]=5.65288,[225070922]=19.5375,[225073153]=24.1133,[225073201]=-21.0662,[225073226]=-40.8383,[225073536]=83.8552,[225073537]=47.0914,[225073538]=7.47874,[225073539]=76.168,[225073563]=-151.87,[225073587]=10.8483,[225073610]=10.8921,[225073920]=87.1754,[225073969]=33.0122,[225073971]=33.4644,[225073994]=19.18,[225073996]=34.3926,[225074304]=40.5714,[225074306]=-20.4614,[225074307]=17.3269,[225074329]=57.8536,[225074331]=-5.50794,[225074352]=20.8629,[225074355]=45.8846,[225074690]=-67.3672,[225074691]=-1.34063,[225074692]=23.9192,[225074693]=-2.84024,[225074712]=19.6893,[225074717]=19.2272,[225074736]=-21.8443,[225074738]=49.8788,[225074739]=-27.1071,[225074762]=-9.84461,[225074763]=11.2885,[225075073]=41.379,[225075074]=-17.9559,[225075075]=9.98943,[225075076]=32.4063,[225075077]=45.3695,[225075096]=42.3483,[225075100]=-11.3101,[225075120]=-6.01381,[225075121]=14.3399,[225075123]=42.088,[225075147]=-28.6715,[225075148]=81.8459,[225075456]=-58.2617,[225075459]=21.6041,[225075840]=32.3439,[225075915]=21.1175,[225076224]=38.6843,[225076248]=15.4667,[225077760]=-58.2578,[225077765]=13.8343,[225077784]=-13.6913,[225077785]=-12.9477,[225077835]=-7.88585,[225078144]=-14.9499,[225078145]=52.97,[225078146]=8.657,[225078148]=93.8185,[225078168]=0.500699,[225078169]=7.73932,[225078193]=32.2344,[225078195]=-61.9631,[225078196]=-7.56218,[225078197]=-11.9722,[225078218]=-30.5993,[225078219]=-2.54267,[225078528]=33.3739,[225078529]=42.5724,[225078530]=-8.04564,[225078532]=-6.37474,[225078553]=19.3442,[225078554]=33.4327,[225078576]=36.4154,[225078581]=-8.26126,[225078604]=-24.8899,[225078912]=-0.499971,[225078914]=0.492001,[225078937]=-24.8718,[225078987]=-9.84447,[225078988]=-71.6116,[225079296]=7.66366,[225079297]=-14.7497,[225079298]=-12.3946,[225079300]=-25.4428,[225079301]=-11.5205,[225079320]=-21.3606,[225079344]=3.04638,[225079345]=-33.4056,[225079347]=6.17503,[225079349]=27.1946,[225079370]=-37.2249,[225079371]=-32.318,[225079372]=-40.1726,[225079680]=-27.0239,[225079681]=11.0274,[225079682]=-30.6577,[225079683]=7.17412,[225079684]=36.27,[225079685]=45.3235,[225079705]=10.8414,[225079706]=59.9046,[225079728]=8.49375,[225079729]=12.7742,[225079731]=-9.40822,[225079732]=6.1632,[225079733]=24.0015,[225079754]=10.1396,[225079755]=-31.5664,[225079756]=17.7424,[225080064]=-13.1148,[225097728]=41.13,[225097757]=3.73733,[225101184]=107.675,[225101568]=197.603,[225101592]=132.881,[225102336]=43.4962,[225102340]=9.58673,[225102720]=36.5961,[225102770]=79.9121,[225103896]=33.4445,[225106946]=37.068,[225106992]=9.05984,[225107017]=-44.9878,[225107328]=21.9325,[225110784]=69.8419,[225111936]=88.0572,[225111938]=92.1841,[225112011]=62.3399,[225115392]=190.586,[225116544]=75.9731,[225116619]=4.37142,[225120024]=91.4028,[225120075]=101.659,[225124608]=57.4654,[225124611]=-21.9374,[225124612]=20.0634,[225125760]=81.5931,[225129216]=184.356,[225129220]=7.45815,[225129240]=13.1514,[225129264]=-19.1265,[225129265]=12.3208,[225129267]=10.0692,[225129291]=9.3333,[225130368]=46.9654,[225130369]=3.43426,[225130371]=6.82409,[225130373]=23.5904,[225130392]=20.8003,[225130418]=-2.58931,[225130419]=19.6168,[225130420]=18.2486,[225130442]=29.9741,[225130443]=5.94895,[225131521]=99.0313,[225131571]=4.75492,[225133824]=4.06946,[225133825]=45.9243,[225133827]=23.6341,[225133848]=-20.5276,[225133851]=7.88843,[225133876]=82.7287,[225133899]=11.0694,[225134976]=-10.8434,[225134977]=-3.79839,[225134978]=-3.18469,[225134979]=4.22611,[225135000]=-7.13475,[225135024]=14.0484,[225135025]=20.9774,[225135027]=32.0949,[225135029]=13.7647,[225135050]=24.3104,[225135051]=16.155,[225135052]=-2.17217,[225136178]=-23.2478,[225153408]=102.312,[225166466]=121.182,[225166848]=118.926,[225169920]=42.8858,[225169922]=39.567,[225170304]=121.753,[225170355]=18.0996,[225170688]=91.8734,[225171072]=22.4865,[225171074]=-9.05099,[225171146]=44.1675,[225171457]=98.0981,[225171531]=33.5047,[225172608]=129.339,[225179211]=-87.4671,[225179212]=2.47089,[225179520]=-6.96111,[225179522]=-5.19517,[225179595]=-30.166,[225180675]=14.1141,[225180723]=-1.86929,[225181824]=57.5595,[225181900]=19.9052,[225183744]=-14.0121,[225183746]=-9.94422,[225183747]=11.7658,[225183795]=-42.9981,[225183819]=-53.5427,[225183820]=17.0989,[225184129]=30.8433,[225184131]=7.82726,[225184132]=18.8985,[225184133]=-71.6516,[225184155]=-92.1455,[225184202]=-4.06014,[225184203]=26.1398,[225184204]=27.38,[225184515]=-4.36388,[225184517]=-44.8119,[225184539]=-3.82674,[225184563]=17.1276,[225184587]=18.7435,[225184588]=18.9629,[225184896]=24.0347,[225184898]=-25.7102,[225184899]=-9.41747,[225184900]=-59.134,[225184944]=-51.0036,[225184945]=-28.8022,[225184972]=-11.2986,[225185280]=-33.0467,[225185282]=3.47748,[225185283]=-6.38452,[225185284]=-18.3463,[225185285]=14.9709,[225185304]=20.1649,[225185306]=-60.7443,[225185328]=-141.73,[225185331]=-4.62536,[225185354]=-84.6558,[225185355]=41.8264,[225185356]=-30.397,[225185664]=-12.1088,[225185665]=17.9542,[225185668]=11.0992,[225185689]=21.1864,[225185738]=42.1258,[225185740]=-14.3958,[225186123]=-79.2145,[225186432]=-16.27,[225186818]=25.3121,[225188353]=1.61245,[225188357]=6.85224,[225188400]=-19.2469,[225188403]=-11.6699,[225188426]=-21.341,[225188427]=10.6168,[225188428]=-4.82518,[225188736]=-37.7593,[225188737]=25.9762,[225188739]=32.3519,[225188761]=30.1799,[225188787]=19.1646,[225188810]=-3.96155,[225188812]=-1.90342,[225189124]=-3.95028,[225189144]=-16.9522,[225189195]=52.5107,[225189505]=6.45081,[225189506]=-3.1444,[225189507]=-44.9991,[225189552]=-0.647209,[225189553]=16.2998,[225189578]=-6.84897,[225189579]=-37.3528,[225189580]=8.3006,[225189888]=3.95217,[225189889]=-42.0447,[225189890]=-9.67122,[225189891]=-12.1804,[225189892]=7.15984,[225189893]=-11.3202,[225189912]=11.5554,[225189936]=23.658,[225189962]=-53.8816,[225189963]=-9.38472,[225189964]=-5.24394,[225190272]=18.8904,[225190275]=-8.32546,[225190346]=14.1206,[225190348]=19.0037,[225190656]=-11.7462,[225190661]=-2.94083,[225190680]=-7.79153,[225190731]=-2.35799,[225191115]=-1.57838,[225208320]=14.7247,[225208321]=-46.6417,[225208322]=-2.57377,[225208325]=2.86588,[225208344]=11.9014,[225208392]=0.472461,[225208706]=20.0467,[225211848]=38.7718,[225212546]=-55.397,[225212928]=3.38392,[225213001]=-14.8234,[225213002]=27.7432,[225213384]=-41.3108,[225214080]=83.6914,[225217224]=24.8381,[225217537]=-9.03971,[225217538]=3.28431,[225217608]=-53.9892,[225239808]=-13.7798,[225239809]=17.0741,[225239832]=23.388,[225240961]=-5.31569,[225240985]=19.2417,[225243699]=-15.1934,[225244416]=6.12595,[225245568]=-0.0557275,[225245569]=4.03974,[225245620]=1.86428,[225264005]=79.4919,[225275904]=38.8228,[225276696]=27.9386,[225277442]=89.5595,[225277824]=111.649,[225280897]=65.1761,[225280901]=30.5944,[225281280]=120.425,[225282048]=169.883,[225282432]=53.9822,[225285888]=80.6892,[225289733]=27.7255,[225289779]=-86.4643,[225290116]=54.2068,[225290139]=-9.03471,[225290141]=24.3873,[225290496]=-5.60365,[225290498]=-23.4458,[225290499]=17.0411,[225290501]=6.21002,[225290525]=6.24199,[225290880]=-7.77817,[225290904]=-25.4785,[225291264]=7.9441,[225291268]=-248.48,[225291269]=56.0464,[225291288]=18.3333,[225291312]=36.3398,[225291315]=-0.832011,[225291648]=11.2491,[225291651]=-47.5783,[225291652]=3.96921,[225291674]=28.099,[225291699]=6.85678,[225292800]=15.9809,[225292826]=57.8534,[225292875]=9.7467,[225294337]=20.4395,[225294339]=-18.1154,[225294360]=-33.7532,[225294387]=75.7067,[225294720]=9.4809,[225294723]=8.64934,[225294725]=34.7553,[225294744]=5.74763,[225294748]=0.572792,[225294749]=-29.7498,[225294772]=39.8192,[225294794]=18.4759,[225294795]=23.3293,[225294796]=18.4576,[225295104]=-1.53293,[225295106]=3.90118,[225295108]=47.7928,[225295128]=32.8273,[225295129]=1.80287,[225295132]=-9.11262,[225295133]=22.2203,[225295152]=-8.30465,[225295155]=-50.1688,[225295157]=-0.620123,[225295178]=10.2508,[225295180]=-30.8525,[225295492]=58.0611,[225295540]=41.1027,[225295541]=5.18664,[225295872]=-12.4758,[225295873]=27.8634,[225295874]=0.483828,[225295875]=18.5778,[225295877]=38.5782,[225295897]=55.6826,[225295900]=-24.9353,[225295920]=7.68616,[225295924]=-0.580729,[225295946]=-1.47411,[225295948]=32.275,[225296257]=-14.1478,[225296258]=87.6567,[225296259]=-15.2391,[225296260]=20.929,[225296261]=42.2138,[225296280]=-2.62315,[225296283]=-11.7284,[225296285]=97.3623,[225296304]=-32.6658,[225296305]=-11.6307,[225296309]=38.1463,[225296330]=9.20265,[225296331]=-45.3403,[225296332]=-30.02,[225297025]=13.1848,[225297412]=25.5152,[225297459]=8.19665,[225297483]=1.92532,[225298995]=43.392,[225299328]=26.6598,[225299332]=15.3778,[225299352]=12.8406,[225299378]=3.91462,[225299403]=8.55878,[225299404]=-17.6147,[225299712]=13.681,[225299713]=17.2074,[225299714]=1.58075,[225299716]=14.7112,[225299717]=17.9149,[225299738]=76.6861,[225299762]=26.13,[225299787]=-7.31711,[225300096]=-9.85564,[225300097]=12.592,[225300099]=-64.1993,[225300120]=15.1115,[225300124]=-57.796,[225300147]=-0.813899,[225300480]=0.587728,[225300481]=-13.7926,[225300482]=3.94862,[225300483]=-48.4825,[225300484]=5.77925,[225300485]=-1.77655,[225300504]=8.35619,[225300505]=14.3804,[225300509]=-51.1656,[225300528]=-7.81356,[225300554]=-110.873,[225300555]=4.75716,[225300864]=30.5849,[225300865]=-21.6002,[225300866]=-11.6703,[225300867]=-16.1068,[225300869]=-17.2343,[225300888]=-23.1069,[225300889]=-28.2128,[225300891]=6.76151,[225300912]=-17.9136,[225300913]=31.8568,[225300914]=-1.64408,[225300915]=-3.74695,[225300938]=-45.1004,[225300939]=10.1091,[225300940]=-3.59115,[225301633]=24.561,[225322032]=-8.67287,[225322371]=-6.71434,[225322753]=24.3298,[225323520]=38.4093,[225323544]=35.9351,[225323592]=31.3801,[225323904]=-13.1349,[225323928]=-35.4729,[225323952]=-28.1586,[225323976]=63.4584,[225326593]=4.936,[225326616]=5.97176,[225326981]=4.85905,[225327049]=3.86793,[225328129]=10.8593,[225328512]=-0.0626593,[225331972]=49.2514,[225345795]=132.888,[225345843]=5.01411,[225346944]=-0.341837,[225346947]=32.7158,[225346948]=23.8866,[225346971]=-62.1499,[225348098]=89.3351,[225348100]=12.9034,[225350016]=65.0607,[225350400]=72.8404,[225350401]=24.6995,[225350403]=44.7116,[225350405]=-48.4977,[225350429]=2.70578,[225350450]=-21.8762,[225351552]=49.1831,[225351553]=42.7713,[225351554]=-5.59625,[225351555]=3.97748,[225351556]=-4.83412,[225351557]=28.9753,[225351576]=10.0478,[225351577]=-6.0484,[225351603]=26.764,[225351604]=25.5743,[225352704]=28.9608,[225355009]=25.5359,[225355011]=-52.0225,[225355012]=15.9253,[225355013]=56.2327,[225355059]=-10.2143,[225356160]=8.84502,[225356161]=-44.8949,[225356162]=3.72103,[225356163]=13.8322,[225356164]=4.0594,[225356165]=-27.1226,[225356184]=-43.8452,[225356185]=23.9769,[225356208]=7.47443,[225356209]=-19.9107,[225356210]=-78.5868,[225357314]=-33.832,[225378048]=125.84,[225379200]=-11.1194,[225379202]=-22.7865,[225379228]=-39.6616,[225380355]=4.52549,[225382659]=8.9921,[225386496]=31.6509,[225386880]=33.426,[225386904]=95.2255,[225387266]=78.9227,[225387315]=54.8355,[225387339]=65.3912,[225388032]=137.275,[225388416]=190.693,[225388467]=154.557,[225388491]=54.5832,[225391488]=100.158,[225391872]=88.7768,[225391873]=101.725,[225391896]=118.552,[225391923]=145.941,[225391947]=52.6997,[225392261]=70.4787,[225392280]=94.5648,[225392640]=110.73,[225392664]=29.8338,[225392691]=107.914,[225393024]=83.9692,[225393029]=106.97,[225393048]=132.534,[225393072]=34.7163,[225393075]=163.574,[225393098]=4.76901,[225393099]=133.421,[225394176]=111.268,[225395712]=58.0787,[225396096]=66.9813,[225396147]=79.0052,[225396480]=93.5548,[225400320]=93.1766,[225400322]=-64.8476,[225400344]=43.1705,[225400704]=-25.7516,[225400728]=52.712,[225400756]=121.753,[225400778]=56.4323,[225400779]=-154.944,[225401093]=90.2629,[225401472]=-17.4373,[225401523]=12.8276,[225401547]=58.4589,[225401856]=42.4539,[225401859]=-37.9305,[225401880]=-17.9597,[225401909]=-76.4887,[225401930]=-5.34375,[225401931]=-90.6884,[225402240]=49.9276,[225402245]=45.2622,[225402264]=55.6882,[225402293]=47.4771,[225402314]=93.5033,[225403032]=15.7381,[225403084]=17.7551,[225403392]=14.6374,[225404928]=29.6585,[225404929]=55.6239,[225404930]=-29.1081,[225404981]=-113.001,[225405003]=35.169,[225405312]=61.961,[225405316]=-8.6586,[225405317]=-13.9103,[225405336]=52.6441,[225405338]=-35.028,[225405360]=-11.4136,[225405363]=-36.3776,[225405365]=7.83368,[225405386]=25.9167,[225405387]=-7.12182,[225405388]=-100.195,[225405696]=38.1886,[225405697]=63.8263,[225405700]=3.80303,[225405720]=50.1085,[225405745]=4.21453,[225405747]=23.6456,[225405771]=57.9735,[225405772]=53.7513,[225406081]=47.8381,[225406105]=56.9753,[225406154]=-84.9688,[225406465]=9.26022,[225406466]=11.7535,[225406467]=12.8205,[225406468]=51.5688,[225406469]=38.3439,[225406488]=5.21892,[225406489]=46.4031,[225406490]=-79.0568,[225406491]=18.6573,[225406493]=6.63903,[225406512]=15.2774,[225406513]=23.7368,[225406517]=16.9475,[225406538]=-11.0993,[225406539]=-12.0143,[225406848]=28.0693,[225406849]=50.7465,[225406850]=21.6334,[225406851]=5.38527,[225406853]=62.2206,[225406872]=9.82474,[225406899]=16.9893,[225406901]=74.545,[225406922]=82.5037,[225406923]=-25.1715,[225406924]=-103.279,[225407618]=67.5757,[225408000]=41.0009,[225409537]=9.20219,[225409540]=-3.46096,[225409560]=20.9136,[225409584]=-14.1167,[225409587]=-8.13755,[225409920]=7.75857,[225409921]=-30.215,[225409923]=10.9786,[225409945]=14.6792,[225409968]=-33.6442,[225409971]=22.9985,[225409994]=-4.23501,[225410304]=23.1504,[225410305]=38.3181,[225410308]=0.401016,[225410330]=38.8614,[225410356]=6.34232,[225410357]=44.7759,[225410378]=-39.9569,[225410379]=-6.14223,[225410380]=17.3902,[225410688]=-28.8594,[225410692]=-38.0369,[225411072]=16.5165,[225411073]=-3.8002,[225411074]=-19.4454,[225411075]=-0.536718,[225411076]=-23.5398,[225411077]=-11.5379,[225411096]=27.6531,[225411097]=-3.11226,[225411123]=-29.5794,[225411146]=6.39224,[225411147]=-11.7225,[225411148]=-34.75,[225411456]=28.065,[225411458]=-53.3189,[225411460]=6.91032,[225411461]=2.90922,[225411480]=-6.59591,[225411481]=1.6581,[225411504]=-4.59395,[225411505]=15.2057,[225411507]=8.31776,[225411530]=14.5692,[225411531]=-21.1091,[225411532]=-7.32174,[225412224]=-23.6574,[225429576]=7.91615,[225432960]=77.7818,[225433344]=137.538,[225433392]=133.92,[225434112]=60.3305,[225434136]=81.0567,[225434138]=14.6745,[225434161]=41.7686,[225434496]=0.318479,[225434520]=42.3292,[225434568]=-21.5235,[225435648]=27.2358,[225437568]=3.04934,[225437571]=6.05694,[225437640]=23.3025,[225437952]=79.4208,[225438720]=-44.4611,[225439104]=14.5879,[225451776]=30.0218,[225457560]=-35.2268,[225457611]=-47.7267,[225458688]=30.0016,[225460992]=100.212,[225460997]=48.584,[225461016]=38.5844,[225461043]=16.4376,[225461067]=-6.46208,[225461068]=34.0919,[225462144]=1.31469,[225462145]=-11.9208,[225462147]=33.7741,[225462148]=19.9535,[225462168]=13.8197,[225462218]=-44.2775,[225462219]=28.3698,[225463296]=28.4259,[225463299]=26.1213,[225465600]=57.8664,[225465601]=41.1889,[225465603]=-2.42062,[225465624]=41.6342,[225465648]=-31.8843,[225465649]=3.89446,[225465651]=-88.6709,[225465652]=-92.2292,[225465653]=-13.7906,[225465674]=-22.3363,[225465675]=21.4416,[225466371]=35.9487,[225466752]=16.075,[225466753]=-5.53793,[225466756]=8.10527,[225466776]=39.1837,[225466800]=-28.5997,[225466801]=-19.5091,[225466802]=36.7287,[225466803]=-7.23007,[225466804]=-1.00548,[225466805]=30.0779,[225466826]=17.1846,[225466827]=28.7544,[225466828]=11.3402,[225489797]=44.0716,[225497088]=46.9751,[225497472]=64.63,[225498243]=48.678,[225498315]=22.9627,[225498627]=77.6703,[225499013]=79.9589,[225502848]=-6.82287,[225503232]=96.5046,[225503235]=39.558,[225503691]=70.1119,[225504384]=105.131,[225506688]=68.2682,[225510915]=-50.2493,[225510917]=80.6971,[225510987]=-66.4754,[225511371]=-60.3251,[225511684]=-17.3024,[225511704]=-1.55254,[225512064]=-3.48026,[225512069]=-15.3784,[225512450]=-8.41197,[225512453]=23.2737,[225513600]=-3.94812,[225515521]=0.157124,[225515523]=-4.41931,[225515595]=-38.3596,[225515904]=49.188,[225515905]=24.68,[225515906]=28.4756,[225515907]=37.7258,[225515908]=55.7187,[225515933]=44.8389,[225515957]=-45.358,[225515978]=-56.6215,[225515979]=-45.6538,[225515980]=23.6925,[225516288]=-25.403,[225516362]=17.6553,[225516363]=-1.2385,[225516672]=17.1034,[225516673]=-17.2517,[225516696]=-6.853,[225516697]=-50.2086,[225516720]=-59.5607,[225516746]=-2.49476,[225516747]=-62.3448,[225516748]=6.43021,[225517056]=29.2643,[225517057]=32.4045,[225517058]=56.4001,[225517059]=11.5944,[225517060]=-13.5084,[225517061]=-68.9867,[225517080]=-4.40001,[225517109]=37.4799,[225517130]=29.7242,[225517131]=-33.5262,[225517441]=-0.547847,[225517442]=-80.7217,[225517445]=25.4331,[225517491]=13.3775,[225517516]=21.2373,[225518213]=-0.387896,[225518592]=16.9483,[225520128]=24.17,[225520129]=12.9601,[225520133]=42.332,[225520179]=30.1603,[225520203]=-81.3004,[225520512]=14.3158,[225520514]=16.534,[225520515]=2.60368,[225520516]=15.6062,[225520588]=13.379,[225520896]=13.4693,[225520947]=-1.443,[225520971]=35.6992,[225521280]=-26.4027,[225521281]=8.02952,[225521284]=-15.0896,[225521285]=-10.3542,[225521331]=-25.9219,[225521355]=-2.34432,[225521356]=-20.7031,[225521664]=-35.0239,[225521665]=-9.20628,[225521666]=-11.4326,[225521667]=8.83698,[225521668]=-24.3356,[225521669]=16.1494,[225521712]=6.73413,[225521713]=18.3431,[225521714]=16.0627,[225521715]=-32.4363,[225521717]=-16.6604,[225521738]=-101.584,[225521739]=-21.8522,[225521740]=-32.5518,[225522048]=-20.4108,[225522049]=9.86124,[225522050]=-24.5582,[225522051]=-9.6376,[225522052]=7.72983,[225522053]=-2.05909,[225522072]=-42.8072,[225522097]=5.48567,[225522122]=-30.9742,[225522124]=-19.4961,[225522891]=-1.91503,[225541250]=23.96,[225543552]=13.2365,[225543936]=36.1612,[225544705]=68.9574,[225544729]=46.7128,[225545089]=26.93,[225545136]=67.9452,[225545138]=-58.6504,[225546240]=29.4755,[225546312]=30.1544,[225547776]=11.3909,[225547777]=14.0493,[225548164]=22.6247,[225548208]=-30.1044,[225549312]=21.8795,[225549696]=17.5307,[225549744]=18.016,[225549768]=14.6681,[225566980]=1.14554,[225569280]=4.67894,[225572736]=-9.79006,[225576192]=34.8957,[225577348]=14.8965,[225577420]=6.45308,[225599232]=-20.3572,[225609216]=101.028,[225609600]=116.956,[225612672]=95.9698,[225612673]=67.0686,[225612676]=94.3074,[225612747]=117.899,[225613056]=138.671,[225613131]=99.2806,[225613824]=127.47,[225614208]=119.067,[225621890]=11.4815,[225621962]=13.842,[225622273]=-9.52331,[225622277]=-42.1142,[225622658]=111.407,[225623040]=25.4927,[225623042]=35.2614,[225623424]=-76.6939,[225623475]=21.611,[225623499]=24.1246,[225626112]=-76.0033,[225626136]=28.7198,[225626188]=-55.1916,[225626497]=-5.30471,[225626498]=-0.588732,[225626501]=38.4166,[225626520]=4.11351,[225626547]=5.02166,[225626571]=25.3759,[225626572]=-27.7485,[225626880]=-13.0592,[225626882]=-74.204,[225626884]=25.4147,[225626904]=28.1813,[225626931]=11.9547,[225626955]=10.3706,[225626956]=8.18391,[225627266]=-16.5557,[225627292]=-9.90122,[225627316]=-53.2436,[225627338]=52.487,[225627339]=-53.7683,[225627648]=18.3627,[225627649]=53.4064,[225627650]=-73.7278,[225627651]=31.35,[225627652]=24.5427,[225627672]=-48.1941,[225627674]=-10.5988,[225627675]=-44.0865,[225627697]=16.5532,[225627722]=-22.4906,[225627723]=-19.57,[225627724]=-30.3645,[225628032]=36.5698,[225628033]=24.6131,[225628057]=31.3463,[225628083]=85.8463,[225628106]=4.0528,[225628466]=34.5693,[225628824]=14.6954,[225629184]=45.4567,[225629259]=-60.5703,[225630720]=10.6009,[225630744]=7.21587,[225631104]=-9.03012,[225631105]=-1.92493,[225631108]=-6.00059,[225631152]=-27.5494,[225631490]=-7.91092,[225631491]=-16.1139,[225631492]=8.29629,[225631493]=109.816,[225631539]=-36.6317,[225631563]=13.1763,[225631873]=-55.366,[225632256]=-22.6065,[225632257]=-21.0215,[225632258]=-39.0443,[225632259]=-15.7153,[225632260]=-13.6213,[225632261]=-34.765,[225632281]=-9.21529,[225632331]=2.54247,[225632332]=2.06331,[225632640]=11.2166,[225632641]=-36.6156,[225632642]=7.04374,[225632643]=-17.8071,[225632644]=-3.00466,[225632664]=-18.8225,[225632688]=5.00212,[225632691]=-4.80439,[225632715]=-6.42531,[225633409]=19.6727,[225649152]=-116.764,[225654145]=66.9478,[225654528]=12.4828,[225654531]=19.1055,[225654912]=16.4601,[225655297]=-28.2298,[225655320]=17.8973,[225655680]=-88.7976,[225655682]=0.578883,[225655754]=81.9744,[225659905]=10.9574,[225659976]=2.56421,[225664896]=83.164,[225668352]=129.503,[225668427]=76.8473,[225668811]=83.4108,[225669504]=37.2078,[225677568]=-62.7366,[225677569]=-63.8842,[225677573]=30.5663,[225677643]=79.0248,[225678720]=-34.5019,[225678721]=-17.3307,[225678723]=-9.45128,[225678725]=111.978,[225678794]=-71.8774,[225678795]=15.1855,[225682176]=34.9319,[225682177]=17.2463,[225682180]=1.03704,[225682181]=9.13367,[225682200]=4.05352,[225682227]=31.4233,[225682251]=20.6372,[225682252]=55.1327,[225682560]=51.8224,[225683328]=25.5312,[225683329]=79.0045,[225683330]=-10.4085,[225683331]=23.1844,[225683332]=-5.59593,[225683333]=24.2137,[225683376]=28.5939,[225683402]=25.1601,[225683403]=3.47842,[225683404]=61.6719,[225684480]=-48.6926,[225684483]=14.759,[225684504]=25.388,[225684556]=31.0819,[225686400]=20.8572,[225686785]=10.4923,[225686787]=19.0822,[225686788]=14.6102,[225686789]=25.1644,[225686808]=-6.50037,[225686859]=24.1978,[225687552]=20.3021,[225687936]=-8.64619,[225687937]=18.2934,[225687938]=21.5743,[225687939]=18.748,[225687940]=24.6581,[225687941]=12.4856,[225687960]=16.5143,[225687987]=17.8742,[225688012]=18.6675,[225689093]=10.032,[225709824]=65.0714,[225709896]=68.9588,[225710976]=10.4732,[225710981]=33.7313,[225711027]=11.7639,[225712152]=-16.6531,[225714432]=63.1058,[225715585]=32.4733,[225715587]=10.4748,[225715588]=-0.987356,[225715608]=11.1553,[225715632]=27.2367,[225716741]=11.8997,[225719808]=124.746,[225720192]=114.709,[225723264]=140.267,[225723648]=139.315,[225724416]=177.137,[225724491]=135.748,[225724803]=147.527,[225732096]=-16.6756,[225732171]=-57.3034,[225732485]=-9.81383,[225732864]=-87.5401,[225732888]=-153.222,[225733248]=132.273,[225733635]=-6.46084,[225734016]=-88.2004,[225734018]=-6.05078,[225736709]=-13.3508,[225736733]=32.1779,[225736779]=-35.2858,[225737088]=25.9873,[225737089]=18.3143,[225737091]=21.3122,[225737139]=9.51238,[225737163]=24.8344,[225737472]=-42.6496,[225737473]=-43.8815,[225737477]=31.6307,[225737547]=17.1037,[225737856]=19.7276,[225737859]=-58.4597,[225737930]=60.6527,[225737931]=58.8626,[225737932]=10.6699,[225738240]=-15.4344,[225738241]=10.1098,[225738242]=-18.1194,[225738245]=-9.53039,[225738268]=53.4326,[225738288]=25.5776,[225738291]=-52.3226,[225738314]=-35.2309,[225738315]=26.3049,[225738316]=-1.61105,[225738625]=29.6565,[225738628]=5.09862,[225738629]=0.962241,[225738648]=76.8363,[225738699]=-115.994,[225738700]=-22.6529,[225739008]=22.9413,[225739393]=-82.1869,[225739416]=-16.8379,[225739777]=-4.16556,[225741315]=-16.3184,[225741365]=-33.598,[225741386]=-24.9936,[225741700]=6.03346,[225741701]=-39.9696,[225741771]=-18.5167,[225742080]=16.9212,[225742131]=6.85388,[225742155]=-45.1181,[225742464]=-20.0389,[225742465]=15.4253,[225742539]=-20.6529,[225742848]=-18.33,[225742849]=-0.567279,[225742850]=7.55941,[225742852]=1.44051,[225742853]=-19.0305,[225742872]=2.46836,[225742875]=-37.1563,[225742899]=-11.1683,[225742922]=1.81984,[225742923]=-4.38132,[225742924]=-10.0832,[225743232]=-22.3691,[225743233]=-11.682,[225743234]=-13.5199,[225743235]=-0.224204,[225743236]=-4.46072,[225743237]=-21.3157,[225743306]=20.8314,[225744025]=-1.10443,[225761352]=12.5084,[225765888]=-25.6739,[225765889]=-30.2658,[225765960]=42.1298,[225766347]=-9.39311,[225768984]=30.6303,[225769416]=-6.21441,[225769728]=10.9392,[225770112]=21.3559,[225770113]=17.9205,[225770544]=22.312,[225770568]=29.9261,[225774336]=113.034,[225775488]=122.705,[225778944]=53.5991,[225780096]=118.008,[225780099]=59.4975,[225780147]=215.158,[225780171]=195.742,[225788160]=2.60977,[225789312]=-4.01915,[225789313]=49.9647,[225789317]=43.8134,[225792768]=51.519,[225793536]=22.988,[225793920]=23.2416,[225793922]=-16.3241,[225793924]=37.1144,[225793944]=26.5767,[225797377]=47.4535,[225797400]=20.6913,[225798528]=15.5503,[225798529]=26.2551,[225798530]=19.6332,[225798533]=6.62292,[225798553]=6.98414,[225798603]=36.5076,[225825024]=74.7989,[225830016]=118.206,[225830403]=84.7296,[225833472]=56.8954,[225833547]=84.1931,[225834624]=23.8789,[225835008]=51.9424,[225836160]=159.309,[225842688]=-151.63,[225842763]=-166.494,[225843073]=41.6394,[225843096]=1.44918,[225843840]=106.463,[225844228]=-45.2225,[225845376]=6.76139,[225847297]=-91.0233,[225847298]=-10.9861,[225847299]=-16.1256,[225847301]=-59.1624,[225847371]=-33.1692,[225847680]=21.6441,[225847681]=41.3848,[225847682]=8.41815,[225847683]=-20.4862,[225847754]=2.21832,[225847755]=-30.5942,[225847756]=12.5102,[225848064]=59.2767,[225848140]=-9.21656,[225848448]=-37.544,[225848449]=-14.498,[225848450]=15.0849,[225848451]=-32.9785,[225848452]=-44.6393,[225848472]=-27.9444,[225848500]=-17.3299,[225848522]=19.8143,[225848523]=43.7628,[225848832]=-18.9746,[225848833]=-30.4773,[225848834]=-33.7738,[225848836]=-47.727,[225848837]=8.83714,[225848880]=-28.2745,[225848883]=-7.16391,[225848907]=-7.83652,[225849216]=-31.1085,[225849290]=-13.3908,[225849291]=56.97,[225849984]=-5.31922,[225849989]=-27.525,[225851904]=-105.626,[225851909]=-5.42224,[225851979]=-16.2381,[225852288]=54.8234,[225852292]=-15.2297,[225852673]=16.7063,[225853056]=3.76783,[225853058]=-27.0098,[225853059]=14.5892,[225853080]=13.363,[225853440]=-47.6695,[225853441]=-29.8492,[225853442]=-40.0586,[225853443]=-39.0411,[225853444]=27.6169,[225853445]=-24.6794,[225853464]=-16.2902,[225853516]=12.2987,[225853824]=14.7312,[225853826]=14.0279,[225853827]=7.07743,[225853898]=-82.1805,[225854208]=-4.7168,[225854284]=-3.70772,[225854668]=-1.32253,[225874968]=-43.4134,[225875332]=10.6766,[225876480]=-17.2366,[225876936]=34.8208,[225879984]=-4.8853,[225880008]=17.2841,[225880704]=-18.6313,[225904512]=18.244,[225907968]=69.4092,[225909123]=-0.677718,[225939840]=20.2544,[225940996]=47.4802,[225944448]=128.811,[225945600]=136.662,[225945984]=77.7475,[225948672]=53.3509,[225953281]=-106.649,[225953304]=30.8912,[225953333]=32.374,[225953664]=3.91191,[225953665]=24.5293,[225953668]=7.96541,[225953688]=42.3239,[225954049]=19.159,[225954053]=-15.4447,[225954072]=25.0316,[225954456]=-34.6076,[225954508]=3.49257,[225954818]=79.8134,[225954819]=-37.0959,[225954892]=-23.6036,[225955202]=65.489,[225955224]=-32.7144,[225955225]=-8.55592,[225955275]=42.9171,[225955968]=18.1479,[225957888]=-40.0826,[225957889]=-111.455,[225957936]=47.0209,[225957963]=-148.524,[225958272]=-31.9199,[225958273]=-15.116,[225958274]=28.2391,[225958276]=-29.4296,[225958299]=-31.4873,[225958320]=31.374,[225958321]=19.132,[225958347]=15.0986,[225958657]=1.64326,[225958658]=21.9512,[225958681]=-120.881,[225958707]=-24.3821,[225958730]=-63.3622,[225959043]=-2.89613,[225959091]=19.3806,[225959425]=47.1113,[225959426]=12.0819,[225959428]=-14.8188,[225959429]=23.6266,[225959448]=29.3464,[225959451]=-36.1553,[225959472]=26.2455,[225959498]=24.3385,[225959499]=31.7518,[225959500]=29.2913,[225959808]=-23.8279,[225959809]=-3.19593,[225959811]=12.1408,[225959812]=19.404,[225959813]=17.1837,[225959832]=31.7814,[225959859]=-31.8834,[225959882]=12.6252,[225959883]=2.92038,[225959884]=-34.1064,[225960576]=4.30861,[225960627]=64.886,[225960960]=11.7824,[225962496]=-8.7673,[225962497]=39.1425,[225962572]=-21.643,[225962880]=11.8161,[225962881]=-79.4426,[225962904]=15.5601,[225962931]=8.22477,[225962955]=5.41188,[225963264]=7.74859,[225963312]=-63.0311,[225963315]=-50.6361,[225963339]=5.0069,[225963648]=26.4196,[225963676]=-79.742,[225963699]=12.0473,[225963723]=-8.60435,[225963724]=36.0418,[225964033]=-15.0754,[225964035]=-8.68898,[225964036]=-41.2896,[225964037]=-21.9855,[225964056]=7.28292,[225964083]=58.3795,[225964106]=-15.6877,[225964107]=-120.445,[225964416]=17.2306,[225964417]=4.70714,[225964421]=18.8357,[225964442]=-4.89503,[225964490]=-23.9929,[225964492]=-25.9213,[225981696]=19.3245,[225982512]=3.0275,[225985608]=-19.607,[225987077]=29.3699,[225987120]=3.95817,[225987528]=28.9524,[225987530]=13.9264,[225991704]=11.9882,[225991752]=-2.69033,[225995520]=44.3511,[226000128]=176.299,[226001280]=98.9945,[226009344]=7.24287,[226009345]=103.679,[226009346]=-10.8782,[226009347]=-5.64191,[226009368]=2.45663,[226010496]=-123.009,[226010498]=-131.934,[226010499]=-1.55693,[226010500]=-3.63707,[226010547]=-5.32429,[226013952]=44.3425,[226013953]=31.6959,[226013955]=37.7709,[226013956]=47.1484,[226013957]=79.6241,[226013976]=59.3014,[226014027]=-9.47984,[226014028]=-31.7314,[226015104]=69.2427,[226015106]=-62.7651,[226015108]=68.9589,[226015109]=48.4464,[226015128]=33.7199,[226015129]=10.0064,[226015178]=32.7521,[226015180]=9.24873,[226016256]=3.61405,[226016307]=-63.6414,[226016331]=-83.8725,[226018560]=42.9879,[226018563]=19.1739,[226018564]=42.6054,[226018611]=-13.2781,[226018635]=-18.2228,[226019712]=31.6604,[226019713]=8.9618,[226019714]=-11.2793,[226019715]=26.6762,[226019716]=-12.4864,[226019736]=2.32337,[226019740]=4.10588,[226019787]=-20.1502,[226038144]=80.1999,[226041600]=129.055,[226041672]=-19.1023,[226042755]=-30.4878,[226042824]=-48.4197,[226043906]=67.0921,[226047432]=-2.34229,[226050048]=47.5284,[226050816]=102.388,[226051584]=71.8238,[226051968]=170.462,[226055040]=212.438,[226055424]=136.847,[226055808]=113.132,[226056192]=121.185,[226056576]=98.3392,[226056579]=25.4642,[226059648]=68.2704,[226060032]=69.1748,[226064256]=98.7146,[226064307]=-69.5653,[226064330]=-82.8326,[226064643]=-15.9743,[226065024]=48.3993,[226065026]=-43.0296,[226065408]=-53.1043,[226065409]=-757.317,[226065413]=-20.1905,[226065433]=24.7192,[226065459]=44.5888,[226065794]=83.9101,[226065797]=27.8152,[226065816]=38.6504,[226068480]=-5.55491,[226068864]=2.16586,[226068867]=18.6703,[226068869]=-13.8761,[226068939]=-37.0004,[226068940]=-38.0822,[226069248]=16.2166,[226069249]=17.987,[226069322]=-65.8497,[226069323]=-0.604973,[226069635]=-1.35374,[226069706]=-14.0499,[226070016]=-5.53455,[226070018]=-21.0321,[226070019]=29.0351,[226070021]=-2.85375,[226070040]=-26.623,[226070044]=-5.1752,[226070090]=-27.136,[226070091]=-25.8813,[226070092]=3.06835,[226070400]=67.2932,[226070405]=10.8355,[226070474]=6.45803,[226070475]=11.8001,[226071168]=11.9657,[226073089]=31.5072,[226073112]=-13.9478,[226073163]=-8.5936,[226073472]=-19.2269,[226073473]=-19.2536,[226073475]=-2.864,[226073477]=20.2792,[226073496]=1.31276,[226073523]=34.2545,[226073547]=5.25107,[226073859]=20.3311,[226073860]=28.4355,[226073881]=-5.78114,[226073932]=11.7242,[226074240]=-26.1445,[226074241]=7.78163,[226074243]=-25.1216,[226074264]=-95.9411,[226074314]=57.2842,[226074315]=-27.9359,[226074624]=-37.9992,[226074629]=-14.4993,[226074699]=-14.9232,[226075008]=35.8809,[226075009]=4.23506,[226075011]=-5.53365,[226075034]=-44.031,[226075059]=-50.294,[226075083]=-60.979,[226091928]=-207.749,[226091930]=105.483,[226097736]=-9.21244,[226098048]=30.1593,[226098096]=-52.2288,[226098120]=40.8442,[226101120]=16.1877,[226102272]=1.57397,[226106112]=88.5111,[226107267]=169.089,[226110722]=164.481,[226111872]=113.186,[226111873]=85.3279,[226113024]=86.8993,[226115328]=58.0586,[226119936]=-14.9787,[226121088]=42.3092,[226121140]=36.8639,[226122240]=29.4019,[226124544]=56.1694,[226124549]=49.1591,[226124568]=30.7254,[226125696]=73.1495,[226125697]=-35.9612,[226125699]=29.3366,[226125701]=21.875,[226125772]=28.1919,[226126848]=31.2581,[226129152]=39.4172,[226129157]=4.04092,[226130304]=27.5239,[226130307]=37.5085,[226130308]=9.33413,[226130309]=12.914,[226130355]=7.57871,[226130379]=10.0626,[226153347]=36.8607,[226153418]=20.402,[226160640]=29.5093,[226161024]=35.6858,[226161408]=54.3345,[226161792]=58.1023,[226165632]=74.0746,[226166400]=72.3816,[226166404]=40.7062,[226166784]=159.244,[226167168]=12.1654,[226167936]=89.0018,[226174467]=34.0477,[226174468]=-43.1022,[226174852]=18.3388,[226174853]=-49.1449,[226174873]=-14.1735,[226174877]=-64.6497,[226176000]=-11.7757,[226176002]=-351.86,[226176384]=30.0353,[226177152]=24.4168,[226179072]=-42.2775,[226179073]=-20.5805,[226179074]=-7.38915,[226179456]=28.7324,[226179461]=29.5675,[226179532]=27.7704,[226179843]=2.29704,[226179916]=1.07529,[226180224]=-42.5884,[226180225]=-16.7115,[226180228]=6.96884,[226180229]=-9.15825,[226180275]=9.27912,[226180299]=22.5437,[226180608]=-42.1119,[226180609]=-0.329332,[226180610]=-1.69102,[226180611]=1.95849,[226180612]=-7.22302,[226180613]=-7.9735,[226180632]=13.9499,[226180682]=10.4723,[226180683]=15.5641,[226180684]=3.85284,[226180993]=-0.527726,[226180995]=11.8048,[226181043]=17.8446,[226181066]=-11.4069,[226181067]=-0.206161,[226181760]=-5.27784,[226183683]=-24.0658,[226183709]=-4.51662,[226183731]=-8.99211,[226184064]=-8.3184,[226184065]=23.4215,[226184067]=10.2616,[226184113]=9.90761,[226184115]=1.76389,[226184139]=12.4269,[226184448]=-11.0096,[226184523]=8.15385,[226184832]=-19.7417,[226184833]=-29.7349,[226184834]=-5.15472,[226184907]=-11.5675,[226185216]=20.9741,[226185217]=16.7249,[226185218]=-18.4367,[226185219]=-32.6758,[226185220]=-3.76016,[226185221]=-3.99023,[226185241]=-30.1956,[226185264]=12.7778,[226185290]=-14.9084,[226185291]=-33.1337,[226185601]=5.14719,[226185603]=-1.22749,[226185674]=-2.86808,[226185675]=-51.3752,[226186059]=6.05029,[226202112]=-621.685,[226202115]=-817.844,[226202136]=-1075.95,[226202160]=-472.603,[226202880]=-9.62144,[226202928]=-12.498,[226207104]=1.82962,[226207105]=7.8277,[226208256]=3.32852,[226208328]=34.4914,[226208329]=9.90401,[226208712]=55.4299,[226211784]=21.0719,[226212864]=-58.5143,[226212865]=-33.4055,[226212936]=-43.7928,[226235137]=58.4761,[226236292]=4.71295,[226236312]=16.2607,[226237440]=22.1551,[226240896]=13.0686,[226285440]=1.05824,[226285899]=-32.8973,[226287744]=17.957,[226289664]=15.4989,[226289667]=1.20532,[226289689]=1.616,[226289715]=1.72265,[226290048]=21.3235,[226290051]=29.2246,[226290122]=10.8577,[226290437]=2.5625,[226290456]=-2.21282,[226290816]=18.627,[226290817]=32.155,[226290820]=-43.8981,[226290867]=-33.306,[226290891]=12.0389,[226291200]=-51.1647,[226291201]=37.2875,[226291203]=47.8689,[226291224]=16.8407,[226291225]=28.582,[226291251]=-9.05668,[226291275]=-20.1506,[226291276]=-8.97855,[226291584]=0.701169,[226291586]=-4.3109,[226291587]=25.4299,[226291608]=5.73557,[226291611]=27.025,[226291635]=11.5209,[226291968]=28.1922,[226294730]=31.3638,[226295114]=-30.6335,[226295424]=-27.3262,[226295426]=-55.5122,[226295859]=15.5789,[226295882]=1.59279,[226296192]=-38.2623,[226296194]=11.7946,[226296195]=-17.7934,[226296196]=-2.18689,[226296243]=-38.123,[226296267]=12.5631,[226296268]=5.25751,[226314240]=-25.1912,[226314241]=10.1709,[226314625]=8.23506,[226317314]=6.00071,[226318848]=-64.1403,[226318849]=-15.0898,[226322352]=-3.86839,[226323528]=15.6375,[226341120]=-21.7798,[226342274]=28.2914,[226343424]=22.0723,[226345728]=33.4197,[226345733]=1.89362,[226345752]=-2.74982,[226345779]=9.99549,[226346881]=11.8454,[226346882]=27.3548,[226346885]=-10.7852,[226346955]=10.1673,[226350336]=-10.4625,[226350337]=-6.28924,[226350338]=-29.5932,[226351489]=-44.8324,[226351490]=-28.0296,[226351491]=1.54983,[226351492]=-19.2344,[226351562]=-20.391,[226351563]=3.45764,[226351564]=9.9101,[226369924]=6.6349,[226374528]=11.5887,[226379136]=21.5761,[226379210]=5.75115,[226388427]=49.6343,[226389504]=42.0635,[226389506]=37.6497,[226395648]=-4.82449,[226396440]=0.737684,[226396805]=-149.01,[226396851]=4.86592,[226397184]=-49.2282,[226397186]=44.6498,[226397259]=-74.2204,[226397260]=-56.5305,[226398336]=14.5682,[226400256]=-33.1171,[226400331]=-25.292,[226400640]=-27.176,[226400643]=-19.3449,[226400715]=37.1093,[226401024]=5.58109,[226401025]=32.2103,[226401099]=28.12,[226401408]=-44.2012,[226401410]=-26.6363,[226401411]=-34.0517,[226401792]=66.2811,[226401794]=-5.97238,[226401867]=7.88281,[226402176]=4.74806,[226402177]=13.9975,[226402178]=12.5634,[226402250]=26.8583,[226402251]=-7.12212,[226402635]=26.603,[226402944]=-7.78229,[226404864]=-24.5051,[226404865]=11.8302,[226404866]=-18.8817,[226405248]=-21.5681,[226405632]=31.2091,[226405683]=-26.8482,[226405707]=11.3746,[226406400]=-37.9085,[226406401]=-0.923827,[226406403]=-34.9653,[226406425]=-3.52229,[226406451]=14.368,[226406474]=6.26941,[226406475]=-27.3264,[226406476]=22.8144,[226406859]=-11.518,[226430208]=40.0821,[226439040]=73.4066,[226443723]=214.205,[226444800]=34.2002,[226451713]=-6.1863,[226452867]=33.8246,[226456320]=37.8665,[226456321]=63.9911,[226457472]=-9.0936,[226457475]=45.7457,[226457476]=2.43275,[226457477]=9.28564,[226457496]=11.9349,[226460928]=7.57422,[226460952]=28.3344,[226461003]=23.3687,[226462080]=-21.4228,[226462082]=-6.02481,[226462154]=-36.0444,[226462155]=17.7517,[226485120]=17.0394,[226492800]=0.813459,[226497024]=26.9292,[226497408]=18.4297,[226497483]=21.9836,[226498565]=8.76177,[226499712]=44.9239,[226506240]=-68.9853,[226506314]=4.17007,[226507851]=-48.5803,[226510848]=-78.937,[226510853]=-119.813,[226511232]=-14.2777,[226511233]=-12.0269,[226511236]=19.9758,[226511283]=33.1851,[226511306]=62.935,[226511307]=-9.16501,[226511308]=-26.8899,[226512000]=-15.3281,[226512001]=-61.5618,[226512002]=-102.703,[226512004]=19.5394,[226512074]=8.59865,[226512384]=-40.6967,[226512385]=-17.9845,[226512386]=-23.0459,[226512388]=11.3976,[226512408]=16.6478,[226512458]=-35.229,[226512459]=-4.23337,[226513152]=32.6873,[226513536]=-184.66,[226515459]=-26.5531,[226515530]=-33.2652,[226515531]=-22.7124,[226515840]=-21.3689,[226515841]=-0.417079,[226515842]=-51.5765,[226515914]=9.34661,[226515915]=-16.5298,[226516224]=-13.5701,[226516299]=-21.251,[226516608]=-21.7439,[226516609]=0.295888,[226516682]=10.8349,[226516683]=-16.2616,[226516684]=22.5132,[226516992]=-32.5617,[226516993]=-30.1169,[226517040]=-6.69077,[226517043]=-23.4333,[226517045]=-14.6778,[226517066]=-41.0245,[226517067]=-6.84848,[226517376]=12.2027,[226539648]=-134.964,[226543488]=7.05151,[226544712]=-75.4538,[226568064]=14.8646,[226568115]=3.67926,[226617217]=11.8762,[226617291]=-19.7286,[226617651]=16.8253,[226618369]=35.2335,[226618752]=-188.182,[226618754]=-160.282,[226618776]=0.766568,[226618803]=-121.937,[226618827]=-1.28499,[226621440]=-22.6983,[226621826]=-57.8743,[226621853]=-11.612,[226621875]=-15.1171,[226621877]=-8.94806,[226622208]=37.0325,[226622209]=14.7032,[226622210]=48.7352,[226622211]=59.3574,[226622283]=57.2237,[226622592]=41.8433,[226622617]=21.464,[226622976]=7.86683,[226622977]=18.5287,[226622978]=15.2259,[226623000]=-38.674,[226623024]=32.4003,[226623050]=34.3047,[226623360]=-14.561,[226623361]=19.5243,[226623384]=-11.1333,[226623385]=5.52215,[226623434]=-46.6829,[226623435]=-6.38314,[226623436]=2.66288,[226623744]=68.5994,[226623749]=15.0792,[226624130]=-24.9504,[226624131]=26.6535,[226624513]=2.0616,[226626507]=-14.3841,[226626816]=30.929,[226626890]=-13.2056,[226626891]=-94.1237,[226627275]=6.3061,[226627584]=3.43008,[226627635]=1.6139,[226627968]=11.4221,[226627970]=30.6324,[226628042]=-63.4071,[226644480]=-3.55132,[226644481]=-156.519,[226644864]=-76.8217,[226644869]=-26.1274,[226646400]=2.39447,[226649088]=-13.3638,[226649136]=10.5389,[226650293]=-54.9872,[226650624]=48.4631,[226650700]=22.7445,[226651032]=2.7393,[226655232]=16.0243,[226655256]=19.0845,[226655688]=-25.2153,[226672896]=38.548,[226674048]=-0.437871,[226674053]=-60.294,[226674122]=-0.890717,[226677505]=69.7521,[226677509]=0.336655,[226677579]=50.7997,[226678656]=34.4232,[226678680]=-18.1047,[226678681]=65.1066,[226678731]=9.47005,[226679808]=32.4326,[226682112]=17.6967,[226682114]=15.6289,[226683264]=3.43585,[226683265]=4.34659,[226683267]=-0.250454,[226700616]=-4.51101,[226706304]=-3.19166,[226710912]=45.1218,[226710984]=-9.27782,[226710985]=-19.3033,[226715525]=109.383,[226719748]=41.0689,[226727426]=51.0437,[226727812]=-27.0369,[226727813]=9.68171,[226727859]=11.2233,[226728192]=24.6306,[226728576]=-106.889,[226728961]=101.338,[226729034]=61.9923,[226729345]=57.6064,[226729395]=70.677,[226729419]=100.583,[226732032]=6.8478,[226732034]=9.95491,[226732036]=14.8815,[226732416]=-6.92348,[226732467]=22.6448,[226732490]=-20.7394,[226732802]=26.8577,[226732804]=-0.124374,[226732875]=2.17505,[226733259]=35.8027,[226733568]=31.1524,[226733569]=-26.8862,[226733570]=-20.347,[226733596]=-12.9268,[226733619]=-7.55447,[226733642]=-6.59672,[226733644]=-2.80512,[226733953]=5.20995,[226733955]=31.6722,[226734000]=12.9068,[226734004]=11.185,[226734028]=-5.79571,[226734725]=15.7676,[226734771]=-3.1413,[226736640]=-86.9557,[226736714]=-1.13911,[226736715]=-24.006,[226737024]=-12.1253,[226737025]=23.8699,[226737099]=-47.0446,[226737100]=-26.4133,[226737411]=17.8439,[226737459]=-17.3094,[226737482]=37.1628,[226737483]=12.0979,[226737792]=-37.3423,[226737793]=-67.1249,[226737866]=-6.32683,[226737867]=3.97622,[226737868]=-66.4134,[226738178]=26.0904,[226738251]=13.2162,[226738560]=24.4392,[226738561]=17.7839,[226738564]=7.01844,[226738635]=8.6999,[226755072]=-90.6221,[226755096]=-119.078,[226755144]=-359.301,[226755456]=148.456,[226755531]=-273.192,[226755841]=75.2846,[226769664]=72.6905,[226769667]=57.1038,[226770816]=91.4516,[226775424]=62.2204,[226783489]=38.0526,[226785792]=18.2499,[226788096]=66.4851,[226788100]=54.6076,[226788171]=66.3511,[226789248]=38.105,[226789249]=-37.0375,[226789252]=-15.8265,[226789253]=-22.7538,[226789323]=-23.9421,[226792704]=38.3641,[226793856]=27.5665,[226793907]=-62.6008,[226793930]=30.8772,[226793931]=-17.719,[226811212]=-5.77375,[226816896]=17.7614,[226816968]=56.6428,[226824193]=47.2734,[226824576]=68.2871,[226828803]=66.3892,[226829952]=63.458,[226829957]=66.9357,[226830336]=55.471,[226838016]=-93.8241,[226838017]=41.728,[226838405]=-35.688,[226838475]=-79.8356,[226839168]=-45.3746,[226839170]=-59.5416,[226839552]=30.2224,[226839603]=-117.72,[226839626]=-133.623,[226840704]=19.8259,[226841088]=28.6118,[226842625]=4.94796,[226842627]=-53.6183,[226842629]=-10.3161,[226842675]=-54.0497,[226842698]=-55.7057,[226842699]=40.2386,[226843008]=2.86324,[226843009]=30.5992,[226843032]=42.7434,[226843083]=51.4416,[226843393]=21.235,[226843776]=-4.81234,[226843778]=-43.6867,[226843800]=24.7445,[226843852]=-57.2787,[226844160]=-4.72281,[226844161]=-12.4769,[226844162]=35.1077,[226844163]=-3.5026,[226844187]=16.2181,[226844211]=-21.5043,[226844234]=-112.049,[226844236]=-42.7864,[226844544]=19.3676,[226845387]=-38.4122,[226847257]=-3.10761,[226847306]=-41.7252,[226847307]=-21.8169,[226847308]=-7.55328,[226847616]=22.6112,[226847617]=49.8093,[226847667]=-5.9533,[226847690]=-21.5637,[226848000]=30.4066,[226848051]=31.8509,[226848768]=-12.003,[226848769]=-10.5076,[226848770]=-22.1399,[226848771]=-10.6603,[226848772]=9.97824,[226848773]=5.68379,[226848843]=-58.5611,[226848844]=-4.63062,[226849152]=5.02295,[226866432]=-7.43525,[226872197]=-30.3838,[226875265]=-66.0442,[226875312]=13.2496,[226904448]=5.78748,[226927488]=-39.8169,[226932096]=-22.2732,[226950528]=99.8474,[226950556]=58.7703,[226953987]=127.395,[226954059]=94.25,[226955139]=142.312,[226955211]=79.9607,[226958592]=153.075,[226959744]=76.6201,[227005824]=99.9443,[227009280]=115.565,[227010436]=88.9577,[227064627]=123.78,[227064652]=92.198,[227065419]=97.2598,[227115338]=81.5826,[227115339]=49.3532,[227116416]=101.036,[227116420]=48.1974,[227119874]=181.977,[227121026]=185.671,[227170176]=112.848,[227170560]=71.705,[227175243]=177.957,[227176395]=109.895,[227281152]=73.921,[227281176]=60.3192,[227285760]=134.261,[227286912]=124.512,[227337600]=115.72,[227337602]=76.5823,[227341056]=136.529,[227342208]=142.895,[227391744]=97.6743,[227397553]=75.5832,[227447115]=80.6889,[227448192]=85.1928,[227448243]=119.975,[227451648]=135.233,[227452800]=133.871,[227452851]=138.904,[227452875]=119.186,[227501952]=127.28,[227507713]=160.041,[227618688]=109.266,[227778816]=77.8007,[227779970]=147.693,[227783424]=126.294,[227783429]=63.1872,[227784576]=134.374,[227784652]=93.3299,[227788032]=128.794,[227944704]=87.9725,[227945856]=90.8281,[227949312]=138.507,[227950464]=126.671,[228000000]=98.5501,[228001152]=100.981,[228004608]=115.326,[228005760]=149.457,[228054912]=110.371,[228055296]=128.444,[228110592]=99.9787,[228111744]=97.0466,[228115200]=130.483,[228116352]=137.833,[228165504]=108.208,[228166656]=96.2015,[228166660]=81.9515,[228167043]=71.5246,[228170112]=148.21,[228171264]=158.855,[228171648]=103.036,[228442442]=81.5826,[228608256]=108.32,[228612864]=116.176,[228612940]=100.458,[228614017]=103.661,[228718464]=138.644,[228719616]=119.504,[228720000]=90.7593,[228723073]=122.899,[228723147]=133.474,[228723456]=144.999,[228723531]=133.183,[228724224]=128.734,[228724610]=173.215,[228727680]=203.567,[228728064]=162.176,[228774144]=54.9037,[228779904]=131.365,[228939312]=-469.475,[228939315]=-82.7355,[228939338]=-387.018,[228939648]=-17.4984,[228939723]=-29.6054,[228940032]=-8.06712,[228940056]=-10.5838,[228940083]=-322.042,[228940108]=-120.612,[228940464]=-168.571,[228940467]=-712.885,[228940468]=-59.3748,[228940491]=-112.461,[228940848]=-589.597,[228940850]=-321.212,[228940851]=-43.2014,[228940852]=-154.704,[228940853]=-163.298,[228940874]=-612.476,[228940875]=-232.042,[228940876]=-337.113,[228941184]=-5.09024,[228941187]=-18.6679,[228941189]=-15.6901,[228941232]=-202.672,[228941234]=-253.789,[228941235]=-170.091,[228941236]=-89.6869,[228941237]=-148.866,[228941258]=-609.59,[228941259]=-597.12,[228941260]=-232.892,[228943921]=-5.97186,[228943923]=-121.69,[228944257]=0.909478,[228944307]=-15.3111,[228944331]=-7.91418,[228944691]=-2.84983,[228944692]=-11.5961,[228945408]=20.9383,[228945456]=-16.5232,[228945457]=-19.7952,[228945460]=-9.19032,[228945461]=-26.4158,[228945792]=18.35,[228945840]=-49.2496,[228945841]=-139.058,[228945842]=-22.378,[228945844]=-12.1853,[228945845]=-36.6787,[228945866]=-18.9573,[228945867]=-98.1889,[228945868]=-16.1432,[228950400]=2.41635,[228996482]=-80.2343,[228996483]=-88.3608,[228996484]=-62.4128,[228996507]=-5.30662,[228996528]=-41.6865,[228996530]=-1076,[228996531]=-1708.51,[228996532]=-110.643,[228996554]=-359.409,[228996555]=-771.305,[228996556]=-302.485,[228999936]=17.7594,[229000371]=-1.40319,[229001088]=-2.37962,[229001089]=-16.7486,[229001162]=-96.2068,[229004544]=11.0101,[229049856]=-12.1791,[229049931]=-47.7681,[229050242]=-44.6471,[229050243]=-15.3703,[229050264]=-33.9173,[229050288]=-261.402,[229050291]=-86.1203,[229050314]=-612.429,[229050315]=-251.213,[229050316]=-226.05,[229050624]=-157.619,[229050626]=-207.401,[229050627]=-157.887,[229050628]=-179.094,[229050629]=-205.968,[229050648]=-26.2737,[229050650]=-70.7186,[229050672]=-187.659,[229050674]=-39.6673,[229050675]=-177.763,[229050677]=-299.821,[229050698]=-593.192,[229050699]=-397.667,[229050700]=-298.57,[229051008]=-74.7352,[229051012]=-23.637,[229051013]=-12.0455,[229051056]=-199.658,[229051058]=-219.108,[229051059]=-430.743,[229051061]=-186.072,[229051082]=-248.204,[229051083]=-405.611,[229051084]=-301.423,[229051392]=-827.828,[229051394]=-195.579,[229051395]=-149.895,[229051396]=-118.928,[229051397]=-160.116,[229051416]=-84.173,[229051419]=-17.004,[229051440]=-453.545,[229051442]=-270.164,[229051443]=-703.495,[229051444]=-351.317,[229051445]=-265.963,[229051466]=-1017.79,[229051467]=-307.86,[229051468]=-408.961,[229051776]=-342.101,[229051778]=-332.448,[229051779]=-456.851,[229051780]=-544.257,[229051781]=-539.944,[229051800]=-71.685,[229051802]=-205.229,[229051803]=-223.758,[229051804]=-248.953,[229051805]=-183.932,[229051824]=-461.31,[229051826]=-282.939,[229051827]=-351.493,[229051828]=-330.242,[229051829]=-363.644,[229051850]=-573.301,[229051851]=-302.114,[229051852]=-406.753,[229054512]=-97.8121,[229054515]=-50.2725,[229054516]=-7.06242,[229054517]=-12.1551,[229054539]=-40.151,[229054540]=-68.1549,[229054848]=-5.31458,[229054872]=8.38208,[229054875]=2.46998,[229054876]=-3.11811,[229054896]=-88.2007,[229054897]=-1.83457,[229054898]=-0.114003,[229054899]=-43.2395,[229054922]=-119.547,[229054923]=-35.6936,[229054924]=-23.4105,[229055236]=-14.1703,[229055237]=1.17611,[229055256]=-27.0816,[229055257]=-27.9457,[229055258]=-14.5195,[229055260]=-8.24371,[229055261]=2.6794,[229055280]=-18.1573,[229055282]=-45.2274,[229055283]=-13.0199,[229055284]=-94.5105,[229055285]=-18.0252,[229055306]=-5.80486,[229055307]=-60.3072,[229055308]=-27.7108,[229055616]=-51.001,[229055617]=-0.298682,[229055640]=1.1146,[229055665]=-42.2387,[229055666]=-75.4492,[229055667]=-49.0133,[229055668]=-67.023,[229055690]=-37.0678,[229055691]=-5.07385,[229056001]=-23.3491,[229056002]=-15.7873,[229056024]=0.251487,[229056048]=-107.141,[229056049]=-80.3677,[229056050]=-20.7804,[229056051]=-60.2791,[229056052]=-78.7415,[229056053]=-106.866,[229056074]=-130.178,[229056075]=-110.185,[229056076]=-143.925,[229056384]=-75.1818,[229056385]=-77.6724,[229056386]=-59.5015,[229056387]=-64.494,[229056388]=-23.1638,[229056389]=-23.7054,[229056408]=-30.3466,[229056409]=-12.0594,[229056410]=-17.5631,[229056432]=-97.3874,[229056433]=-94.6128,[229056434]=-206.589,[229056435]=-73.6686,[229056436]=-41.7706,[229056437]=-121.324,[229056458]=-102.506,[229056459]=-124.861,[229056460]=-89.2363,[229059840]=4.85824,[229059891]=5.3988,[229061043]=4.88351,[229078272]=-5.86886,[229078320]=-4.96043,[229078344]=-9.31846,[229078704]=-37.9582,[229079088]=-58.3616,[229079472]=-24.8837,[229079496]=-27.676,[229079497]=-4.52121,[229079501]=-2.45641,[229082928]=14.3583,[229083314]=-0.234202,[229084032]=3.75589,[229084033]=-0.37218,[229084080]=18.5809,[229105611]=-60.1852,[229105920]=-131.229,[229105922]=-32.5784,[229105923]=-76.5395,[229105924]=-24.8773,[229105925]=-22.709,[229105944]=-29.8217,[229105971]=-4.51471,[229105973]=-295.036,[229105994]=-281.812,[229105995]=-306.544,[229105996]=-173.291,[229106762]=-56.1063,[229106763]=-28.9606,[229107072]=-109.23,[229107074]=-156.212,[229107075]=-160.341,[229107076]=-98.089,[229107077]=-352.765,[229107096]=-132.307,[229107098]=-15.5392,[229107100]=-105.087,[229107101]=-42.5354,[229107120]=-377.632,[229107122]=-175.929,[229107123]=-435.99,[229107124]=-282.309,[229107125]=-115.581,[229107146]=-261.426,[229107147]=-194.192,[229107148]=-354.82,[229110528]=14.797,[229110530]=-16.9223,[229110533]=-0.23605,[229110579]=2.20923,[229110602]=-112.295,[229110603]=-20.3033,[229110604]=-1.22728,[229110987]=-144.069,[229111680]=-5.94806,[229111681]=-12.7465,[229111682]=-7.02579,[229111683]=-43.0598,[229111684]=-75.8806,[229111685]=-49.4412,[229111704]=3.90139,[229111706]=-75.0568,[229111728]=-120.968,[229111729]=-41.8757,[229111730]=0.146597,[229111731]=-31.5061,[229111732]=-50.0487,[229111733]=-6.0883,[229111754]=-100.253,[229111755]=-29.4897,[229111756]=-53.5634,[229134027]=-6.37988,[229134745]=-2.72188,[229134792]=-54.2372,[229134793]=-16.7179,[229134794]=-20.406,[229139329]=7.4174,[229139376]=42.1063,[229139400]=13.3362,[229160448]=-260.006,[229160450]=-70.3687,[229160451]=-141.081,[229160452]=-104.044,[229160453]=-45.0976,[229160496]=-486.108,[229160498]=-104.997,[229160499]=-102.997,[229160500]=-181.811,[229160501]=-271.463,[229160522]=-360.798,[229160523]=-121.473,[229160524]=-229.613,[229160832]=-36.4888,[229160834]=-126.219,[229160835]=-30.1629,[229160836]=-120.402,[229160837]=-134.737,[229160856]=-23.5454,[229160858]=-47.263,[229160880]=-352.093,[229160882]=-370.776,[229160883]=-121.258,[229160884]=-101.077,[229160885]=-84.9833,[229160906]=-481.834,[229160907]=-607.045,[229160908]=-417.377,[229161216]=-8.84774,[229161218]=-70.2935,[229161264]=-73.6402,[229161267]=-122.679,[229161268]=-91.2537,[229161269]=-31.8762,[229161291]=-378.573,[229161292]=-25.0748,[229161600]=-255.835,[229161602]=-549.886,[229161603]=-271.876,[229161604]=-467.76,[229161605]=-337.061,[229161648]=-355.275,[229161650]=-419.346,[229161651]=-393.434,[229161652]=-332.099,[229161653]=-455.743,[229161674]=-665.61,[229161675]=-528.382,[229161676]=-519.698,[229161984]=-244.424,[229161986]=-234.577,[229161987]=-266.566,[229161988]=-376.246,[229161989]=-154.382,[229162010]=-283.072,[229162032]=-299.482,[229162034]=-669.296,[229162035]=-412.25,[229162036]=-407.904,[229162037]=-296.011,[229162058]=-389.732,[229162059]=-209.73,[229162060]=-426.777,[229162368]=-67.7522,[229162370]=-110.644,[229162372]=-183.836,[229162373]=-265.999,[229162416]=-436.07,[229162418]=-269.503,[229162419]=-371.678,[229162420]=-281.963,[229162421]=-256.857,[229162442]=-211.246,[229162443]=-549.114,[229162444]=-238.438,[229165056]=2.89232,[229165057]=-75.3179,[229165104]=-79.1951,[229165105]=-18.7334,[229165106]=-32.1276,[229165107]=-26.5169,[229165108]=-58.5706,[229165109]=-55.9662,[229165130]=-69.2104,[229165131]=-107.73,[229165132]=-85.4414,[229165440]=-28.6076,[229165441]=-9.63893,[229165442]=-10.4897,[229165444]=-83.0183,[229165464]=3.38631,[229165467]=5.46956,[229165469]=-2.33986,[229165488]=-54.65,[229165489]=-48.3656,[229165490]=-105.104,[229165491]=-97.787,[229165492]=-112.768,[229165493]=-58.8893,[229165514]=-19.7938,[229165515]=-16.1319,[229165516]=-18.375,[229165824]=13.2828,[229165827]=-8.05431,[229165828]=-7.39828,[229165872]=-10.4634,[229165873]=-20.7007,[229165900]=-22.9047,[229166208]=-61.3002,[229166209]=-38.3104,[229166210]=-101.016,[229166211]=-67.6979,[229166212]=-100.814,[229166213]=-73.8946,[229166256]=-112.219,[229166257]=-233.398,[229166258]=-118.985,[229166259]=-136.279,[229166260]=-207.752,[229166261]=-103.806,[229166282]=1.60853,[229166283]=-48.4107,[229166284]=-118.275,[229166592]=-7.32562,[229166593]=-24.278,[229166594]=-24.1146,[229166595]=-17.6572,[229166596]=-82.9658,[229166597]=-30.7063,[229166640]=-81.0138,[229166641]=-136.27,[229166642]=-168.519,[229166643]=-80.2221,[229166644]=-118.036,[229166645]=-80.1049,[229166666]=-187.672,[229166667]=-124.767,[229166668]=-138.536,[229166976]=-16.1482,[229166977]=-10.5519,[229166978]=14.3579,[229167025]=-9.55802,[229167027]=-5.93185,[229167028]=-33.3009,[229167029]=-54.0469,[229167050]=-74.9036,[229167051]=-81.3853,[229167052]=-119.063,[229169715]=-103.084,[229169739]=-90.6448,[229170048]=1.76794,[229188144]=5.9389,[229188533]=-14.0335,[229188552]=-21.2603,[229189248]=-10.4688,[229189249]=-8.59679,[229189250]=-1.08123,[229189251]=-1.61334,[229189272]=-4.25874,[229189296]=-20.5958,[229189297]=-77.3041,[229189298]=-34.3115,[229189299]=-3.15831,[229189300]=-50.5123,[229189324]=-5.51995,[229189325]=-35.8574,[229189632]=-40.4915,[229189634]=-41.4923,[229189635]=-16.5833,[229189680]=-27.3632,[229189681]=-31.6236,[229189682]=-24.0045,[229189683]=-11.6853,[229189684]=-3.72488,[229189685]=-14.3724,[229189704]=-36.6929,[229189705]=-50.6474,[229189706]=-52.1664,[229189707]=-7.89129,[229189709]=-13.5815,[229190064]=-19.7114,[229190065]=-10.9552,[229190069]=-15.1036,[229190088]=-14.3067,[229193141]=-0.500535,[229193859]=1.02449,[229193860]=0.821382,[229193861]=1.75115,[229193904]=-13.6389,[229193908]=0.161953,[229194243]=1.34618,[229194290]=5.49285,[229194291]=1.40603,[229194293]=10.3511,[229194312]=1.36032,[229271091]=-31.511,[229271472]=-44.7003,[229271477]=-3.00011,[229271499]=-109.938,[229271500]=-152.945,[229271810]=-23.3019,[229271856]=-29.5926,[229271860]=-16.3977,[229271884]=-162.482,[229272266]=-204.764,[229272267]=-108.342,[229272576]=-76.3559,[229272624]=-725.756,[229272626]=-42.8494,[229272627]=-194.686,[229272628]=-118.786,[229272629]=-227.601,[229272650]=-332.242,[229272651]=-326.185,[229272652]=-189.121,[229272962]=-7.66564,[229272986]=-42.5409,[229273008]=-40.7619,[229273010]=-390.163,[229273011]=-109.185,[229273012]=-148.477,[229273034]=-448.582,[229273035]=-282.927,[229273036]=-451.763,[229275648]=-12.9134,[229275698]=1.03199,[229276082]=-59.0825,[229276083]=-12.1422,[229276106]=-26.123,[229276420]=3.81644,[229276464]=-17.11,[229276467]=-36.8027,[229276469]=-7.95121,[229276874]=-57.105,[229277232]=-80.6832,[229277235]=-30.2493,[229277258]=-50.3376,[229277259]=-96.0899,[229277260]=-46.7192,[229277619]=-1.2172,[229277642]=-108.074,[229277643]=-239.246,[229277644]=-87.2307,[229280640]=21.9145,[229327104]=-27.0658,[229327179]=-21.5174,[229327947]=-16.722,[229328256]=-125.709,[229328258]=-89.4942,[229328259]=-77.0284,[229328260]=-83.5325,[229328261]=-83.1664,[229328306]=-28.3161,[229328307]=-389.557,[229328330]=-559.258,[229328331]=-445.285,[229328332]=-731.339,[229331717]=2.93095,[229331787]=3.49382,[229332864]=0.142188,[229332865]=-0.0587569,[229332868]=1.92707,[229332915]=-56.647,[229332938]=-84.1133,[229332939]=-20.4182,[229381632]=-2.14171,[229381683]=-55.7112,[229381684]=-45.1786,[229381707]=-19.9445,[229381708]=-24.3145,[229382016]=-71.1173,[229382018]=-48.8977,[229382019]=-33.5091,[229382020]=-213.806,[229382066]=-117.844,[229382067]=-31.2118,[229382068]=-63.7817,[229382090]=-441.042,[229382091]=-301.463,[229382092]=-230.057,[229382400]=-85.1451,[229382402]=-245.099,[229382403]=-103.656,[229382404]=-303.609,[229382405]=-116.551,[229382424]=-131.887,[229382426]=-100.462,[229382427]=-29.7113,[229382448]=-79.7449,[229382450]=-808.191,[229382451]=-53.2733,[229382452]=-402.963,[229382453]=-131.664,[229382474]=-235.552,[229382475]=-214.702,[229382476]=-186.472,[229382784]=-103.651,[229382786]=-49.83,[229382787]=-421.424,[229382788]=-72.9163,[229382789]=-88.8447,[229382808]=-6.04591,[229382832]=-171.428,[229382834]=-418.098,[229382835]=-180.74,[229382836]=-782.726,[229382837]=-201.661,[229382858]=-545.923,[229382859]=-601.437,[229382860]=-253.803,[229383168]=-169.916,[229383170]=-162.499,[229383171]=-282.672,[229383172]=-159.503,[229383173]=-137.908,[229383192]=-93.9008,[229383194]=-58.2979,[229383195]=-38.0668,[229383196]=-48.7659,[229383197]=-2.30348,[229383216]=-667.031,[229383218]=-884.615,[229383219]=-315.102,[229383220]=-270.658,[229383221]=-284.107,[229383242]=-399.115,[229383243]=-366.572,[229383244]=-532.25,[229383552]=-247.618,[229383554]=-255.859,[229383555]=-276.182,[229383556]=-288.638,[229383557]=-353.558,[229383576]=-167.19,[229383578]=-181.325,[229383579]=-114.203,[229383580]=-81.416,[229383581]=-326.538,[229383600]=-517.707,[229383602]=-545.229,[229383603]=-238.615,[229383604]=-277.359,[229383605]=-185.78,[229383626]=-357.028,[229383627]=-323.652,[229383628]=-465.097,[229386243]=-3.46249,[229386314]=-31.4794,[229386315]=-22.1435,[229386624]=15.8302,[229386672]=-6.05648,[229386675]=-97.3027,[229386676]=-13.8884,[229386698]=-82.9756,[229386699]=-66.3495,[229386700]=-60.3711,[229387008]=-8.9578,[229387009]=6.02576,[229387010]=-14.5563,[229387011]=-22.3077,[229387012]=-26.2164,[229387032]=13.8298,[229387056]=-149.732,[229387057]=-58.0812,[229387058]=-106.365,[229387059]=-39.5875,[229387060]=-17.4898,[229387061]=-14.3298,[229387082]=-136.112,[229387083]=-98.308,[229387084]=-64.2822,[229387416]=-0.705828,[229387440]=-38.8244,[229387441]=-85.0886,[229387442]=-15.0131,[229387443]=-24.8668,[229387466]=-105.824,[229387467]=-104.269,[229387468]=-78.249,[229387776]=-20.9278,[229387777]=-15.2083,[229387779]=-7.8746,[229387780]=-23.3831,[229387825]=-110.068,[229387829]=-14.9369,[229387850]=-127.586,[229387851]=-60.7968,[229387852]=-116.141,[229388160]=-27.6573,[229388161]=-22.5111,[229388162]=-53.7425,[229388163]=-57.256,[229388164]=-43.8985,[229388165]=-1.8418,[229388184]=-42.9121,[229388185]=-21.747,[229388208]=-67.2072,[229388209]=-62.945,[229388210]=-172.524,[229388211]=-43.4646,[229388212]=-86.8971,[229388213]=-81.8261,[229388234]=-175.556,[229388235]=-71.1418,[229388236]=-100.158,[229391283]=-29.2969,[229391307]=-42.4739,[229391667]=4.9975,[229392819]=-6.48604,[229409352]=0.19239,[229409691]=-9.96704,[229409738]=-5.33728,[229410052]=-18.2014,[229410075]=-7.63853,[229410504]=-61.7053,[229410891]=-11.8855,[229411200]=0.173697,[229411224]=-19.3064,[229411248]=-55.5526,[229411249]=-44.615,[229411272]=-10.2369,[229411273]=-445.726,[229411274]=-326.39,[229411277]=-67.7321,[229415500]=0.465901,[229415856]=4.17826,[229415880]=-2.28999,[229415882]=10.4811,[229437696]=-227.849,[229437698]=-55.3324,[229437699]=-6.15441,[229437746]=-235.535,[229437747]=-74.8507,[229437748]=-3.24058,[229437749]=-52.9263,[229437770]=-505.741,[229437771]=-471.423,[229437772]=-206.479,[229438538]=-1063.65,[229438848]=-79.9087,[229438850]=-197.047,[229438851]=-125.045,[229438852]=-106.664,[229438853]=-137.427,[229438872]=-98.4941,[229438874]=-117.644,[229438875]=-177.347,[229438876]=-43.1439,[229438896]=-523.582,[229438898]=-766.627,[229438899]=-199.843,[229438900]=-174.736,[229438901]=-252.207,[229438922]=-449.17,[229438923]=-302.122,[229438924]=-242.615,[229441971]=-3.00607,[229441995]=-50.5332,[229442304]=50.7386,[229442305]=-1.64411,[229442308]=3.07966,[229442309]=1.29048,[229442328]=1.42416,[229442352]=-17.246,[229442354]=-1.90813,[229442355]=2.2454,[229442356]=-27.5294,[229442378]=-17.2822,[229442379]=-44.2308,[229442380]=-55.4985,[229443456]=-7.5411,[229443457]=-49.3997,[229443459]=-6.61534,[229443460]=-4.82237,[229443504]=-62.7919,[229443505]=-54.3171,[229443506]=-23.2992,[229443507]=-44.6,[229443508]=-25.5303,[229443509]=-28.0098,[229443530]=-58.7973,[229443531]=-41.0099,[229443532]=-38.3078,[229465421]=-9.28079,[229466544]=-20.2819,[229466546]=-8.83571,[229466568]=-31.6988,[229466569]=-52.7697,[229466570]=-35.3766,[229466571]=-39.5894,[229466572]=-44.0508,[229466573]=-53.959,[229471177]=2.04405,[229471180]=8.16722,[229492224]=-56.4162,[229492226]=-96.0364,[229492227]=-22.9382,[229492228]=-77.8695,[229492229]=-207.243,[229492272]=-343.697,[229492274]=-8.46046,[229492275]=-54.9533,[229492276]=-763.98,[229492277]=-35.4383,[229492298]=-494.603,[229492299]=-110.354,[229492300]=-627.292,[229492608]=-62.1913,[229492610]=-235.531,[229492612]=-52.6783,[229492613]=-89.8716,[229492632]=-56.239,[229492634]=-8.27065,[229492656]=-152.271,[229492658]=-741.057,[229492659]=-328.899,[229492660]=-249.082,[229492661]=-168.727,[229492682]=-268.693,[229492683]=-452.828,[229492684]=-444.069,[229492992]=-35.972,[229493042]=-840.138,[229493066]=-249.015,[229493067]=-145.985,[229493376]=-325.966,[229493378]=-491.672,[229493379]=-181.006,[229493380]=-509.659,[229493381]=-312.239,[229493424]=-334.13,[229493426]=-421.687,[229493427]=-672.096,[229493428]=-625.1,[229493429]=-383.953,[229493450]=-417.159,[229493451]=-385.219,[229493452]=-352.151,[229493760]=-200.787,[229493762]=-452.805,[229493763]=-206.314,[229493764]=-198.249,[229493765]=-301.986,[229493786]=-550.839,[229493789]=-14.0192,[229493808]=-333.287,[229493810]=-727.33,[229493811]=-274.545,[229493812]=-419.586,[229493813]=-284.376,[229493834]=-449.404,[229493835]=-683.753,[229493836]=-924.946,[229494144]=-63.0278,[229494146]=-90.5704,[229494147]=-55.7658,[229494148]=-19.5691,[229494168]=-111.204,[229494192]=-242.968,[229494194]=-454.933,[229494195]=-379.492,[229494196]=-282.524,[229494197]=-361.079,[229494218]=-346.686,[229494219]=-507.791,[229494220]=-293.939,[229496832]=3.91183,[229496833]=-11.5922,[229496834]=2.84765,[229496835]=-36.9541,[229496880]=-96.6994,[229496881]=-52.032,[229496882]=-11.4882,[229496883]=-139.896,[229496884]=-32.4367,[229496885]=-14.8411,[229496906]=-31.6027,[229496907]=-155.97,[229496908]=-27.875,[229497216]=-22.3729,[229497217]=-27.724,[229497218]=-11.6523,[229497219]=-5.02388,[229497220]=-8.45162,[229497240]=-34.2601,[229497264]=-15.3174,[229497266]=-53.4157,[229497268]=-3.78628,[229497269]=-18.9297,[229497290]=-53.7164,[229497291]=-136.606,[229497292]=-48.51,[229497600]=-2.97712,[229497602]=-15.3607,[229497648]=0.059706,[229497675]=-6.33758,[229497676]=-13.9948,[229497984]=-86.2168,[229497985]=-132.649,[229497986]=-80.6221,[229497987]=0.00510091,[229497989]=-18.1886,[229498011]=-17.4133,[229498032]=-34.8954,[229498033]=-127.487,[229498034]=-68.4052,[229498035]=-73.1087,[229498036]=-106.215,[229498037]=-133.105,[229498058]=-72.851,[229498059]=-185.704,[229498060]=-169.892,[229498368]=-68.9598,[229498369]=-28.9104,[229498370]=-105.765,[229498371]=-14.0146,[229498372]=-26.8996,[229498373]=-53.7885,[229498392]=-130.239,[229498416]=-59.7292,[229498417]=-34.4161,[229498418]=-62.6145,[229498419]=-65.2873,[229498420]=-75.4828,[229498421]=-66.3886,[229498442]=-214.211,[229498443]=-58.2182,[229498444]=-98.5723,[229498752]=-1.55322,[229498753]=-5.0955,[229498754]=-27.2113,[229498800]=-5.57146,[229498801]=-106.672,[229498802]=-192.996,[229498803]=-75.0001,[229498804]=-4.77126,[229498805]=-31.7154,[229498826]=-61.6059,[229498827]=-63.5846,[229498828]=-97.2129,[229501824]=25.3637,[229501899]=3.91567,[229502283]=4.86714,[229520328]=-44.376,[229520333]=-18.3049,[229521024]=-33.2917,[229521073]=-2.07743,[229521096]=-84.7675,[229521098]=-22.4829,[229521100]=-23.3723,[229521412]=-26.0537,[229521456]=-6.02078,[229521480]=-34.4864,[229521481]=-41.8086,[229521484]=-19.996,[229521485]=-18.5351,[229521795]=-19.8644,[229521865]=-8.29746,[229521867]=-10.7559,[229524528]=1.93449,[229524553]=1.47427,[229524912]=-53.6477,[229524936]=-1.83209,[229525322]=8.21538,[229525632]=-0.407363,[229525633]=3.15194,[229525636]=-0.49765,[229525656]=2.03476,[229525705]=3.41362,[229525707]=1.50837,[229525709]=3.56986,[229526016]=5.4123,[229526088]=-29.5129,[229526090]=43.2346,[229526091]=-0.338745,[229526448]=2.64481,[229526472]=-1.36382,[229526476]=-0.754036,[229603248]=-42.6606,[229603251]=-54.4697,[229603274]=-49.7216,[229603584]=-176.001,[229604019]=-184.337,[229604043]=-42.2066,[229604352]=-46.3897,[229604400]=-147.668,[229604401]=-23.5842,[229604402]=-100.138,[229604403]=-302.169,[229604426]=-92.206,[229604427]=-156.352,[229604428]=-260.288,[229604785]=-106.249,[229604786]=-320.904,[229604787]=-372.989,[229604788]=-411.843,[229604789]=-54.541,[229604810]=-633.854,[229604811]=-355.676,[229604812]=-362.829,[229607472]=1.86635,[229607475]=-53.0095,[229607498]=-16.8874,[229607499]=-23.9061,[229607857]=-36.496,[229607859]=-29.6845,[229607883]=-38.3228,[229608240]=-3.69197,[229608241]=-25.0016,[229608243]=-227.363,[229608267]=-3.6201,[229608627]=-23.3483,[229609009]=-1.97149,[229609010]=-400.559,[229609011]=-20.7225,[229609012]=-21.2947,[229609392]=3.44095,[229609419]=-86.341,[229612467]=-40.1881,[229658880]=-120.276,[229658931]=-4.23313,[229658954]=-452.701,[229658955]=-75.5202,[229658956]=-24.6989,[229659723]=-90.2781,[229660032]=-23.9858,[229660033]=-57.674,[229660034]=-30.4594,[229660080]=-80.8467,[229660081]=-1304.76,[229660085]=-259.898,[229660106]=-250.225,[229660107]=-383.921,[229660108]=-339.767,[229663539]=-6.68947,[229663540]=-3.48989,[229663562]=-36.5259,[229663563]=-37.7025,[229663564]=-19.0457,[229664640]=-7.05468,[229664641]=-8.30859,[229664691]=-38.9078,[229664715]=-86.0603,[229664716]=-90.7931,[229713408]=-61.2378,[229713409]=-7.95055,[229713412]=-47.6757,[229713456]=-1133.2,[229713457]=-26.2163,[229713458]=-112.421,[229713459]=-289.878,[229713482]=-208.107,[229713792]=-11.9734,[229713793]=-127.123,[229713794]=-14.2211,[229713795]=-23.8751,[229713796]=-43.1664,[229713797]=-11.1585,[229713841]=-22.5254,[229713843]=-19.9478,[229713866]=-153.581,[229713867]=-758.156,[229713868]=-62.8105,[229714176]=-24.9804,[229714177]=-117.888,[229714178]=-68.4705,[229714179]=-65.7296,[229714180]=-14.4085,[229714227]=-184.692,[229714250]=-12.7776,[229714251]=-478.533,[229714560]=-36.8513,[229714561]=-324.226,[229714562]=-168.951,[229714564]=-129.005,[229714608]=-183.182,[229714609]=-23.7284,[229714610]=-250.373,[229714611]=-100.742,[229714612]=-93.1946,[229714613]=-138.838,[229714634]=-186.485,[229714635]=-261.676,[229714636]=-109.279,[229714944]=-317.362,[229714945]=-162.933,[229714946]=-191.746,[229714947]=-160.53,[229714948]=-310.928,[229714949]=-239.51,[229714968]=-5.93368,[229714992]=-409.182,[229714993]=-452.631,[229714994]=-626.801,[229714995]=-253.895,[229714996]=-283.06,[229714997]=-220.132,[229715018]=-201.682,[229715019]=-253.986,[229715020]=-208.316,[229715328]=-265.034,[229715329]=-153.218,[229715330]=-225.223,[229715331]=-292.172,[229715332]=-195.565,[229715333]=-176.864,[229715352]=-118.789,[229715353]=-51.9516,[229715376]=-351.374,[229715377]=-483.09,[229715378]=-25.4254,[229715379]=-551.482,[229715380]=-226.645,[229715381]=-182.713,[229715402]=-423.472,[229715403]=-198.702,[229715404]=-384.846,[229718016]=-23.3963,[229718017]=-20.27,[229718018]=-13.6369,[229718019]=0.95829,[229718020]=-2.97954,[229718021]=-8.97315,[229718064]=-30.0384,[229718067]=-3.30541,[229718092]=-12.677,[229718400]=-53.5129,[229718448]=-102.825,[229718449]=-16.1304,[229718451]=-86.0588,[229718452]=-125.781,[229718453]=-20.812,[229718476]=-18.2322,[229718784]=-9.24771,[229718785]=-17.9663,[229718786]=-24.7404,[229718787]=-11.4986,[229718788]=-18.6323,[229718789]=-13.1317,[229718832]=-6.20615,[229718835]=-2.55182,[229719168]=41.1609,[229719170]=-13.1291,[229719173]=4.59068,[229719216]=-74.0602,[229719219]=-97.9961,[229719242]=-20.9516,[229719552]=-40.5506,[229719600]=-46.4874,[229719601]=-52.1825,[229719602]=3.21606,[229719603]=-22.8057,[229719604]=-43.552,[229719605]=-39.7504,[229719626]=-53.6394,[229719627]=-17.8083,[229719936]=-69.5102,[229719939]=-46.9211,[229719940]=-16.5543,[229719941]=-8.13547,[229719984]=-81.1381,[229719985]=-34.0196,[229719986]=-44.7287,[229719987]=-76.197,[229719988]=-0.987674,[229719989]=-87.9025,[229720011]=-20.146,[229723392]=11.7229,[229724544]=5.67499,[229741107]=-6.44761,[229741128]=-4.1423,[229741440]=3.62843,[229742976]=-37.3556,[229743025]=-16.5304,[229743048]=-26.4018,[229747248]=13.2518,[229747272]=-0.452246,[229769472]=-48.0944,[229769473]=-66.5381,[229769474]=-129.866,[229769475]=-30.89,[229769476]=-118.255,[229769477]=-3.70957,[229769547]=-483.565,[229769548]=-169.567,[229770624]=-206.418,[229770625]=-214.94,[229770626]=-222.826,[229770627]=-244.782,[229770628]=-161.246,[229770629]=-280.257,[229770648]=-6.11642,[229770672]=-178.622,[229770673]=-457.625,[229770674]=-797.521,[229770675]=-132.886,[229770676]=-401.55,[229770677]=-675.184,[229770698]=-439.059,[229770699]=-571.341,[229770700]=-182.781,[229774080]=-17.9144,[229774081]=-7.5199,[229774082]=-34.7948,[229774083]=-5.93389,[229774084]=-17.7335,[229774085]=-11.567,[229774154]=-95.1512,[229774155]=13.5947,[229774469]=-0.209832,[229774848]=-2.6302,[229775232]=-102.327,[229775233]=-28.9693,[229775234]=-103.15,[229775235]=-33.7386,[229775236]=-13.719,[229775237]=-12.6387,[229775281]=-146.983,[229775283]=-35.3405,[229775306]=-41.3278,[229775307]=-111.403,[229775308]=-70.5448,[229778688]=13.5358,[229797120]=-2.00946,[229797168]=-2.8008,[229797192]=-8.32193,[229798320]=-12.0951,[229798321]=-18.5095,[229798322]=-0.896569,[229798344]=-0.678906,[229798347]=-20.0379,[229801800]=10.5463,[229824000]=-283.05,[229824001]=-108.284,[229824005]=-40.995,[229824048]=-298.904,[229824049]=-246.526,[229824050]=-131.658,[229824051]=-395.732,[229824052]=-98.1522,[229824053]=-146.112,[229824384]=-51.3985,[229824385]=-97.6613,[229824386]=-340.705,[229824388]=-147.671,[229824409]=-30.9222,[229824432]=-487.448,[229824433]=-158.118,[229824434]=-394.44,[229824435]=-162.675,[229824436]=-119.06,[229824437]=-22.3382,[229824459]=-349.117,[229824768]=-61.9563,[229824769]=-20.056,[229824816]=-408.866,[229824819]=-90.6579,[229824820]=-70.7547,[229824821]=-3.68378,[229825152]=-316.037,[229825153]=-213.343,[229825154]=-171.122,[229825155]=-275.906,[229825156]=-484.052,[229825157]=-196.855,[229825176]=-35.8109,[229825177]=-69.6142,[229825200]=-259.196,[229825201]=-421.628,[229825202]=-755.61,[229825203]=-302.331,[229825204]=-410.698,[229825205]=-216.569,[229825226]=-83.0497,[229825227]=-186.696,[229825228]=-105.755,[229825536]=-200.353,[229825537]=-401.845,[229825538]=-396.305,[229825539]=-250.715,[229825540]=-274.185,[229825541]=-166.716,[229825560]=-133.179,[229825584]=-225.817,[229825585]=-386.603,[229825586]=-517.519,[229825587]=-250.15,[229825588]=-405.812,[229825589]=-304.419,[229825610]=-177.438,[229825611]=-287.95,[229825612]=-392.922,[229825920]=-65.2189,[229825921]=-155.332,[229825922]=-692.62,[229825923]=-204.166,[229825924]=-88.0938,[229825968]=-234.949,[229825969]=-358.403,[229825970]=-339.088,[229825971]=-234.896,[229825972]=-226.982,[229825973]=-454.6,[229828608]=12.6708,[229828609]=2.89585,[229828610]=-0.166488,[229828611]=3.50808,[229828612]=-11.4333,[229828613]=12.0253,[229828656]=-9.70394,[229828657]=-46.5139,[229828658]=-82.7953,[229828659]=-35.2756,[229828660]=-1.8724,[229828661]=-33.0332,[229828683]=-12.8578,[229828992]=-6.47708,[229828995]=-2.65233,[229828996]=-36.2425,[229829040]=-29.1579,[229829041]=-44.3259,[229829042]=-106.458,[229829043]=-27.1771,[229829044]=-70.5942,[229829045]=-33.1866,[229829067]=2.38179,[229829376]=-29.9902,[229829379]=-2.30606,[229829400]=-1.06417,[229829424]=-15.777,[229829425]=6.68989,[229829426]=-15.3742,[229829429]=0.800576,[229829760]=-12.0526,[229829761]=-53.9762,[229829762]=-85.367,[229829763]=-12.3652,[229829765]=-29.0315,[229829784]=-129.912,[229829808]=-152.491,[229829809]=-45.7571,[229829810]=-20.0272,[229829811]=-101.618,[229829812]=-71.297,[229829813]=-52.0944,[229829835]=-0.653271,[229829836]=-15.9678,[229830144]=-70.2782,[229830145]=-75.0293,[229830146]=-15.4139,[229830147]=-33.6276,[229830148]=-26.4231,[229830149]=-62.8008,[229830192]=-181.718,[229830193]=-69.2772,[229830194]=-131.656,[229830195]=-114.826,[229830196]=-114.557,[229830197]=-103.498,[229830218]=-71.9963,[229830528]=0.577334,[229830576]=-147.535,[229830577]=-51.7186,[229830578]=-34.7743,[229830579]=-87.7737,[229830580]=-26.7028,[229830581]=-136.363,[229834752]=-44.6686,[229851653]=-41.2434,[229851696]=-10.1123,[229852032]=-18.3393,[229852033]=2.81498,[229852035]=-31.468,[229852036]=-13.1226,[229852080]=-20.2135,[229852800]=-28.6822,[229852801]=-381.009,[229852802]=-21.7894,[229852848]=-24.9487,[229852849]=-25.5356,[229852850]=-24.2638,[229852852]=-34.98,[229852853]=-17.6704,[229853185]=-31.9098,[229853232]=-52.3884,[229853233]=-185.258,[229853234]=-84.256,[229853235]=-10.6175,[229853236]=-13.0964,[229853568]=-24.296,[229853616]=-11.6017,[229856689]=-0.730465,[229857408]=5.61651,[229857456]=7.23607,[229857460]=0.788456,[229857792]=1.01868,[229857840]=-27.6497,[229857841]=2.14583,[229857844]=2.25158,[229934641]=-20.4874,[229934643]=-33.3789,[229935024]=-389.55,[229935027]=-57.2975,[229935051]=-86.2685,[229935360]=-22.696,[229935434]=-42.6126,[229935744]=-54.5619,[229935795]=-88.8558,[229936128]=-16.2975,[229936176]=-55.7141,[229936177]=-182.947,[229936178]=-83.1749,[229936179]=-544.873,[229936180]=-214.242,[229936181]=-134.101,[229936202]=-145.403,[229936203]=-145.241,[229936204]=-300.631,[229936513]=-53.2223,[229936514]=-25.701,[229936560]=-164.423,[229936561]=-155.515,[229936562]=-83.6992,[229936563]=-21.9435,[229936565]=-29.1159,[229936586]=-439.632,[229936587]=-160.684,[229936588]=-123.631,[229939636]=-3.45912,[229939637]=-16.7971,[229940042]=-42.6233,[229940784]=-17.5687,[229940785]=-20.1383,[229940788]=-33.9729,[229940811]=-52.6325,[229941169]=-37.4569,[229941194]=-47.1203,[229941195]=-104.058,[229941196]=-58.6526,[229990656]=-59.8269,[229990707]=-31.7582,[229990731]=-58.3787,[229991808]=-81.6576,[229991809]=-95.1923,[229991810]=-774.021,[229991811]=-138.198,[229991859]=-207.419,[229991882]=-391.428,[229991883]=-273.984,[229991884]=-148.767,[229995315]=-3.92457,[229995338]=-4.35399,[229996420]=-8.61678,[229996491]=-2.29424,[230045185]=-2.80394,[230045189]=-32.7852,[230045232]=-700.119,[230045236]=-169.391,[230045237]=-35.621,[230045259]=-12.5327,[230045569]=-129.834,[230045570]=-73.3694,[230045617]=-57.5313,[230045618]=-0.400842,[230045619]=-156.661,[230045620]=-38.5192,[230045642]=-287.724,[230045643]=-111.746,[230045644]=-25.3914,[230045952]=-93.8343,[230045976]=-119.182,[230046000]=-21.0509,[230046001]=-7.7693,[230046003]=-18.2451,[230046005]=-15.577,[230046026]=-55.5877,[230046028]=-25.0405,[230046336]=-79.7056,[230046337]=-405.124,[230046338]=-33.7416,[230046341]=-33.5663,[230046384]=-239.657,[230046385]=-78.6697,[230046386]=-29.8392,[230046387]=-254.672,[230046388]=-511.781,[230046410]=-383.245,[230046411]=-246.698,[230046412]=-274.284,[230046720]=-253.181,[230046721]=-187.97,[230046722]=-232.06,[230046723]=-219.293,[230046724]=-415.656,[230046725]=-263.064,[230046768]=-687.829,[230046769]=-443.058,[230046770]=-553.648,[230046771]=-467.454,[230046772]=-568.219,[230046773]=-429.486,[230046794]=-1116.83,[230046795]=-139.648,[230046796]=-309.003,[230047104]=-330.917,[230047105]=-204.532,[230047106]=-200.625,[230047107]=-217.533,[230047108]=-274.232,[230047109]=-248.897,[230047128]=-143.99,[230047152]=-299.725,[230047153]=-376.932,[230047154]=-289.328,[230047155]=-197.897,[230047156]=-184.658,[230047157]=-238.917,[230047178]=-235.628,[230047179]=-315.182,[230047180]=-281.446,[230049794]=-18.6257,[230049795]=-9.93718,[230049840]=-32.949,[230049843]=-25.2244,[230049845]=-132.553,[230049867]=-12.5945,[230050176]=-4.43539,[230050177]=-1.98501,[230050178]=-10.6699,[230050179]=-11.6386,[230050224]=-125.408,[230050227]=-70.8723,[230050228]=-2.8434,[230050251]=-25.1048,[230050944]=-4.29474,[230050945]=-0.41027,[230050992]=-88.1702,[230050993]=-50.5774,[230050996]=-92.5373,[230051019]=-36.4979,[230051020]=-5.05747,[230051328]=-60.9432,[230051329]=-48.1593,[230051330]=-21.1806,[230051331]=-4.52699,[230051376]=-50.2137,[230051377]=-28.2606,[230051378]=-57.7861,[230051381]=-7.90484,[230051402]=-54.3138,[230051403]=-73.5145,[230051404]=-69.8136,[230051712]=-30.7008,[230051713]=-26.9738,[230051714]=-24.9115,[230051715]=-25.7817,[230051716]=-30.2719,[230051717]=-6.06726,[230051762]=-8.85136,[230051763]=-51.1463,[230051764]=-145.648,[230051786]=-0.239983,[230051787]=-58.2186,[230054784]=31.3935,[230072881]=-5.84975,[230073603]=-13.8776,[230074036]=-3.51879,[230074370]=-39.9949,[230074752]=-26.7456,[230074754]=-49.6104,[230074800]=-13.4185,[230074802]=-0.389823,[230074804]=-30.4804,[230079048]=2.8635,[230100555]=-5.34884,[230101248]=-244.537,[230101249]=-327.437,[230101253]=-71.437,[230101296]=-32.409,[230101299]=-79.9403,[230101322]=-1050.26,[230101323]=-94.6578,[230101324]=-208.136,[230101633]=-39.5315,[230102400]=-254.337,[230102401]=-289.153,[230102402]=-472.126,[230102403]=-290.554,[230102404]=-278.24,[230102405]=-259.476,[230102448]=-134.949,[230102449]=-122.695,[230102450]=-18.9036,[230102451]=-160.646,[230102452]=-175.4,[230102453]=-110.776,[230102474]=-367.17,[230102475]=-399.895,[230102476]=-542.317,[230105856]=3.90935,[230105857]=-7.42704,[230105904]=-4.52512,[230105907]=-36.9039,[230105931]=-3.33243,[230105932]=-2.57878,[230106700]=-3.32285,[230107008]=-80.0721,[230107009]=-45.424,[230107010]=-7.38968,[230107012]=-25.1316,[230107013]=-14.1187,[230107057]=-9.18064,[230107059]=-68.6411,[230107082]=-97.5745,[230107083]=-1.01273,[230107084]=-80.3754,[230128896]=-45.405,[230130120]=-4.5992,[230133961]=1.94706,[230155776]=-196.909,[230155777]=3.49864,[230155778]=-54.1852,[230155779]=-55.0357,[230155824]=-145.612,[230155825]=-501.832,[230155826]=-223.779,[230155827]=-171.267,[230155828]=-171.073,[230155829]=-52.8462,[230155850]=-25.3662,[230155851]=-17.1732,[230156160]=-6.78512,[230156161]=-18.416,[230156162]=-98.1601,[230156163]=-70.4963,[230156164]=-52.7207,[230156208]=-248.499,[230156209]=-275.689,[230156210]=-169.047,[230156211]=-208.652,[230156212]=-162.719,[230156213]=-323.566,[230156235]=-6.77462,[230156592]=-182.167,[230156593]=-94.3186,[230156594]=-1207.8,[230156595]=-123.342,[230156597]=-225.503,[230156928]=-323.486,[230156929]=-408.442,[230156930]=-204.273,[230156931]=-251.352,[230156932]=-293.965,[230156933]=-466.288,[230156976]=-327.197,[230156977]=-441.48,[230156978]=-363.782,[230156979]=-395.043,[230156980]=-675.445,[230156981]=-336.967,[230157004]=-224.044,[230157312]=-360.548,[230157313]=-307.305,[230157314]=-266.301,[230157315]=-265.746,[230157316]=-382.16,[230157317]=-313.542,[230157336]=-13.2708,[230157360]=-477.736,[230157361]=-364.008,[230157362]=-675.052,[230157363]=-210.431,[230157364]=-469.969,[230157365]=-421.278,[230157386]=-1105.06,[230157387]=-519.024,[230157388]=-231.577,[230157696]=-89.524,[230157697]=-208.454,[230157698]=-28.9716,[230157700]=-55.695,[230157701]=-22.1406,[230157720]=-75.915,[230157744]=-172.543,[230157745]=-542.44,[230157746]=-346.42,[230157747]=-202.817,[230157748]=-314.231,[230157749]=-852.467,[230157770]=-6.44648,[230157771]=-117.494,[230157772]=-22.2203,[230160384]=-49.3324,[230160385]=0.406483,[230160389]=0.716745,[230160432]=-40.6933,[230160433]=-16.8421,[230160435]=-135.39,[230160436]=1.91139,[230160458]=-19.0446,[230160459]=-44.7962,[230160460]=-14.54,[230160768]=5.4184,[230160769]=-7.28083,[230160772]=-8.03113,[230160792]=4.27789,[230160816]=-19.2516,[230160817]=-29.6189,[230160819]=-88.8512,[230160821]=-19.6071,[230160843]=-7.92326,[230161203]=-41.8816,[230161536]=-10.9385,[230161537]=-41.4432,[230161538]=-92.5129,[230161584]=-47.723,[230161585]=-12.6057,[230161586]=3.14844,[230161587]=-87.4531,[230161589]=-5.07332,[230161920]=-22.9302,[230161921]=-58.3986,[230161922]=-45.1414,[230161923]=-57.7439,[230161924]=-91.9219,[230161925]=-59.4478,[230161944]=-0.130575,[230161968]=-72.5069,[230161969]=-101.983,[230161970]=-147.637,[230161971]=-55.5081,[230161972]=-108.549,[230161973]=-22.3566,[230161994]=-15.2614,[230161995]=-33.3791,[230161996]=-35.4082,[230162304]=-6.67251,[230162352]=-2.51293,[230162355]=-175.752,[230162378]=3.88125,[230165376]=23.8485,[230166531]=19.0085,[230183424]=-6.15454,[230183429]=-34.6307,[230183472]=-11.2413,[230183473]=-13.8838,[230183477]=-26.4423,[230184242]=-3.97218,[230184577]=-17.9879,[230184624]=-25.9369,[230184627]=-11.4264,[230184960]=-16.074,[230184961]=-18.5304,[230184964]=-13.3859,[230185008]=-180.254,[230185009]=-8.04278,[230185010]=-11.3324,[230185011]=-0.953708,[230185392]=-15.1605,[230185393]=-6.64066,[230185397]=-5.09142,[230188080]=-214.518,[230188416]=16.8291,[230188418]=13.6836,[230189644]=2.2032,[230266803]=-17.8713,[230266827]=-9.05105,[230267187]=-71.255,[230267210]=-138.043,[230267212]=-22.0927,[230267594]=-195.507,[230267595]=-43.2528,[230267952]=-826.46,[230267953]=-533.165,[230267955]=-126.686,[230267957]=-90.4547,[230267978]=-194.313,[230267980]=-386.926,[230268288]=-31.3985,[230268289]=-14.86,[230268336]=-417.51,[230268337]=-17.0174,[230268339]=-93.2124,[230268362]=-565.151,[230268363]=-271.137,[230268364]=-1020.41,[230271027]=-2.66413,[230271050]=-69.0092,[230271051]=-32.2148,[230271052]=2.08719,[230271408]=-3.89549,[230271409]=-11.0674,[230271410]=-124.494,[230271411]=-139.186,[230271795]=-8.77114,[230271797]=-10.9096,[230271819]=-20.1299,[230272179]=-106.681,[230272204]=-4.4958,[230272560]=-11.6232,[230272561]=-30.3555,[230272563]=-90.3965,[230272565]=-13.1744,[230272944]=-32.0668,[230272945]=-2.86076,[230272946]=-2.37637,[230272947]=-62.6994,[230272949]=-48.1081,[230272970]=-14.6139,[230272971]=-68.738,[230272972]=-24.1964,[230276019]=-52.6555,[230322436]=-5.53912,[230322506]=-324.099,[230322507]=-108.33,[230322508]=-96.5493,[230323584]=-119.153,[230323587]=-69.5205,[230323588]=-106.218,[230323589]=-12.8118,[230323632]=-79.2966,[230323633]=-23.0436,[230323635]=-187.88,[230323636]=-67.1478,[230323658]=-470.49,[230323659]=-315.742,[230323660]=-810.007,[230327088]=-8.28104,[230327093]=-5.04199,[230327115]=-10.7544,[230327116]=-5.06065,[230328240]=-19.8798,[230328241]=-71.3051,[230328266]=-195.247,[230328267]=-92.4571,[230328268]=-46.6857,[230376961]=-27.1917,[230377008]=-39.5216,[230377009]=-284.973,[230377011]=-652.497,[230377012]=-12.9127,[230377036]=-9.71424,[230377344]=-13.6749,[230377345]=-18.7729,[230377346]=-189.478,[230377394]=-122.809,[230377419]=-70.9792,[230377420]=-340.204,[230377728]=-62.8307,[230377729]=-20.0161,[230377731]=-129.029,[230377732]=-63.795,[230377733]=-4.76286,[230377779]=-99.1281,[230377802]=-462.681,[230377803]=-851.134,[230377804]=-179.737,[230378112]=-831.974,[230378113]=-244.262,[230378160]=-340.882,[230378161]=-359.943,[230378162]=-79.0148,[230378163]=-80.5863,[230378164]=-7.01468,[230378186]=-764.442,[230378188]=-76.2314,[230378496]=-241.829,[230378498]=-105.037,[230378499]=-37.7334,[230378500]=-85.1533,[230378501]=-47.932,[230378544]=-404.211,[230378545]=-386.898,[230378546]=-280.915,[230378547]=-362.546,[230378548]=-191.022,[230378549]=-241.877,[230378570]=-492.274,[230378571]=-628.408,[230378572]=-492.046,[230378880]=-425.462,[230378881]=-196.273,[230378882]=-283.753,[230378883]=-249.621,[230378884]=-168.809,[230378885]=-327.661,[230378928]=-444.67,[230378929]=-474.359,[230378930]=-519.503,[230378931]=-302.987,[230378932]=-324.734,[230378933]=-864.456,[230378954]=-709.77,[230378955]=-311.831,[230378956]=-315.252,[230381568]=-40.1883,[230381569]=-3.29794,[230381616]=-4.19525,[230381619]=-58.358,[230381642]=-43.5733,[230381643]=-11.8562,[230381952]=-2.96608,[230382000]=4.06486,[230382004]=-17.403,[230382026]=-15.1142,[230382336]=-111.828,[230382337]=-5.83115,[230382338]=-29.2822,[230382384]=-11.7449,[230382385]=-2.80434,[230382386]=-25.6074,[230382387]=-9.76195,[230382388]=-2.27762,[230382410]=-14.789,[230382411]=-77.3332,[230382412]=-42.0707,[230382720]=-76.5445,[230382721]=37.9217,[230382768]=-112.083,[230382769]=-58.4189,[230382770]=-45.587,[230382771]=-74.9791,[230382772]=-42.3531,[230382773]=-41.2148,[230382794]=-12.435,[230382795]=-42.6392,[230382796]=10.9907,[230383105]=-52.1469,[230383106]=-76.2506,[230383107]=-72.7863,[230383108]=17.2591,[230383152]=-42.5419,[230383153]=-10.6055,[230383154]=-11.2659,[230383155]=-78.7776,[230383179]=-135.103,[230383180]=-78.8887,[230383488]=-33.5098,[230383489]=-61.9238,[230383491]=-41.8867,[230383492]=-33.5525,[230383493]=-45.6738,[230383537]=-164.766,[230383538]=-146.202,[230383539]=-51.2184,[230383540]=-55.7372,[230383541]=-79.106,[230383562]=-137.315,[230383563]=-76.6017,[230383564]=-81.576,[230388096]=5.16153,[230405376]=-21.3349,[230405451]=-4.52391,[230406217]=-11.991,[230406528]=-54.6191,[230406529]=-36.1873,[230406580]=-4.44599,[230406600]=-41.6335,[230406604]=-14.7084,[230410440]=-0.215778,[230410800]=-46.4581,[230410801]=0.765137,[230411184]=-0.253129,[230411208]=21.7573,[230411210]=12.9932,[230433024]=-49.7363,[230433025]=-36.8668,[230433026]=-67.66,[230433027]=-38.0257,[230433029]=-15.3099,[230433073]=-397.804,[230433074]=-70.9634,[230433075]=-140.489,[230433098]=-1088.27,[230433099]=-577.741,[230433100]=-1046.45,[230434176]=-183.347,[230434177]=-321.308,[230434178]=-593.897,[230434179]=-231.354,[230434180]=-261.939,[230434181]=-324.752,[230434224]=-216.633,[230434225]=-752.218,[230434226]=-758.986,[230434227]=-714.241,[230434228]=-199.19,[230434229]=-232.055,[230434250]=-463.052,[230434251]=-393.275,[230434252]=-197.613,[230437633]=-47.8323,[230437680]=-5.72438,[230437683]=-11.875,[230437685]=-3.83879,[230437706]=-150.552,[230437707]=-45.5896,[230437708]=-90.9229,[230438091]=-21.9475,[230438451]=-15.8642,[230438784]=-25.296,[230438785]=-40.1547,[230438786]=-73.3113,[230438787]=-35.1209,[230438788]=-25.1467,[230438789]=-37.4053,[230438832]=-211.049,[230438833]=-104.03,[230438834]=-127.7,[230438835]=-83.4089,[230438836]=-10.5622,[230438858]=-132.807,[230438859]=-141.001,[230438860]=-50.6527,[230442240]=10.8839,[230443392]=11.302,[230460722]=1.65964,[230460744]=-26.4874,[230460745]=-22.0979,[230460747]=-17.8487,[230461824]=-90.0077,[230461828]=-27.5258,[230461829]=-23.8504,[230461872]=-6.82061,[230461896]=-89.4187,[230461897]=-50.3806,[230461898]=-58.3698,[230461899]=-21.8732,[230461900]=-9.13976,[230461901]=-16.6955,[230465352]=9.49016,[230466504]=-39.4195,[230487552]=-183.592,[230487600]=-371.095,[230487601]=-271.417,[230487602]=-421.159,[230487603]=-405.262,[230487604]=-391.681,[230487605]=-539.802,[230487936]=-63.6918,[230487984]=-554.394,[230487985]=-276.106,[230487986]=-136.747,[230487987]=-285.965,[230487988]=-155.689,[230488011]=-54.9672,[230488320]=-137.666,[230488321]=-51.1771,[230488368]=-115.957,[230488369]=-80.453,[230488370]=-139.115,[230488371]=-88.3344,[230488372]=-204.007,[230488373]=-436.317,[230488394]=-1076.36,[230488395]=-48.9517,[230488704]=-261.854,[230488705]=-302.825,[230488706]=-382.048,[230488707]=-702.422,[230488708]=-211.891,[230488709]=-400.052,[230488729]=-27.2799,[230488752]=-613.769,[230488753]=-709.6,[230488754]=-295.555,[230488755]=-436.998,[230488756]=-402.161,[230488757]=-245.107,[230488778]=-383.567,[230488779]=-414.613,[230488780]=-197.414,[230489088]=-398.641,[230489089]=-268.833,[230489090]=-345.364,[230489091]=-346.825,[230489092]=-182.034,[230489093]=-167.824,[230489112]=-25.0708,[230489136]=-802.709,[230489137]=-493.494,[230489138]=-349.123,[230489139]=-243.897,[230489140]=-628.984,[230489141]=-369.414,[230489162]=-495.719,[230489163]=-223.513,[230489164]=-184.172,[230489472]=-66.0988,[230489473]=-63.9684,[230489474]=-215.1,[230489475]=-58.3726,[230489476]=-105.537,[230489477]=-83.5175,[230489520]=-354.138,[230489521]=-653.358,[230489522]=-654.272,[230489523]=-239.444,[230489524]=-204.356,[230489525]=-322.541,[230489546]=-958.77,[230489547]=-28.7288,[230489548]=-57.5294,[230489907]=20.7084,[230492160]=2.21561,[230492161]=-34.6604,[230492163]=-2.52984,[230492164]=-1.53296,[230492184]=-5.90125,[230492208]=-77.3712,[230492210]=-157.592,[230492211]=-121.078,[230492212]=-156.605,[230492213]=-84.1783,[230492235]=-3.82147,[230492236]=-24.1498,[230492544]=-3.87195,[230492546]=-24.5728,[230492592]=-36.9727,[230492593]=-13.0478,[230492594]=-46.4831,[230492595]=-48.1925,[230492596]=-34.4941,[230492619]=-21.7694,[230492976]=-24.1596,[230492977]=-73.1387,[230492978]=-7.10422,[230492979]=-22.0977,[230492980]=-12.6482,[230492981]=-14.3696,[230493004]=-16.5681,[230493312]=-0.596103,[230493313]=-13.8248,[230493314]=-92.4985,[230493315]=-3.73132,[230493360]=-114.308,[230493361]=-125.932,[230493362]=-59.9338,[230493363]=-44.2407,[230493364]=-49.4257,[230493365]=-60.2784,[230493386]=-36.2801,[230493387]=-31.6263,[230493388]=-28.4467,[230493696]=-22.974,[230493697]=-33.2111,[230493698]=-33.9556,[230493699]=-23.9277,[230493700]=-35.8189,[230493744]=-58.2377,[230493745]=-101.013,[230493746]=-89.9192,[230493747]=-97.1981,[230493748]=-69.7771,[230493749]=-162.866,[230493770]=-35.6502,[230493771]=24.2502,[230493772]=-54.52,[230494080]=-11.6159,[230494081]=-2.97007,[230494128]=-73.9438,[230494129]=-70.4936,[230494130]=-123.182,[230494131]=-76.6489,[230494132]=-70.7128,[230494133]=-99.8738,[230494155]=-21.2043,[230494156]=-25.7151,[230496819]=-82.9307,[230497152]=9.0134,[230515248]=-13.1551,[230515249]=-2.72491,[230515584]=-23.9689,[230515585]=-17.1829,[230515586]=-18.0295,[230515636]=-13.7258,[230515969]=-15.3061,[230515970]=-15.688,[230516016]=-4.07865,[230516017]=-11.9674,[230516040]=-10.5106,[230516352]=-19.7796,[230516353]=-55.663,[230516400]=-704.028,[230516401]=-47.7038,[230516402]=-70.8894,[230516403]=-102.225,[230516404]=-59.5485,[230516405]=-155.888,[230516736]=-17.3652,[230516784]=-5.85476,[230516785]=-24.7987,[230516786]=-64.2605,[230517168]=-23.6383,[230517171]=-16.1119,[230517192]=-6.67032,[230519856]=12.9111,[230520963]=-1.11094,[230521008]=6.51241,[230521010]=9.98908,[230521394]=-1.98987,[230521395]=5.10829,[230521396]=0.6995,[230521776]=0.681099,[230521780]=0.568852,[230598195]=-33.0832,[230598197]=-46.8112,[230598219]=-25.4633,[230598220]=-58.7984,[230598576]=-248.692,[230598603]=-14.9816,[230598604]=-189.07,[230598961]=-10.6271,[230598963]=-60.9039,[230598987]=-603.858,[230599346]=-556.357,[230599347]=-341.612,[230599370]=-182.861,[230599371]=-274.153,[230599372]=-656.116,[230599728]=-40.235,[230599730]=-112.833,[230599731]=-115.235,[230599754]=-696.685,[230599755]=-23.7033,[230600066]=-217.536,[230600112]=-149.059,[230600113]=-404.608,[230600114]=-526.006,[230600115]=-465.76,[230600116]=-211.677,[230600117]=-174.176,[230600138]=-390.255,[230600139]=-236.07,[230600140]=-279.068,[230603184]=-63.7693,[230603185]=-22.352,[230603187]=-60.0764,[230603188]=-7.76305,[230603211]=0.932329,[230603568]=-6.72332,[230603571]=-26.613,[230604337]=-45.7217,[230604722]=-71.8973,[230604723]=-8.68471,[230604746]=-2.98794,[230604747]=-1.98936,[230653488]=-100.236,[230654208]=-35.4511,[230654260]=-552.951,[230654282]=-473.924,[230654283]=-766.858,[230654284]=-95.8324,[230655360]=-100.591,[230655361]=-87.8468,[230655362]=-71.554,[230655363]=-71.6978,[230655365]=-12.2808,[230655408]=-262.523,[230655409]=-521.478,[230655410]=-508.473,[230655411]=-369.858,[230655412]=-199.112,[230655413]=-139.936,[230655434]=-346.43,[230655435]=-216.289,[230655436]=-200.108,[230658816]=8.66241,[230658867]=-32.242,[230658890]=-95.7909,[230658891]=-46.1251,[230659968]=-21.9935,[230659969]=-12.81,[230659970]=2.8064,[230660043]=-3.09025,[230660044]=-6.62378,[230708737]=-69.0561,[230708784]=-606.654,[230708785]=-16.4991,[230708786]=-372.313,[230708787]=-171.353,[230708788]=-63.3328,[230708811]=-41.4859,[230708812]=-76.4734,[230709120]=-46.2414,[230709121]=-61.5378,[230709122]=-25.0645,[230709124]=-12.8438,[230709125]=-9.88748,[230709168]=-15.9633,[230709172]=-44.4884,[230709195]=-296.891,[230709504]=-53.4461,[230709506]=-164.334,[230709507]=-207.359,[230709528]=-38.9189,[230709552]=-3.86079,[230709555]=-117.359,[230709578]=-105.387,[230709579]=-138.558,[230709888]=-292.465,[230709892]=-125.865,[230709936]=-273.66,[230709937]=-214.716,[230709938]=-296.586,[230709939]=-227.521,[230709940]=-341.452,[230709941]=-1193.49,[230709962]=-960.235,[230709963]=-210.536,[230709964]=-321.124,[230710272]=-144.088,[230710273]=-166.151,[230710274]=-107.634,[230710275]=-214.664,[230710276]=-210.351,[230710320]=-602.735,[230710321]=-441.96,[230710322]=-821.263,[230710323]=-276.589,[230710324]=-521.277,[230710325]=-356.994,[230710346]=-308.741,[230710347]=-382.037,[230710348]=-529.047,[230710656]=-400.781,[230710657]=-495.422,[230710658]=-422.203,[230710659]=-242.68,[230710660]=-227.155,[230710661]=-196.743,[230710680]=-56.903,[230710683]=-74.4716,[230710704]=-334.913,[230710705]=-692.103,[230710706]=-813.876,[230710707]=-319.649,[230710708]=-343.124,[230710709]=-361.662,[230710730]=-255.42,[230710731]=-326.236,[230710732]=-290.851,[230713392]=-78.9643,[230713393]=-81.5532,[230713394]=-15.8716,[230713395]=-16.2815,[230713419]=-88.0235,[230713728]=0.723899,[230713731]=8.70567,[230713776]=-20.2146,[230713777]=-12.7892,[230713779]=-52.3918,[230713802]=-31.1434,[230713803]=-3.21312,[230713804]=-26.086,[230714112]=14.9848,[230714116]=0.343794,[230714160]=-13.6378,[230714188]=-11.041,[230714496]=-2.36213,[230714544]=-37.4518,[230714545]=-5.67278,[230714547]=-49.6271,[230714570]=-120.739,[230714572]=-19.4358,[230714880]=-43.461,[230714881]=-5.84872,[230714882]=-20.2612,[230714883]=-6.62798,[230714884]=-3.30852,[230714929]=-28.9556,[230714930]=-4.4569,[230714931]=-34.259,[230714954]=-89.0362,[230714955]=-96.7831,[230714956]=-47.1849,[230715264]=-18.0606,[230715265]=-17.2233,[230715266]=-10.8721,[230715267]=-31.5807,[230715268]=-29.2474,[230715269]=-32.1353,[230715288]=-1.87203,[230715315]=-44.5896,[230715316]=-4.28851,[230715339]=-67.6212,[230715340]=-22.2573,[230718336]=28.4798,[230719488]=11.6518,[230737201]=-6.19598,[230737225]=-8.09403,[230737584]=-11.4492,[230737968]=-62.2525,[230737992]=-27.1416,[230738304]=-2.76875,[230738332]=-37.7675,[230738352]=-20.9283,[230738355]=-7.42551,[230738376]=-24.2192,[230738377]=-62.2059,[230738379]=-98.5127,[230738380]=-18.9916,[230738381]=-10.7956,[230764107]=-8.38756,[230764800]=-98.0271,[230764801]=-69.4458,[230764802]=-61.0108,[230764848]=-13.9245,[230764851]=-39.601,[230764874]=-163.564,[230764875]=-668.233,[230764876]=-724.725,[230765184]=-165.451,[230765235]=-8.21704,[230765643]=-62.5776,[230765952]=-392.295,[230765953]=-163.488,[230765954]=-290.223,[230765955]=-181.247,[230765956]=-245.99,[230765957]=-169.072,[230765976]=-67.2104,[230765977]=-23.8027,[230765978]=-20.5088,[230766000]=-516.171,[230766001]=-437.905,[230766002]=-364.503,[230766003]=-517.627,[230766004]=-331.529,[230766005]=-364.033,[230766026]=-342.38,[230766027]=-202.054,[230766028]=-519.939,[230769408]=-14.2185,[230769409]=-0.682282,[230769459]=-17.1445,[230769482]=-4.57762,[230769484]=2.56317,[230770560]=-34.9327,[230770561]=-53.2042,[230770562]=-67.2987,[230770563]=-59.0917,[230770564]=-17.9483,[230770565]=-70.6791,[230770608]=-12.049,[230770611]=-59.4603,[230770634]=-63.0278,[230770635]=-29.4116,[230770636]=-113.718,[230792448]=-4.8405,[230792521]=-17.8541,[230792522]=-3.41043,[230793600]=-54.2337,[230793602]=-15.0062,[230793648]=-7.43465,[230793650]=-10.7282,[230793672]=-63.3518,[230793673]=-13.4462,[230793674]=-51.3661,[230793675]=-85.8817,[230793676]=-48.7213,[230793677]=-36.7492,[230819328]=-317.056,[230819329]=-52.6056,[230819331]=-93.0095,[230819332]=-48.5033,[230819376]=-635.359,[230819377]=-423.818,[230819379]=-639.475,[230819380]=-715.639,[230819381]=-804.137,[230819402]=-529.307,[230819403]=-78.6273,[230819404]=-120.294,[230819712]=-68.7676,[230819713]=-9.80542,[230819715]=-17.7589,[230819760]=-157.178,[230819762]=-311.169,[230819763]=-487.34,[230819764]=-152.281,[230819765]=-269.052,[230820144]=-136.315,[230820145]=-139.242,[230820146]=-404.281,[230820147]=-138.01,[230820148]=-138.403,[230820149]=-104.158,[230820170]=-556.54,[230820171]=-451.507,[230820480]=-113.828,[230820481]=-303.218,[230820482]=-778.322,[230820483]=-540.822,[230820484]=-168.557,[230820485]=-921.811,[230820528]=-457.587,[230820529]=-549.346,[230820530]=-470.641,[230820531]=-325.907,[230820532]=-440.851,[230820533]=-295.686,[230820554]=-236.421,[230820555]=-209.37,[230820556]=-421.77,[230820864]=-211.297,[230820865]=-277.164,[230820866]=-386.826,[230820867]=-393.335,[230820868]=-223.963,[230820869]=-300.786,[230820912]=-506.981,[230820913]=-452.994,[230820914]=-644.774,[230820915]=-759.358,[230820916]=-656.983,[230820917]=-248.169,[230820938]=-348.051,[230820939]=-305.649,[230820940]=-329.299,[230821248]=-162.088,[230821249]=-154.13,[230821250]=-197.306,[230821251]=-56.0467,[230821252]=-91.9308,[230821253]=-159.67,[230821273]=-30.8604,[230821275]=-40.5473,[230821296]=-211.837,[230821297]=-197.377,[230821298]=-378.908,[230821299]=-167.88,[230821300]=-564.442,[230821301]=-257.774,[230821322]=-403.964,[230821323]=-300.602,[230821324]=-204.672,[230823936]=0.531268,[230823987]=-140.852,[230824011]=-193.181,[230824320]=-9.51505,[230824321]=3.09817,[230824322]=-4.83838,[230824323]=0.387712,[230824368]=-48.4667,[230824370]=-14.2405,[230824371]=-84.3345,[230824395]=-55.5688,[230824753]=-48.8396,[230824754]=1.54204,[230824755]=-61.5574,[230824779]=-34.5753,[230825088]=-3.50389,[230825089]=-6.17374,[230825090]=-53.8086,[230825092]=-1.41336,[230825093]=-1.10288,[230825136]=-67.806,[230825137]=-219.733,[230825138]=-335.838,[230825139]=-136.52,[230825140]=-219.187,[230825472]=-36.0742,[230825473]=-40.2764,[230825474]=-50.9846,[230825475]=-38.1285,[230825476]=-48.1913,[230825477]=-62.7786,[230825520]=-58.5215,[230825521]=-56.7431,[230825523]=-107.37,[230825525]=-199.966,[230825546]=-14.9646,[230825547]=-108.908,[230825856]=-32.2622,[230825857]=-6.8882,[230825858]=-2.84105,[230825859]=-17.127,[230825860]=-18.2632,[230825880]=-7.04671,[230825904]=-5.49262,[230825905]=-0.523921,[230825907]=-10.4129,[230825908]=-28.9086,[230825909]=1.07469,[230825931]=-11.3965,[230846976]=-7.27867,[230847024]=-3.83108,[230847026]=-7.63846,[230847029]=-4.66516,[230847409]=-2.22982,[230847410]=-16.6434,[230847411]=-2.85031,[230847412]=-4.38843,[230847792]=-1.39984,[230847796]=-1.75824,[230847816]=-2.61311,[230848128]=-330.021,[230848176]=-435.881,[230848178]=-38.8434,[230848179]=-317.258,[230848180]=-46.6304,[230848181]=-106.73,[230848201]=-22.5482,[230848202]=-11.8991,[230848205]=-17.2002,[230848512]=-41.3406,[230848514]=-32.9133,[230848536]=-34.1976,[230848560]=-6.95126,[230848561]=-32.5292,[230848565]=-16.5126,[230848587]=-9.08782,[230848945]=-32.3648,[230848946]=-2.49938,[230848947]=-11.5856,[230851632]=-192.843,[230852016]=7.04309,[230852044]=5.50567,[230852400]=3.32525,[230852427]=4.28852,[230853168]=-50.0752};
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
