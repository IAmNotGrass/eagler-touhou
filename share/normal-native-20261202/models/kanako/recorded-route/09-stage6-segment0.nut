local practice_code=0;
local practice_stage=6,practice_slot=1,practice_native=true;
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
local wait_for=1507;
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
local AE_TARGET=6;
local AE_PRACTICE=false;
local AE_LAST_STAGE=7;
local AE_WIN="kanako_stage6_win";
local AE_NEXT="kanako_stage7";
local AE_ENDING="ending/kanako";
local AE_SEED=2136643;
local AE_EPSILON=0.25;
local AE_ALLOWED=0;
local AE_NEAR=155;
local AE_FAR=300;
local AE_DURATION=30;
local AE_CHARGE=96;
local AE_CAUTION=70;
local AE_CRITICAL=40;
local AE_GUARD=true;
local AE_PALETTE=[0,1,2,3,4,5];
local AE_CHECKPOINT={["stage"]=5.0,["phase"]=4.0,["ehp"]=-2.0,["emax"]=168.0,["hp"]=30.0,["shield"]=3.0,["water"]=250.0,["water_max"]=1000.0,["stock"]=0.0,["energy"]=0.0,["enabled"]=0.0,["event"]="kanako_stage5_win",["continues"]=0.0,["px"]=296.0,["py"]=488.15,["ex"]=500.0,["ey"]=251.168,["com"]=0.0,["attack"]=0.0,["frame"]=51240};
local AE_EVALUATION=false;
local AE_Q={[191112243]=7.45782,[191112576]=14.8013,[191112627]=13.9965,[191113728]=17.0829,[191113779]=-9.02882,[191168256]=6.12833,[191222784]=-0.595002,[191222787]=11.8054,[191222833]=-2.33872,[191222835]=4.40083,[191222837]=3.33212,[191222859]=9.97019,[191223168]=25.0158,[191223169]=5.90437,[191223173]=12.8639,[191223192]=13.7348,[191223194]=3.93416,[191223219]=9.4704,[191223243]=4.85065,[191223552]=49.7217,[191223553]=6.9222,[191223603]=14.2364,[191223937]=5.93581,[191223960]=7.36188,[191224011]=3.96653,[191224344]=9.1371,[191224371]=3.5378,[191224728]=19.6507,[191224755]=8.31808,[191224779]=24.7562,[191250432]=11.1663,[191251200]=19.8846,[191251224]=3.43983,[191251248]=15.1668,[191251272]=4.91638,[191278464]=4.02266,[191278848]=1.59445,[191278899]=4.04868,[191333376]=30.5469,[191333378]=16.5953,[191333379]=-4.38783,[191333380]=2.93951,[191333381]=-2.27154,[191333400]=15.5009,[191333404]=8.65233,[191333405]=8.13125,[191333451]=-5.96526,[191333760]=80.8892,[191333762]=14.098,[191333763]=32.0533,[191333764]=0.297371,[191333784]=16.6123,[191333811]=14.4392,[191333812]=4.52231,[191333835]=3.61594,[191334144]=38.3867,[191334146]=23.7773,[191334168]=37.3505,[191334170]=4.32126,[191334195]=6.08498,[191334219]=8.3294,[191334528]=25.3144,[191334531]=4.2458,[191334552]=-6.07918,[191334553]=-10.8473,[191334577]=3.45309,[191334603]=4.4196,[191334912]=33.6118,[191334913]=8.94243,[191334914]=32.3869,[191334915]=16.551,[191334917]=20.3276,[191334961]=25.1345,[191334963]=2.85231,[191335296]=33.6487,[191335299]=15.3467,[191335300]=3.55263,[191361408]=21.5428,[191361456]=3.72617,[191361792]=2.5968,[191361840]=14.6534,[191362176]=9.67229,[191362944]=12.6953,[191443968]=1.88872,[191444016]=2.51132,[191444019]=-20.0784,[191444352]=55.4082,[191444353]=1.64652,[191444354]=9.86567,[191444356]=3.4779,[191444403]=12.2221,[191444787]=12.5296,[191444788]=9.54542,[191445172]=3.13891,[191501235]=4.14694,[191554560]=13.925,[191554561]=10.5265,[191554563]=3.43345,[191554565]=13.2147,[191554584]=13.764,[191554634]=5.171,[191554944]=56.5045,[191554945]=5.90353,[191554946]=1.40721,[191554947]=2.01761,[191554948]=-5.93881,[191554970]=3.60698,[191554995]=13.7237,[191555019]=26.1868,[191555020]=5.36545,[191555328]=5.04959,[191555379]=4.02414,[191555403]=1.95313,[191555712]=7.38186,[191555715]=9.69949,[191555736]=-3.03056,[191555740]=-2.06383,[191555764]=5.1389,[191556096]=69.3018,[191556099]=2.019,[191556171]=7.39882,[191556483]=12.3161,[191556531]=3.59556,[191582208]=14.2218,[191582592]=56.8065,[191610648]=5.98373,[191610699]=5.22642,[191665152]=14.9911,[191665154]=1.62075,[191665157]=1.80987,[191665176]=7.49495,[191665179]=-10.111,[191665180]=4.14624,[191665204]=-10.7081,[191665227]=4.83892,[191665536]=61.3627,[191665538]=5.24231,[191665539]=13.6931,[191665540]=11.9361,[191665541]=2.09634,[191665560]=12.2845,[191665561]=7.63625,[191665564]=2.52205,[191665586]=1.16241,[191665587]=25.2912,[191665611]=16.653,[191665612]=0.699481,[191665920]=37.0663,[191665925]=7.31516,[191665944]=1.46601,[191665971]=4.75176,[191665995]=1.14771,[191666304]=26.9148,[191666306]=4.74903,[191666307]=4.56203,[191666308]=10.5704,[191666309]=5.20834,[191666355]=9.96716,[191666688]=75.1959,[191666689]=17.0376,[191666691]=2.07379,[191666692]=-1.36835,[191666693]=12.8707,[191666712]=29.7205,[191666741]=2.26017,[191666763]=11.7617,[191667072]=15.6932,[191667123]=5.77388,[191692800]=4.32392,[191692803]=6.83137,[191693208]=16.4342,[191693568]=18.6478,[191694336]=7.15202,[191694338]=9.39882,[191694385]=5.46621,[191777304]=6.95161,[191886336]=2.16722,[191886337]=12.5942,[191886720]=49.5399,[191886744]=5.72353,[191887109]=3.43209,[191887128]=17.1101,[191887488]=3.20503,[191887872]=5.60875,[191888256]=3.8178,[191942400]=28.873,[191942403]=5.74794,[191996928]=38.5447,[191996929]=6.70119,[191996930]=-7.88437,[191997312]=19.7215,[191997336]=5.39297,[191997696]=7.56459,[191997700]=5.03912,[191998080]=11.3827,[191998083]=2.8853,[191998104]=2.91275,[191998131]=-13.7518,[191998464]=29.489,[191998489]=20.1194,[191998539]=25.1258,[191998540]=19.8218,[191998848]=3.27473,[191998850]=5.59548,[191998872]=6.32529,[191998923]=4.32605,[192107520]=11.8228,[192107522]=4.83232,[192107904]=12.0446,[192107905]=4.37749,[192107907]=4.69144,[192108672]=9.82194,[192109056]=4.61566,[192218112]=1.52388,[192218163]=9.00406,[192218496]=35.72,[192218499]=0.990481,[192218501]=2.97444,[192218880]=44.444,[192218881]=5.96323,[192218884]=1.79366,[192218885]=3.10769,[192219648]=18.4971,[192219672]=3.53227,[192220032]=4.95248,[192220034]=2.42511,[192245760]=14.4502,[192246144]=39.8172,[192273792]=2.58724,[192274176]=5.35272,[192328704]=27.4613,[192328705]=4.36818,[192328706]=1.72764,[192328707]=5.61396,[192328708]=3.85093,[192328728]=6.62097,[192328755]=19.4394,[192329088]=51.021,[192329091]=-5.6312,[192329092]=3.21495,[192329112]=8.02927,[192329117]=4.34199,[192329162]=5.56359,[192329472]=14.0235,[192329477]=7.64995,[192329521]=3.42586,[192329523]=1.18369,[192329547]=8.24387,[192329856]=13.4465,[192329857]=3.89663,[192329858]=4.5878,[192329859]=4.84254,[192329861]=8.17201,[192330240]=18.6887,[192330244]=2.45347,[192330264]=3.5971,[192356784]=14.4311,[192551040]=1.94263,[192551424]=4.27818,[192661632]=2.79528,[192771456]=2.03586,[192881664]=8.37472,[192882048]=8.92469,[192882049]=1.55737,[192882099]=1.92782,[192883200]=20.9296,[192909696]=7.49843,[192909768]=10.9982,[192937344]=4.74069,[192992256]=6.74471,[192992640]=4.63524,[192992664]=1.2479,[192993408]=7.43002,[193019909]=5.6988,[193099392]=5.29175,[193116723]=-12.5137,[193116747]=-6.15062,[193117056]=8.08413,[193117107]=-8.6385,[193117491]=-8.15838,[193208835]=9.08042,[193208836]=6.90927,[193209984]=5.18416,[193213824]=19.3552,[193223883]=4.85568,[193224192]=0.183675,[193224243]=1.38646,[193224266]=0.252769,[193227264]=7.42015,[193227315]=13.6786,[193227648]=16.3707,[193227653]=6.11273,[193227698]=12.2716,[193227699]=28.4296,[193227723]=12.998,[193228032]=12.3336,[193228083]=15.865,[193228085]=9.6372,[193228107]=4.51169,[193228416]=22.5276,[193228467]=-13.5315,[193228468]=4.68968,[193228851]=-8.55733,[193229184]=1.63243,[193229232]=-6.44996,[193229259]=-0.223308,[193251912]=9.55796,[193255298]=14.3644,[193266077]=24.0226,[193278720]=6.30394,[193279896]=1.46952,[193283328]=3.51732,[193283379]=3.50056,[193284480]=3.57117,[193284529]=7.66094,[193319424]=7.62022,[193320194]=11.9214,[193320576]=29.8594,[193320578]=25.6913,[193320581]=8.27258,[193320960]=18.1047,[193321344]=29.4294,[193321347]=14.1344,[193321349]=18.3298,[193324416]=22.8121,[193325184]=37.5421,[193325568]=61.073,[193325572]=19.9284,[193333248]=16.6186,[193333299]=6.68464,[193333632]=6.66509,[193333637]=3.25838,[193333656]=16.2716,[193333707]=8.31669,[193334016]=16.7692,[193334400]=5.21966,[193334401]=-8.38253,[193334403]=18.7446,[193334405]=3.73374,[193334475]=-10.8663,[193334784]=42.3175,[193334789]=3.91509,[193334808]=4.93545,[193334837]=22.4123,[193334859]=7.51967,[193334860]=-6.22963,[193335218]=6.39449,[193337856]=44.2651,[193337859]=9.45342,[193337880]=-6.2813,[193337907]=9.44459,[193337931]=16.4508,[193338240]=75.6588,[193338241]=9.69519,[193338243]=8.67637,[193338245]=9.01037,[193338264]=27.8946,[193338267]=5.00475,[193338291]=15.1006,[193338315]=17.9145,[193338624]=48.9298,[193338677]=11.6306,[193338699]=18.9291,[193339008]=19.2679,[193339010]=2.92749,[193339011]=2.70823,[193339012]=3.95824,[193339059]=2.78396,[193339083]=-11.5923,[193339392]=22.9369,[193339397]=5.0822,[193339419]=2.89827,[193339443]=14.4884,[193339445]=5.14128,[193339467]=-6.25722,[193339776]=7.39236,[193339827]=5.77805,[193362052]=6.87017,[193362096]=4.95791,[193362817]=12.5465,[193365504]=10.6084,[193365893]=10.9462,[193367040]=9.5081,[193435776]=14.9002,[193444995]=-8.52957,[193445040]=-11.329,[193445376]=3.68045,[193445451]=-14.5141,[193445762]=0.502342,[193448448]=6.72216,[193448472]=-4.84488,[193448499]=8.83748,[193448832]=16.1143,[193448836]=2.2021,[193448883]=-4.34975,[193448884]=-8.26711,[193448907]=0.44854,[193449216]=1.89255,[193449240]=11.606,[193449267]=1.58643,[193449984]=8.26426,[193449989]=6.60328,[193450033]=5.97212,[193450035]=6.83453,[193450036]=-10.1615,[193450058]=-6.63387,[193450368]=3.23604,[193504128]=4.82138,[193504512]=6.18542,[193504563]=2.53896,[193540608]=32.8053,[193541761]=2.29133,[193542144]=16.5088,[193542146]=21.6392,[193542148]=1.72137,[193545600]=26.7072,[193546368]=38.1588,[193546752]=67.5528,[193554432]=7.07541,[193554456]=6.82118,[193554507]=4.83646,[193554891]=3.93828,[193555200]=3.83296,[193555201]=3.50795,[193555251]=4.03466,[193555658]=1.75047,[193555659]=-14.3839,[193555968]=3.91109,[193555994]=13.0597,[193556019]=2.58321,[193556043]=4.65106,[193556352]=4.23047,[193559040]=23.1121,[193559044]=0.540112,[193559045]=6.14523,[193559091]=11.506,[193559115]=13.7613,[193559424]=52.1527,[193559427]=4.27306,[193559429]=6.78892,[193559448]=12.1781,[193559475]=30.8789,[193559499]=-10.9792,[193559808]=19.8206,[193559812]=15.0136,[193559813]=26.0471,[193559832]=11.4728,[193559835]=0.690334,[193559859]=21.2193,[193559883]=2.62471,[193560192]=8.98407,[193560194]=-6.26864,[193560195]=3.48405,[193560196]=5.24071,[193560197]=12.7574,[193560240]=9.94373,[193560243]=4.02341,[193560266]=2.22842,[193560267]=7.5512,[193560576]=27.9349,[193560577]=6.84598,[193560581]=-1.15381,[193560624]=3.77749,[193560627]=14.1551,[193560650]=13.0984,[193560651]=3.83046,[193560960]=9.66841,[193561011]=9.00185,[193561035]=1.70651,[193582080]=13.2494,[193583619]=7.27408,[193587072]=14.1946,[193587073]=8.58036,[193587120]=11.6082,[193587888]=15.6535,[193615104]=10.0647,[193615107]=2.25776,[193615128]=1.97315,[193615155]=6.77199,[193615179]=6.60153,[193616256]=6.71041,[193616261]=9.07121,[193616280]=-0.528015,[193616304]=5.41197,[193639320]=6.5273,[193651200]=22.6093,[193651584]=28.124,[193651635]=9.10074,[193652352]=9.38503,[193652355]=3.80031,[193652356]=1.86155,[193652736]=44.0605,[193653122]=15.2478,[193655808]=38.0648,[193655812]=19.3955,[193656192]=34.1331,[193656576]=54.7797,[193656960]=70.8104,[193656965]=10.4431,[193656986]=6.39257,[193657344]=88.9453,[193665024]=8.66477,[193665075]=-2.48684,[193665408]=24.1941,[193665411]=-5.44871,[193665459]=4.92931,[193665792]=21.1008,[193666176]=14.2956,[193666227]=0.354236,[193666251]=-10.7981,[193666560]=6.03292,[193666562]=-0.0308042,[193666563]=1.45363,[193666564]=15.2969,[193666565]=5.67973,[193666584]=14.1611,[193666611]=-3.41675,[193666612]=8.12341,[193666635]=5.77036,[193666636]=-4.62127,[193666944]=3.39918,[193666948]=2.02838,[193666949]=4.48667,[193666968]=2.34141,[193667020]=4.81923,[193669632]=54.1808,[193669633]=10.5648,[193669634]=15.2292,[193669635]=-5.61226,[193669636]=5.80732,[193669656]=10.1396,[193669683]=42.2913,[193669685]=12.0587,[193669706]=-7.84203,[193669707]=5.89666,[193670016]=47.2511,[193670017]=11.978,[193670018]=21.4093,[193670019]=5.59016,[193670020]=20.61,[193670021]=14.0034,[193670040]=17.539,[193670045]=3.49835,[193670065]=9.8074,[193670067]=26.9334,[193670068]=25.7108,[193670090]=3.53517,[193670091]=10.4234,[193670400]=62.8737,[193670402]=27.8321,[193670404]=6.31419,[193670405]=6.88178,[193670451]=9.67184,[193670453]=9.59057,[193670474]=-1.83084,[193670475]=15.0072,[193670784]=31.3126,[193670785]=12.4005,[193670787]=5.707,[193670788]=7.09722,[193670789]=18.3907,[193670808]=6.9733,[193670812]=9.31465,[193670835]=-1.13829,[193671168]=55.883,[193671169]=20.9996,[193671170]=27.4579,[193671171]=-2.64168,[193671172]=6.82258,[193671192]=1.83231,[193671196]=1.41267,[193671219]=10.1369,[193671221]=13.6872,[193671242]=7.45812,[193671243]=4.3038,[193671552]=45.7471,[193671554]=4.03995,[193671576]=-1.78588,[193671581]=4.60086,[193671600]=6.06317,[193671602]=-12.334,[193671604]=-3.22855,[193671627]=-6.86284,[193692672]=10.0953,[193692744]=7.68485,[193693824]=3.41928,[193693827]=4.51309,[193697280]=23.7959,[193697664]=5.97862,[193697667]=8.33418,[193697688]=19.6203,[193698048]=8.47434,[193698432]=7.50473,[193698816]=18.7954,[193698817]=8.02461,[193698821]=7.8463,[193766784]=14.7628,[193767936]=17.2398,[193876992]=11.2527,[193878528]=14.316,[193891659]=9.86093,[193946880]=7.21932,[193946955]=4.65491,[193948032]=2.0841,[193948034]=1.41122,[193984128]=6.96353,[193988736]=7.9203,[193988740]=10.404,[193989120]=22.5956,[193989504]=29.2254,[194001792]=16.9754,[194002251]=12.9428,[194099328]=6.27808,[194112384]=2.9763,[194113203]=0.962995,[194150786]=0.943855,[194168115]=0.626258,[194204544]=17.7955,[194205312]=3.03721,[194218059]=2.65518,[194219136]=3.41416,[194219520]=-3.22483,[194219523]=1.94451,[194219524]=-5.64913,[194219904]=-4.25898,[194222592]=19.1832,[194222597]=7.14045,[194222645]=5.99472,[194222667]=-12.6259,[194222976]=40.1051,[194222977]=5.32813,[194222978]=9.07392,[194222979]=15.8964,[194223000]=1.01989,[194223027]=1.31732,[194223051]=-13.8771,[194223052]=3.65147,[194223360]=18.8984,[194223384]=2.75878,[194223744]=5.30588,[194223746]=5.09025,[194224128]=17.6232,[194224132]=6.06964,[194224133]=5.0154,[194224152]=3.2223,[194224179]=-5.00675,[194224202]=3.43386,[194224203]=6.0673,[194224204]=2.59409,[194224512]=20.3262,[194224563]=1.29969,[194247554]=0.522243,[194250264]=14.5838,[194250624]=43.9951,[194251392]=4.77235,[194251440]=3.61668,[194251776]=2.9285,[194251781]=6.28484,[194251803]=-1.66686,[194252160]=3.89033,[194252211]=3.19382,[194260224]=13.9507,[194261376]=1.56415,[194275205]=6.96198,[194278656]=17.1162,[194278657]=10.4647,[194279808]=6.81868,[194315136]=23.9733,[194315520]=18.2927,[194315905]=4.0133,[194316672]=11.2622,[194320513]=8.25795,[194320898]=24.3253,[194328962]=4.06061,[194329728]=2.11183,[194329732]=5.2906,[194329779]=1.13648,[194329803]=4.19503,[194330113]=-1.04362,[194330115]=-1.35192,[194330164]=1.94111,[194330496]=9.21157,[194330501]=4.41929,[194333184]=34.7373,[194333187]=3.36119,[194333212]=-9.50269,[194333235]=2.55713,[194333259]=12.787,[194333568]=37.1172,[194333569]=-2.19385,[194333570]=-0.477377,[194333572]=12.2997,[194333596]=5.58432,[194333619]=13.3712,[194333642]=2.57555,[194333643]=-9.85003,[194333952]=45.5771,[194333957]=2.05397,[194333976]=-4.20234,[194333977]=4.74536,[194334003]=5.29762,[194334027]=-1.90659,[194334336]=3.05878,[194334337]=7.30088,[194334360]=1.49337,[194334384]=-11.2734,[194334387]=0.606388,[194334388]=-11.4671,[194334411]=0.705904,[194334720]=24.8125,[194334721]=5.97096,[194334722]=5.38594,[194334723]=4.20009,[194334724]=4.42473,[194334771]=-5.13699,[194334795]=1.89523,[194335104]=0.592792,[194335106]=0.639472,[194357376]=5.52875,[194360832]=5.40548,[194360880]=-11.5227,[194361216]=6.61189,[194361600]=5.53181,[194361601]=4.19606,[194361984]=-11.5781,[194362443]=0.896812,[194362776]=-1.02834,[194882693]=-2.43999,[194883074]=1.25374,[194886146]=2.04397,[194886219]=-1.24885,[194886528]=12.0612,[194887348]=-0.914425,[194887680]=2.27211,[194911176]=0.928416,[194914944]=-0.604998,[194915333]=-1.63987,[194941827]=-0.412947,[194942208]=3.51182,[194970240]=-2.86987,[194993331]=2.57913,[194996736]=2.21837,[194997120]=-2.53204,[194997122]=3.03962,[194997125]=3.51482,[194997504]=1.38193,[194997888]=0.776761,[194997890]=-15.3144,[194997893]=3.86185,[194997962]=-1.17974,[194998272]=4.54504,[194998276]=3.86951,[194998347]=2.92118,[195024456]=4.09977,[195025536]=1.21251,[195090432]=8.37775,[195098112]=10.7097,[195098496]=20.9162,[195098499]=0.228571,[195098547]=3.49069,[195098880]=4.60688,[195102720]=0.396106,[195103104]=17.4271,[195103106]=3.59628,[195103109]=4.85148,[195103488]=4.19456,[195103514]=-0.0493075,[195104256]=3.53643,[195107328]=1.8149,[195107712]=35.7425,[195107715]=6.78906,[195108120]=4.31158,[195108864]=18.2867,[195109253]=6.73773,[195109323]=1.72555,[195126144]=6.12113,[195126173]=1.77862,[195127296]=0.209066,[195127298]=3.97409,[195130752]=6.74851,[195130756]=0.0060757,[195130757]=1.03412,[195130824]=8.52325,[195131136]=0.0422489,[195131904]=-0.192274,[195131908]=0.574545,[195131909]=-0.819603,[195132288]=3.75446,[195132312]=0.285547,[195135360]=17.9405,[195135408]=7.48562,[195135432]=12.6306,[195135744]=4.6294,[195136512]=-1.87083,[195136536]=-2.45441,[195136589]=1.66154,[195158784]=2.47554,[195163008]=9.12709,[195186432]=0.0671352,[195195266]=5.81369,[195195267]=3.61315,[195200640]=11.857,[195201408]=26.0487,[195201409]=11.4427,[195204480]=14.3037,[195205632]=20.7536,[195208704]=5.99031,[195209088]=15.66,[195209472]=1.39793,[195209547]=1.75569,[195213312]=9.00983,[195213387]=1.47021,[195213696]=-1.11591,[195213697]=9.00719,[195213724]=0.856454,[195213747]=2.11133,[195213771]=21.1913,[195214082]=3.27788,[195214131]=-4.99787,[195214464]=3.87535,[195214848]=12.1292,[195214872]=6.92815,[195214873]=3.23787,[195215232]=4.00584,[195217920]=20.4328,[195217944]=11.347,[195218304]=44.1173,[195218307]=8.17103,[195218328]=7.96449,[195218329]=7.06392,[195218355]=1.18398,[195218379]=10.5676,[195218688]=13.1717,[195218712]=5.1211,[195219072]=7.90376,[195219074]=5.36685,[195219077]=2.44272,[195219147]=2.18464,[195219456]=5.90651,[195219458]=9.04845,[195219484]=6.67165,[195219507]=3.46692,[195219532]=14.0101,[195219840]=3.54661,[195219845]=14.4153,[195241344]=0.0245516,[195242496]=3.14865,[195242500]=4.15473,[195242520]=7.35829,[195242880]=5.10956,[195242906]=0.790735,[195246336]=7.57419,[195247109]=5.3458,[195264819]=10.1987,[195269043]=1.85434,[195269376]=1.96381,[195269450]=6.56158,[195270528]=2.63434,[195270602]=3.6195,[195273984]=4.15745,[195274008]=5.04897,[195274034]=4.64159,[195274035]=2.21814,[195275136]=1.83606,[195311232]=15.4648,[195311237]=20.2732,[195311616]=8.93691,[195311620]=10.2019,[195315072]=50.0059,[195315147]=26.7748,[195315456]=57.2272,[195316224]=25.1521,[195316632]=10.1606,[195319680]=24.87,[195319685]=6.38277,[195319731]=3.64253,[195320064]=13.3262,[195320069]=16.4549,[195320139]=20.6417,[195323904]=-6.92778,[195323929]=7.64035,[195323952]=1.48637,[195323955]=-35.9589,[195323979]=2.07483,[195324288]=46.7467,[195324289]=5.23108,[195324292]=6.03661,[195324339]=-18.7992,[195324363]=0.771543,[195324364]=6.87651,[195324672]=27.7519,[195324675]=1.38657,[195324747]=1.10864,[195325131]=-13.0376,[195325440]=7.88691,[195325442]=5.62941,[195325444]=2.52078,[195325445]=5.08668,[195325464]=-0.746633,[195325491]=-7.86032,[195325515]=-2.30207,[195325826]=2.60118,[195328512]=2.84923,[195328513]=1.73132,[195328536]=-1.3249,[195328563]=-28.7969,[195328586]=5.35532,[195328587]=13.3315,[195328896]=54.3431,[195328897]=11.8165,[195328898]=6.04667,[195328920]=3.56691,[195328947]=13.2749,[195328971]=17.4983,[195329280]=67.8202,[195329355]=33.4175,[195329664]=24.7749,[195329665]=17.8819,[195329668]=3.36004,[195329669]=3.93881,[195329688]=5.3284,[195329717]=11.7908,[195329738]=6.86372,[195330048]=43.5869,[195330049]=2.49846,[195330051]=9.52669,[195330052]=6.0448,[195330053]=4.20092,[195330099]=-1.55534,[195330123]=26.8035,[195330124]=-0.505463,[195330432]=12.3064,[195330434]=4.43583,[195330435]=8.05346,[195330507]=5.60742,[195356208]=1.76642,[195356544]=11.345,[195356930]=6.92672,[195357312]=8.01918,[195358080]=4.94706,[195358084]=5.07412,[195379968]=5.95641,[195384651]=7.4966,[195425280]=35.5081,[195426816]=19.9001,[195426817]=17.8843,[195427200]=15.8315,[195430296]=11.1259,[195430656]=8.47291,[195431424]=7.68345,[195431808]=3.9238,[195434499]=-0.455486,[195434880]=31.0717,[195434881]=6.11246,[195434885]=4.92612,[195435264]=5.29574,[195439488]=31.5109,[195439489]=0.893109,[195439490]=6.1976,[195439491]=3.27347,[195439492]=6.70852,[195439512]=5.74526,[195439872]=6.40166,[195440640]=6.64054,[195440641]=6.68605,[195440642]=-2.8846,[195440664]=3.92099,[195457920]=2.42459,[195457923]=3.05954,[195458688]=-0.200318,[195459074]=2.54352,[195459075]=0.270994,[195462146]=1.78695,[195462528]=7.59193,[195462529]=-2.14953,[195462531]=1.33605,[195462533]=5.92608,[195462576]=0.549791,[195462600]=6.4819,[195462915]=-0.71813,[195463680]=-2.61087,[195463682]=2.66369,[195463683]=-2.43344,[195466752]=1.58124,[195466753]=1.17807,[195467136]=13.0033,[195467137]=0.893758,[195467138]=1.00861,[195467160]=2.10919,[195467208]=2.80051,[195467213]=3.82375,[195467592]=2.89151,[195468288]=-0.335122,[195468673]=4.05475,[195495168]=7.13872,[195522432]=3.38955,[195523585]=3.06832,[195532416]=20.8475,[195535872]=49.1258,[195535874]=11.0735,[195535877]=8.23395,[195536256]=46.0112,[195537408]=9.80297,[195537409]=10.6135,[195537413]=12.0693,[195537483]=35.4649,[195537792]=45.5398,[195537794]=12.2944,[195540504]=14.5557,[195540506]=19.0837,[195540864]=2.27343,[195540867]=3.84651,[195540869]=14.5971,[195540915]=18.3733,[195541248]=6.67658,[195541272]=5.07241,[195541632]=-13.6397,[195541634]=-0.227994,[195541708]=-9.48336,[195542067]=0.733288,[195545088]=19.8786,[195545090]=7.81764,[195545093]=4.64767,[195545472]=31.289,[195545496]=7.01732,[195545523]=7.52715,[195545525]=-2.87207,[195545547]=5.67884,[195545548]=5.63314,[195545856]=27.924,[195545861]=8.04939,[195545931]=1.4459,[195547008]=6.74788,[195549696]=48.8682,[195549697]=0.714946,[195549700]=2.73029,[195549720]=6.97545,[195549747]=0.6741,[195549770]=1.83111,[195550080]=67.5817,[195550083]=1.66698,[195550084]=4.72822,[195550085]=11.1716,[195550104]=12.1182,[195550131]=14.8044,[195550155]=35.9914,[195550464]=48.1754,[195550467]=7.23636,[195550469]=5.56733,[195550488]=4.007,[195550848]=2.92668,[195551232]=38.4928,[195551237]=11.0341,[195551283]=6.08851,[195551307]=12.9033,[195551616]=47.1341,[195551620]=6.27332,[195551640]=11.1697,[195551690]=5.96217,[195551692]=2.30012,[195568512]=3.01368,[195569666]=0.392983,[195572736]=7.61957,[195574272]=21.8186,[195574656]=2.83406,[195577344]=5.07669,[195577347]=8.40601,[195577800]=6.56685,[195578112]=7.50166,[195596547]=1.38951,[195601203]=2.8065,[195602304]=5.90735,[195602355]=5.59539,[195605760]=43.368,[195606912]=8.44191,[195606913]=4.75307,[195606963]=11.492,[195606987]=3.44412,[195628800]=7.79506,[195634608]=5.86113,[195643008]=26.627,[195646464]=14.0058,[195646515]=19.8325,[195647616]=34.0488,[195648000]=61.1169,[195648001]=21.5688,[195648384]=32.5374,[195651147]=1.0386,[195651456]=7.35829,[195651460]=0.0730095,[195651840]=13.4802,[195652276]=-18.9193,[195652611]=1.08279,[195652659]=1.45508,[195655680]=27.5332,[195655685]=5.08718,[195655704]=-20.7261,[195655731]=2.75792,[195655755]=-27.3159,[195656064]=72.2027,[195656065]=20.5233,[195656067]=-7.22301,[195656068]=3.96351,[195656069]=6.69071,[195656115]=2.69235,[195656139]=5.37251,[195656448]=25.8189,[195656451]=-5.02928,[195656452]=5.60207,[195656832]=-31.6248,[195656837]=-0.18181,[195656883]=-5.03773,[195656907]=-8.84634,[195657216]=12.7558,[195657219]=2.34751,[195657220]=0.356731,[195657267]=7.36058,[195660288]=18.1,[195660312]=6.4244,[195660339]=4.05055,[195660362]=5.98955,[195660363]=4.44936,[195660672]=126.818,[195660674]=14.9505,[195660696]=19.5716,[195660700]=6.14148,[195660720]=5.70395,[195660723]=8.89585,[195660747]=6.95788,[195661056]=46.3812,[195661058]=16.9114,[195661060]=3.56884,[195661081]=11.1251,[195661107]=9.3916,[195661131]=14.0264,[195661440]=42.2739,[195661441]=13.1713,[195661442]=6.93215,[195661464]=4.91876,[195661488]=-0.671617,[195661491]=2.10111,[195661515]=-1.89569,[195661824]=53.1906,[195661825]=3.5221,[195661826]=8.18968,[195661828]=7.01756,[195661829]=4.14133,[195661848]=17.0486,[195661872]=5.80938,[195661873]=10.6011,[195661875]=8.69181,[195661899]=15.0507,[195661900]=5.82189,[195662208]=31.0221,[195662212]=7.84721,[195662232]=7.31297,[195662258]=21.0543,[195662282]=7.96957,[195662283]=6.89847,[195683712]=2.46688,[195684480]=11.0398,[195689165]=5.59577,[195689472]=9.78906,[195711748]=4.40342,[195711819]=10.8185,[195717504]=5.16502,[195761664]=2.63776,[195789696]=1.05292,[195795456]=0.188722,[195822336]=3.26732,[195858432]=4.76735,[195858816]=25.6686,[195858817]=13.0759,[195872256]=1.98602,[195872331]=4.54755,[195873792]=4.226,[195873797]=4.95454,[195876864]=1.52508,[195876867]=1.15955,[195877272]=2.03485,[195878067]=2.11626,[195878400]=9.4985,[195878401]=1.08377,[195878786]=5.47486,[195882244]=0.790204,[195906048]=0.11478,[195934084]=0.534194,[195934085]=6.18496,[195937536]=8.90147,[195938688]=5.61028,[195969411]=22.4055,[195979776]=8.48786,[195980160]=6.45485,[195982848]=1.48803,[195987456]=-1.2687,[195987840]=0.804092,[195987891]=0.827488,[195987914]=2.00813,[195987915]=0.624905,[195988608]=0.275841,[195988992]=3.50097,[195988993]=2.8245,[195989376]=2.45253,[195989379]=0.540212,[195992448]=5.75206,[195992452]=0.991982,[195993216]=16.4392,[195993218]=3.46718,[195993240]=2.79968,[195993600]=5.79355,[195993984]=15.5775,[195994059]=3.75156,[196043520]=1.5563,[196089984]=18.1796,[196094592]=-0.0907478,[196094594]=-0.0819624,[196094668]=0.0546701,[196098432]=7.60204,[196098434]=-19.2394,[196098820]=2.19389,[196098840]=-0.568074,[196099584]=-27.8758,[196099634]=-0.279123,[196103040]=4.7588,[196103042]=-8.34261,[196104192]=3.67859,[196121472]=3.03092,[196121880]=1.03931,[196122244]=-0.179552,[196122624]=0.182407,[196123011]=0.109982,[196126080]=0.838492,[196126084]=1.98173,[196126128]=-5.20552,[196126468]=7.52038,[196126488]=-3.93504,[196126848]=2.00624,[196127232]=-0.591148,[196130304]=-10.7097,[196130688]=-14.2346,[196150656]=1.78651,[196155264]=16.6459,[196205184]=0.991645,[196205185]=1.33598,[196205235]=0.0124277,[196205568]=5.05768,[196205569]=1.30242,[196205592]=2.2493,[196205956]=2.37599,[196208640]=0.310031,[196209024]=31.4682,[196209025]=3.4137,[196209026]=4.29174,[196209412]=1.93263,[196209792]=-9.95737,[196209793]=4.72329,[196209797]=3.08762,[196209816]=12.6922,[196209841]=-5.65537,[196209842]=0.66119,[196209867]=-7.1812,[196210200]=2.18834,[196210204]=2.90275,[196210560]=0.152514,[196213248]=0.250691,[196213251]=3.86649,[196213299]=-6.89633,[196213632]=20.2247,[196214016]=24.0815,[196214402]=2.71407,[196214784]=9.42452,[196214808]=-13.1643,[196214859]=1.95081,[196236672]=-16.2369,[196236677]=3.269,[196237443]=1.50378,[196237445]=-3.21353,[196241281]=9.20639,[196241282]=12.0912,[196242432]=-0.738176,[196242456]=-0.583116,[196264704]=10.4345,[196264709]=5.91081,[196265857]=6.22389,[196268544]=2.22159,[196269312]=17.2406,[196269314]=4.82277,[196270466]=8.30817,[196311192]=31.9939,[196315008]=7.71174,[196315392]=0.13411,[196315443]=0.214149,[196315777]=-0.100851,[196315827]=-28.2948,[196316160]=0.687547,[196316163]=-0.0973395,[196316549]=3.14722,[196316594]=1.60484,[196319616]=28.706,[196319618]=-9.77885,[196319621]=11.0594,[196319640]=7.61573,[196320004]=8.18881,[196320024]=1.06225,[196320384]=3.10328,[196320388]=4.54285,[196320408]=1.79665,[196320843]=9.67023,[196321152]=0.236348,[196321156]=0.348078,[196323840]=11.0692,[196324224]=21.0637,[196324228]=11.1291,[196324608]=16.2011,[196324632]=4.8996,[196325376]=1.82063,[196325400]=0.638661,[196325760]=3.65845,[196346952]=-2.98177,[196347264]=-5.6876,[196347266]=21.7669,[196348036]=4.08092,[196352640]=8.54912,[196379904]=3.60513,[196381059]=-4.28327,[196425219]=0.400337,[196425984]=0.562546,[196430208]=2.467,[196521984]=7.87865,[196540416]=1.38824,[196540805]=1.85548,[196563840]=0.774907,[196632651]=5.99068,[196651008]=0.793371,[196651083]=1.03125,[196656000]=1.33745,[196757427]=0.554747,[196758168]=0.0176356,[196768128]=2.5925,[196784640]=0.764604,[196785840]=0.190596,[196785845]=0.287928,[196786176]=0.582174,[196786180]=-0.16397,[196786200]=0.0604736,[196786203]=0.117567,[196786224]=-0.26806,[196786248]=0.415354,[196789632]=-2.68301,[196790784]=-29.3825,[196795392]=-11.3026,[196872576]=3.08796,[196877184]=4.55611,[196878338]=1.26217,[196878411]=2.04389,[196896792]=0.800562,[196905984]=1.7217,[196978560]=0.394434,[196983168]=2.57019,[196989003]=-9.90668,[196989312]=-7.55248,[197075328]=-0.0553361,[197088768]=4.18314,[197089152]=32.9294,[197089203]=-0.646443,[197089920]=-23.5578,[197090307]=0.314666,[197090379]=-30.9663,[197090688]=0.449943,[197093760]=14.3466,[197093811]=-4.16472,[197094144]=4.95547,[197094528]=-0.026584,[197094579]=-0.0373828,[197185920]=54.8533,[197185924]=16.5477,[197185925]=6.66431,[197185971]=7.14812,[197185995]=-0.0604448,[197187072]=4.23939,[197190528]=3.89588,[197190533]=1.32958,[197191296]=3.96862,[197199360]=1.51709,[197199362]=-17.7669,[197199411]=-36.7785,[197199435]=-12.1474,[197199744]=19.556,[197199749]=-19.407,[197199795]=-16.5853,[197199797]=7.00195,[197199819]=10.2412,[197199820]=3.16716,[197200128]=1.01824,[197200130]=0.411333,[197200179]=-1.13354,[197200203]=2.8216,[197200512]=2.29223,[197200563]=3.72428,[197200564]=-2.31652,[197200896]=-2.62462,[197200899]=2.41261,[197200900]=-0.121061,[197200901]=-6.80821,[197200946]=-4.32103,[197200947]=2.18717,[197200948]=-1.03082,[197200971]=-16.3494,[197201280]=-9.03481,[197201331]=-0.0544494,[197203968]=6.10046,[197204019]=-30.6966,[197204020]=1.68059,[197204043]=-6.79697,[197204352]=-3.80396,[197204376]=-14.0338,[197204401]=18.4917,[197204403]=-15.5834,[197204404]=-11.2028,[197204405]=6.65149,[197204427]=-0.793824,[197204736]=11.4218,[197204787]=4.77072,[197204789]=-2.85028,[197204811]=2.35058,[197205120]=12.1841,[197205149]=7.81113,[197205173]=-1.75428,[197205195]=1.634,[197205504]=2.28711,[197205508]=1.07163,[197205509]=-14.1479,[197205528]=-2.44247,[197205552]=1.63178,[197205553]=-4.02463,[197205554]=-12.8294,[197205555]=-3.12071,[197205556]=0.209544,[197205888]=3.05246,[197205890]=0.156329,[197205892]=1.68573,[197205912]=2.17648,[197205939]=1.46181,[197208627]=-5.59426,[197208652]=-16.7151,[197208960]=-6.58044,[197209011]=-3.4915,[197209344]=2.12781,[197209395]=-6.11093,[197210547]=-7.59926,[197227392]=40.6474,[197227444]=8.16596,[197228928]=2.98365,[197232000]=4.51304,[197232388]=6.01964,[197233200]=1.95142,[197236608]=2.52495,[197255424]=4.46112,[197255475]=15.0814,[197255476]=-11.5681,[197255859]=6.75897,[197256576]=-4.01621,[197256581]=-0.231774,[197259699]=-4.07323,[197260032]=4.77065,[197261184]=3.14597,[197261235]=-14.7497,[197264640]=-0.0932425,[197265794]=1.91925,[197265795]=0.668479,[197265867]=3.42326,[197283072]=5.60017,[197287680]=5.14536,[197296130]=15.3084,[197296202]=16.3066,[197296512]=103.081,[197296514]=13.3746,[197296517]=39.7204,[197296536]=11.1424,[197296896]=34.3289,[197297280]=19.0924,[197297664]=33.5468,[197297666]=14.2558,[197297668]=5.82987,[197297669]=17.9244,[197298048]=7.0127,[197298051]=9.21516,[197300736]=0.758398,[197301120]=12.5543,[197301121]=4.27222,[197301123]=1.71871,[197301125]=4.59267,[197301888]=7.29883,[197309952]=-291.624,[197309957]=-117.095,[197310000]=-19.5404,[197310003]=-83.6537,[197310004]=2.39705,[197310005]=-6.81794,[197310027]=-24.1281,[197310336]=-16.0186,[197310338]=2.01593,[197310339]=-11.1876,[197310340]=-84.6869,[197310341]=-2.26283,[197310384]=-10.079,[197310387]=-31.0966,[197310388]=0.299344,[197310389]=6.20383,[197310411]=-51.1301,[197310720]=13.2909,[197310768]=1.34617,[197310771]=-4.7113,[197311104]=-2.02846,[197311108]=17.7294,[197311109]=11.8257,[197311154]=-28.8226,[197311155]=-19.9043,[197311157]=-13.4656,[197311179]=2.2507,[197311180]=-47.5265,[197311488]=-116.668,[197311490]=2.46693,[197311491]=-19.4808,[197311492]=0.850318,[197311493]=2.63142,[197311539]=-59.1801,[197311540]=-14.9805,[197311563]=-13.2039,[197311872]=-11.6545,[197311874]=6.64241,[197311875]=3.10351,[197311876]=-4.21571,[197311877]=-0.393457,[197311920]=-4.16382,[197311923]=-26.608,[197311924]=-13.8302,[197311925]=-2.464,[197314560]=-5.12913,[197314561]=0.60482,[197314562]=-5.10948,[197314611]=-15.9337,[197314612]=-28.7117,[197314613]=-0.0490278,[197314635]=1.88353,[197314944]=-15.9072,[197314946]=-5.56804,[197314947]=6.07317,[197314968]=2.87191,[197314993]=-8.88642,[197314995]=-43.2277,[197314996]=5.14128,[197315019]=-21.3734,[197315328]=13.855,[197315378]=-4.06471,[197315379]=-35.5157,[197315712]=-47.3917,[197315713]=-5.85978,[197315715]=2.67515,[197315716]=-8.14774,[197315717]=-1.6261,[197315762]=10.1259,[197315763]=-42.2248,[197315764]=-8.73549,[197315765]=1.26695,[197315787]=5.62091,[197316096]=-1.7097,[197316098]=3.14385,[197316099]=-5.87337,[197316100]=2.3733,[197316101]=2.68157,[197316145]=5.72234,[197316146]=6.83569,[197316147]=-36.2863,[197316171]=-19.0694,[197316480]=1.09598,[197316531]=-17.3887,[197316532]=3.03865,[197319216]=-4.71241,[197319217]=-3.56505,[197319219]=-29.4775,[197319243]=-2.74663,[197319552]=-0.365122,[197319603]=-61.665,[197319627]=-13.5738,[197319936]=3.97264,[197319987]=-8.50465,[197320371]=-6.77588,[197320704]=11.6464,[197320705]=-0.900801,[197320752]=2.15363,[197320753]=2.7077,[197320755]=-0.458418,[197320779]=-13.4075,[197321088]=3.03336,[197321139]=-10.0891,[197337602]=-2.20493,[197337648]=-1.68364,[197337984]=20.5983,[197338368]=13.7738,[197338416]=10.4939,[197338776]=2.82203,[197338804]=-27.1228,[197339520]=9.87737,[197339523]=6.92016,[197339569]=5.30168,[197342592]=9.5553,[197342640]=3.80725,[197342976]=7.35551,[197343432]=6.81188,[197344131]=2.8467,[197406720]=15.6272,[197407104]=17.9342,[197420592]=-0.607049,[197420928]=13.2049,[197420932]=3.54101,[197420952]=8.2025,[197420955]=2.7321,[197420979]=-38.5839,[197420981]=4.06644,[197421312]=6.27274,[197421696]=-21.8228,[197421701]=3.94826,[197422080]=2.86936,[197422131]=-32.4345,[197425536]=-0.692087,[197425587]=-0.271404,[197425920]=-8.27414,[197426688]=-20.3877,[197426690]=-27.1332,[197426739]=3.96429,[197427123]=0.868485,[197430144]=1.30104,[197431296]=1.4096,[197477760]=3.58382,[197477811]=4.72983,[197480832]=-7.46547,[197517312]=2.47035,[197517696]=30.5986,[197517722]=-0.0415756,[197518848]=0.346106,[197518853]=0.68285,[197519256]=6.45313,[197522304]=13.5713,[197522688]=6.13771,[197523456]=24.4592,[197531136]=-6.23675,[197531141]=0.439515,[197531187]=2.01193,[197531188]=0.0727032,[197531211]=2.30833,[197531520]=-24.7144,[197531524]=-1.37622,[197531571]=-8.40911,[197531573]=-10.2256,[197531595]=7.75465,[197531904]=6.1034,[197531909]=-14.6623,[197531954]=-6.43233,[197531955]=-8.71651,[197532288]=-0.205632,[197532336]=-6.94604,[197532339]=-220.885,[197532672]=6.12803,[197532674]=13.9585,[197532720]=-1.33486,[197532723]=-68.0851,[197532724]=-3.18164,[197533080]=6.22986,[197533107]=5.75918,[197535744]=8.42195,[197535795]=-38.7771,[197535818]=-13.7485,[197536128]=-25.5155,[197536129]=-1.2164,[197536131]=0.425063,[197536152]=-6.63747,[197536179]=-43.0494,[197536180]=-31.5008,[197536202]=8.31375,[197536512]=2.63201,[197536562]=-12.9689,[197536563]=-4.83018,[197536587]=-1.83593,[197536945]=-10.3911,[197536947]=-32.9976,[197537280]=6.27931,[197537281]=4.0583,[197537331]=-14.8498,[197537355]=-3.84061,[197537714]=-4.08853,[197537715]=-8.6716,[197540352]=-2.29096,[197540403]=3.39828,[197540427]=-0.512408,[197540736]=3.46626,[197540737]=-0.965151,[197540787]=-12.143,[197540811]=-0.279415,[197541120]=2.00418,[197541171]=2.71143,[197541888]=2.56589,[197541889]=3.46697,[197542272]=2.62578,[197542276]=0.687784,[197559168]=7.1738,[197560705]=3.33213,[197560733]=7.47148,[197563392]=11.5965,[197563776]=8.3027,[197564208]=2.42274,[197564232]=4.10375,[197564952]=0.348711,[197574533]=6.01975,[197587200]=0.969422,[197587251]=-39.5653,[197587275]=-1.66574,[197588403]=4.91258,[197588427]=-1.70405,[197591808]=-0.18585,[197591832]=2.01502,[197591859]=1.22603,[197591860]=1.42544,[197592960]=5.02653,[197593010]=-10.9454,[197593012]=5.5471,[197593013]=7.29724,[197593036]=2.17383,[197596416]=1.66283,[197596440]=-0.0575065,[197596467]=1.23007,[197597568]=1.96955,[197597570]=1.64475,[197597572]=1.88353,[197597621]=-12.6482,[197614848]=1.75794,[197615305]=4.12293,[197627904]=52.6633,[197627907]=16.3328,[197627909]=8.46262,[197628288]=46.747,[197628312]=12.3563,[197629056]=4.46286,[197629060]=13.3165,[197629061]=5.74052,[197629440]=34.3929,[197629444]=21.3125,[197629445]=15.2586,[197629464]=16.1772,[197629824]=21.3815,[197629826]=5.74867,[197629827]=2.18922,[197629828]=30.679,[197629829]=16.973,[197632512]=22.9954,[197632514]=19.0688,[197632896]=34.33,[197632897]=31.3844,[197632899]=8.43917,[197632947]=14.042,[197633280]=14.1087,[197634048]=8.24575,[197634049]=12.6348,[197634053]=10.7957,[197634099]=4.51095,[197641728]=-0.0840109,[197641730]=1.57909,[197641776]=0.0473184,[197641779]=-66.112,[197641781]=-9.82743,[197641803]=-17.9606,[197642112]=-90.5131,[197642114]=2.25672,[197642116]=-21.9186,[197642162]=-57.5865,[197642163]=-69.3909,[197642164]=-15.4781,[197642187]=3.05057,[197642496]=-23.1798,[197642499]=4.58087,[197642501]=5.47067,[197642544]=6.02252,[197642546]=3.12412,[197642547]=-0.030897,[197642571]=-0.940889,[197642880]=7.75094,[197642882]=0.0708358,[197642884]=-1.07565,[197642885]=1.23123,[197642928]=-16.7221,[197642931]=-91.8568,[197642932]=4.31211,[197642933]=-4.24026,[197642954]=2.77592,[197642955]=-50.5777,[197642956]=-13.7737,[197643264]=-2.67135,[197643266]=-23.9576,[197643267]=-20.5861,[197643268]=-2.05909,[197643269]=-2.08226,[197643312]=-13.1906,[197643314]=-1.91117,[197643315]=-142.807,[197643316]=-3.65186,[197643339]=4.30258,[197643648]=-7.30521,[197643651]=3.53841,[197643672]=10.7952,[197643698]=6.42346,[197643699]=-80.0217,[197643700]=-13.9979,[197643701]=8.88427,[197643723]=7.22687,[197646336]=4.86107,[197646337]=-9.06621,[197646339]=-5.41775,[197646341]=-2.21156,[197646387]=-23.5117,[197646411]=7.899,[197646720]=-5.6645,[197646724]=-0.918837,[197646725]=2.10472,[197646771]=-58.8508,[197646795]=-79.976,[197647104]=21.184,[197647106]=-7.52637,[197647107]=-0.939415,[197647155]=-6.40268,[197647157]=3.51092,[197647178]=3.78611,[197647179]=1.12794,[197647488]=-12.3549,[197647490]=0.0335441,[197647491]=-2.1466,[197647539]=-53.6823,[197647540]=-4.62805,[197647563]=-26.7579,[197647872]=-16.7358,[197647873]=-9.48906,[197647874]=-13.5099,[197647875]=3.40837,[197647877]=2.23385,[197647921]=1.17986,[197647923]=-33.9753,[197647946]=0.0857767,[197647947]=-43.4695,[197648256]=13.2986,[197648261]=14.4021,[197648307]=-5.54369,[197648330]=1.18309,[197650944]=-1.76106,[197650995]=-43.0828,[197651019]=-0.643939,[197651328]=15.0621,[197651329]=1.65997,[197651330]=3.92132,[197651331]=-0.361566,[197651377]=-1.253,[197651379]=-14.5394,[197651403]=-24.4395,[197651712]=3.43207,[197651716]=-0.0754456,[197651763]=-12.4519,[197652096]=3.53811,[197652120]=-7.99585,[197652124]=-10.6177,[197652147]=-13.6614,[197652480]=15.6548,[197652481]=-0.43697,[197652483]=1.20129,[197652528]=5.80803,[197652530]=6.61445,[197652531]=-11.4031,[197652533]=13.6391,[197652864]=2.09093,[197652915]=4.51873,[197669376]=10.2447,[197669378]=4.53501,[197669424]=13.1202,[197669425]=9.92952,[197669760]=13.4711,[197669784]=11.696,[197669808]=8.07234,[197670533]=4.78476,[197670576]=3.62724,[197670580]=5.68079,[197670600]=6.29922,[197670912]=11.9604,[197670960]=8.64559,[197671296]=4.40024,[197671320]=9.8142,[197671348]=8.12771,[197671349]=11.6654,[197673984]=6.50192,[197674368]=3.52404,[197674372]=3.94034,[197674440]=2.01156,[197674444]=2.67047,[197674752]=36.8086,[197674756]=0.105358,[197674824]=3.3937,[197675520]=8.0875,[197675569]=6.15052,[197675904]=1.93022,[197675908]=5.6857,[197675933]=2.56419,[197679360]=7.70814,[197679744]=-4.66367,[197738880]=19.6526,[197752755]=-0.455854,[197754288]=0.29211,[197757312]=-2.02402,[197758131]=-0.768368,[197758464]=-5.16914,[197808384]=-0.371285,[197849472]=34.3576,[197849856]=39.9474,[197850624]=7.02106,[197850625]=5.51378,[197854080]=1.35075,[197854848]=2.17012,[197855616]=3.34706,[197862912]=1.93983,[197862962]=0.442047,[197862963]=-30.732,[197863296]=34.6946,[197864115]=-8.60766,[197864448]=0.42135,[197864499]=-6.02838,[197864832]=4.24062,[197867571]=1.58938,[197867904]=19.476,[197867908]=-5.00062,[197867955]=-16.5719,[197868339]=-19.2574,[197869056]=7.23141,[197869057]=-2.39923,[197869106]=-12.5608,[197869132]=-12.355,[197869440]=-0.985075,[197869491]=2.29281,[197872512]=-1.65489,[197872563]=-2.64898,[197872896]=-2.01682,[197873664]=2.76285,[197873666]=3.65346,[197873715]=-14.987,[197890944]=15.8734,[197891376]=4.09065,[197892101]=1.47082,[197892530]=-0.00714914,[197895552]=2.82983,[197895554]=-0.488322,[197895936]=2.58121,[197896704]=2.59209,[197900160]=1.90035,[197905152]=10.8274,[197923635]=-6.40509,[197928192]=3.57509,[197928243]=-8.51762,[197929419]=-0.804284,[197951256]=2.94632,[197960064]=38.2752,[197960066]=5.6041,[197960069]=14.2669,[197961216]=2.40164,[197964288]=1.65362,[197964675]=0.550017,[197965440]=9.62513,[197965443]=2.82515,[197966208]=4.41866,[197973504]=2.93048,[197973506]=-1.69541,[197973579]=-0.307831,[197973888]=22.6573,[197973939]=-17.4913,[197974277]=5.30778,[197974323]=-6.98398,[197974656]=-3.30737,[197974657]=-5.34908,[197974658]=-8.07946,[197974661]=0.77647,[197975040]=-27.8204,[197975044]=-5.96355,[197975091]=-21.0559,[197975475]=-15.1987,[197978112]=-2.85048,[197978114]=5.85472,[197978115]=1.34482,[197978117]=1.01314,[197978163]=-18.8116,[197978496]=-7.63515,[197978547]=-45.576,[197978549]=3.89992,[197978880]=-6.17184,[197978931]=-16.4273,[197979264]=-7.98272,[197979315]=-5.61654,[197979648]=2.68453,[197979651]=5.82088,[197979699]=1.72279,[197979701]=-3.02655,[197980032]=-1.2739,[197983104]=-0.720519,[197983106]=-9.85917,[197983488]=5.94049,[197984256]=2.20833,[197984260]=-2.89613,[197984304]=-13.3378,[198001536]=7.93677,[198001537]=6.55861,[198001584]=8.88781,[198001920]=5.39155,[198002308]=3.73116,[198003072]=4.92066,[198003097]=1.96298,[198005784]=2.22178,[198006528]=3.89452,[198007296]=3.43041,[198010368]=-10.2087,[198075264]=7.38444,[198088755]=-0.322736,[198089856]=2.67477,[198090245]=1.17528,[198090264]=2.10248,[198090265]=0.237192,[198145203]=3.53913,[198180864]=1.85758,[198181248]=3.75449,[198182016]=9.65506,[198185856]=10.5295,[198186240]=2.47215,[198194688]=-8.25175,[198194763]=-6.7804,[198195072]=8.26722,[198195074]=-0.694936,[198195123]=-30.3233,[198195864]=-3.70615,[198195891]=-1.84238,[198196224]=8.50152,[198196226]=10.3407,[198196275]=-12.7408,[198199347]=-8.27433,[198199370]=-3.43795,[198199680]=5.72635,[198199731]=-27.0209,[198200064]=2.82589,[198200522]=-0.893046,[198200832]=-0.441585,[198200856]=1.57686,[198200883]=-1.21293,[198200884]=-11.4911,[198200908]=-3.17071,[198201216]=-3.61407,[198201219]=-4.92162,[198201240]=4.67028,[198201267]=-12.3542,[198203955]=-13.4542,[198204288]=0.509141,[198204339]=-3.6934,[198204724]=-2.13049,[198205056]=1.51763,[198205441]=2.61982,[198205875]=-7.50278,[198222360]=1.08138,[198222408]=1.31398,[198222722]=-10.7469,[198223104]=1.19054,[198223536]=0.513722,[198223872]=0.863847,[198223920]=0.269595,[198226992]=-28.2753,[198227328]=0.128415,[198227376]=2.79037,[198227784]=1.18113,[198228528]=2.79045,[198236928]=4.95324,[198250752]=-2.34304,[198254643]=-4.64447,[198256512]=-0.416221,[198260019]=-10.844,[198261168]=0.560202,[198283012]=0.274484,[198291840]=18.0616,[198291845]=10.3353,[198292224]=14.9013,[198292227]=7.14253,[198292608]=6.15322,[198292609]=7.81888,[198292992]=0.491886,[198296448]=23.8972,[198296449]=18.0647,[198296451]=2.74619,[198296832]=20.4319,[198297604]=14.5992,[198305280]=-24.5397,[198305284]=-2.30768,[198305664]=-11.4671,[198305715]=-5.10466,[198305717]=7.95614,[198306048]=-6.16878,[198306099]=-19.9397,[198306483]=0.174766,[198306485]=-1.41162,[198306816]=-1.60251,[198306864]=6.02201,[198306867]=-178.697,[198307251]=-16.9415,[198307253]=-2.41649,[198309888]=-8.06565,[198309936]=-2.71154,[198309939]=-9.07292,[198310272]=0.289558,[198310320]=-8.15893,[198310323]=-20.1025,[198310324]=-9.78555,[198310656]=3.5658,[198310708]=-6.15103,[198310731]=1.64874,[198311040]=-2.57143,[198311045]=-2.23183,[198311424]=-2.51787,[198311425]=1.08777,[198311428]=-0.534559,[198311429]=0.422402,[198311475]=-22.0687,[198311477]=-8.65122,[198311808]=-4.18877,[198311811]=0.111922,[198311858]=-1.57757,[198314496]=-2.90278,[198314546]=-2.13473,[198314547]=-15.3212,[198314880]=4.6696,[198314931]=-36.306,[198314932]=-9.83567,[198315315]=-29.8459,[198315648]=3.51951,[198315649]=2.65059,[198315651]=-14.1543,[198315699]=-5.65871,[198315722]=-3.13247,[198332954]=-2.50855,[198333312]=3.13146,[198333316]=1.91963,[198334128]=-8.09286,[198334853]=0.546995,[198334896]=0.754308,[198337536]=4.24304,[198337584]=3.21129,[198337920]=0.180386,[198338328]=4.86931,[198339456]=3.69087,[198422091]=-0.605769,[198527616]=-2.46133,[198527620]=0.193489,[198528051]=-3.2414,[198531096]=1.66816,[198531456]=-29.7309,[198531531]=-13.1597,[198532608]=-15.5924,[198532612]=8.37519,[198532613]=-9.45381,[198536064]=-1.18662,[198536115]=-1.5425,[198536907]=-4.99671,[198555288]=0.807223,[198555652]=1.09468,[198556032]=0.130237,[198558720]=-0.253246,[198563352]=1.42297,[198563376]=-13.5669,[198569472]=4.20453,[198582528]=1.38254,[198583731]=-11.4331,[198586368]=-6.00512,[198624768]=3.18245,[198638208]=0.118236,[198638592]=-0.860704,[198638596]=0.0608144,[198638976]=-1.10814,[198641664]=-8.40512,[198641666]=-3.75337,[198642048]=-1.97963,[198642049]=-2.65858,[198643200]=-1.73439,[198647424]=-3.8209,[198647810]=-8.7846,[198648192]=-6.62048,[198858240]=-12.3818,[198858264]=-8.99774,[198858291]=-0.25126,[198858624]=-27.1406,[198859008]=1.16578,[198859776]=-9.58886,[198863232]=-13.1931,[198864384]=-3.21989,[198864768]=-6.73105,[198867891]=-3.28879,[198885888]=0.711472,[198886272]=5.92381,[198886656]=1.45364,[198887040]=0.368162,[198890496]=-0.822323,[198890880]=-1.05698,[198918914]=-8.14368,[198968832]=-8.29323,[198969651]=-0.295888,[198969984]=-7.22393,[198973488]=-13.0029,[198973491]=-17.2909,[198973824]=-2.57236,[198974596]=-5.07967,[198974597]=-1.83622,[198974976]=-0.734046,[198978099]=-6.19507,[198978100]=-5.58843,[198978483]=-17.1219,[198978507]=-10.1242,[198996864]=4.13742,[198997680]=0.251915,[199002312]=-48.2796};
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
