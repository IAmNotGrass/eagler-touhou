local practice_code=0;
local practice_stage=3,practice_slot=1,practice_native=true;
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
local wait_for=1476;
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
local AE_TARGET=3;
local AE_PRACTICE=false;
local AE_LAST_STAGE=7;
local AE_WIN="kanako_stage3_win";
local AE_NEXT="kanako_stage4";
local AE_ENDING="ending/kanako";
local AE_SEED=2063406;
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
local AE_CHECKPOINT={["stage"]=2.0,["phase"]=2.0,["ehp"]=1.0,["emax"]=1.0,["hp"]=90.0,["shield"]=4.0,["water"]=240.0,["water_max"]=1000.0,["stock"]=0.0,["energy"]=0.0,["enabled"]=0.0,["event"]="kanako_stage2_win",["continues"]=0.0,["px"]=1365.0,["py"]=287.0,["ex"]=1115.85,["ey"]=287.25,["com"]=1.0,["attack"]=0.0,["frame"]=16260};
local AE_EVALUATION=false;
local AE_Q={[95561088]=2.15779,[95561139]=-4.29097,[95561141]=7.46953,[95562240]=-0.724133,[95671296]=100.579,[95671346]=3.91619,[95671347]=0.747872,[95671349]=9.64086,[95671371]=-8.23639,[95671680]=35.6065,[95671682]=5.15909,[95671683]=10.0296,[95671684]=8.1759,[95671685]=-9.55477,[95671704]=12.6722,[95671728]=7.02532,[95671731]=15.2644,[95671756]=15.3795,[95672064]=81.8886,[95672066]=2.89647,[95672069]=11.9592,[95672088]=-10.9382,[95672139]=2.39844,[95672832]=34.7577,[95672835]=3.85355,[95672836]=1.16913,[95672883]=4.14877,[95672907]=6.75,[95673216]=13.0455,[95673264]=3.67625,[95698944]=24.9899,[95699712]=26.7285,[95699716]=2.91545,[95699717]=6.427,[95727411]=4.75153,[95727435]=13.8463,[95754625]=5.09368,[95781888]=91.4826,[95781889]=6.97773,[95781891]=46.1571,[95781893]=31.7563,[95781939]=23.984,[95781963]=11.4967,[95782272]=80.4276,[95782274]=2.74024,[95782275]=4.89992,[95782276]=4.49633,[95782277]=23.8823,[95782323]=2.72979,[95782656]=59.6557,[95782658]=5.27699,[95782660]=1.82706,[95782705]=-2.2546,[95782731]=16.5407,[95783040]=1.82849,[95783424]=32.6719,[95783426]=5.3731,[95783427]=-6.03656,[95783428]=10.2635,[95783808]=27.5932,[95783811]=1.64134,[95809536]=46.7571,[95809537]=10.4551,[95810304]=18.2472,[95811072]=9.73265,[95811075]=8.8503,[95892485]=13.8832,[95892864]=14.9755,[95892913]=9.22806,[95892915]=31.0098,[95948593]=1.01903,[96003072]=19.3662,[96003123]=-49.04,[96003147]=9.14161,[96003456]=18.9768,[96003457]=17.5032,[96003461]=-1.3412,[96003504]=2.30935,[96003506]=13.5914,[96003507]=-2.39386,[96003530]=8.11153,[96003531]=21.2527,[96003532]=3.26046,[96003840]=50.0633,[96003845]=3.31071,[96003864]=19.9836,[96003891]=4.96698,[96004224]=7.63923,[96004608]=24.7416,[96004609]=17.9931,[96004610]=23.5814,[96004637]=0.207421,[96004659]=4.09644,[96004992]=9.66726,[96031104]=-5.17691,[96031109]=-1.85276,[96032256]=5.42534,[96032257]=7.1406,[96032258]=4.2199,[96058827]=3.76403,[96059185]=1.86196,[96059928]=1.57042,[96060288]=5.13763,[96086808]=18.0057,[96113664]=25.1678,[96113665]=10.1914,[96113666]=19.6748,[96113667]=14.7359,[96113668]=19.0136,[96113669]=6.51876,[96113715]=8.9264,[96113717]=13.6446,[96114048]=86.8297,[96114050]=9.31497,[96114051]=2.39848,[96114052]=-5.88302,[96114053]=7.13303,[96114099]=10.6096,[96114123]=6.52099,[96114432]=76.1504,[96114433]=2.99439,[96114461]=-1.72091,[96114480]=11.988,[96114483]=13.0437,[96114816]=6.91693,[96114819]=7.56107,[96115200]=32.1292,[96115201]=5.32027,[96115205]=0.184569,[96115251]=4.48253,[96115584]=6.76351,[96115589]=1.04886,[96141696]=24.7911,[96142464]=6.04362,[96224641]=15.5098,[96225796]=0.828372,[96335232]=30.3983,[96335233]=6.10062,[96335283]=7.34176,[96335620]=3.8818,[96336000]=4.31795,[96336384]=21.3602,[96336386]=-2.13475,[96362880]=12.937,[96362881]=13.7939,[96362883]=3.86045,[96362885]=8.90906,[96364416]=1.74924,[96390912]=8.19444,[96390915]=14.163,[96392069]=18.2808,[96392112]=-0.92612,[96419712]=2.77875,[96445440]=16.2309,[96445491]=2.44264,[96445515]=-13.2527,[96445824]=57.2076,[96445826]=5.87198,[96445827]=25.4743,[96445828]=10.0293,[96445829]=17.8345,[96445875]=17.8603,[96446208]=2.9332,[96446260]=3.23736,[96446592]=23.6925,[96446596]=5.35078,[96446616]=-10.3454,[96446976]=3.95996,[96446977]=1.11644,[96447365]=23.9577,[96473088]=16.1403,[96473474]=1.74957,[96473856]=19.61,[96473861]=23.5706,[96474240]=12.5817,[96474624]=10.462,[96474626]=-1.29853,[96556851]=8.63771,[96667008]=46.9958,[96667009]=7.25691,[96667057]=10.6943,[96667059]=-20.4038,[96667061]=6.2287,[96667466]=4.52544,[96668544]=4.89543,[96694272]=18.206,[96694656]=-4.94993,[96694658]=31.5507,[96695040]=2.16229,[96695808]=4.13834,[96696195]=14.3995,[96722688]=26.0055,[96722689]=-4.51036,[96722690]=9.76123,[96722692]=2.35265,[96722693]=-5.03117,[96777216]=5.72301,[96777220]=-10.6943,[96777267]=5.18407,[96777600]=35.6643,[96777651]=11.9176,[96777984]=2.87258,[96778368]=24.9473,[96778752]=36.5023,[96778755]=19.0371,[96778757]=7.60913,[96779136]=18.8799,[96779137]=13.8002,[96805248]=16.6714,[96805296]=4.88901,[96806064]=-10.4173,[96806091]=10.975,[96998400]=19.2337,[96998404]=8.79935,[96998784]=7.19249,[96998788]=3.56185,[97026432]=3.05885,[97026843]=10.5121,[97108992]=2.74087,[97109067]=1.83576,[97358208]=-3.6773,[97358209]=-0.863656,[97440773]=6.56947,[97441152]=-0.533699,[97468416]=7.00305,[97468488]=5.32165,[97468800]=-0.672315,[97469568]=-3.57957,[97546752]=14.5772,[97547136]=24.0979,[97548292]=5.81657,[97551744]=29.4239,[97560576]=8.43671,[97560626]=-9.24226,[97560960]=4.03387,[97561348]=6.35737,[97565184]=4.26747,[97565188]=4.01087,[97565235]=-10.6448,[97565568]=17.6791,[97565618]=-12.0836,[97566720]=-0.411917,[97566722]=-0.727641,[97566725]=-0.659636,[97566771]=-17.1925,[97588608]=5.01109,[97588656]=6.59695,[97593216]=22.3369,[97594368]=8.92478,[97617843]=2.77947,[97657344]=44.3377,[97657346]=4.85663,[97657348]=23.3854,[97657395]=5.19191,[97657396]=3.93737,[97657728]=45.9823,[97657733]=5.41436,[97658112]=16.6607,[97658115]=6.3881,[97658880]=7.4072,[97658881]=20.7062,[97658883]=9.52713,[97659264]=20.323,[97661952]=17.794,[97662336]=50.5701,[97662341]=5.67203,[97662720]=5.62589,[97663104]=17.1757,[97663872]=14.9839,[97666996]=7.85037,[97671168]=-4.83765,[97671552]=16.5934,[97671603]=5.31983,[97671627]=3.83158,[97672320]=13.365,[97675776]=22.256,[97675781]=-3.94485,[97675800]=3.8305,[97675825]=2.69113,[97675827]=7.86709,[97675851]=1.53746,[97676160]=22.2749,[97676162]=2.64517,[97676163]=14.0821,[97676187]=4.30423,[97676209]=2.02204,[97676211]=-11.354,[97676235]=10.5114,[97676236]=2.29487,[97676544]=8.24146,[97676619]=2.14419,[97676928]=8.03136,[97676930]=-4.04883,[97676933]=8.18795,[97677312]=3.17737,[97677313]=1.99616,[97677314]=-1.6886,[97677336]=-3.25043,[97677363]=3.08291,[97677386]=-11.1608,[97677387]=-6.5553,[97677696]=17.2798,[97694616]=10.3116,[97699200]=17.2182,[97700736]=3.97176,[97703448]=11.0654,[97703808]=23.74,[97703811]=4.54377,[97703832]=6.24084,[97703836]=8.20557,[97703856]=5.81377,[97703883]=7.64682,[97704192]=3.35752,[97704960]=15.6538,[97727232]=3.15448,[97731840]=4.98078,[97731864]=2.78446,[97731891]=4.4395,[97732992]=-0.635211,[97756080]=5.54269,[97759488]=14.5185,[97760640]=11.5985,[97764096]=33.5885,[97767936]=7.3739,[97767937]=0.0991649,[97767939]=7.242,[97768320]=70.7435,[97768324]=4.73252,[97769088]=11.3368,[97769089]=5.26148,[97769091]=3.78384,[97769472]=32.9686,[97769476]=2.60395,[97769856]=21.3844,[97769858]=14.6068,[97769861]=9.7119,[97772544]=27.28,[97772545]=13.9747,[97772548]=5.54148,[97772549]=13.5691,[97772928]=114.378,[97773312]=16.7771,[97773314]=7.00442,[97773315]=21.8665,[97773316]=28.6494,[97773701]=8.08537,[97774080]=14.1967,[97774466]=4.43472,[97781760]=18.1934,[97781764]=-0.168626,[97782144]=26.0175,[97782149]=5.83341,[97782220]=4.608,[97782581]=5.60731,[97782912]=4.54938,[97782987]=3.44612,[97783296]=-0.952702,[97783301]=4.76135,[97786368]=30.763,[97786369]=4.59041,[97786392]=-8.86237,[97786419]=3.17296,[97786443]=-4.87906,[97786444]=3.37175,[97786752]=57.1439,[97786754]=12.2618,[97786756]=17.4614,[97786776]=9.14484,[97786780]=-0.59443,[97786803]=14.5458,[97786827]=3.49863,[97787136]=12.6151,[97787187]=3.06458,[97787520]=14.0271,[97787522]=7.86975,[97787523]=1.53688,[97787571]=1.97615,[97787595]=2.66399,[97787904]=40.3717,[97787906]=9.29438,[97787907]=1.24026,[97787979]=-0.791712,[97788288]=13.1754,[97805568]=13.5321,[97809413]=4.36106,[97809792]=8.67227,[97809795]=1.51909,[97809840]=7.00333,[97810944]=4.76477,[97810945]=9.91741,[97810968]=8.7176,[97811328]=11.7507,[97814016]=13.0326,[97814018]=12.989,[97814040]=3.88052,[97814065]=9.89638,[97814400]=23.427,[97814448]=22.4475,[97814784]=4.43239,[97815168]=1.29037,[97815173]=1.91473,[97815216]=2.22989,[97815552]=3.5096,[97815628]=2.36464,[97880064]=7.08152,[97883524]=-0.131199,[97884673]=8.21336,[97892789]=-23.2806,[97893893]=-16.7171,[97894323]=-12.1432,[97896960]=6.32201,[97897344]=12.9376,[97897347]=2.3283,[97897348]=-6.95465,[97897349]=3.06314,[97897395]=-6.67126,[97897728]=2.56039,[97897752]=11.7962,[97897776]=-11.8502,[97897779]=8.67671,[97898496]=-0.523954,[97898497]=0.822607,[97898545]=-5.07043,[97898547]=-7.53207,[97898931]=-4.90069,[97920384]=6.34619,[97920408]=3.58859,[97924608]=5.23605,[97924992]=3.46332,[97924993]=2.9434,[97924996]=4.2605,[97925016]=2.96058,[97925040]=8.54159,[97925042]=-1.81997,[97925045]=1.37494,[97925377]=0.650279,[97925379]=0.890129,[97926552]=6.78698,[97980289]=5.123,[97989504]=32.2804,[97989509]=18.9865,[97990272]=5.23366,[97990273]=7.34863,[97990277]=6.64961,[97990321]=6.88317,[97990347]=8.60454,[97990656]=34.784,[97990659]=4.14057,[97991044]=10.5415,[97991064]=9.58657,[97993728]=11.2025,[97994112]=73.0251,[97994113]=5.91155,[97994115]=-1.1308,[97994117]=7.91785,[97994496]=45.4328,[97994904]=20.0024,[97995264]=30.4153,[97995265]=31.6243,[97995266]=7.73004,[97995288]=12.1206,[97995315]=10.7897,[97995648]=15.9045,[98002968]=7.71661,[98002995]=1.6605,[98003330]=-0.702737,[98003379]=-2.96227,[98003715]=2.21219,[98004096]=4.32268,[98004099]=-9.14052,[98004148]=2.09347,[98004480]=10.5992,[98004530]=3.71783,[98004555]=-0.554729,[98007552]=9.13935,[98007556]=1.0232,[98007603]=-4.64379,[98007627]=-13.9716,[98007936]=24.1363,[98007937]=-5.19806,[98007938]=-2.74693,[98007960]=6.04048,[98007984]=3.33228,[98007987]=12.4018,[98007988]=0.843617,[98008011]=26.8613,[98008320]=9.957,[98008371]=6.79451,[98008704]=11.3161,[98008755]=11.3189,[98008780]=7.87148,[98009088]=7.15396,[98009089]=1.78037,[98009092]=2.82385,[98009093]=6.66707,[98009112]=-1.81257,[98009113]=1.90727,[98009139]=-0.337123,[98009163]=1.33436,[98009472]=2.44288,[98009521]=5.14337,[98030976]=16.295,[98031000]=13.2425,[98031744]=5.82281,[98032128]=-5.86695,[98032180]=-0.934825,[98035584]=30.4291,[98035588]=3.27354,[98035608]=4.54962,[98035632]=16.4057,[98035656]=6.38267,[98035659]=7.42928,[98036736]=15.2503,[98036786]=10.026,[98045952]=11.1472,[98049820]=4.86587,[98063616]=8.24454,[98063640]=7.98028,[98063667]=2.40218,[98064769]=0.59843,[98064843]=-0.575211,[98090496]=3.0453,[98091267]=1.99245,[98100096]=74.5865,[98100098]=6.65218,[98100100]=21.6372,[98100120]=15.5834,[98100864]=26.6044,[98100867]=-1.29631,[98101248]=11.3836,[98101249]=-6.09474,[98101250]=6.54223,[98101251]=0.363605,[98101632]=22.7306,[98101634]=14.5623,[98101636]=6.65721,[98104320]=11.5084,[98104323]=3.86934,[98104704]=92.5865,[98104705]=23.0502,[98104706]=9.63396,[98104708]=26.5161,[98104709]=25.0781,[98104755]=28.8698,[98104756]=11.7113,[98105088]=12.0162,[98105090]=-0.261593,[98105093]=3.36547,[98105472]=25.548,[98105856]=94.464,[98105857]=8.53359,[98105860]=8.97561,[98106240]=42.6058,[98113536]=12.5281,[98113540]=2.02054,[98113587]=-0.610172,[98113920]=18.4136,[98113995]=14.9739,[98114304]=6.04189,[98114688]=1.17649,[98114689]=4.50675,[98114693]=3.9095,[98115072]=-4.70163,[98115074]=2.2671,[98118144]=18.846,[98118145]=2.27925,[98118146]=4.89223,[98118148]=5.27424,[98118168]=0.31752,[98118169]=-8.07799,[98118195]=11.8886,[98118196]=1.98016,[98118220]=-5.70967,[98118528]=43.5745,[98118529]=10.171,[98118530]=5.77467,[98118531]=-1.28521,[98118552]=6.28199,[98118576]=2.55925,[98118579]=2.09088,[98118581]=-2.80581,[98118603]=9.12376,[98118912]=15.5915,[98118963]=1.74252,[98119296]=15.2807,[98119344]=11.1042,[98119347]=-0.61246,[98119371]=8.60262,[98119680]=-13.6554,[98119683]=-3.80171,[98119704]=4.51368,[98119728]=2.98125,[98119731]=6.80655,[98120115]=8.72444,[98141184]=5.52022,[98141568]=6.49708,[98141952]=6.14721,[98142336]=6.50734,[98142338]=-1.32718,[98142720]=6.4024,[98143108]=3.26297,[98143132]=6.84295,[98146176]=26.5463,[98146179]=14.6992,[98146224]=13.9573,[98146560]=5.42335,[98146968]=10.6502,[98147328]=24.5783,[98224515]=1.2298,[98228736]=4.19273,[98228785]=9.47264,[98229125]=12.4392,[98229169]=2.35071,[98229171]=11.1781,[98229555]=5.84679,[98230323]=1.67399,[98256816]=5.52776,[98321280]=6.51821,[98321283]=10.4938,[98321284]=13.7705,[98322050]=1.92839,[98322432]=16.938,[98322437]=22.2007,[98322816]=0.98873,[98325508]=5.43908,[98325888]=7.15469,[98327041]=3.96547,[98335104]=6.26099,[98335155]=11.7816,[98335488]=4.75383,[98339328]=1.03436,[98339712]=19.6477,[98339715]=2.55413,[98340096]=16.4857,[98340864]=-1.25786,[98362368]=8.26599,[98366976]=6.20728,[98367024]=4.71333,[98367360]=27.371,[98367363]=4.41296,[98367745]=4.76667,[98368512]=12.0681,[98378112]=0.78662,[98381568]=14.4357,[98382725]=5.06415,[98395392]=4.53363,[98395397]=0.741195,[98396544]=-0.338318,[98396549]=-0.524185,[98418432]=4.16695,[98431872]=22.3817,[98432640]=12.9893,[98432645]=9.89718,[98433408]=2.89578,[98433411]=1.06661,[98436098]=24.2824,[98436480]=22.8984,[98437632]=5.22888,[98438016]=6.66988,[98445312]=-4.08411,[98445696]=5.12032,[98445720]=11.4023,[98449920]=6.06175,[98449921]=3.67201,[98449924]=3.0936,[98449995]=3.08147,[98450304]=16.4907,[98450305]=8.50197,[98450306]=13.6517,[98450328]=4.60179,[98451456]=22.6762,[98472960]=5.24417,[98473344]=7.22572,[98473728]=3.32492,[98473733]=5.4919,[98474112]=3.30278,[98474116]=2.49412,[98477568]=-6.32813,[98477592]=6.64283,[98477616]=1.87365,[98477976]=3.25381,[98478336]=2.45548,[98478720]=9.667,[98479104]=3.21117,[98479109]=2.65162,[98479177]=2.42369,[98542464]=18.5708,[98543232]=7.24541,[98547076]=4.94662,[98548224]=11.569,[98560563]=2.29696,[98560896]=2.02873,[98560947]=0.470315,[98560971]=0.309071,[98585474]=4.44684,[98588160]=3.97121,[98588184]=-0.932088,[98588189]=-15.3536,[98588544]=3.51098,[98588568]=1.69903,[98588592]=3.91614,[98616576]=8.14543,[98616580]=1.96848,[98639616]=2.22255,[98653056]=36.765,[98653061]=14.5102,[98653440]=3.75623,[98653824]=6.67657,[98657280]=-1.49233,[98657282]=3.18958,[98657285]=1.36481,[98657664]=6.78291,[98658048]=3.97239,[98658052]=6.49468,[98658816]=23.1084,[98658817]=6.27954,[98666571]=1.66854,[98666880]=1.62643,[98668416]=-14.8408,[98671104]=2.36669,[98671107]=-11.5493,[98671128]=-13.3574,[98671488]=4.87368,[98671489]=0.148872,[98671493]=8.3306,[98671872]=4.51763,[98671948]=-3.51065,[98672257]=4.13419,[98672640]=0.465802,[98673024]=-3.61172,[98673075]=4.24037,[98694528]=18.5318,[98694530]=2.85686,[98695680]=6.00606,[98698752]=6.45426,[98698824]=3.00474,[98699136]=18.3713,[98699137]=2.53409,[98699140]=1.26524,[98699164]=1.49262,[98699520]=2.22968,[98700288]=13.9183,[98713344]=7.44595,[98727170]=-1.08785,[98727219]=7.05341,[98763648]=6.70589,[98764032]=4.9579,[98764417]=9.46707,[98764418]=3.76969,[98764421]=12.428,[98764800]=1.87667,[98767872]=14.6057,[98767875]=1.76392,[98768256]=31.8802,[98768640]=34.5279,[98768645]=9.38226,[98769024]=3.59904,[98769408]=11.0116,[98777088]=2.68261,[98777472]=10.0092,[98777523]=1.62728,[98777525]=4.32338,[98778240]=-9.92969,[98778264]=-13.195,[98778291]=-2.48413,[98778292]=-1.89313,[98781696]=31.7925,[98781720]=1.37816,[98781747]=-7.60703,[98781748]=-6.14495,[98781771]=-7.64219,[98781772]=0.666828,[98782080]=5.8341,[98782081]=-2.49548,[98782082]=3.88027,[98782084]=6.33738,[98782085]=3.00372,[98782131]=-1.09278,[98782155]=17.4391,[98782464]=5.61158,[98782848]=-5.02783,[98782923]=3.21016,[98783232]=7.32121,[98783233]=-1.18687,[98783235]=7.79378,[98783307]=1.44073,[98804736]=7.26478,[98805120]=4.93204,[98805192]=3.73683,[98805936]=1.90986,[98806272]=4.86259,[98809344]=5.18786,[98809349]=2.26628,[98809728]=3.47744,[98810112]=14.1282,[98810113]=10.6335,[98810115]=0.800966,[98810568]=4.8849,[98810880]=7.29947,[98920320]=3.38446,[99002880]=3.81196,[99003264]=1.25915,[99003269]=3.27483,[99004416]=-0.973045,[99025923]=2.54103,[99113472]=7.53448,[99113523]=1.79088,[99141120]=-6.25702,[99141124]=1.84578,[99219456]=0.892831,[99219891]=1.62053,[99220299]=2.16095,[99224499]=0.443449,[99224832]=0.619504,[99225220]=2.55991,[99247104]=1.20789,[99252096]=-10.8242,[99252144]=-14.3872,[99322752]=4.94851,[99336267]=4.28794,[99336605]=3.3909,[99445248]=-8.15083,[99446404]=1.92532,[99472896]=2.61754,[99537792]=29.7383,[99542400]=11.0847,[99547012]=-0.903552,[99548160]=5.28787,[99551616]=21.8146,[99551619]=3.03711,[99551667]=-6.51265,[99552000]=4.39985,[99552003]=4.17616,[99552384]=4.68465,[99552768]=-19.5565,[99552769]=-5.81551,[99552772]=3.15811,[99552773]=0.960378,[99552816]=-6.30022,[99553152]=-2.89565,[99553156]=0.671474,[99555840]=3.9437,[99555841]=2.59167,[99555845]=1.05901,[99556224]=-18.1436,[99556275]=-2.30689,[99556608]=1.02822,[99556659]=-9.85274,[99557379]=-0.0291691,[99575808]=6.03738,[99575812]=1.03963,[99580034]=0.68491,[99580420]=1.31586,[99580804]=3.67968,[99593472]=5.71137,[99607296]=7.71541,[99611904]=3.71902,[99611906]=2.96055,[99643851]=-2.65286,[99648000]=4.42574,[99648005]=11.2029,[99648384]=59.6924,[99648387]=2.49541,[99648389]=4.75441,[99648435]=3.36203,[99648459]=21.9322,[99649152]=3.81148,[99649153]=5.03064,[99649536]=5.32009,[99649537]=4.9049,[99649538]=-0.516272,[99652608]=1.60616,[99652992]=14.5466,[99657600]=-204.759,[99658752]=22.18,[99658828]=8.48072,[99661824]=0.171769,[99661848]=-2.75102,[99661875]=5.89637,[99662208]=18.1972,[99662209]=5.75061,[99662210]=9.78558,[99662232]=5.8487,[99662258]=-3.80082,[99662259]=15.3378,[99662283]=5.73374,[99662592]=35.0099,[99662616]=2.07266,[99662667]=0.916963,[99662976]=2.43089,[99662978]=1.07176,[99662980]=17.0098,[99663360]=16.1939,[99663362]=7.53944,[99663363]=1.64075,[99663364]=1.12074,[99663384]=-15.7628,[99663408]=-1.34432,[99663411]=-10.808,[99663435]=6.49299,[99663436]=1.9622,[99663744]=3.43866,[99663795]=-6.52887,[99666432]=7.06098,[99666483]=-6.24712,[99666507]=3.18377,[99666816]=5.67025,[99666840]=0.0386002,[99666867]=2.39789,[99667968]=-2.51097,[99667992]=-0.803507,[99668019]=-3.00336,[99668021]=-5.78304,[99685248]=4.28281,[99689856]=14.5431,[99689857]=8.24176,[99690625]=2.36689,[99691008]=4.72471,[99691009]=4.12984,[99691058]=4.85543,[99695616]=11.0716,[99705216]=7.00055,[99717888]=0.715426,[99717889]=4.93737,[99717963]=0.199554,[99722496]=0.583415,[99722498]=-0.431052,[99722547]=2.24263,[99723699]=-1.74201,[99740928]=1.3986,[99754370]=3.03404,[99754373]=2.46268,[99755520]=-4.32449,[99755522]=2.95031,[99758592]=56.3047,[99758597]=13.1781,[99758976]=81.0018,[99758980]=14.7691,[99759360]=35.1232,[99759744]=66.591,[99759746]=15.6424,[99759749]=5.51447,[99760128]=32.8341,[99760131]=15.274,[99760512]=9.1994,[99763200]=70.2772,[99763201]=3.03525,[99763205]=4.3256,[99763588]=19.0772,[99768192]=-2.27443,[99768216]=-0.303249,[99768576]=-0.176131,[99768580]=-0.195759,[99768960]=1.57633,[99769344]=-5.72457,[99769395]=3.15687,[99772416]=7.78585,[99772440]=3.12933,[99772467]=9.50762,[99772469]=5.72804,[99772800]=15.6114,[99772803]=0.773105,[99772804]=-4.41709,[99772805]=-0.416814,[99772824]=5.45334,[99772851]=9.69161,[99772875]=2.92337,[99773184]=5.59585,[99773568]=39.7959,[99773570]=-25.8055,[99773572]=1.28238,[99773592]=0.919671,[99773616]=6.02942,[99773619]=7.95783,[99773952]=-24.9223,[99773953]=6.18894,[99773955]=-2.79727,[99773956]=-7.31189,[99773976]=3.92448,[99774003]=5.55018,[99774336]=4.52749,[99777024]=-0.371971,[99777029]=-5.5966,[99777408]=13.4056,[99777409]=3.91543,[99777411]=-0.747813,[99777412]=5.61301,[99777792]=1.38531,[99778560]=0.212977,[99795842]=5.64244,[99800064]=11.7397,[99800448]=31.0522,[99800453]=5.3765,[99800472]=4.85137,[99800832]=7.79446,[99801216]=8.15434,[99801218]=-0.311658,[99801600]=6.04988,[99801604]=16.716,[99801984]=3.13573,[99805056]=9.21493,[99805440]=2.10952,[99864960]=-2.08025,[99866112]=3.18469,[99869568]=4.40443,[99870720]=5.72714,[99878784]=-191.341,[99878789]=-64.1964,[99878835]=-153.663,[99879552]=4.00862,[99879941]=13.9607,[99883008]=20.0493,[99883013]=8.88847,[99883059]=12.8057,[99883392]=19.697,[99883394]=1.52755,[99883396]=-0.562355,[99883417]=6.60752,[99883776]=1.952,[99884160]=10.9398,[99884544]=0.20818,[99884545]=3.41705,[99884546]=-0.0497625,[99884595]=23.8831,[99884928]=-10.0047,[99887616]=-1.45932,[99887618]=1.76698,[99887664]=1.33646,[99887667]=0.766851,[99888000]=2.75627,[99888002]=1.39289,[99888004]=-6.04276,[99888051]=-1.8815,[99888435]=-5.21594,[99889152]=1.54204,[99907608]=7.94175,[99911040]=5.64995,[99911064]=4.59399,[99911088]=3.48098,[99911093]=7.43194,[99939840]=0.965029,[99943680]=4.20556,[99975168]=6.55154,[99975557]=-26.7918,[99976320]=21.9285,[99976704]=4.24488,[99979776]=1.53661,[99980160]=15.6266,[99980162]=-6.59424,[99980928]=27.1541,[99981312]=40.3085,[99981698]=8.80683,[99984768]=39.1636,[99985920]=3.1155,[99988992]=-7.38552,[99988997]=-4.79073,[99989376]=-29.7443,[99989380]=-11.5899,[99989427]=-15.4077,[99990144]=-3.4359,[99990147]=-11.5249,[99990148]=4.088,[99990195]=-16.8804,[99990528]=10.639,[99990532]=37.5572,[99990533]=-5.73849,[99990579]=-11.5075,[99990603]=3.71898,[99993600]=10.4413,[99993675]=5.82722,[99993984]=23.8228,[99993986]=19.5761,[99994013]=8.2677,[99994059]=4.59071,[99994752]=-7.08282,[99994755]=10.2243,[99994776]=27.2828,[99994800]=11.0361,[99995136]=16.2812,[99995138]=-19.5375,[99995139]=-4.1328,[99995141]=1.94481,[99995160]=14.5693,[99995165]=1.57103,[99995185]=1.59505,[99995187]=1.77261,[99995188]=-3.57203,[99995211]=-3.94949,[99995522]=5.82182,[99995569]=-2.37035,[99998208]=-4.72143,[99998259]=-17.657,[99998283]=0.248322,[99998592]=0.565754,[99998593]=2.47702,[99998594]=-9.41529,[99998595]=2.11765,[99998616]=-7.39321,[99998618]=6.73205,[99998643]=-11.8993,[99998667]=-12.4727,[99998668]=-11.7779,[99998976]=-0.35458,[99999360]=1.6282,[99999744]=-2.4688,[99999748]=0.0889707,[99999795]=-7.4051,[100017024]=24.2888,[100018200]=10.4344,[100021248]=4.59827,[100021632]=23.5672,[100021634]=9.72496,[100021636]=3.48324,[100022424]=-10.409,[100022788]=5.89099,[100023168]=4.77069,[100027392]=2.89089,[100035840]=8.05717,[100035915]=4.44273,[100036224]=10.9,[100054272]=3.77291,[100054296]=0.299146,[100054323]=0.536323,[100072704]=1.79912,[100081920]=5.52407,[100085760]=9.34753,[100086144]=-19.0887,[100086146]=2.78837,[100086148]=-3.62381,[100087296]=63.8586,[100087298]=12.3216,[100087299]=16.5423,[100087301]=4.40935,[100090368]=16.1035,[100090369]=6.80267,[100090370]=19.5302,[100090371]=25.5475,[100090372]=7.21638,[100090752]=19.1375,[100090753]=-1.31682,[100090755]=20.1741,[100090756]=0.0649935,[100090757]=-0.00499246,[100091136]=10.5823,[100091520]=86.7935,[100091521]=21.8254,[100091544]=7.57498,[100091904]=104.42,[100091906]=37.6604,[100091907]=25.2937,[100091928]=29.1501,[100092288]=26.1756,[100092289]=14.4833,[100094976]=2.1015,[100095360]=28.1027,[100095744]=7.46586,[100095746]=9.80893,[100096512]=26.7038,[100099635]=-27.2487,[100099968]=-11.526,[100099970]=-19.1611,[100099973]=6.52609,[100100043]=4.30357,[100100736]=-0.233318,[100100739]=-4.34392,[100101120]=-35.6873,[100101122]=-10.0311,[100101123]=15.9443,[100101124]=-2.47566,[100101144]=3.57229,[100101196]=2.2856,[100101504]=11.551,[100104192]=27.5264,[100104194]=6.87325,[100104197]=3.27862,[100104216]=6.12002,[100104576]=3.94237,[100104578]=-10.0498,[100104580]=3.68571,[100104581]=-4.58746,[100104627]=1.84076,[100104651]=-3.53463,[100104962]=-0.954143,[100105348]=12.0515,[100105419]=4.49549,[100105728]=-11.7247,[100105730]=0.0515546,[100105731]=0.650367,[100105732]=-0.141428,[100105733]=8.06201,[100105755]=5.43783,[100105779]=0.993067,[100106163]=-6.23884,[100108800]=24.2972,[100108803]=-0.641478,[100108851]=-3.15497,[100109184]=22.2641,[100109185]=1.86508,[100109188]=2.01618,[100109189]=-1.06831,[100109213]=-8.08848,[100109235]=5.79411,[100109568]=4.42294,[100109956]=-10.4652,[100109976]=-13.9088,[100110336]=2.47392,[100110338]=-4.64423,[100110339]=0.564129,[100110411]=-7.8815,[100110720]=0.358502,[100127616]=5.19092,[100127621]=-8.92461,[100128384]=3.74739,[100128768]=5.4395,[100128769]=6.96292,[100131840]=10.852,[100131888]=6.05778,[100132224]=7.78389,[100132248]=3.13143,[100132992]=17.1544,[100133376]=24.5494,[100136448]=12.054,[100136832]=15.6163,[100137216]=7.26782,[100137984]=7.57115,[100201349]=4.93193,[100205952]=10.3894,[100215576]=2.00744,[100216320]=6.1713,[100219392]=-3.79062,[100219443]=-6.43139,[100219776]=3.4309,[100237829]=3.24363,[100239360]=0.832605,[100242841]=1.15607,[100243200]=3.03929,[100243584]=0.975743,[100243608]=1.10726,[100243971]=0.49356,[100247424]=2.43081,[100270848]=3.31194,[100303108]=0.948909,[100307328]=2.2891,[100307333]=1.71982,[100311552]=0.726331,[100311936]=3.68385,[100312704]=4.0465,[100313093]=5.41399,[100316160]=5.42674,[100316568]=13.2404,[100325376]=6.93284,[100325427]=-1.58977,[100325760]=16.6216,[100325762]=1.25548,[100325811]=4.1341,[100326144]=8.95345,[100326528]=-0.0961766,[100326533]=3.53237,[100326579]=2.20183,[100326603]=-10.3438,[100326912]=6.03237,[100326917]=5.73709,[100329984]=-5.01304,[100330035]=0.928548,[100330368]=-8.56012,[100330369]=5.93321,[100330370]=-13.2005,[100330392]=3.63197,[100330396]=1.28854,[100330752]=5.84954,[100331520]=6.70183,[100349955]=0.606912,[100353408]=7.2709,[100353796]=1.63836,[100354176]=2.0396,[100354564]=1.52922,[100354584]=3.58132,[100354585]=3.13497,[100354608]=2.37255,[100359168]=3.91628,[100367616]=6.65773,[100368768]=7.12544,[100376832]=-0.7072,[100381440]=2.56931,[100382592]=-1.75039,[100382593]=-0.34098,[100382644]=2.92096,[100386123]=4.58929,[100387200]=2.56445,[100409088]=4.79602,[100413696]=1.95541,[100422144]=1.0376,[100422528]=9.39477,[100422533]=0.873965,[100422912]=7.90563,[100422914]=1.35011,[100423296]=5.72844,[100423680]=16.3195,[100424064]=19.2741,[100426752]=12.5134,[100426756]=12.0019,[100431744]=-0.221918,[100432512]=1.33672,[100433280]=1.78902,[100433305]=0.434446,[100433331]=2.38131,[100435968]=10.6667,[100436352]=19.8065,[100436354]=-6.37841,[100436403]=4.96303,[100436736]=14.9544,[100436740]=-2.35924,[100437120]=3.67438,[100437122]=-4.34784,[100437504]=-2.30856,[100437505]=6.05828,[100437506]=1.66173,[100437508]=2.71251,[100437555]=-9.64512,[100437579]=0.517493,[100437888]=4.5371,[100437892]=-2.37872,[100440576]=-8.92643,[100440651]=-2.18522,[100440960]=19.1211,[100442112]=6.02209,[100442114]=2.02121,[100464000]=25.9784,[100464001]=1.22134,[100464002]=4.68992,[100464005]=7.91182,[100464768]=3.37921,[100464770]=3.01749,[100464792]=2.19081,[100464816]=2.70745,[100465155]=1.48808,[100468992]=4.83526,[100530048]=9.90017,[100537728]=8.50753,[100542336]=17.9337,[100542341]=-4.76758,[100542360]=-3.3527,[100542365]=7.77486,[100543104]=3.03167,[100543872]=2.24805,[100543925]=-22.4587,[100546944]=0.268143,[100546947]=2.17404,[100546949]=1.04869,[100547357]=1.41159,[100547763]=8.44918,[100548096]=9.3641,[100548101]=10.4541,[100548147]=2.62679,[100551168]=-10.4122,[100551192]=-10.7432,[100551552]=-13.838,[100571140]=1.79958,[100574256]=2.04909,[100574592]=6.13751,[100574976]=4.36555,[100575364]=-0.194662,[100589572]=0.750971,[100598016]=-24.5107,[100638720]=-4.34278,[100638721]=10.4855,[100639105]=3.63057,[100639107]=6.92729,[100639488]=-15.9502,[100639872]=8.70481,[100643712]=14.2559,[100643715]=3.09375,[100644484]=2.39062,[100644864]=0.543843,[100645250]=5.75053,[100648320]=24.701,[100648704]=19.7443,[100649475]=1.57563,[100652595]=-20.4959,[100652928]=-7.36082,[100652930]=-17.2656,[100652933]=-8.72534,[100652981]=-2.43737,[100653312]=-9.7713,[100653699]=-21.3886,[100653747]=-16.0775,[100654080]=5.77318,[100654083]=3.09444,[100654464]=-52.0866,[100657152]=3.10988,[100657536]=14.6916,[100657920]=5.80138,[100658307]=8.40232,[100658355]=2.52135,[100658688]=-1.77677,[100658691]=6.38991,[100658692]=-7.58663,[100658693]=-1.44509,[100658736]=-10.0723,[100658739]=-5.76992,[100658763]=-5.91742,[100659072]=-9.00681,[100659073]=3.3383,[100661760]=-8.65118,[100662144]=3.72023,[100662528]=1.42735,[100663296]=0.000106455,[100663301]=-1.511,[100680624]=4.55005,[100681346]=2.39332,[100681728]=2.98006,[100685184]=7.02456,[100685189]=4.28807,[100686336]=0.628317,[100686338]=1.16508,[100686340]=-0.67275,[100686720]=-0.858549,[100686723]=-0.221367,[100686725]=0.156809,[100689408]=-7.31827,[100689792]=10.4198,[100694784]=4.78842,[100700544]=1.25472,[100709760]=0.30266,[100713216]=4.36292,[100713221]=1.23467,[100717824]=0.630731,[100718981]=-0.231293,[100736256]=2.39372,[100740864]=1.63972,[100740865]=2.09077,[100740868]=2.18434,[100740869]=1.56863,[100749312]=7.98378,[100749317]=6.07177,[100749697]=-14.2816,[100750080]=22.405,[100750081]=13.6489,[100750853]=3.91552,[100754304]=6.27394,[100755456]=2.73425,[100755457]=11.478,[100755458]=3.87018,[100755461]=0.928728,[100755840]=1.68161,[100758912]=41.9236,[100763520]=-17.8748,[100763521]=-1.65219,[100763522]=-1.51402,[100763904]=-27.2774,[100764290]=4.19556,[100764672]=-29.2624,[100764721]=0.0213149,[100764723]=0.0662308,[100765061]=0.201961,[100767744]=9.21803,[100767795]=4.10997,[100768128]=2.07799,[100768130]=7.96875,[100768131]=3.85778,[100768512]=5.38427,[100768514]=-0.273133,[100768896]=-13.6986,[100768948]=-6.74139,[100769280]=-35.6894,[100769304]=-28.5159,[100769667]=-7.84758,[100772352]=-2.16827,[100772403]=-7.05387,[100772736]=3.59265,[100772737]=3.28069,[100773120]=-5.51317,[100773504]=0.744424,[100773507]=2.32716,[100774272]=0.24437,[100791168]=2.6048,[100791173]=3.44741,[100792320]=3.93783,[100795776]=7.88898,[100796160]=3.90514,[100796162]=2.77386,[100796164]=3.80634,[100796928]=9.4048,[100797313]=7.15622,[100800384]=8.18644,[100800388]=4.26297,[100879488]=-13.7469,[100879872]=1.18781,[100879947]=1.59325,[100883712]=2.28804,[100906372]=2.29188,[100906417]=0.853386,[100906440]=1.721,[100907904]=2.79921,[100910976]=0.823768,[100911408]=0.695397,[100989312]=5.22126,[100990848]=4.58228,[101011973]=2.44941,[101017728]=0.816368,[101018114]=1.57623,[101044997]=1.82196,[101049600]=0.322212,[101072640]=3.63511,[101095347]=1.84243,[101099520]=-1.22208,[101099544]=1.05038,[101099595]=1.3626,[101100672]=0.71594,[101104512]=-13.34,[101104896]=0.501767,[101128320]=1.17419,[101128705]=-14.0027,[101207040]=1.31345,[101210498]=-1.89667,[101211653]=-1.11898,[101211672]=-1.45235,[101214720]=2.83155,[101235096]=1.34584,[101237763]=0.657609,[101237808]=0.473204,[101238148]=2.72082,[101239300]=0.675181,[101239368]=0.486393,[101306880]=3.1677,[101321857]=1.21936,[101322269]=-15.4938,[101322288]=-5.58238,[101322292]=-7.40105,[101325696]=1.19282,[101326848]=0.0385795,[101348352]=-11.3847,[101348400]=2.04934,[101348404]=-13.0887,[101348736]=3.64467,[101349120]=0.922326,[101349504]=-14.1669,[101349505]=-0.175308,[101349528]=1.5491,[101349888]=4.53555,[101349890]=-3.7311,[101349917]=-0.364401,[101349964]=1.8971,[101352960]=-13.3987,[101354116]=-13.4714,[101354523]=-10.137,[101376770]=1.08151,[101405256]=0.860799,[101428224]=0.999084,[101428656]=0.125019,[101431730]=3.51075,[101431731]=-10.7533,[101432835]=-0.160787,[101436288]=1.23107,[101436363]=-4.58945,[101437061]=-1.16298,[101437440]=-7.63525,[101458992]=-9.82202,[101459328]=1.11557,[101459712]=2.03197,[101460096]=2.06694,[101460101]=0.0905262,[101460480]=-13.4855,[101460484]=0.0661663,[101460552]=-2.76713,[101460553]=-0.302666,[101463600]=-13.089,[101523840]=13.9808,[101523845]=17.9108,[101524992]=2.89823,[101537280]=-43.2338,[101537283]=-6.15629,[101537304]=-18.8499,[101537328]=-25.226,[101537331]=7.80801,[101537664]=-124.587,[101537667]=4.11544,[101537668]=-3.45699,[101537669]=-20.5637,[101537688]=0.883262,[101537715]=-5.77836,[101537717]=2.47248,[101537739]=1.62396,[101537740]=-14.1726,[101538048]=-4.28989,[101538099]=4.15664,[101538123]=6.47783,[101538432]=-21.4107,[101538436]=0.191766,[101538456]=4.07373,[101538461]=-19.0252,[101538480]=-3.85538,[101538507]=5.0995,[101538816]=-112.47,[101538818]=-35.7558,[101538820]=0.177742,[101538840]=-28.9987,[101538843]=2.29473,[101538867]=-1.5715,[101538891]=-6.46866,[101538892]=-20.6832,[101539200]=-9.6389,[101539203]=-27.527,[101539250]=-2.05547,[101541888]=-18.5235,[101541940]=4.55866,[101542272]=-73.1587,[101542273]=-9.26986,[101542274]=-12.717,[101542275]=-5.90765,[101542296]=1.41407,[101542323]=-21.085,[101542347]=-11.6467,[101542656]=-17.3692,[101542660]=0.726497,[101542707]=-11.8395,[101543040]=-6.13378,[101543041]=-8.13594,[101543424]=-54.9294,[101543426]=-36.2536,[101543475]=-9.17588,[101543499]=-44.8615,[101543832]=0.384224,[101543859]=0.541245,[101543861]=-11.6156,[101543883]=0.746749,[101546880]=-1.54173,[101565000]=5.46266,[101565312]=15.1391,[101565696]=6.05206,[101566464]=5.74632,[101566468]=9.35494,[101566512]=3.39768,[101566536]=5.64368,[101569968]=4.09398,[101571077]=3.62843,[101571528]=4.78875,[101592576]=-15.5254,[101592960]=-6.41009,[101593344]=-16.2745,[101593346]=0.0245681,[101593419]=7.00026,[101598003]=1.47576,[101598389]=-10.8044,[101622144]=7.50241,[101634048]=10.6657,[101634432]=68.3482,[101634456]=6.07124,[101634507]=13.8686,[101635202]=3.55155,[101635584]=6.89476,[101635634]=14.6053,[101638656]=16.4032,[101639040]=0.276794,[101639115]=19.7015,[101639812]=4.81266,[101640576]=10.0055,[101640578]=5.52577,[101647872]=-5.2013,[101647877]=2.08043,[101648256]=3.66139,[101648259]=1.83583,[101648260]=-0.464172,[101648280]=-0.208453,[101648307]=-6.39526,[101648331]=-1.5461,[101648640]=3.61545,[101648664]=-5.69568,[101649024]=-8.40483,[101649027]=0.99086,[101649411]=3.65306,[101649434]=-17.3689,[101649456]=0.87539,[101649483]=1.11738,[101649797]=-6.48148,[101649867]=2.64966,[101652864]=-17.1904,[101652888]=-5.43873,[101652915]=-4.4905,[101652939]=-9.07079,[101653248]=6.9549,[101653299]=1.9697,[101653632]=-4.63152,[101654016]=-0.872049,[101654040]=2.17181,[101654090]=-3.1286,[101657091]=-4.31368,[101657547]=-1.96222,[101675569]=2.60928,[101675904]=28.5802,[101675907]=4.50955,[101675928]=10.4054,[101675952]=3.62436,[101676312]=4.95217,[101677056]=9.86006,[101677059]=5.99909,[101677080]=10.8029,[101680515]=-2.19547,[101680896]=5.3957,[101681688]=6.30502,[101708544]=-2.54749,[101708595]=0.157817,[101709747]=-3.25331,[101713152]=-1.18603,[101744640]=12.2434,[101745024]=84.5793,[101745026]=27.893,[101745027]=6.64345,[101745028]=10.4106,[101745048]=20.9294,[101745075]=7.41799,[101745408]=10.1756,[101745459]=6.46636,[101745792]=11.4413,[101745795]=-2.02626,[101745796]=1.19075,[101745797]=4.7034,[101746176]=76.3607,[101746178]=34.6553,[101746179]=18.27,[101749248]=3.07378,[101749632]=10.1337,[101750402]=8.95004,[101750784]=1.80326,[101751168]=13.0958,[101758464]=-10.3049,[101758848]=39.476,[101758850]=-2.43934,[101758851]=1.05345,[101758852]=2.22736,[101758872]=0.471253,[101758899]=0.723135,[101758923]=5.12575,[101759256]=5.99425,[101759616]=-35.4245,[101760000]=-12.3971,[101760002]=-1.54126,[101760003]=-4.403,[101760004]=1.40146,[101760005]=-12.9174,[101760024]=3.73766,[101760048]=1.41947,[101760074]=-16.4831,[101760384]=-7.33625,[101763072]=6.39359,[101763076]=7.38555,[101763096]=5.1639,[101763123]=3.91676,[101763456]=-16.6358,[101763460]=-0.178261,[101763461]=-14.4415,[101763480]=1.14551,[101763531]=6.30759,[101763840]=10.0591,[101764224]=10.5246,[101764228]=1.01824,[101764229]=-0.361085,[101764608]=-1.43779,[101764612]=11.7731,[101768112]=-2.57621,[101768139]=-3.26587,[101786496]=30.4816,[101786501]=3.79566,[101786520]=8.18868,[101786544]=15.2992,[101786928]=5.43831,[101786952]=5.97803,[101787265]=1.43805,[101787648]=25.0647,[101787650]=12.27,[101788032]=-3.01083,[101788033]=-3.97376,[101791176]=5.97169,[101791488]=4.06232,[101791872]=9.91906,[101792256]=12.4092,[101792261]=2.74323,[101855616]=37.084,[101855618]=0.848309,[101855691]=6.80227,[101856000]=13.4934,[101856773]=16.9402,[101860992]=4.97164,[101869056]=-293.644,[101869058]=-35.9618,[101869059]=-3.86462,[101869060]=2.82016,[101869061]=-6.83973,[101869440]=-488.323,[101869443]=-22.2418,[101869444]=-28.8562,[101869445]=-19.6405,[101869491]=1.33186,[101869514]=-8.98205,[101869515]=-16.3771,[101869516]=-20.9633,[101869824]=-25.0213,[101869826]=-0.0852428,[101869827]=5.46366,[101869848]=1.76559,[101869875]=2.09653,[101869899]=4.01805,[101870208]=-8.15889,[101870210]=-131.373,[101870211]=-11.6663,[101870213]=-22.9092,[101870259]=1.82347,[101870283]=-14.1857,[101870592]=-62.3699,[101870594]=-26.2644,[101870595]=-204.76,[101870596]=-9.92295,[101870597]=-20.3344,[101870616]=-16.9274,[101870640]=5.70132,[101870642]=-204.772,[101870643]=4.22106,[101870645]=-5.49285,[101870667]=-79.435,[101870976]=-9.1494,[101871026]=-28.7207,[101873664]=-17.4091,[101874048]=-141.624,[101874049]=-26.8355,[101874050]=-10.367,[101874051]=-35.7092,[101874052]=0.367588,[101874053]=-15.5689,[101874072]=-7.55607,[101874096]=-20.4977,[101874099]=-21.8267,[101874123]=-4.24209,[101874432]=-7.05149,[101874483]=-6.26066,[101874816]=-15.8717,[101874818]=-10.4647,[101874867]=-8.46568,[101874891]=-28.1807,[101875200]=-27.9016,[101875201]=-17.1349,[101875224]=-8.93592,[101875228]=4.26774,[101875275]=-16.9865,[101875584]=1.64474,[101875589]=-15.1215,[101878656]=-31.7383,[101878658]=-13.3579,[101897088]=4.01656,[101897136]=8.9564,[101897160]=7.97367,[101898293]=10.5608,[101901744]=2.47337,[101902080]=5.92923,[101902488]=0.545843,[101902848]=2.50984,[101910987]=17.2264,[101925125]=1.54278,[101925171]=2.42714,[101928960]=-11.3915,[101929344]=-20.7109,[101929728]=-0.681558,[101930112]=-1.97657,[101952840]=6.92214,[101965824]=21.8394,[101965828]=2.95027,[101966208]=62.1542,[101966210]=12.0278,[101966212]=16.5431,[101966259]=3.5391,[101966592]=41.7835,[101966976]=4.39305,[101967360]=19.5712,[101967363]=22.2037,[101979648]=-35.8566,[101979652]=0.344901,[101979653]=-64.9426,[101980032]=-6.55699,[101980034]=-4.72707,[101980056]=4.88007,[101980083]=-5.48807,[101980107]=-7.22464,[101980108]=3.97635,[101980416]=-0.446466,[101980421]=-0.0812038,[101980440]=-4.29636,[101980800]=-2.93997,[101980802]=-85.8076,[101980803]=-5.20208,[101981184]=-8.26366,[101981187]=-3.18266,[101981189]=-3.22828,[101981235]=-3.93246,[101981568]=-1.53952,[101981619]=1.20697,[101984256]=-2.07023,[101984306]=-1.42716,[101984307]=0.253273,[101984640]=-1.99732,[101984644]=-1.94109,[101984664]=5.94983,[101984691]=1.56315,[101984714]=2.11437,[101984715]=1.92033,[101985024]=3.93108,[101985408]=-5.76252,[101985411]=-0.927306,[101985483]=-5.03722,[101985792]=0.639796,[101985795]=0.0159741,[101985843]=2.13057,[101985868]=-1.85876,[101986176]=8.01547,[101986227]=1.23954,[101986251]=3.62996,[101989632]=-1.58116,[101989656]=-0.435619,[102007325]=8.42684,[102007344]=7.18645,[102007680]=-21.0912,[102007683]=4.30586,[102007728]=16.9103,[102007752]=2.4284,[102007753]=3.21815,[102008836]=12.8933,[102008880]=8.03926,[102008904]=0.503131,[102008908]=0.698628,[102009240]=4.62982,[102009291]=3.50723,[102012288]=11.9014,[102012312]=2.43077,[102012360]=1.15346,[102012677]=8.03926,[102013080]=6.82016,[102013128]=5.18185,[102013824]=6.5572,[102021888]=6.68147,[102021892]=3.9238,[102035712]=0.0280101,[102041472]=-1.64249,[102041521]=-1.12551,[102041523]=-0.0143753,[102063360]=6.86897,[102064516]=-13.4977,[102069120]=3.32729,[102076416]=43.187,[102076419]=11.1803,[102076420]=26.5957,[102076800]=88.7909,[102076802]=17.7492,[102076804]=9.46745,[102076805]=9.79367,[102076824]=19.882,[102076851]=24.0793,[102077568]=17.7109,[102077570]=-26.7456,[102077571]=1.93018,[102077573]=5.87191,[102077952]=62.217,[102077955]=11.4875,[102077956]=-11.431,[102078336]=11.9954,[102078338]=2.39235,[102081027]=12.7218,[102082176]=20.2126,[102082227]=14.8435,[102090240]=-121.501,[102090242]=-1.41677,[102090245]=6.99213,[102090624]=38.1887,[102090626]=5.52359,[102090628]=1.50027,[102090629]=1.23563,[102090699]=-12.2349,[102091008]=11.2513,[102091392]=-62.9748,[102091442]=0.860534,[102091776]=5.23184,[102091800]=11.2572,[102091827]=-1.03232,[102094848]=-14.9269,[102094853]=3.36459,[102094899]=-0.319304,[102095232]=6.53466,[102095233]=-1.47793,[102095237]=1.15141,[102095283]=1.60182,[102095307]=3.01831,[102095616]=9.02972,[102096000]=3.39716,[102096001]=-0.50837,[102096005]=-3.31805,[102096384]=7.26758,[102096385]=-3.37597,[102096387]=0.205454,[102096388]=3.29379,[102096389]=8.34991,[102096768]=3.72316,[102117936]=9.44179,[102118272]=48.9442,[102118274]=5.22718,[102118296]=10.6178,[102118300]=4.24088,[102118320]=13.7015,[102118656]=7.15485,[102118659]=3.84903,[102118660]=9.02781,[102118704]=7.98615,[102119040]=16.9091,[102119045]=2.56684,[102119424]=13.8609,[102119426]=0.716786,[102119427]=-18.1915,[102119448]=-42.7386,[102122496]=0.752661,[102122880]=3.90786,[102122952]=7.51938,[102124032]=15.8446,[102124416]=8.56952,[102124418]=11.2515,[102124421]=4.37577,[102200832]=-10.8228,[102200833]=0.647719,[102200837]=0.886643,[102201216]=-20.9652,[102201986]=-75.2075,[102201989]=-8.91158,[102202368]=-145.313,[102205440]=0.0911303,[102205824]=0.696366,[102206976]=-10.0123,[102210051]=-5.71016,[102229636]=1.23342,[102258048]=-115.275,[102266112]=-7.57135,[102284592]=6.71618,[102297600]=5.13468,[102297984]=32.0238,[102297985]=10.2622,[102298368]=4.38262,[102298371]=9.42685,[102302208]=4.06096,[102302976]=5.75259,[102312576]=-11.1666,[102312963]=-2.922,[102339504]=8.83298,[102339840]=13.1262,[102339864]=7.88608,[102339888]=5.68561,[102340608]=2.91921,[102344064]=5.17803,[102344476]=1.36766,[102345291]=3.50334,[102345600]=1.0157,[102353285]=3.91904,[102353664]=6.82383,[102368640]=-4.75113,[102408192]=13.1612,[102408576]=29.999,[102408580]=6.43402,[102408960]=10.3313,[102409349]=-1.49271,[102409728]=3.66113,[102409731]=2.76807,[102412800]=9.20445,[102413568]=7.56581,[102422016]=-11.3394,[102422017]=1.47907,[102422019]=1.1011,[102422403]=-0.470956,[102423168]=0.0589616,[102423169]=-2.662,[102423172]=-56.4587,[102423218]=1.53226,[102423243]=-7.38855,[102423552]=-2.22168,[102426624]=0.0403635,[102426626]=7.40623,[102427008]=0.814904,[102427059]=-16.8942,[102427776]=-3.50436,[102427778]=-1.20706,[102427781]=-0.934926,[102428160]=-7.54162,[102428161]=-5.68785,[102450048]=22.2439,[102450073]=11.6045,[102451200]=2.0048,[102451201]=1.50313,[102451248]=4.67315,[102451272]=2.20128,[102451584]=1.65265,[102454656]=2.91856,[102454658]=1.80757,[102455040]=3.07549,[102519940]=2.48605,[102532608]=4.25029,[102532997]=1.60479,[102533760]=2.02749,[102533811]=-12.2978,[102534144]=-16.5231,[102534145]=-11.7203,[102534528]=-16.3512,[102537216]=-25.3763,[102537600]=-2.94159,[102537651]=-4.4351,[102538368]=-11.2438,[102538752]=-23.7507,[102538776]=-4.97007,[102560640]=12.4587,[102560688]=10.3689,[102562224]=3.27222,[102566448]=6.73729,[102629376]=5.92402,[102629760]=30.2021,[102629762]=-0.247166,[102630144]=0.205365,[102630528]=3.294,[102630532]=-20.3397,[102633984]=12.0931,[102634368]=33.9267,[102635136]=7.40501,[102643200]=3.55937,[102643204]=4.47465,[102643224]=-2.69431,[102643586]=3.05024,[102643587]=2.57359,[102644352]=-4.98244,[102647808]=-8.17315,[102648192]=2.05219,[102649344]=-0.57713,[102670851]=4.12918,[102671232]=-3.03041,[102671256]=5.26369,[102671304]=5.76626,[102671616]=18.2153,[102671617]=6.1905,[102671620]=4.02179,[102671688]=7.84463,[102672384]=10.83,[102672432]=7.47929,[102672768]=-17.9503,[102672840]=6.53316,[102675840]=-0.557228,[102675842]=-1.50567,[102686592]=10.0578,[102699268]=2.30167,[102700416]=0.550914,[102703872]=-1.62454,[102705024]=0.659497,[102705025]=1.36046,[102708480]=-0.296439,[102726912]=3.73086,[102731520]=1.37742,[102739968]=9.87105,[102740352]=53.7212,[102740736]=11.1821,[102741120]=-40.0084,[102741122]=2.8206,[102741504]=25.8785,[102741888]=9.37567,[102741891]=3.50091,[102745728]=15.6284,[102753792]=-24.3124,[102753797]=5.89642,[102754176]=9.72344,[102754180]=5.16636,[102758400]=-3.46073,[102758424]=-31.3008,[102758784]=2.50651,[102759936]=4.02664,[102781824]=10.3063,[102781825]=4.31185,[102781829]=5.08061,[102781848]=7.98065,[102781873]=6.69379,[102782640]=1.43747,[102782976]=8.59016,[102782979]=-32.0967,[102783360]=6.09926,[102783364]=-23.9949,[102786048]=1.02329,[102786816]=1.84077,[102865920]=0.491305,[103072128]=5.14835,[103202304]=-17.4623,[103202763]=-4.34118,[103224192]=4.3748,[103252608]=-6.60147,[103257600]=0.0102235,[103293696]=9.18515,[103312896]=-2.16707,[103334784]=-1.03715,[103334808]=-1.3433,[103339392]=-0.703673,[103339416]=-0.898852,[103339440]=-1.15898,[103368578]=-2.92233,[103403520]=5.58742,[103403595]=6.98782};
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
