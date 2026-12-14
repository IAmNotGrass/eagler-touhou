local practice_code=0;
local practice_stage=3,practice_slot=1,practice_native=true;
local trained_murasa_final_a=[[46560, 5], [47040, 0], [47520, 4], [48000, 11], [48480, 4], [48960, 0], [49440, 3], [49920, 2], [50400, 0], [50880, 2], [51360, 3], [51840, 0], [52320, 0]];
local trained_murasa_story_b=[[22080, 0], [22560, 0], [23040, 5], [23520, 5], [24000, 0], [24480, 0], [24960, 0], [25440, 0], [25920, 0], [26400, 6], [26880, 0], [27360, 2], [27840, 1], [28320, 3], [28800, 8], [29280, 0], [29760, 7], [30240, 0], [30720, 0], [31200, 0], [31680, 0], [32160, 0], [32640, 0], [33120, 6], [33600, 3], [34080, 0], [34560, 1], [35040, 1], [35520, 8], [36000, 4], [36480, 4], [36960, 4], [37440, 8], [37920, 0], [38400, 0], [38880, 0], [39360, 0], [39840, 0], [40320, 6], [40800, 5], [41280, 2], [41760, 0], [42240, 2], [42720, 2], [43200, 0], [43680, 0], [44160, 8], [44640, 0], [45120, 0], [45600, 0]];
local verified_actions=[[5280, 0], [5760, 4], [6240, 4], [6720, 1], [7200, 7], [7680, 0], [8160, 0], [8640, 0], [9120, 0], [9600, 7], [10080, 2], [10560, 5], [11040, 0], [11520, 0], [12000, 0], [12480, 0], [12960, 0], [13440, 2], [13920, 4], [14400, 1], [14880, 1], [15360, 0], [15840, 0], [16320, 0], [16800, 0], [17280, 0], [17760, 3], [18240, 2], [18720, 0], [19200, 7], [19680, 2], [20160, 0], [20640, 1], [21120, 0], [21600, 7]];
goal_character <- "marisa"; goal_variant <- 0;
local choice=goal_character;
local function read(x,k){if(x==null)return null;try{return x[k];}catch(e){return null;}}
local function num(x,k,fallback=0){local v=read(x,k);return typeof v=="integer"||typeof v=="float" ? v : fallback;}
local function str(x,k,fallback="-"){local v=read(x,k);return typeof v=="string" ? v : fallback;}
local function match(obj,name){local c=read(obj,name);return c!=null&&read(obj,"func_update")==c;}
local function abs(v){return v<0 ? -v:v;}
local function scalar(v){local t=typeof v;return t=="string"||t=="integer"||t=="float"||t=="bool" ? ""+v : "-";}
local wait_for=1496;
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


local AE_ROLE="marisa";
local AE_DIFFICULTY="normal";
local AE_TARGET=3;
local AE_PRACTICE=false;
local AE_LAST_STAGE=6;
local AE_WIN="marisa_stage3_win";
local AE_NEXT="marisa_stage4";
local AE_ENDING="ending/marisa";
local AE_SEED=1894272;
local AE_EPSILON=0.15;
local AE_ALLOWED=0;
local AE_NEAR=130;
local AE_FAR=290;
local AE_DURATION=30;
local AE_CHARGE=96;
local AE_CAUTION=70;
local AE_CRITICAL=40;
local AE_GUARD=true;
local AE_PALETTE=[0,1,2,3,4,5];
local AE_CHECKPOINT={["stage"]=2.0,["phase"]=2.0,["ehp"]=-1.0,["emax"]=200.0,["hp"]=70.0,["shield"]=0.0,["water"]=170.0,["water_max"]=1000.0,["stock"]=0.0,["energy"]=0.0,["enabled"]=0.0,["event"]="marisa_stage2_win",["continues"]=0.0,["px"]=1064.0,["py"]=319.0,["ex"]=833.0,["ey"]=96.3499,["com"]=3.0,["attack"]=1185.0,["frame"]=16200};
local AE_EVALUATION=false;
local AE_Q={[95560704]=8.9506,[95561088]=4.29709,[95561140]=7.69681,[95561472]=15.4274,[95561473]=1.26159,[95561474]=2.19755,[95561496]=18.5219,[95561523]=48.757,[95562240]=0.404263,[95562624]=59.0529,[95562626]=-9.27767,[95588736]=5.66235,[95589120]=3.20841,[95589125]=7.44895,[95589194]=5.28561,[95616768]=29.374,[95617920]=-2.84489,[95617971]=0.798549,[95644464]=10.9332,[95645616]=17.755,[95668300]=2.08797,[95671680]=31.7211,[95671682]=7.24483,[95671704]=16.2474,[95672064]=33.0768,[95672067]=2.81314,[95672068]=5.60021,[95672088]=4.58774,[95672115]=14.9268,[95672832]=2.79903,[95673216]=7.49254,[95673217]=19.0517,[95673218]=8.07854,[95673240]=0.544758,[95673265]=20.1462,[95673266]=4.55154,[95673291]=5.16852,[95699328]=11.6657,[95699352]=2.19526,[95699712]=11.6304,[95700480]=-0.0434015,[95700916]=3.8918,[95723978]=1.23984,[95727360]=18.5122,[95727384]=1.44361,[95727410]=2.20917,[95727411]=19.0562,[95727435]=18.9827,[95728512]=31.0107,[95728513]=7.15731,[95728515]=2.58529,[95728516]=2.29499,[95728587]=1.51003,[95755008]=6.78382,[95755011]=4.39504,[95756160]=18.8873,[95756162]=1.66469,[95781888]=4.49771,[95781891]=2.06933,[95781892]=-8.31767,[95781893]=2.46922,[95782272]=21.995,[95782273]=-7.00722,[95782275]=1.54897,[95782276]=-4.21755,[95782296]=17.2076,[95782323]=-9.30004,[95782656]=7.10078,[95782658]=-11.8987,[95782661]=-0.69749,[95782680]=-11.5213,[95782704]=7.53632,[95782707]=3.55885,[95783040]=2.44653,[95783426]=0.618827,[95783427]=19.1684,[95783429]=3.4129,[95783498]=9.49494,[95783859]=12.8274,[95809536]=3.97814,[95809538]=-11.0695,[95809920]=21.3139,[95810304]=18.8718,[95810352]=4.1011,[95811072]=3.35387,[95811076]=4.25017,[95811456]=8.19916,[95811480]=2.53246,[95892864]=32.794,[95892915]=6.01672,[95892940]=6.80975,[95893248]=61.1979,[95893249]=6.01249,[95893252]=23.7617,[95893272]=12.1784,[95893299]=10.1735,[95893323]=5.70152,[95893632]=8.3454,[95893636]=1.9401,[95894016]=25.8246,[95894040]=1.71034,[95894043]=2.25741,[95894067]=2.99332,[95894091]=3.66543,[95894400]=14.6861,[95894404]=1.28469,[95920132]=2.32229,[95920512]=4.23815,[95920944]=10.8032,[95921280]=6.93258,[95921667]=-0.02054,[95921712]=-11.7044,[95948544]=78.3712,[95948548]=1.94629,[95948620]=1.32144,[95949720]=9.58872,[95949772]=18.1697,[95976192]=21.6468,[95976240]=3.44334,[95977348]=3.74686,[95977392]=1.02344,[95977393]=0.716624,[95998899]=16.9536,[96003072]=2.91556,[96003456]=43.4644,[96003461]=3.11324,[96003480]=15.3771,[96003481]=2.3469,[96003507]=6.47973,[96003840]=28.3487,[96003841]=16.613,[96003842]=7.01803,[96003843]=7.01439,[96003844]=2.8794,[96003864]=10.7195,[96003866]=2.14052,[96003888]=2.91372,[96003891]=33.7149,[96003893]=3.08837,[96003915]=3.73715,[96004608]=20.6823,[96004632]=3.99921,[96004659]=13.7186,[96004683]=2.62158,[96004992]=4.75966,[96004993]=5.02696,[96005016]=4.76054,[96005043]=0.868303,[96005067]=5.23959,[96005068]=3.97401,[96026496]=13.9024,[96031104]=3.75475,[96031152]=24.1683,[96031155]=3.32866,[96031488]=18.6665,[96031493]=1.4841,[96032640]=11.9519,[96032693]=9.01376,[96032716]=10.2371,[96054603]=22.2212,[96058827]=3.51757,[96059136]=18.3607,[96059138]=4.2001,[96059139]=-4.23682,[96059141]=4.61644,[96059160]=-10.2131,[96059211]=5.57658,[96060288]=9.32297,[96060291]=7.19998,[96060292]=4.30799,[96060293]=2.74467,[96060363]=8.51244,[96060364]=1.15534,[96086784]=9.16719,[96087936]=3.82283,[96088008]=4.85838,[96109875]=4.65913,[96113664]=-11.293,[96113665]=-2.04892,[96114048]=7.17057,[96114049]=5.33659,[96114050]=-1.50818,[96114052]=3.66862,[96114053]=7.352,[96114072]=5.77405,[96114074]=28.8951,[96114077]=5.98378,[96114123]=4.62739,[96114432]=14.2634,[96114434]=-10.6346,[96114485]=2.42782,[96114507]=2.89261,[96114816]=-9.39876,[96114818]=-12.4874,[96115200]=35.6715,[96115202]=1.44636,[96115203]=-3.6968,[96115205]=-9.44893,[96115224]=7.72405,[96115248]=-12.8289,[96115251]=14.8317,[96115584]=23.8263,[96115585]=4.06881,[96115586]=-10.6605,[96115588]=12.0865,[96115632]=2.87675,[96115659]=16.2813,[96137859]=2.13108,[96137931]=1.59919,[96141312]=-12.3558,[96141384]=3.00927,[96141696]=13.4701,[96142848]=12.9897,[96142850]=4.40079,[96142852]=1.27546,[96143232]=11.8335,[96224640]=16.8133,[96225024]=9.80437,[96226176]=4.59554,[96252696]=11.3949,[96279552]=5.79116,[96280320]=-10.885,[96281472]=2.94439,[96303412]=3.53082,[96330240]=2.66858,[96335232]=24.6549,[96335236]=4.89477,[96335616]=23.6001,[96335617]=20.0799,[96335620]=2.40864,[96335621]=0.865518,[96335640]=9.06842,[96335692]=1.66236,[96336384]=6.25065,[96336389]=-1.57882,[96336768]=20.8826,[96336770]=4.5067,[96362880]=7.75382,[96362885]=24.9571,[96362904]=5.79058,[96363264]=10.5634,[96363266]=2.33118,[96364032]=1.9098,[96364416]=5.72516,[96390912]=6.47237,[96390913]=0.956703,[96390915]=3.25384,[96390916]=2.19303,[96390987]=12.3635,[96392064]=10.2427,[96418944]=5.60126,[96445440]=4.39463,[96445444]=3.25047,[96445515]=2.76271,[96445824]=11.6119,[96446208]=7.72238,[96446284]=9.41888,[96446976]=4.77869,[96446980]=5.76163,[96447361]=9.53147,[96474624]=24.7514,[96556416]=11.3542,[96556417]=1.54808,[96556418]=3.23712,[96556420]=3.36634,[96556421]=2.50916,[96556800]=10.5542,[96556851]=1.37781,[96557184]=1.98979,[96557568]=-1.75424,[96557573]=0.712296,[96557956]=1.51816,[96584064]=25.198,[96584088]=3.64308,[96584448]=18.4417,[96584475]=3.64747,[96584496]=1.95943,[96584835]=1.9909,[96585216]=-0.552226,[96585217]=0.971354,[96585600]=2.6449,[96585601]=1.28608,[96585648]=11.3631,[96612096]=23.6048,[96612098]=2.45648,[96613248]=3.05006,[96613323]=-1.87984,[96639744]=10.867,[96639792]=10.6637,[96640896]=2.57838,[96663552]=3.73766,[96667008]=44.4026,[96667037]=3.78041,[96667392]=33.3873,[96667395]=-0.298759,[96667396]=13.1705,[96667397]=1.59138,[96667776]=-0.794065,[96667777]=3.81065,[96668160]=27.6484,[96668163]=1.529,[96668544]=4.51822,[96668546]=5.70569,[96668547]=0.073233,[96690048]=10.5951,[96691584]=2.82704,[96694656]=16.5397,[96694706]=3.60418,[96695040]=7.94119,[96695424]=0.0114651,[96695808]=3.82046,[96695809]=3.40753,[96695810]=-12.636,[96696192]=12.1591,[96722306]=1.32386,[96722688]=35.2534,[96723840]=28.4646,[96751488]=19.4123,[96777600]=28.7855,[96777601]=4.00651,[96777602]=-1.84627,[96777604]=-1.20469,[96777984]=24.5437,[96777988]=1.41903,[96778752]=29.0959,[96779139]=4.656,[96800640]=6.13554,[96805248]=3.06427,[96805251]=3.0559,[96806016]=3.6983,[96806400]=3.36968,[96994251]=2.00968,[96998837]=7.71097,[96999168]=3.9513,[96999219]=26.1019,[96999243]=14.542,[97026432]=6.03866,[97027968]=-1.12781,[97082136]=20.0626,[97109376]=17.9572,[97137027]=15.3034,[97138181]=-0.875467,[97221120]=1.07398,[97247616]=1.80733,[97247620]=1.35115,[97248769]=1.44426,[97330560]=11.3084,[97330563]=5.49004,[97330944]=1.33853,[97330949]=4.11313,[97331332]=1.4905,[97332096]=-6.23644,[97358208]=1.802,[97358592]=6.27485,[97359360]=5.746,[97359745]=1.92892,[97385856]=8.61152,[97386240]=27.688,[97386241]=4.27655,[97386243]=8.10879,[97386245]=3.5734,[97387392]=-0.153261,[97441152]=0.166916,[97442307]=1.10911,[97464192]=8.06741,[97468800]=4.04993,[97543755]=6.02567,[97544064]=22.7716,[97544139]=4.46788,[97547520]=20.6516,[97547594]=1.9925,[97548289]=-0.285508,[97548672]=34.3774,[97551744]=-0.773155,[97556403]=-5.92122,[97556405]=0.427341,[97556787]=-32.745,[97557168]=4.25514,[97557888]=14.6357,[97557939]=23.7319,[97560962]=-7.35669,[97560964]=0.286592,[97561011]=-0.482502,[97561392]=3.37644,[97561395]=-1.69633,[97562112]=1.76226,[97562115]=-9.66666,[97562160]=-2.77882,[97562162]=6.76249,[97562165]=-14.1727,[97562496]=12.0058,[97562499]=0.317784,[97562547]=2.97824,[97565568]=0.226857,[97565619]=-9.75699,[97565952]=2.37869,[97566002]=3.33226,[97566003]=-1.2898,[97566387]=-7.15718,[97566720]=-0.774006,[97566768]=-12.8912,[97566771]=-12.1364,[97567128]=3.93719,[97567152]=0.40735,[97567154]=-4.81024,[97567155]=-12.9302,[97567157]=2.65244,[97598208]=23.2254,[97602816]=14.9865,[97602891]=10.5489,[97603968]=24.5269,[97603969]=3.37007,[97603972]=9.22699,[97604043]=30.8115,[97607424]=-0.89402,[97607425]=3.57132,[97608576]=9.70311,[97612032]=5.32274,[97616640]=-2.61173,[97616643]=2.55064,[97616644]=-14.773,[97617792]=4.30866,[97621248]=-1.74455,[97621299]=-1.60703,[97621323]=0.808069,[97622400]=0.624925,[97622453]=0.929574,[97653120]=4.13617,[97653122]=8.88689,[97653125]=5.38723,[97653171]=7.08804,[97653504]=12.3619,[97654272]=-0.798595,[97654706]=1.87401,[97654731]=16.6255,[97657344]=8.38315,[97657728]=50.5542,[97657732]=5.53134,[97657752]=11.8248,[97657779]=6.09935,[97657803]=10.3705,[97658112]=34.1175,[97658113]=2.49319,[97658114]=5.72596,[97658117]=2.32954,[97658136]=15.1131,[97658186]=3.54387,[97658187]=43.8981,[97658880]=19.616,[97658881]=2.9011,[97658882]=6.28546,[97658884]=4.86875,[97658885]=3.40945,[97658931]=21.904,[97658954]=1.23577,[97659264]=41.0196,[97659269]=-0.243471,[97659288]=4.02474,[97659292]=-3.24873,[97659317]=13.9321,[97661952]=3.90236,[97662336]=39.526,[97662337]=5.42954,[97662360]=13.6705,[97662411]=10.5398,[97662720]=10.7944,[97662721]=6.05943,[97662769]=-0.918856,[97662795]=13.1763,[97663488]=10.3844,[97663512]=8.16627,[97663872]=1.50814,[97667019]=4.48069,[97667379]=-15.2795,[97667403]=-2.78631,[97667763]=3.43815,[97668147]=11.2885,[97668171]=2.15667,[97668528]=2.4528,[97668533]=2.71899,[97671168]=1.81459,[97671216]=-10.6856,[97671217]=2.29625,[97671243]=4.92933,[97671244]=-3.32574,[97671552]=4.20887,[97671603]=-10.9724,[97671936]=8.45322,[97671961]=-4.18644,[97671987]=0.198527,[97671988]=5.37356,[97672011]=4.35635,[97672320]=-2.76059,[97672704]=-5.66006,[97672705]=3.08887,[97672708]=-0.435338,[97672709]=-5.83433,[97672753]=2.18889,[97672755]=-6.28564,[97672779]=-3.50663,[97673088]=5.08995,[97673137]=-11.4123,[97673139]=-6.67208,[97673163]=4.77812,[97675776]=1.53431,[97675780]=2.04631,[97676160]=-0.755578,[97676161]=2.83748,[97676164]=0.479867,[97676165]=-4.61844,[97676184]=-0.519981,[97676211]=-0.797083,[97676235]=7.11998,[97676544]=16.7413,[97676568]=6.62549,[97676595]=0.355522,[97676619]=9.32781,[97677312]=-5.15187,[97677313]=1.14661,[97677314]=2.45552,[97677315]=0.595792,[97677317]=1.42323,[97677336]=3.50401,[97677361]=-3.07248,[97677363]=-19.0351,[97677387]=0.942514,[97677696]=-2.35052,[97677747]=-8.89367,[97677749]=-13.0597,[97677770]=1.92876,[97677771]=1.64001,[97677772]=1.18496,[97699584]=0.96626,[97700352]=5.31971,[97700355]=5.50821,[97700356]=3.60083,[97700736]=-2.11483,[97703808]=16.4625,[97704192]=0.531028,[97704240]=2.64339,[97708800]=19.3857,[97708804]=7.89315,[97709952]=19.4844,[97713408]=29.1553,[97713410]=-0.536822,[97713483]=7.40478,[97714560]=18.1938,[97714562]=8.45386,[97714611]=-2.70785,[97714634]=-0.488951,[97714635]=22.3084,[97718016]=-1.15254,[97718040]=3.13064,[97722699]=15.9786,[97723776]=-19.1289,[97723805]=0.867238,[97723827]=-27.0149,[97723850]=-5.53346,[97723851]=-11.4707,[97727232]=12.9413,[97727233]=-5.00963,[97727236]=-6.64782,[97727256]=6.22836,[97727283]=0.0475232,[97727307]=-2.46579,[97728384]=4.89553,[97728387]=3.94472,[97728388]=-9.07962,[97728435]=4.62069,[97728458]=0.737269,[97728459]=-10.8792,[97728460]=1.22895,[97731840]=-20.0824,[97731844]=-6.67849,[97731864]=4.59051,[97731891]=-33.4749,[97731914]=4.67883,[97731915]=-2.68171,[97732992]=-12.9969,[97732993]=0.463573,[97732994]=-5.12053,[97733043]=-17.548,[97733067]=-1.85342,[97751424]=-14.6659,[97754112]=0.337906,[97754880]=3.87265,[97754884]=-0.0551012,[97756032]=14.6634,[97756033]=6.65841,[97756104]=-14.3148,[97759488]=2.22797,[97759560]=2.44348,[97760640]=3.56081,[97760641]=1.30358,[97763712]=12.133,[97763715]=3.75354,[97764484]=16.812,[97764864]=12.8192,[97764868]=9.76732,[97768320]=35.133,[97768325]=3.74611,[97769472]=6.37118,[97772928]=15.8676,[97773003]=2.7915,[97773312]=1.38942,[97774104]=2.6712,[97777536]=18.8491,[97777587]=-0.0142391,[97777920]=19.6697,[97778304]=3.22176,[97778688]=-14.382,[97778712]=-9.65031,[97779072]=-9.15421,[97781760]=3.26702,[97781764]=-8.89381,[97781835]=-2.45722,[97781836]=1.72552,[97782144]=1.67294,[97782148]=-0.819511,[97782195]=-11.4173,[97782219]=-9.40888,[97782528]=-17.3405,[97782529]=-5.69291,[97782531]=-0.554234,[97782579]=9.99805,[97782581]=2.1371,[97782912]=-8.26126,[97782916]=2.48951,[97783296]=-2.36284,[97783298]=-12.422,[97783299]=-8.81495,[97783301]=2.03296,[97783347]=0.725388,[97783680]=4.16489,[97783684]=-14.2983,[97783731]=-15.7063,[97783755]=2.49355,[97786368]=7.19881,[97786752]=10.9348,[97786776]=-0.0759799,[97786803]=2.1187,[97787136]=4.66195,[97787187]=2.80215,[97787188]=0.16835,[97787520]=-3.33924,[97787571]=1.63545,[97787904]=-3.80143,[97787906]=1.40062,[97787955]=-8.29278,[97788338]=1.54031,[97788339]=-13.5097,[97806337]=9.42748,[97810944]=0.272497,[97814016]=4.71857,[97814400]=4.96479,[97814402]=1.27952,[97815552]=2.10169,[97875072]=6.39301,[97875461]=4.77318,[97875845]=7.84367,[97879296]=3.43972,[97879300]=4.17444,[97879371]=6.40166,[97880448]=7.41585,[97880449]=11.3059,[97880453]=22.9905,[97883520]=2.90064,[97883979]=1.91311,[97884674]=1.75777,[97892787]=2.92623,[97893888]=-1.44106,[97893940]=0.454282,[97894272]=9.64074,[97894323]=-12.6931,[97897344]=-9.51006,[97897392]=1.44084,[97897395]=1.26803,[97897728]=1.69896,[97897779]=1.49635,[97898161]=-12.6186,[97898163]=-3.25933,[97898497]=-7.49685,[97898931]=0.690467,[97934592]=45.2656,[97934596]=3.25899,[97934643]=7.11629,[97935744]=3.17527,[97943859]=-1.73048,[97948416]=1.8504,[97949617]=1.59333,[97949619]=0.765815,[97949643]=7.29027,[97953075]=-12.6358,[97985356]=6.76202,[97986050]=12.0777,[97986432]=10.8793,[97986456]=33.1782,[97986461]=10.6186,[97986507]=1.32155,[97989120]=6.14098,[97989504]=11.8104,[97989528]=17.6462,[97989579]=13.1469,[97989888]=9.16603,[97989889]=2.02967,[97989915]=4.68819,[97989916]=6.17306,[97989939]=6.80085,[97989963]=15.4591,[97990656]=26.8314,[97990680]=32.05,[97990684]=7.58477,[97990707]=6.27401,[97990731]=27.5456,[97991040]=34.054,[97991041]=3.91745,[97991090]=-13.6491,[97991091]=9.93664,[97991115]=4.91294,[97994163]=6.59485,[97994187]=9.29464,[97994496]=19.1622,[97994547]=8.06996,[97995699]=3.26388,[97998771]=2.60604,[97999179]=-6.08701,[97999872]=2.20103,[97999877]=3.08198,[97999924]=-32.2611,[98000256]=18.9082,[98000280]=2.63783,[98000307]=-10.8473,[98000331]=2.91294,[98002968]=6.49017,[98002993]=1.96354,[98003328]=3.43832,[98003332]=3.39647,[98003352]=-0.699684,[98003379]=1.8622,[98003712]=0.579767,[98003713]=4.53776,[98003763]=-18.4209,[98003787]=6.99963,[98003788]=2.00721,[98004171]=-0.4865,[98004480]=-7.3429,[98004483]=-2.1064,[98004507]=2.33018,[98004531]=-0.980165,[98004555]=4.46529,[98004864]=19.3023,[98004866]=-3.28114,[98004914]=-19.3391,[98004915]=-18.7906,[98004938]=7.80837,[98004939]=1.92019,[98004940]=1.9775,[98007552]=-2.41231,[98007576]=1.67076,[98007600]=0.92243,[98007603]=-1.67647,[98007936]=-17.7319,[98007985]=3.23432,[98007987]=13.7187,[98007988]=-4.20403,[98008011]=12.9253,[98008320]=10.9078,[98008344]=3.89026,[98008371]=-3.84861,[98008395]=6.72302,[98008704]=1.05894,[98008779]=-15.0193,[98009088]=-4.47687,[98009090]=-2.33078,[98009091]=-5.0531,[98009112]=0.8884,[98009139]=-5.94587,[98009164]=7.84748,[98009472]=-3.50868,[98009473]=2.1807,[98009477]=7.04975,[98009523]=4.21587,[98009547]=1.9983,[98030976]=-3.00354,[98030979]=-1.01512,[98031408]=1.76091,[98031432]=3.37368,[98032128]=6.83627,[98032512]=6.34097,[98032584]=-0.332858,[98035587]=0.402561,[98035968]=7.15292,[98036040]=4.87729,[98036736]=3.68775,[98037124]=0.96318,[98037149]=-1.0644,[98041732]=9.85047,[98041752]=2.96468,[98041803]=3.71075,[98045184]=33.1883,[98045188]=5.63952,[98045235]=8.02124,[98045259]=11.5466,[98046336]=23.6936,[98046338]=-0.277806,[98046340]=2.77184,[98046411]=2.00351,[98049867]=5.13726,[98050944]=-2.54547,[98051019]=4.41497,[98054400]=1.80941,[98054450]=-20.3251,[98054475]=-16.5358,[98055552]=4.31407,[98055556]=4.54924,[98055603]=3.0664,[98055627]=-3.93449,[98059008]=-5.78545,[98059013]=1.66914,[98059059]=-45.4227,[98059061]=1.20216,[98059083]=7.95053,[98060160]=1.49243,[98060163]=15.4345,[98060209]=-0.0570567,[98060211]=-36.385,[98060235]=-3.88125,[98060236]=2.60396,[98063307]=3.45015,[98063616]=-8.86515,[98063621]=-9.81803,[98063665]=2.00805,[98063667]=-36.2629,[98063691]=7.77862,[98063692]=2.08821,[98064768]=0.512655,[98064771]=-4.78276,[98064773]=-4.80851,[98064819]=-12.3139,[98064821]=-7.92899,[98064843]=-1.30876,[98064844]=1.10569,[98082120]=-21.261,[98083249]=0.47161,[98083272]=-0.37203,[98086656]=6.08697,[98086704]=1.06578,[98086728]=0.0737317,[98086732]=5.92919,[98087808]=7.02178,[98087811]=-6.57017,[98087832]=1.8506,[98087884]=7.39469,[98091264]=6.32927,[98091312]=1.49975,[98095488]=7.53477,[98096256]=10.589,[98096259]=10.8325,[98097024]=12.9276,[98100096]=43.8541,[98100100]=5.00953,[98101248]=-4.35578,[98101249]=13.0408,[98101251]=4.73618,[98101253]=-5.8724,[98104779]=7.1543,[98105931]=3.3447,[98109312]=2.35159,[98109316]=2.32859,[98109363]=1.13007,[98109696]=2.92056,[98109747]=4.69506,[98110080]=21.1071,[98110084]=0.234001,[98110131]=5.32419,[98110515]=-11.2269,[98113536]=-1.33286,[98113587]=0.119002,[98113920]=0.832805,[98113921]=0.672239,[98113922]=0.19944,[98113923]=1.91958,[98113925]=-7.58345,[98113971]=-9.86579,[98114304]=-3.73466,[98114307]=-0.568648,[98114308]=1.9516,[98114355]=6.35578,[98114688]=-6.19607,[98114690]=0.581838,[98114693]=-4.57172,[98114739]=-3.09306,[98114741]=-13.0469,[98114763]=-34.4303,[98115072]=1.80229,[98115074]=-22.8107,[98115077]=-1.06255,[98115123]=-17.03,[98115125]=-8.57476,[98115146]=1.0515,[98115147]=-0.269557,[98115456]=5.34575,[98115461]=-14.9952,[98115505]=-8.74514,[98115506]=-6.86606,[98115507]=4.12015,[98118144]=-14.5818,[98118147]=-6.86348,[98118149]=-14.361,[98118195]=-8.10836,[98118528]=-4.61757,[98118576]=1.82879,[98118577]=0.615661,[98118579]=-1.06862,[98118603]=-5.03911,[98118912]=6.50061,[98118963]=5.48817,[98118987]=2.42519,[98119296]=-13.2086,[98119345]=-0.40179,[98119347]=2.49829,[98119349]=0.721816,[98119371]=1.53185,[98119680]=-3.77168,[98119682]=-0.204571,[98119685]=2.57989,[98119731]=-7.73836,[98119732]=0.65235,[98119754]=0.769354,[98119755]=3.22513,[98119756]=-1.87469,[98120064]=-0.179434,[98120066]=0.545519,[98120114]=0.268845,[98120115]=0.469234,[98120139]=-1.74683,[98141184]=0.78526,[98141568]=12.3715,[98142336]=-20.32,[98142339]=-15.2757,[98142792]=-0.601162,[98146176]=-6.22715,[98146560]=1.19479,[98147328]=0.80519,[98147333]=-0.157739,[98147376]=-2.78047,[98147401]=2.35757,[98147784]=-1.37962,[98210688]=1.38715,[98212224]=4.21244,[98215296]=3.52824,[98215680]=25.6064,[98220288]=0.297346,[98221056]=3.05605,[98221107]=4.03846,[98224129]=-2.19541,[98224512]=-0.786112,[98224563]=-13.2176,[98224947]=0.378528,[98224949]=2.3083,[98224971]=1.73454,[98225739]=0.121737,[98226099]=0.197801,[98229171]=-2.38031,[98229504]=1.49775,[98229528]=-2.2861,[98229555]=-8.62272,[98229579]=-2.02773,[98230656]=-11.0672,[98261760]=3.31492,[98266368]=14.6544,[98267520]=19.1153,[98267523]=3.66676,[98270592]=1.03219,[98270976]=4.73974,[98275588]=-10.4584,[98275637]=-0.949863,[98275659]=-24.5984,[98276736]=-20.0271,[98280193]=3.52155,[98280241]=-3.04492,[98280267]=-1.28643,[98281035]=-0.994821,[98281344]=-13.7864,[98281418]=4.35762,[98284800]=-0.907133,[98285952]=-1.32422,[98286001]=-0.0696109,[98286003]=1.47321,[98286004]=-5.64239,[98317824]=-1.41433,[98318208]=-1.81081,[98321280]=18.7737,[98321283]=-0.823158,[98321664]=23.341,[98322432]=7.52508,[98325888]=32.6876,[98326272]=14.7995,[98327040]=2.01196,[98330499]=3.75506,[98330500]=-7.92161,[98330880]=4.0386,[98330931]=-13.8997,[98331648]=15.2749,[98331699]=-26.6526,[98331723]=2.86101,[98332032]=18.2076,[98334720]=-5.63051,[98334744]=-1.91521,[98334771]=-4.81477,[98335104]=-7.85751,[98335107]=-0.518284,[98335155]=-13.2664,[98335157]=1.99894,[98335488]=12.253,[98335489]=-3.30766,[98335539]=-19.675,[98335540]=1.37628,[98335873]=-2.10056,[98336256]=10.5283,[98336260]=1.31746,[98336261]=2.22173,[98336304]=-28.9072,[98336306]=5.67674,[98336307]=0.685659,[98336640]=8.28284,[98336641]=2.35634,[98336642]=6.73646,[98336643]=-5.73108,[98336644]=0.390645,[98336689]=3.436,[98336691]=4.20459,[98336692]=-6.33493,[98336715]=0.922235,[98336716]=3.3011,[98339379]=-0.217141,[98339712]=11.9204,[98339713]=-4.87203,[98339717]=1.01593,[98339763]=-7.82328,[98339787]=-9.31837,[98340096]=6.83935,[98340101]=2.15429,[98340145]=-12.385,[98340147]=-14.5645,[98340864]=4.17551,[98340868]=1.71457,[98340869]=1.66498,[98340915]=-9.8066,[98341248]=6.43143,[98341250]=0.475515,[98341253]=2.09715,[98341296]=2.2275,[98341299]=-10.5499,[98358144]=4.95248,[98359296]=2.16537,[98359299]=5.96409,[98359301]=-0.428509,[98362752]=12.5079,[98363138]=0.526195,[98363904]=4.85384,[98363909]=4.7898,[98364288]=-9.23876,[98367360]=5.95229,[98367363]=-0.0914216,[98367365]=2.22014,[98367384]=6.72774,[98367744]=14.5932,[98368512]=8.37633,[98368515]=2.62017,[98368517]=-0.0643229,[98368896]=2.89685,[98368899]=-4.67926,[98376960]=4.42929,[98378114]=0.7936,[98381568]=4.32839,[98385793]=2.83998,[98386181]=-10.5187,[98387328]=4.16651,[98390784]=7.9451,[98390835]=0.975458,[98390860]=-0.739577,[98391936]=-6.28152,[98391939]=0.584992,[98391941]=-3.49831,[98391960]=-8.38919,[98391984]=-6.43972,[98391985]=-13.4334,[98391986]=-1.47109,[98391989]=-20.9653,[98392011]=4.18327,[98395392]=-5.25458,[98395395]=1.24552,[98395443]=-11.5182,[98395467]=-13.9713,[98396544]=6.60143,[98396595]=-7.01538,[98396619]=2.18446,[98419584]=-5.16317,[98419585]=1.1976,[98422656]=0.999003,[98427264]=4.37729,[98428416]=-7.27004,[98431488]=11.0077,[98431872]=7.94767,[98433024]=4.24271,[98433408]=4.8381,[98436480]=17.6953,[98441088]=0.197988,[98441138]=-18.4862,[98441472]=10.3672,[98441858]=-0.712536,[98441909]=-28.2266,[98442240]=3.43854,[98442624]=0.788557,[98445312]=0.194323,[98445696]=-0.327531,[98445698]=-1.18602,[98446082]=1.74221,[98446464]=2.68891,[98446467]=3.29772,[98446848]=-16.5376,[98446849]=2.58677,[98446924]=-10.3935,[98447232]=0.458452,[98447233]=0.282854,[98447236]=0.880173,[98447281]=-3.66455,[98447283]=-0.914952,[98449920]=0.752037,[98450304]=7.2255,[98450306]=0.727667,[98450688]=1.00323,[98450693]=0.44587,[98450739]=-0.211566,[98451072]=-4.2305,[98451075]=0.803147,[98451076]=1.08961,[98451456]=-5.5714,[98451458]=-14.1481,[98451461]=-0.0233157,[98451507]=-9.93152,[98451840]=-6.92267,[98451892]=-5.05666,[98468736]=0.12205,[98469888]=1.4404,[98469890]=-0.557892,[98473344]=-3.70427,[98474496]=-30.1324,[98474544]=-3.89771,[98474880]=-1.80975,[98477952]=7.02157,[98478337]=2.71629,[98479104]=-0.0467441,[98542852]=3.41215,[98544001]=2.99935,[98556725]=-0.12491,[98557491]=-7.43826,[98557824]=-1.50328,[98560563]=-5.37806,[98560896]=-3.18096,[98560947]=1.0018,[98560971]=-4.0645,[98561280]=2.41816,[98562099]=2.67378,[98562483]=2.01398,[98594763]=11.1509,[98598144]=4.19081,[98599296]=11.2831,[98608512]=0.53521,[98611968]=2.36464,[98612019]=-0.122972,[98613120]=-2.67891,[98616576]=-3.51853,[98616627]=7.24224,[98617729]=-10.324,[98652676]=4.66242,[98653056]=2.44001,[98653058]=24.5154,[98653131]=3.5327,[98653440]=29.0225,[98654208]=15.4429,[98654212]=16.3877,[98654283]=21.8293,[98654592]=-10.1326,[98654593]=14.8336,[98654594]=2.01099,[98654596]=9.74996,[98662656]=-3.67453,[98663424]=-23.2603,[98663428]=0.937531,[98663475]=2.91839,[98663811]=1.66513,[98663813]=3.24784,[98663859]=2.32611,[98666496]=23.1767,[98666547]=1.78313,[98666880]=9.70896,[98666931]=1.47129,[98667264]=13.0927,[98667265]=3.83364,[98667266]=-4.34587,[98667315]=-8.38325,[98667316]=-13.9283,[98668032]=-2.20959,[98668081]=-10.4644,[98668083]=-18.5529,[98668416]=6.6362,[98668417]=5.97807,[98668418]=9.04117,[98668467]=-2.79871,[98668468]=2.88541,[98671488]=5.34216,[98671490]=0.792574,[98671538]=4.34845,[98671539]=-24.5527,[98671872]=14.0285,[98671923]=-8.09542,[98672307]=2.83042,[98672640]=-1.82318,[98672641]=-3.81071,[98672644]=-1.565,[98672689]=-21.227,[98672691]=-25.1003,[98673024]=-8.72095,[98673025]=0.571538,[98673026]=-9.04567,[98673075]=-9.17049,[98673099]=-5.82877,[98690688]=9.20884,[98694532]=-2.28285,[98695680]=-4.07981,[98696064]=1.29768,[98698752]=3.69768,[98698755]=0.549791,[98699136]=3.32652,[98699141]=-0.558214,[98699522]=4.81665,[98700288]=2.23994,[98700672]=-0.0230759,[98700744]=2.8917,[98705281]=8.40467,[98719108]=0.344568,[98722560]=11.2334,[98723712]=5.41438,[98723713]=-4.98032,[98723762]=-1.14662,[98723763]=1.50037,[98727168]=14.923,[98727173]=-1.18523,[98728323]=-5.1014,[98728369]=-18.2322,[98754816]=1.17061,[98755968]=0.41117,[98760576]=16.9533,[98763648]=1.92879,[98764032]=4.30539,[98764875]=16.6541,[98765184]=13.6395,[98772868]=-6.9014,[98773632]=1.26526,[98774016]=14.2095,[98774020]=0.41622,[98774451]=0.48926,[98777088]=-1.76541,[98777093]=-8.46143,[98777139]=1.63641,[98777141]=0.399068,[98777472]=0.952406,[98777477]=3.98279,[98777522]=0.0132952,[98777523]=15.7599,[98777856]=2.429,[98777907]=3.0127,[98778240]=-3.92698,[98778293]=0.0531851,[98778624]=-18.9203,[98778627]=-11.4908,[98778629]=15.9274,[98778675]=-1.66948,[98779008]=12.1431,[98781696]=-4.96237,[98781697]=2.7962,[98781701]=0.477613,[98781747]=-7.01139,[98782080]=-6.61099,[98782081]=1.34937,[98782083]=0.320455,[98782130]=-0.443493,[98782131]=-1.87874,[98782133]=0.457872,[98782469]=-2.68867,[98782852]=-0.0641879,[98782853]=1.69816,[98782899]=-8.53939,[98783232]=1.58761,[98783235]=0.969609,[98783236]=0.879041,[98783283]=-7.89919,[98783664]=1.184,[98783667]=2.76473,[98800896]=-5.20748,[98805120]=-4.74818,[98805124]=-1.35387,[98806272]=0.774225,[98806275]=-7.39625,[98809728]=-4.70158,[98810112]=0.883556,[98810496]=0.546402,[98810880]=0.791814,[98810885]=1.07478,[98874624]=11.3797,[98929920]=3.36976,[98981376]=3.04941,[98984448]=-2.29973,[98985984]=5.55171,[98989059]=4.58125,[98994436]=0.0196573,[98995584]=3.78275,[98999040]=0.772528,[98999424]=0.427519,[98999499]=3.42439,[98999813]=1.12339,[99000192]=-15.2942,[99002956]=-0.187992,[99003264]=0.894137,[99003315]=-15.5142,[99003648]=0.866553,[99003699]=-19.9529,[99004416]=-2.53578,[99004491]=0.390153,[99022848]=1.63858,[99023232]=2.99881,[99026304]=-3.93975,[99026307]=1.38534,[99026688]=0.844612,[99026690]=-2.46665,[99027840]=0.597856,[99027864]=1.56439,[99031296]=-0.0134809,[99031344]=0.733466,[99032453]=0.548857,[99041664]=1.71771,[99045120]=-0.0263614,[99050880]=1.22261,[99054411]=1.02888,[99055564]=-0.531022,[99059019]=0.932205,[99081984]=3.81897,[99082440]=1.48006,[99087744]=0.834897,[99087746]=2.19597,[99099648]=3.47086,[99100107]=1.97416,[99100108]=2.62242,[99106181]=1.07084,[99108865]=-1.6765,[99108940]=0.441602,[99109248]=-5.31769,[99109684]=-4.0192,[99110021]=1.1659,[99110404]=0.297361,[99113472]=0.979555,[99113547]=-0.170303,[99113856]=1.20865,[99113932]=3.04775,[99115011]=0.588211,[99132292]=0.064012,[99133440]=2.26248,[99136584]=0.616182,[99137664]=-13.8132,[99137712]=1.10122,[99138048]=4.2741,[99138049]=5.63174,[99138050]=1.77844,[99138432]=-2.01472,[99138433]=1.3829,[99141504]=3.10572,[99142656]=0.756515,[99142733]=0.420058,[99221452]=-5.6103,[99261696]=1.44301,[99325827]=-2.98288,[99326208]=-2.26735,[99330048]=-1.74211,[99330818]=2.20804,[99330819]=-0.790914,[99331201]=-5.32474,[99331584]=1.52672,[99331635]=-3.69105,[99331968]=-4.21241,[99335040]=9.73173,[99335042]=-0.79405,[99335091]=8.22483,[99335115]=-0.383255,[99335424]=-4.30017,[99335809]=-6.81383,[99336192]=2.82565,[99336243]=-12.9629,[99336600]=1.25613,[99359232]=0.940036,[99359616]=0.80576,[99359620]=0.562328,[99362688]=3.66405,[99362691]=-0.535439,[99363072]=-0.674634,[99363840]=1.68228,[99373440]=12.797,[99387264]=3.04192,[99390003]=-6.87339,[99390720]=-7.76912,[99391947]=-2.88849,[99409156]=-3.93651,[99437184]=7.00683,[99440644]=1.68438,[99440691]=1.25718,[99441024]=2.82817,[99441408]=-4.61218,[99441412]=0.194387,[99442178]=0.962074,[99442180]=-3.53742,[99445248]=-2.05372,[99445299]=-7.12874,[99445632]=-0.900871,[99445636]=0.684788,[99445683]=-0.0526476,[99446067]=-0.353705,[99446400]=-0.0465642,[99446784]=0.579497,[99446785]=3.53707,[99468672]=-8.10157,[99468677]=-6.10799,[99472896]=-0.0289886,[99533184]=25.3358,[99533187]=1.85311,[99533188]=-0.112793,[99533259]=10.6661,[99533568]=41.7114,[99533571]=-7.47666,[99533573]=11.2128,[99533592]=24.8648,[99533643]=3.7799,[99534720]=15.2158,[99534722]=7.5469,[99534723]=6.92725,[99538176]=4.94383,[99546699]=-4.17047,[99547008]=-14.5712,[99547032]=2.99016,[99547056]=1.08304,[99547059]=4.53858,[99547083]=-11.312,[99547392]=6.51238,[99547395]=1.94063,[99547416]=5.67605,[99547443]=-53.11,[99547776]=1.29386,[99547826]=-204.772,[99547827]=2.17356,[99547852]=-24.6795,[99548160]=-4.14564,[99548163]=-45.2064,[99548189]=3.94249,[99548208]=-6.28497,[99548211]=-40.4307,[99548544]=3.42227,[99548546]=3.79111,[99548549]=6.926,[99548595]=-59.6405,[99548597]=-20.0857,[99548619]=10.8165,[99551616]=5.80936,[99551667]=-41.0745,[99552000]=7.33922,[99552051]=-25.6595,[99552768]=10.3626,[99552843]=1.06247,[99553152]=-16.5215,[99553202]=-28.9222,[99553203]=4.09912,[99588864]=54.7244,[99588867]=-1.34258,[99588869]=5.96576,[99590016]=33.6574,[99590021]=4.26598,[99593472]=11.7079,[99602688]=-0.213955,[99602691]=1.20965,[99602692]=4.13219,[99602693]=4.41429,[99602739]=-17.2387,[99602762]=-3.70983,[99603840]=-1.66095,[99603843]=1.01763,[99603864]=1.26399,[99603890]=11.9317,[99603891]=-31.9843,[99607296]=-24.3965,[99607298]=-10.2468,[99607320]=1.82573,[99607347]=-34.3796,[99608448]=31.8478,[99608452]=-21.6982,[99643392]=15.0492,[99643776]=64.3049,[99643778]=1.39789,[99643780]=5.00752,[99643851]=14.6568,[99644160]=44.0361,[99644164]=-8.97329,[99644184]=5.72328,[99644188]=6.34395,[99644211]=29.0743,[99644235]=23.8277,[99644928]=18.2934,[99644932]=6.25423,[99644933]=3.25256,[99645312]=30.9567,[99645315]=3.86839,[99645317]=3.43285,[99645338]=0.691474,[99645362]=-3.9879,[99645387]=3.50466,[99648000]=8.32009,[99648051]=8.27849,[99648384]=17.1232,[99648768]=15.3261,[99648772]=3.17142,[99648792]=14.9101,[99648843]=0.191197,[99657216]=7.12517,[99657219]=1.53577,[99657602]=3.68841,[99657651]=5.26599,[99657675]=0.661773,[99657984]=-16.0143,[99657987]=-9.09853,[99658035]=6.78461,[99658059]=3.37122,[99658752]=5.61787,[99658803]=-46.2363,[99658826]=0.364394,[99658827]=-23.0627,[99659136]=13.6776,[99659138]=0.564881,[99659165]=3.28579,[99659187]=-12.6145,[99659211]=8.18401,[99659212]=0.962105,[99662208]=-2.68721,[99662283]=-13.4014,[99662592]=0.120538,[99662643]=1.30579,[99662667]=-5.98769,[99663360]=0.831702,[99663435]=13.5744,[99663768]=19.0297,[99663795]=0.799747,[99685248]=-0.598717,[99685296]=8.73865,[99685656]=-2.1171,[99685680]=-1.61775,[99686472]=-14.8972,[99686784]=-1.36884,[99686832]=0.585904,[99686833]=0.588889,[99686860]=-1.05631,[99689856]=-0.665873,[99689904]=-8.79219,[99689928]=-3.93759,[99691418]=1.76506,[99699456]=48.7899,[99699458]=-12.8593,[99699459]=4.58465,[99699460]=3.74364,[99699530]=4.72606,[99699532]=28.5239,[99700608]=6.84267,[99700611]=4.37777,[99700613]=2.5326,[99700659]=-0.837289,[99700683]=9.90886,[99701760]=6.80672,[99701765]=3.07167,[99703680]=9.69871,[99704064]=4.45529,[99704139]=-0.474275,[99713280]=-17.7104,[99713285]=0.842518,[99713355]=7.62434,[99714432]=-13.7719,[99714434]=11.6496,[99714436]=3.45627,[99714507]=-8.75562,[99715589]=5.33059,[99717888]=2.93734,[99717890]=-1.8446,[99717893]=1.36604,[99717912]=0.564578,[99717939]=1.38722,[99717963]=0.681487,[99717964]=-6.05812,[99719040]=14.8196,[99740928]=-68.7948,[99740979]=-6.02179,[99741000]=4.15103,[99741002]=1.76236,[99742080]=3.29882,[99742104]=1.4622,[99742128]=2.34793,[99742152]=-5.70184,[99745541]=-3.40412,[99745560]=4.07137,[99745608]=0.855735,[99753984]=0.762303,[99754368]=23.8932,[99754392]=24.7762,[99754418]=2.36105,[99754419]=1.77422,[99754443]=8.80872,[99754752]=22.4396,[99755520]=5.96692,[99755522]=-3.38089,[99755595]=5.32012,[99758981]=5.41112,[99759360]=0.981042,[99767859]=-20.5788,[99767883]=1.91141,[99768192]=1.4245,[99768216]=0.219292,[99768243]=-204.756,[99768267]=-1.8378,[99768576]=8.76255,[99768627]=1.36331,[99769035]=1.40819,[99769344]=-105.623,[99769368]=0.505628,[99769370]=4.10696,[99769395]=1.52707,[99769728]=-13.4316,[99769779]=-1.77249,[99772800]=-0.833634,[99772824]=-1.08975,[99772828]=0.818396,[99772850]=-28.4092,[99772875]=-0.963194,[99772876]=-1.37896,[99773184]=-12.4751,[99774384]=1.47941,[99795840]=0.59557,[99795864]=3.558,[99795888]=13.5795,[99795912]=0.818029,[99796299]=4.26698,[99796992]=7.77781,[99796997]=6.21614,[99797066]=-6.75487,[99800448]=-0.108061,[99800520]=5.21921,[99800856]=-2.58342,[99864960]=42.4449,[99865344]=22.625,[99865348]=3.09903,[99865368]=10.567,[99865732]=4.39349,[99866115]=-4.57487,[99866520]=11.6375,[99869952]=3.47759,[99871128]=7.13281,[99878400]=-16.6323,[99878451]=1.57724,[99878784]=9.66676,[99878788]=2.18374,[99878789]=13.6757,[99878808]=-12.1739,[99878835]=-14.2937,[99878836]=-28.5106,[99878858]=-0.63688,[99878859]=2.49632,[99879168]=3.24923,[99879172]=-12.177,[99879219]=15.4297,[99879220]=17.9322,[99879243]=2.80644,[99879552]=3.37067,[99879554]=-26.9523,[99879936]=10.8732,[99879938]=-204.772,[99879960]=4.11752,[99879984]=4.73131,[99879987]=5.00413,[99879988]=-2.06274,[99880011]=5.62123,[99880320]=-113.485,[99880323]=-23.7711,[99880324]=-1.51177,[99880325]=9.27091,[99880344]=0.456568,[99880346]=6.01943,[99880368]=3.0973,[99880371]=-15.7407,[99880394]=4.27517,[99880395]=2.03493,[99880396]=2.81275,[99881138]=8.25926,[99881477]=6.66987,[99883392]=-6.01019,[99883416]=-5.33072,[99883443]=1.22131,[99883467]=6.55759,[99883776]=4.69967,[99883779]=2.07229,[99883800]=-0.788303,[99883827]=-39.9542,[99883851]=2.25086,[99884211]=-7.66774,[99884235]=-15.8631,[99884549]=6.35833,[99884595]=-17.7307,[99884596]=0.956367,[99884619]=-5.78248,[99884928]=16.9026,[99884976]=-0.897401,[99884979]=-41.7204,[99907588]=1.63541,[99920640]=49.6029,[99920645]=9.13649,[99921408]=8.28509,[99921792]=3.4487,[99921796]=2.59245,[99922944]=8.8893,[99925248]=-2.50364,[99934464]=-46.6942,[99934515]=3.67637,[99935616]=-18.1296,[99935618]=4.66243,[99935620]=2.33764,[99935667]=2.00288,[99936819]=5.46182,[99939072]=10.9703,[99939077]=1.03004,[99939125]=6.52161,[99940224]=8.35834,[99940275]=-10.1804,[99963268]=5.86456,[99975552]=6.14115,[99975576]=26.6661,[99975603]=8.2737,[99975936]=40.1061,[99975964]=16.7515,[99975987]=6.34435,[99976011]=15.7713,[99976320]=10.7429,[99976704]=-7.77994,[99976707]=2.87226,[99976708]=1.72542,[99976728]=4.97693,[99976755]=5.27777,[99976778]=-10.3347,[99977088]=10.1756,[99977092]=-62.881,[99977139]=3.9426,[99977861]=8.32389,[99978244]=6.05709,[99980160]=4.33949,[99980211]=6.29677,[99980235]=12.513,[99980544]=24.3466,[99980570]=7.62703,[99980619]=24.5548,[99981312]=8.10783,[99981314]=3.26845,[99981387]=5.17844,[99981696]=13.3381,[99981720]=4.26301,[99981724]=2.53542,[99988992]=-5.04491,[99989376]=-1.55298,[99989380]=4.58035,[99989400]=2.09178,[99989427]=-37.1383,[99989450]=0.764738,[99989451]=-17.2769,[99989452]=-29.7108,[99989760]=-13.0387,[99989762]=11.1778,[99989811]=13.5223,[99989812]=-9.12112,[99989835]=-3.04437,[99990552]=2.03694,[99990579]=2.22058,[99990603]=6.25461,[99990912]=7.25692,[99990915]=-20.2618,[99990986]=-24.1591,[99991685]=7.5599,[99992064]=7.01576,[99993984]=-2.08354,[99994008]=-9.91591,[99994059]=-16.2786,[99994368]=3.96748,[99994371]=0.234016,[99994419]=-7.81164,[99994443]=5.04792,[99994826]=-5.40535,[99994827]=-4.08497,[99995136]=-19.7241,[99995187]=-14.2082,[100016664]=3.09764,[100016712]=0.25306,[100017024]=4.49065,[100017072]=-3.78724,[100017456]=2.61841,[100017840]=5.74807,[100018224]=-0.532781,[100018561]=9.21142,[100018584]=-2.32334,[100022016]=2.82583,[100022064]=-7.47242,[100022452]=-5.81826,[100031232]=43.7512,[100031235]=0.923176,[100031307]=6.76709,[100032384]=4.11199,[100032388]=-4.21312,[100032459]=4.5269,[100035840]=14.3433,[100035891]=6.13046,[100036992]=-10.8782,[100036994]=2.12751,[100045056]=-37.824,[100045060]=-20.9591,[100045104]=1.70168,[100045131]=-4.15059,[100045132]=-0.875539,[100046208]=-1.41146,[100046259]=0.936324,[100046282]=3.37077,[100046283]=7.62151,[100049664]=-13.7019,[100049739]=5.1401,[100050817]=-14.4591,[100050891]=3.01799,[100050892]=2.02091,[100072392]=1.92073,[100072704]=1.23095,[100072728]=-5.06061,[100072752]=4.56447,[100072776]=0.636846,[100073544]=2.47638,[100073856]=13.0864,[100073860]=1.57428,[100073906]=-1.10482,[100073928]=3.26006,[100073931]=4.30453,[100075008]=0.117281,[100077312]=8.081,[100077336]=0.607434,[100077360]=5.31017,[100077384]=10.2263,[100077389]=2.86923,[100078465]=-7.71542,[100086144]=7.80005,[100086528]=16.2542,[100086579]=7.10151,[100087296]=4.23027,[100087298]=15.9744,[100087300]=4.8062,[100087301]=20.4018,[100087370]=19.4434,[100087680]=-1.08528,[100087683]=1.31784,[100088448]=11.0892,[100088452]=6.69716,[100090752]=10.8627,[100090755]=11.6722,[100091904]=5.6794,[100092288]=7.43886,[100099586]=2.04904,[100099968]=3.13858,[100100019]=-151.448,[100100043]=-43.3382,[100100352]=-24.102,[100100376]=-1.64397,[100100736]=-5.15839,[100101120]=5.61441,[100101123]=1.22398,[100101124]=4.15657,[100101125]=2.28311,[100101171]=3.59934,[100101194]=8.01053,[100101195]=3.06179,[100101504]=5.90595,[100101555]=-0.166163,[100101579]=4.60888,[100104576]=-7.99846,[100104600]=-2.17727,[100104627]=-8.83603,[100104960]=-3.97264,[100105011]=-0.539622,[100105035]=-0.243912,[100105728]=-2.83747,[100105731]=-0.0544976,[100106114]=1.97421,[100127304]=-27.3878,[100127616]=17.3463,[100127664]=4.28653,[100127688]=3.43481,[100128000]=1.22799,[100128048]=3.83288,[100128072]=-12.1108,[100128768]=1.09089,[100128816]=10.2452,[100128820]=1.86292,[100128840]=3.6162,[100131841]=-0.0646151,[100132272]=3.59306,[100132296]=5.03305,[100132608]=-9.92005,[100133040]=-1.17798,[100133424]=0.42664,[100196356]=10.2878,[100197120]=10.8052,[100197891]=6.19707,[100198272]=4.0713,[100198275]=4.60044,[100210611]=5.08087,[100210635]=-133.933,[100210944]=3.10999,[100210995]=9.29628,[100211328]=1.8812,[100211403]=-5.23734,[100211712]=2.42182,[100211762]=-2.8111,[100212097]=-4.72122,[100212099]=-20.505,[100212144]=2.71278,[100212147]=-0.408392,[100214859]=-26.7525,[100215168]=-10.272,[100215552]=4.21542,[100215576]=5.32935,[100215603]=4.1828,[100215960]=-3.25008,[100216706]=4.6238,[100239360]=-10.9339,[100252416]=14.9519,[100252417]=6.16068,[100252421]=6.04346,[100253568]=-1.86748,[100266240]=4.58717,[100266288]=3.23009,[100266291]=1.73136,[100267392]=1.23515,[100267395]=-0.20344,[100267396]=-0.32322,[100267443]=-8.23313,[100270848]=1.7906,[100270923]=-8.34682,[100272075]=-6.44413,[100306944]=6.5925,[100307328]=9.36422,[100307712]=9.77265,[100308480]=10.1194,[100308555]=6.97184,[100308864]=11.1801,[100308868]=1.78507,[100308869]=4.98936,[100312320]=14.2394,[100312324]=-2.0867,[100320768]=2.97554,[100320819]=1.51965,[100321152]=-15.85,[100321203]=2.6341,[100321227]=1.12336,[100321536]=1.90808,[100322304]=-1.11136,[100322355]=-153.57,[100322379]=-31.4437,[100322688]=-16.7303,[100322739]=-23.7808,[100322741]=-0.524223,[100325760]=1.42965,[100325784]=-6.46857,[100326144]=-6.75952,[100326195]=1.06316,[100326912]=-9.09146,[100326963]=-0.714369,[100326986]=-11.5974,[100348464]=1.07875,[100348800]=-0.478477,[100348848]=8.23336,[100349184]=1.95442,[100349256]=0.877604,[100349952]=-1.83688,[100349957]=2.93804,[100350000]=0.418368,[100350004]=-27.524,[100350024]=-16.2722,[100350336]=-12.2385,[100353408]=-6.62618,[100353432]=-0.105037,[100353459]=-20.1021,[100363008]=12.9029,[100364160]=6.65455,[100376832]=0.771826,[100381440]=-7.00486,[100381515]=-7.32991,[100382592]=2.398,[100382596]=3.13395,[100386048]=1.44728,[100405682]=0.635367,[100409088]=-5.20207,[100417920]=23.513,[100417994]=3.44727,[100417995]=4.34244,[100418304]=5.14797,[100418308]=7.94916,[100419072]=2.89293,[100419458]=1.80954,[100422528]=8.62535,[100431411]=-49.4092,[100431747]=1.13167,[100431818]=0.423364,[100431819]=0.421921,[100431820]=0.835237,[100432128]=3.34724,[100432132]=1.58971,[100432896]=4.69664,[100432920]=-0.270427,[100433285]=-0.232156,[100436352]=-17.2991,[100436353]=-3.76856,[100436403]=-0.95738,[100436736]=-11.1901,[100436787]=2.22421,[100437120]=-0.913107,[100437505]=2.40715,[100459008]=-25.1853,[100459056]=1.5106,[100459392]=2.59574,[100459397]=0.101997,[100459440]=4.08667,[100459443]=1.12518,[100459824]=0.773389,[100460160]=-26.0716,[100460186]=-34.7084,[100460544]=2.33059,[100460549]=-115.311,[100460568]=-34.3475,[100460569]=1.42269,[100460592]=-86.5168,[100464000]=6.99116,[100464049]=3.83128,[100464072]=2.98761,[100464384]=2.53667,[100488576]=1.90004,[100528896]=6.18126,[100528899]=1.00793,[100530049]=2.26607,[100530816]=3.85865,[100533120]=20.6888,[100533504]=4.67295,[100534656]=7.85968,[100541952]=-24.5707,[100542005]=2.89787,[100542336]=-66.8101,[100542387]=1.90893,[100542389]=1.75511,[100542720]=-17.2543,[100542771]=-9.35143,[100543105]=-0.281611,[100543108]=-6.83597,[100543488]=1.17789,[100543490]=-18.9348,[100543539]=0.167805,[100543872]=2.43854,[100543874]=-0.4691,[100543876]=-5.17402,[100543877]=7.22291,[100543899]=-64.9493,[100543923]=-9.0718,[100546611]=-1.70602,[100546944]=-13.399,[100546968]=-13.6631,[100546993]=-2.66298,[100546995]=-3.29418,[100547019]=0.806072,[100547328]=-7.72977,[100547352]=3.02106,[100547763]=-3.93588,[100548096]=0.354854,[100548147]=-0.0504663,[100548480]=3.17605,[100548531]=4.19399,[100551936]=1.93205,[100551987]=2.56627,[100570368]=-8.11564,[100584192]=11.6447,[100584197]=4.69299,[100585349]=-33.6884,[100597636]=-115.321,[100598016]=-42.6899,[100598067]=-67.5086,[100598091]=1.71436,[100599168]=1.25736,[100599219]=-7.32345,[100602240]=1.10892,[100602624]=5.60895,[100602648]=2.87769,[100603467]=-1.02677,[100626816]=13.0499,[100626820]=-1.07491,[100639104]=15.1967,[100639106]=1.31082,[100639488]=5.70982,[100639491]=1.16493,[100640256]=-26.7982,[100640640]=-2.60321,[100640645]=0.375095,[100643712]=31.7595,[100644096]=19.7557,[100644864]=1.34588,[100645251]=-6.16768,[100652545]=-4.1674,[100652928]=-28.5136,[100652931]=-22.3185,[100653003]=-115.324,[100653312]=-195.069,[100653316]=-27.8947,[100653363]=2.28916,[100653387]=-38.714,[100654080]=-20.9422,[100654081]=3.62259,[100654082]=1.5496,[100654085]=8.93982,[100654130]=1.24661,[100654131]=-16.1078,[100654133]=0.93715,[100654154]=4.63385,[100654155]=0.923304,[100654464]=-71.8168,[100654467]=3.99785,[100654539]=-3.87786,[100657536]=-0.172222,[100657537]=-2.28291,[100657560]=-2.38928,[100657587]=-10.3481,[100657611]=-1.56855,[100657920]=-2.54642,[100658688]=-10.7007,[100658762]=-35.0127,[100658763]=-39.0563,[100680576]=-6.44983,[100680600]=3.67527,[100680624]=-16.3535,[100680648]=3.91796,[100680960]=-7.05586,[100680984]=-204.751,[100681008]=5.47782,[100681032]=6.53381,[100681728]=8.28357,[100681730]=-24.5232,[100681776]=-16.0231,[100682112]=2.70255,[100682160]=-18.3151,[100682930]=7.18554,[100685208]=0.189983,[100685232]=3.80481,[100685568]=0.349614,[100685640]=0.287322,[100686360]=0.0400514,[100686384]=1.88731,[100686387]=-4.00478,[100686408]=-2.54096,[100686720]=-26.6555,[100686768]=0.00128148,[100689864]=-15.8656,[100699392]=10.0125,[100699394]=5.93066,[100708608]=2.54187,[100709760]=-15.5445,[100709765]=3.23793,[100709784]=3.02598,[100709835]=-21.2278,[100713216]=3.44186,[100714443]=-11.7429,[100736280]=0.0789889,[100737024]=2.17852,[100737408]=1.3935,[100737412]=1.862,[100737432]=2.47506,[100737456]=1.8932,[100737480]=1.43197,[100737482]=1.09243,[100740912]=6.87753,[100749696]=-1.42013,[100750848]=-1.12185,[100750852]=4.03549,[100751232]=-1.29577,[100752000]=5.08822,[100752005]=4.89955,[100754304]=3.44206,[100755456]=-8.18111,[100763136]=2.10366,[100763520]=-61.5273,[100763544]=-67.1724,[100763568]=-65.8799,[100763571]=0.163998,[100763904]=0.745244,[100764288]=3.53284,[100764672]=5.74722,[100764675]=9.08718,[100764747]=-21.7688,[100765056]=-140.972,[100767795]=-3.61001,[100768128]=0.010718,[100768203]=-1.19237,[100768563]=-2.21467,[100768587]=-1.55018,[100768898]=-0.0336493,[100769280]=-19.3236,[100769331]=-57.8047,[100769355]=-3.72934,[100769715]=-0.0889812,[100769740]=-15.6116,[100772787]=-2.25835,[100791168]=-10.7773,[100791192]=2.26577,[100791240]=-211.73,[100791554]=-0.632541,[100792320]=-2.37607,[100792322]=-22.571,[100792324]=-3.89968,[100792344]=-33.463,[100792346]=1.46567,[100792368]=-183.152,[100792369]=5.01339,[100792392]=1.41737,[100792709]=3.27723,[100792752]=-9.68065,[100792776]=2.26635,[100795776]=-22.2674,[100795777]=-3.5172,[100795824]=-3.64378,[100796160]=-2.93943,[100796930]=-27.5481,[100797000]=-26.8206,[100820352]=4.79817,[100820353]=-5.21498,[100824960]=3.50431,[100873728]=-153.668,[100874112]=-0.665896,[100874117]=-87.6735,[100874163]=2.35149,[100874496]=7.49748,[100874520]=-65.8121,[100874547]=2.33528,[100874955]=-6.94119,[100875265]=0.117813,[100875269]=0.017096,[100875339]=-18.5467,[100875653]=0.192544,[100875699]=-25.1451,[100878336]=1.5975,[100878387]=0.527715,[100878720]=-2.84148,[100879104]=-9.35128,[100879108]=-11.3682,[100879155]=-0.204715,[100879538]=-4.29263,[100880261]=-4.51072,[100901424]=0.641426,[100902528]=-15.5451,[100902936]=-14.5334,[100907904]=-1.46372,[100915968]=11.1443,[100929792]=-0.00563845,[100930613]=-9.3413,[100930944]=-14.3641,[100930946]=-10.2229,[100930949]=-0.0198027,[100930995]=2.69742,[100930997]=5.81135,[100931020]=0.779084,[100934448]=5.2389,[100934451]=-3.78157,[100958645]=0.0545078,[100971264]=-2.35592,[100971267]=-3.10092,[100984704]=0.825285,[100984755]=-21.3794,[100985088]=-9.61565,[100985856]=0.060717,[100986291]=3.56006,[100989312]=1.30627,[101012376]=-204.766,[101012400]=0.0599104,[101013504]=0.290355,[101013528]=-20.6791,[101016960]=1.74824,[101081472]=0.441088,[101095296]=-16.0706,[101095371]=-37.1018,[101124096]=0.0123854,[101124144]=-25.7941,[101124528]=1.05788,[101127576]=5.21275,[101127600]=-15.1122,[101127624]=1.9092,[101155584]=2.15649,[101156736]=2.31805,[101192448]=1.35765,[101193216]=0.529178,[101205504]=-71.1088,[101205509]=-86.5528,[101205579]=-27.1109,[101205888]=-0.407301,[101205890]=0.819745,[101205917]=-7.31697,[101205939]=-9.71286,[101205963]=-9.57598,[101206272]=-116.971,[101207040]=-14.9949,[101207041]=-93.3656,[101207091]=-11.7004,[101207424]=-45.0098,[101207425]=-8.80824,[101207427]=-6.63822,[101207499]=-35.9151,[101210496]=1.62648,[101210497]=0.0156344,[101210499]=-0.0256419,[101210547]=-10.875,[101210931]=1.21345,[101210955]=-0.0261614,[101211648]=1.70014,[101211650]=0.46304,[101211699]=-1.32947,[101211723]=3.54152,[101212083]=2.43157,[101212107]=3.27183,[101215179]=-6.76945,[101215488]=-8.98314,[101233153]=-17.1618,[101238528]=0.0589415,[101239296]=7.50544,[101239682]=5.77089,[101239728]=3.22,[101252352]=2.60041,[101261568]=-76.0181,[101261619]=-0.503856,[101262336]=-115.279,[101262720]=-26.956,[101262725]=-2.14801,[101262795]=-5.01001,[101266176]=-5.08277,[101266227]=3.76551,[101267019]=4.32051,[101267379]=-5.30393,[101294976]=-1.74482,[101303040]=6.20038,[101308800]=3.33901,[101316096]=-46.0477,[101316480]=-28.9392,[101316504]=-153.668,[101316505]=0.940577,[101316507]=-9.16351,[101316531]=-16.9187,[101316555]=0.480451,[101316915]=-5.45304,[101317248]=-4.3042,[101317632]=-153.613,[101317636]=0.635924,[101317656]=-28.521,[101317683]=-10.083,[101320704]=-2.23475,[101321088]=-20.724,[101321163]=-8.18891,[101321472]=0.897843,[101322240]=-4.41808,[101326155]=-5.10848,[101343768]=0.369646,[101344128]=0.988441,[101344132]=-21.7624,[101344512]=-3.49835,[101344968]=9.79808,[101345280]=-2.94503,[101348736]=0.115672,[101349168]=1.90353,[101349888]=2.50861,[101349889]=-2.40238,[101349891]=-7.07566,[101349936]=-9.39126,[101350272]=-4.50299,[101350274]=9.86064,[101350321]=-2.28646,[101353344]=-11.9335,[101372160]=-3.82002,[101400985]=1.70253,[101427531]=3.04304,[101427842]=-0.277099,[101427891]=-0.237162,[101428224]=1.61324,[101428227]=-15.5842,[101431680]=-8.18169,[101432139]=-6.65707,[101436288]=-6.53202,[101454720]=1.26996,[101454722]=-22.8408,[101454792]=2.37999,[101455104]=1.70119,[101455488]=-6.86325,[101455872]=-10.3621,[101455874]=1.03616,[101455877]=2.90366,[101455896]=6.91361,[101455944]=-13.7714,[101456256]=4.03346,[101456259]=-17.1343,[101458944]=-4.77233,[101459016]=-0.0471335,[101459400]=-11.7339,[101459712]=-20.6256,[101460528]=0.0904942,[101487360]=3.12209,[101487435]=-0.0488794,[101488514]=-1.04737,[101511552]=-9.09956};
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
