local practice_code=0;
local practice_stage=1,practice_slot=1,practice_native=true;
local trained_murasa_final_a=[[46560, 5], [47040, 0], [47520, 4], [48000, 11], [48480, 4], [48960, 0], [49440, 3], [49920, 2], [50400, 0], [50880, 2], [51360, 3], [51840, 0], [52320, 0]];
local trained_murasa_story_b=[[22080, 0], [22560, 0], [23040, 5], [23520, 5], [24000, 0], [24480, 0], [24960, 0], [25440, 0], [25920, 0], [26400, 6], [26880, 0], [27360, 2], [27840, 1], [28320, 3], [28800, 8], [29280, 0], [29760, 7], [30240, 0], [30720, 0], [31200, 0], [31680, 0], [32160, 0], [32640, 0], [33120, 6], [33600, 3], [34080, 0], [34560, 1], [35040, 1], [35520, 8], [36000, 4], [36480, 4], [36960, 4], [37440, 8], [37920, 0], [38400, 0], [38880, 0], [39360, 0], [39840, 0], [40320, 6], [40800, 5], [41280, 2], [41760, 0], [42240, 2], [42720, 2], [43200, 0], [43680, 0], [44160, 8], [44640, 0], [45120, 0], [45600, 0]];
local verified_actions=[[5280, 0], [5760, 4], [6240, 4], [6720, 1], [7200, 7], [7680, 0], [8160, 0], [8640, 0], [9120, 0], [9600, 7], [10080, 2], [10560, 5], [11040, 0], [11520, 0], [12000, 0], [12480, 0], [12960, 0], [13440, 2], [13920, 4], [14400, 1], [14880, 1], [15360, 0], [15840, 0], [16320, 0], [16800, 0], [17280, 0], [17760, 3], [18240, 2], [18720, 0], [19200, 7], [19680, 2], [20160, 0], [20640, 1], [21120, 0], [21600, 7]];
goal_character <- "reimu"; goal_variant <- 0;
local choice=goal_character;
local function read(x,k){if(x==null)return null;try{return x[k];}catch(e){return null;}}
local function num(x,k,fallback=0){local v=read(x,k);return typeof v=="integer"||typeof v=="float" ? v : fallback;}
local function str(x,k,fallback="-"){local v=read(x,k);return typeof v=="string" ? v : fallback;}
local function match(obj,name){local c=read(obj,name);return c!=null&&read(obj,"func_update")==c;}
local function abs(v){return v<0 ? -v:v;}
local function scalar(v){local t=typeof v;return t=="string"||t=="integer"||t=="float"||t=="bool" ? ""+v : "-";}
local wait_for=1485;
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
        local reach=tag==4 ? 38 : 58;
        if(abs(bx)>reach || (bx>=0&&facing<0)||(bx<0&&facing>0))k.append(toward);
        if(tag==2 || (variant==2 && tag==1))k.append("DOWN");
        if(tag==4 || by < -75 || (variant==1 && tag==2))k.append("UP");
        if(abs(bx)<=reach+45 && (abs(by)<105 || tag==4) && (n+variant*4)%25<9)k.append("X");
        if(tag!=1 && tag!=2 && tag!=4 && t<42 && k.find("X")==null)k.append("Z");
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


local AE_ROLE="reimu";
local AE_DIFFICULTY="normal";
local AE_TARGET=1;
local AE_PRACTICE=false;
local AE_LAST_STAGE=6;
local AE_WIN="reimu_stage1_win";
local AE_NEXT="reimu_stage2";
local AE_ENDING="ending/reimu";
local AE_SEED=1911110;
local AE_EPSILON=0.0;
local AE_ALLOWED=0;
local AE_NEAR=110;
local AE_FAR=230;
local AE_DURATION=24;
local AE_CHARGE=90;
local AE_CAUTION=70;
local AE_CRITICAL=40;
local AE_GUARD=true;
local AE_PALETTE=[0,1,2,3,4,5];
local AE_CHECKPOINT={};
local AE_EVALUATION=false;
local AE_Q={[31851168]=-14.4056,[31851552]=-31.6272,[31851648]=-1.50779,[31851749]=-22.0425,[31851936]=-7.64421,[31852034]=-30.8316,[31852035]=-107.45,[31852037]=-537.459,[31852128]=-1024.02,[31852131]=27.0924,[31852152]=-1347.19,[31852224]=-11.4558,[31852226]=-5.76385,[31852320]=-8.7637,[31852416]=-50.8723,[31852418]=-884.724,[31852419]=-52.994,[31852420]=-184.537,[31852421]=-117.319,[31852440]=-20.6468,[31852442]=-129.991,[31852443]=-360.693,[31852444]=-8.29338,[31852464]=-17.2943,[31852467]=-40.0118,[31852468]=-26.5825,[31852469]=-10.9389,[31852491]=-76.6041,[31852492]=-2.81528,[31852512]=-50.5957,[31852514]=-142.232,[31852515]=-435.131,[31852516]=-41.9971,[31852517]=-50.2472,[31852536]=-93.6825,[31852538]=-206.947,[31852539]=-537.298,[31852540]=-35.6291,[31852560]=-187.22,[31852563]=-22.5201,[31852587]=-1.70733,[31852608]=-595.787,[31852610]=-88.6072,[31852611]=-22.5783,[31852612]=-37.2973,[31852613]=-135.318,[31852634]=-2.93981,[31852636]=10.9946,[31852656]=-965.35,[31852683]=-147.705,[31852704]=-6.82841,[31852706]=-78.595,[31852707]=-44.076,[31852708]=-130.823,[31852730]=-869.177,[31852731]=-0.108057,[31852755]=-360.043,[31852780]=-1024.06,[31855585]=-26.7769,[31855704]=0.740229,[31855992]=-0.257321,[31856020]=-5.01201,[31856115]=0.495681,[31856353]=-8.98243,[31856354]=-60.685,[31856595]=0.475235,[31856644]=-2.78731,[31856736]=-5.63913,[31856740]=-11.0551,[31856832]=86.0592,[31856928]=1.66931,[31857024]=-23.3638,[31857025]=-4.11803,[31857026]=-19.1554,[31857028]=-7.60711,[31857048]=-5.19053,[31857053]=-5.89172,[31857072]=0.494294,[31857075]=-3.31266,[31857120]=-140.039,[31857121]=-36.8082,[31857122]=-82.8412,[31857125]=-5.96303,[31857144]=-7.70094,[31857168]=-10.6155,[31857169]=-9.44162,[31857171]=-4.70456,[31857195]=-4.55014,[31857216]=0.511789,[31857219]=-7.87867,[31857220]=-19.2527,[31857221]=-1.7595,[31857241]=-18.2445,[31857242]=-25.341,[31857267]=1.42094,[31857313]=-27.6446,[31857337]=10.8413,[31857363]=1.01627,[31859808]=-1.8022,[31859809]=-13.8619,[31859904]=-7.67197,[31860000]=-21.4908,[31860096]=37.8884,[31860192]=-1.84258,[31860194]=-8.37578,[31860243]=2.30449,[31860480]=16.1975,[31860531]=51.691,[31860576]=-13.5407,[31860577]=-15.8781,[31860578]=-6.42293,[31860579]=-22.5944,[31860580]=-13.5609,[31860581]=-5.93697,[31860600]=-2.1325,[31860625]=-0.246873,[31860627]=2.07947,[31860628]=-1.95755,[31860650]=-47.0026,[31860651]=-0.561813,[31860768]=-55.5507,[31860792]=-134.44,[31860819]=14.0824,[31860864]=45.9864,[31860960]=-6.22401,[31860961]=1.99997,[31861249]=79.6729,[31861344]=-32.3535,[31861346]=-7.50085,[31861440]=5.6357,[31861491]=7.87569,[31861537]=36.5589,[31861632]=16.6511,[31861633]=1.35106,[31861634]=1.62416,[31861657]=16.1467,[31861660]=-31.6614,[31861683]=59.6009,[31861706]=23.967,[31861707]=1.57733,[31861708]=10.2173,[31861728]=-4.32408,[31861729]=-23.5168,[31861732]=2.06916,[31861752]=-9.11785,[31861753]=5.93771,[31861777]=10.2887,[31861804]=-0.641113,[31861824]=53.7033,[31861848]=-36.2903,[31861920]=22.4639,[31861922]=7.9692,[31861945]=185.981,[31906658]=-242.537,[31906659]=-114.133,[31906660]=-6.89455,[31906752]=-0.351481,[31906755]=-1.89546,[31906848]=-16.5128,[31906923]=-1.61468,[31907426]=-261.874,[31907525]=-14.9282,[31907712]=-166.427,[31907714]=-566.205,[31907715]=-179.564,[31907716]=-435.956,[31907717]=-74.0943,[31907736]=-2.79055,[31907738]=-30.2822,[31907760]=-51.0493,[31907763]=-28.5375,[31907786]=-297.097,[31907787]=-89.3401,[31907788]=-269.462,[31907808]=-168.476,[31907810]=-163.857,[31907811]=-102.574,[31907812]=-161.066,[31907813]=-249.263,[31907858]=-637.51,[31907859]=-56.23,[31907883]=-153.025,[31907884]=-97.8466,[31907904]=-274.583,[31907906]=-913.007,[31907907]=-75.7908,[31907908]=-228.999,[31907909]=-110.896,[31907952]=-29.0265,[31907955]=-62.9852,[31907978]=-127.907,[31907979]=-38.8128,[31907980]=-11.1616,[31908002]=-739.314,[31908003]=-199.397,[31908004]=-56.3314,[31908005]=-490.85,[31908048]=-48.1712,[31908051]=-64.2756,[31908052]=-779.949,[31908076]=-126.789,[31911169]=-10.8368,[31911172]=-28.8665,[31911264]=-12.992,[31911265]=-49.0074,[31911266]=-41.264,[31911267]=-37.5421,[31911268]=-48.4755,[31911269]=-1.81558,[31911288]=-2.14875,[31911315]=-0.259142,[31911339]=-19.0634,[31911340]=-21.2048,[31911360]=-65.7664,[31911361]=-18.0308,[31911456]=69.3632,[31912320]=-65.5495,[31912321]=-14.5469,[31912322]=-71.1589,[31912323]=-111.968,[31912324]=-83.4281,[31912325]=-72.0661,[31912345]=-3.68293,[31912346]=-3.84194,[31912369]=-6.15144,[31912394]=-22.8612,[31912416]=-52.0518,[31912417]=-38.4212,[31912418]=-41.0053,[31912419]=-58.3366,[31912420]=-27.6113,[31912421]=-16.7097,[31912440]=11.584,[31912442]=-186.269,[31912443]=-12.5742,[31912469]=-8.05845,[31912490]=-61.4441,[31912491]=-78.2123,[31912492]=-72.5377,[31912512]=-6.37502,[31912513]=1.91807,[31912514]=-62.9635,[31912515]=2.08954,[31912516]=-6.50081,[31912517]=-13.9762,[31912587]=0.00665686,[31912608]=-21.4,[31912609]=-30.1766,[31912610]=-2.94941,[31912611]=11.3868,[31912612]=-38.0705,[31912613]=-20.57,[31912682]=-97.3909,[31915104]=1.74142,[31915776]=12.9201,[31915778]=-6.05405,[31915851]=-49.3305,[31915872]=-19.1887,[31915873]=0.981701,[31915874]=-63.7727,[31915875]=-19.3683,[31915876]=-19.6824,[31915877]=-5.29831,[31915896]=-8.41334,[31915920]=2.93674,[31915921]=-6.01786,[31915946]=-31.2113,[31915947]=-96.4898,[31915968]=-4.0695,[31916064]=11.4948,[31916065]=-37.4986,[31916929]=59.369,[31916931]=-103.43,[31916932]=-66.4903,[31916933]=24.0226,[31916952]=20.1937,[31917002]=2.56956,[31917003]=-1.3392,[31917004]=30.0776,[31917024]=-6.66312,[31917025]=-4.73474,[31917026]=6.49541,[31917027]=-26.1552,[31917028]=-13.7101,[31917029]=-5.25095,[31917073]=-0.513135,[31917075]=-21.9186,[31917099]=25.707,[31917120]=42.2388,[31917144]=12.6787,[31917194]=-120.672,[31917216]=42.8122,[31917291]=11.9386,[31961472]=-106.081,[31961474]=-139.436,[31961952]=-24.3194,[31962003]=-86.8514,[31962048]=-0.330703,[31962146]=-48.3039,[31962195]=-5.99979,[31962242]=-556.498,[31962291]=-182.608,[31962336]=-24.3367,[31962338]=-169.472,[31962360]=-7.46752,[31962530]=-44.039,[31962531]=-9.63932,[31962626]=-16.8064,[31962628]=-321.581,[31962720]=-36.0923,[31962724]=-8.28831,[31962725]=-7.94487,[31962795]=-122.826,[31962816]=22.0712,[31962820]=-45.2209,[31962891]=-25.8499,[31963008]=-158.726,[31963010]=-302.117,[31963011]=-233.431,[31963012]=-87.3923,[31963013]=-203.166,[31963036]=-12.4686,[31963058]=-236.842,[31963060]=-438.762,[31963082]=-50.8017,[31963083]=-64.2817,[31963084]=-60.0252,[31963104]=-53.6032,[31963106]=-403.238,[31963107]=-256.4,[31963108]=-259.107,[31963109]=-241.533,[31963128]=-104.092,[31963133]=-56.8484,[31963152]=-15.2759,[31963155]=-80.7344,[31963156]=-41.4167,[31963157]=-7.2525,[31963178]=-113.405,[31963179]=-202.123,[31963180]=-87.6327,[31963200]=-242.554,[31963202]=-205.786,[31963203]=-55.04,[31963204]=-255.745,[31963275]=-4.43916,[31963296]=-89.9907,[31963298]=-156.847,[31963299]=-63.7252,[31963300]=-96.2316,[31963301]=-180.154,[31963322]=-94.3211,[31963370]=-120.04,[31965843]=-13.2925,[31966085]=-4.26128,[31966181]=-0.821278,[31966200]=-48.7438,[31966227]=-2.91693,[31966251]=-2.33982,[31966488]=-0.255243,[31966515]=-34.2951,[31966538]=-19.1063,[31966539]=-45.4153,[31966560]=0.616368,[31966561]=-19.3505,[31966563]=-39.3881,[31966608]=-16.5659,[31966611]=-80.2484,[31966635]=-8.48609,[31966656]=93.1237,[31966730]=-26.9424,[31966753]=12.567,[31966945]=-4.20182,[31966968]=-54.8257,[31966995]=-5.81313,[31967040]=-5.01364,[31967187]=1.18302,[31967234]=-67.2437,[31967236]=-4.5451,[31967307]=-3.97471,[31967308]=-12.0611,[31967329]=-50.0108,[31967330]=-17.147,[31967331]=-127.436,[31967352]=2.16918,[31967402]=-9.37741,[31967475]=-4.90294,[31967520]=-28.1651,[31967571]=-36.8268,[31967616]=-27.3315,[31967617]=-20.9627,[31967621]=-46.289,[31967640]=-5.79808,[31967641]=-10.5497,[31967665]=-2.44824,[31967690]=-14.9979,[31967691]=-113.746,[31967692]=39.3117,[31967712]=-46.1702,[31967713]=-8.59952,[31967714]=-44.4409,[31967715]=-141.136,[31967716]=-16.2299,[31967717]=-23.0236,[31967737]=-44.6473,[31967739]=-9.48759,[31967760]=-70.2484,[31967762]=-73.7145,[31967763]=-48.1003,[31967765]=3.08698,[31967786]=-2.4111,[31967787]=-37.9717,[31967788]=-15.8414,[31967808]=-91.5614,[31967809]=12.8233,[31967810]=-24.172,[31967812]=-30.3985,[31967856]=-9.39479,[31967857]=0.733862,[31967859]=-21.5822,[31967883]=4.71392,[31967905]=-28.4842,[31967928]=-24.2909,[31967929]=-19.9826,[31967955]=-22.165,[31967979]=-8.39191,[31970379]=-6.29559,[31970400]=-35.3626,[31970401]=-11.9768,[31970402]=-1.0736,[31970424]=-50.6444,[31970689]=-32.5587,[31970712]=-17.389,[31970736]=-1.76674,[31970739]=-15.724,[31970784]=-35.3194,[31970786]=-22.0682,[31970787]=-2.88754,[31970788]=-0.237905,[31970789]=-0.767492,[31970832]=-9.60896,[31970835]=-9.71727,[31970858]=-13.1685,[31970859]=-0.456735,[31970860]=1.1449,[31971072]=-17.0476,[31971073]=-68.8453,[31971075]=-26.693,[31971096]=-20.323,[31971122]=-24.8159,[31971123]=-5.70609,[31971146]=-1.87525,[31971147]=-29.5012,[31971148]=-79.6067,[31971168]=-18.109,[31971169]=0.734994,[31971170]=-76.1228,[31971171]=-27.1863,[31971172]=-24.7773,[31971173]=-27.2715,[31971192]=-2.46804,[31971193]=-1.03523,[31971194]=-9.07221,[31971195]=-3.90376,[31971216]=-4.1427,[31971217]=-23.9994,[31971218]=-22.1403,[31971219]=-0.0395765,[31971220]=-32.2647,[31971221]=-1.11577,[31971242]=-28.2858,[31971243]=-9.61966,[31971244]=-7.26986,[31971339]=-77.9591,[31971360]=12.9362,[31971485]=92.2513,[31971553]=49.8436,[31971648]=49.719,[31971845]=2.92401,[31971864]=-126.968,[31971915]=-2.35661,[31971937]=9.6934,[31971938]=0.403299,[31971939]=-47.9119,[31971940]=-29.0571,[31971964]=49.3834,[31971984]=-0.594029,[31971987]=-5.70152,[31972032]=24.5671,[31972229]=12.6353,[31972248]=7.11424,[31972249]=122.765,[31972250]=-68.3964,[31972251]=37.3993,[31972253]=10.1448,[31972273]=11.5885,[31972299]=38.9192,[31972300]=-22.2479,[31972320]=-40.7422,[31972321]=-6.94436,[31972322]=2.04351,[31972323]=-28.6353,[31972324]=-73.003,[31972325]=-9.41572,[31972344]=-28.2438,[31972345]=3.69504,[31972368]=1.71943,[31972369]=-33.2514,[31972394]=-59.0688,[31972395]=-34.3761,[31972396]=-5.64355,[31972416]=22.0897,[31972421]=60.9002,[31972441]=33.0765,[31972491]=103.323,[31972512]=13.9284,[31972587]=32.3089,[32017154]=-38.0375,[32017226]=-78.7195,[32017248]=-58.6825,[32017252]=-32.5375,[32017322]=-79.9187,[32017323]=-247.052,[32017440]=-0.37882,[32017515]=-0.454743,[32018091]=-10.2152,[32018304]=-124.691,[32018306]=-338.939,[32018307]=-104.535,[32018308]=-93.8342,[32018309]=-208.207,[32018328]=-73.8217,[32018330]=-307.719,[32018354]=-459.129,[32018355]=-235.212,[32018356]=-45.4433,[32018357]=-20.7804,[32018378]=-223.383,[32018379]=-134.298,[32018380]=-216.871,[32018400]=-225.487,[32018402]=-133.212,[32018403]=-86.9641,[32018404]=-83.1849,[32018405]=-62.1448,[32018424]=8.56202,[32018426]=-37.7752,[32018429]=-105.335,[32018450]=-142.786,[32018451]=-99.8045,[32018452]=23.1916,[32018453]=-153.131,[32018474]=-323.696,[32018475]=-245.409,[32018476]=-250.692,[32018496]=-7.18948,[32018498]=-88.7511,[32018499]=-246.117,[32018500]=-156.62,[32018501]=-66.0151,[32018520]=-27.4701,[32018546]=-102.572,[32018547]=-114.965,[32018570]=-188.677,[32018571]=-111.308,[32018572]=-158.553,[32018592]=-82.4624,[32018594]=-325.385,[32018596]=-72.3389,[32018597]=-83.4104,[32018640]=-69.9573,[32018644]=-151.491,[32018666]=-961.944,[32018667]=-178.292,[32018668]=-33.3213,[32021760]=-6.83644,[32021762]=-10.0781,[32021763]=-56.0722,[32021765]=-5.48963,[32021784]=-11.9513,[32021785]=-20.4443,[32021808]=4.63565,[32021835]=-18.4501,[32021836]=-24.6964,[32021856]=-76.0829,[32021857]=-48.8265,[32021858]=-83.6889,[32021859]=-37.9126,[32021860]=-4.72911,[32021861]=-10.9996,[32021904]=-0.602049,[32021905]=-68.1692,[32021906]=-4.13233,[32021908]=-37.5475,[32021930]=-33.5197,[32021931]=-16.3874,[32021932]=-113.817,[32022027]=-28.1915,[32022049]=-56.1739,[32022099]=10.0589,[32022122]=-161.525,[32022912]=-68.2094,[32022913]=-39.985,[32022914]=-152.675,[32022915]=-25.6742,[32022916]=-44.5618,[32022917]=-98.8526,[32022936]=-106.646,[32022937]=-4.33412,[32022938]=-27.5157,[32022939]=-23.3436,[32022941]=-93.6039,[32022960]=-151.273,[32022961]=-3.39703,[32022963]=-26.2247,[32022986]=-55.1678,[32022987]=-60.2387,[32022988]=-35.1665,[32023008]=2.33556,[32023009]=-22.5867,[32023010]=-13.0132,[32023011]=-88.2529,[32023012]=-44.677,[32023013]=-32.9183,[32023033]=-18.167,[32023034]=-75.5319,[32023036]=-49.0193,[32023057]=-35.0146,[32023059]=-15.9397,[32023060]=-31.5361,[32023082]=-160.295,[32023083]=-39.5694,[32023084]=-34.1716,[32023105]=-23.1119,[32023106]=-4.69391,[32023107]=-6.4653,[32023108]=-7.04101,[32023129]=-61.359,[32023155]=-1.79149,[32023178]=-80.6457,[32023179]=-113.299,[32023180]=-52.7572,[32023200]=-5.17229,[32023201]=-5.78052,[32023202]=-99.93,[32023204]=-1.09532,[32023274]=-93.0732,[32023275]=-9.37668,[32026368]=-12.7219,[32026369]=-5.37309,[32026370]=-52.678,[32026371]=-23.1421,[32026372]=-45.1985,[32026392]=-7.23283,[32026393]=-71.2178,[32026397]=-36.0772,[32026416]=-17.0462,[32026417]=6.81718,[32026419]=0.601107,[32026420]=-39.8021,[32026421]=-16.4908,[32026442]=-28.9304,[32026443]=-16.322,[32026444]=-40.1448,[32026464]=-22.1692,[32026465]=-11.8833,[32026466]=-29.6841,[32026467]=-11.9168,[32026468]=-70.9947,[32026469]=-33.206,[32026488]=-5.86406,[32026489]=-4.21765,[32026490]=-47.1045,[32026491]=-55.595,[32026512]=1.2552,[32026513]=0.68836,[32026514]=-2.73475,[32026515]=-50.2912,[32026516]=-4.44998,[32026517]=-10.3644,[32026538]=-48.328,[32026539]=-27.9632,[32026540]=-17.2232,[32026584]=3.5593,[32026635]=-31.8928,[32026731]=12.3512,[32026848]=3.06556,[32027520]=-53.5387,[32027521]=15.3953,[32027524]=-28.7927,[32027525]=2.43546,[32027544]=6.53764,[32027569]=21.0905,[32027570]=-109.175,[32027571]=27.4307,[32027594]=15.6762,[32027595]=-1.22573,[32027596]=-13.2844,[32027616]=-6.03939,[32027617]=-17.1308,[32027618]=-36.8943,[32027619]=2.99754,[32027620]=-53.0795,[32027621]=-8.5159,[32027640]=1.97145,[32027642]=3.21062,[32027645]=-9.15556,[32027664]=-19.9365,[32027665]=3.94478,[32027667]=-4.82439,[32027669]=1.3586,[32027690]=-42.6219,[32027691]=-11.4528,[32027692]=-38.3935,[32027712]=-21.285,[32027713]=23.0032,[32027787]=-12.0424,[32027788]=-2.05295,[32027808]=-8.44882,[32027859]=24.6645,[32027860]=4.46861,[32027884]=-23.7973,[32072162]=-23.4811,[32072184]=-17.956,[32072451]=-94.9188,[32072544]=-59.773,[32072547]=-13.7569,[32072640]=5.53415,[32072736]=-4.73659,[32072738]=-9.77112,[32072832]=-423.002,[32072834]=-20.0578,[32072836]=-128.988,[32072930]=-590.977,[32072931]=-413.285,[32072932]=-93.0096,[32073216]=-11.6668,[32073219]=-23.1285,[32073220]=-52.126,[32073291]=-4.26443,[32073312]=-62.1284,[32073314]=-334.196,[32073315]=-35.1357,[32073316]=-74.1971,[32073317]=-179.364,[32073408]=-5.36108,[32073410]=-122.776,[32073411]=-46.5572,[32073413]=-40.0556,[32073432]=-12.1703,[32073506]=-46.7231,[32073507]=-56.2086,[32073555]=-69.2639,[32073600]=-229.439,[32073602]=-728.548,[32073603]=-308.451,[32073604]=-183.918,[32073605]=-317.843,[32073624]=-10.7841,[32073626]=-15.2008,[32073652]=-8.61482,[32073653]=-135.861,[32073674]=-479.672,[32073676]=-25.8908,[32073696]=-127.361,[32073698]=-188.988,[32073699]=-91.0503,[32073700]=-179.858,[32073701]=-138.164,[32073747]=-8.67696,[32073770]=-82.54,[32073771]=-15.5324,[32073772]=-40.6303,[32073792]=-267.813,[32073794]=-274.399,[32073796]=-30.9193,[32073797]=-67.1355,[32073840]=-114.516,[32073843]=-19.7563,[32073866]=-162.141,[32073867]=-91.3873,[32073888]=-174.638,[32073890]=-661.345,[32073891]=-98.8177,[32073892]=-44.1874,[32073914]=-183.146,[32073936]=-38.8491,[32073939]=-9.84952,[32073963]=-48.9759,[32073964]=-17.4882,[32076339]=0.0319831,[32076384]=-9.10622,[32076672]=-2.53129,[32076673]=-96.7328,[32076723]=-0.248922,[32076768]=-41.415,[32076769]=-88.4056,[32076770]=-47.7836,[32076773]=-4.14988,[32077056]=-44.2253,[32077057]=-27.6554,[32077058]=-79.742,[32077059]=-33.937,[32077060]=-106.196,[32077080]=-46.9876,[32077104]=-8.99301,[32077107]=-35.8753,[32077131]=-13.7915,[32077152]=-28.5602,[32077153]=-11.3026,[32077154]=-53.5671,[32077156]=-46.4023,[32077176]=-3.54478,[32077177]=-24.7081,[32077227]=-17.0048,[32077249]=-25.3041,[32077344]=8.38665,[32077440]=-17.0098,[32077536]=-6.94961,[32077537]=-21.7994,[32077560]=43.043,[32077824]=-40.4095,[32077825]=-54.0684,[32077826]=-86.4628,[32077828]=-10.1294,[32077849]=-239.102,[32077920]=-68.8876,[32077921]=-14.5399,[32077922]=-52.2958,[32077924]=-6.95643,[32077925]=-49.4615,[32077944]=-0.227808,[32077994]=-125.323,[32077995]=-46.2013,[32078018]=-50.5647,[32078040]=-3.11229,[32078164]=-52.2928,[32078186]=-33.3692,[32078208]=-42.3251,[32078209]=-44.1423,[32078210]=-126.071,[32078211]=-21.5823,[32078212]=-38.084,[32078213]=-14.4691,[32078232]=-171.375,[32078257]=-41.6798,[32078282]=-157.554,[32078283]=-62.5883,[32078284]=-43.0588,[32078304]=-54.702,[32078305]=-42.5006,[32078306]=-108.252,[32078307]=-47.2916,[32078308]=-34.4821,[32078309]=-66.5637,[32078378]=-58.1508,[32078379]=-28.8472,[32078380]=-54.849,[32078400]=-1.83441,[32078401]=-8.92494,[32078402]=-5.37147,[32078476]=-21.3469,[32078496]=-61.16,[32078497]=-25.744,[32078498]=-42.508,[32078499]=-4.76278,[32078500]=-98.9686,[32078571]=-53.6478,[32080896]=-2.80147,[32080897]=-4.44195,[32080898]=-1.3764,[32080992]=-40.9217,[32080993]=-3.99946,[32080994]=-4.0976,[32081163]=-6.00745,[32081280]=-77.8692,[32081282]=-73.1456,[32081283]=-9.96404,[32081284]=-15.8025,[32081285]=-17.4573,[32081304]=2.50907,[32081355]=-2.48705,[32081376]=-10.5723,[32081377]=-56.1962,[32081378]=-60.7017,[32081379]=-64.3564,[32081380]=-7.67328,[32081381]=-22.4297,[32081400]=-47.828,[32081401]=-0.934601,[32081424]=-5.24512,[32081451]=-1.15783,[32081472]=-3.78332,[32081547]=-4.74242,[32081568]=-18.6396,[32081619]=-131.842,[32081643]=16.9283,[32081664]=-27.971,[32081665]=1.5818,[32081666]=-104.543,[32081667]=-57.9495,[32081668]=-21.2898,[32081669]=-8.90923,[32081688]=-82.4604,[32081689]=-14.0808,[32081712]=-5.01869,[32081738]=-23.5255,[32081739]=-4.43267,[32081740]=-5.57236,[32081760]=-17.4387,[32081761]=-35.3035,[32081762]=-65.389,[32081763]=-36.0285,[32081764]=-38.6482,[32081765]=-34.5853,[32081784]=-73.5337,[32081785]=-14.8223,[32081809]=0.0650403,[32081811]=-5.62754,[32081812]=-7.4376,[32081834]=-15.2426,[32081835]=-56.9619,[32081836]=-41.2481,[32081856]=-55.6311,[32081952]=21.9067,[32081976]=10.6945,[32082003]=19.8586,[32082027]=-25.1243,[32082050]=-20.9676,[32082123]=11.4775,[32082147]=-0.9114,[32082432]=-16.6765,[32082436]=24.4746,[32082483]=-0.146134,[32082528]=-81.3924,[32082529]=-15.7241,[32082530]=-64.8096,[32082531]=-24.014,[32082532]=-0.98786,[32082533]=-31.3699,[32082720]=-57.912,[32082795]=-40.6521,[32082816]=-30.0662,[32082817]=-28.6257,[32082818]=5.26962,[32082819]=-13.7188,[32082820]=-20.4255,[32082821]=-49.4249,[32082865]=3.99157,[32082890]=-41.8223,[32082891]=-4.22188,[32082892]=-12.6027,[32082912]=-35.6554,[32082913]=-29.7561,[32082914]=-55.1135,[32082915]=-25.6001,[32082916]=-21.6952,[32082917]=-10.6867,[32082936]=-0.771291,[32082960]=-15.8675,[32082986]=-31.5726,[32082987]=-5.45473,[32082988]=-25.9342,[32083009]=35.071,[32083032]=87.2379,[32083059]=-13.4157,[32083083]=33.7351,[32083105]=11.43,[32083108]=5.65185,[32083155]=3.1164,[32083179]=51.0894,[32083180]=-35.4427,[32183043]=6.8208,[32183136]=37.52,[32183139]=-77.1396,[32183426]=-8.18519,[32183763]=-147.732,[32183808]=-43.8299,[32183810]=-85.284,[32183904]=-158.25,[32184000]=-52.5922,[32184002]=-86.8019,[32184096]=-1286.75,[32184099]=-17.468,[32184147]=-29.703,[32184192]=-177.403,[32184194]=-7.37074,[32184196]=-115.927,[32184197]=-76.8815,[32184219]=-64.3893,[32184220]=-72.7812,[32184221]=-74.3817,[32184266]=-26.4218,[32184267]=-551.037,[32184288]=-337.452,[32184291]=-158.965,[32184292]=-139.35,[32184293]=-259.176,[32184336]=-106.229,[32184338]=-119.702,[32184340]=-20.4274,[32184341]=-155.265,[32184363]=-145.051,[32184384]=-17.9853,[32184388]=-77.0562,[32184389]=-2.27988,[32184408]=-32.9179,[32184410]=-7.95664,[32184432]=-2.20817,[32184435]=-8.56082,[32184459]=-276.176,[32184480]=-165.13,[32184482]=-97.6179,[32184483]=-43.2835,[32184484]=-91.8591,[32184485]=-111.986,[32184506]=-18.9285,[32184528]=-27.6527,[32184531]=-20.7431,[32184554]=-185.31,[32186880]=0.219989,[32186976]=-113.566,[32187361]=-47.6752,[32187648]=1.24116,[32187744]=-12.2778,[32187746]=-42.2458,[32187795]=-17.8205,[32187819]=-4.9583,[32187841]=0.291305,[32187936]=16.1069,[32188128]=-7.3266,[32188322]=0.980494,[32188512]=-26.8297,[32188513]=-1.79847,[32188514]=-94.6049,[32188515]=-7.48672,[32188541]=-38.7003,[32188613]=4.57317,[32188704]=1.76618,[32188800]=-15.8568,[32188801]=-25.6815,[32188802]=-52.1569,[32188803]=-27.0872,[32188804]=-9.45278,[32188825]=-5.95226,[32188826]=-33.5035,[32188848]=-3.71243,[32188851]=-15.7595,[32188875]=-0.74758,[32188896]=-15.4806,[32188897]=-11.98,[32188898]=-88.3572,[32188899]=-11.9645,[32188900]=-6.46139,[32188901]=-74.1167,[32188920]=4.3621,[32188944]=-8.56993,[32188947]=-5.24179,[32188949]=-29.5536,[32188970]=-7.23977,[32188971]=-7.17516,[32188972]=-6.28456,[32188993]=-2.67895,[32189016]=-14.7791,[32189017]=-5.9834,[32189018]=-29.8876,[32189043]=2.34049,[32189067]=1.44192,[32189088]=-3.73994,[32189090]=-21.8494,[32189091]=11.9231,[32189092]=-4.45804,[32189093]=-28.6952,[32189112]=-172.563,[32189139]=-6.84087,[32189163]=-8.14862,[32191587]=-2.89884,[32191872]=41.4626,[32191968]=1.50615,[32191969]=-53.6746,[32191970]=-4.96024,[32191972]=-3.81765,[32191992]=-5.54709,[32192256]=15.001,[32192353]=-5.58148,[32192356]=-6.86213,[32192376]=-8.12617,[32192400]=-1.99976,[32192401]=2.1762,[32192426]=-7.62509,[32192427]=-8.19448,[32192472]=-5.04403,[32192499]=-6.32631,[32192544]=-28.0941,[32192545]=-7.30689,[32192736]=1.90684,[32193024]=169.441,[32193121]=3.77825,[32193144]=-28.3808,[32193216]=55.9364,[32193217]=2.38191,[32193312]=32.3927,[32193408]=23.7107,[32193409]=51.056,[32193411]=20.6173,[32193432]=129.036,[32193433]=100.875,[32193435]=-2.4206,[32193456]=1.45475,[32193505]=-9.90588,[32193507]=-20.0599,[32193552]=-0.700898,[32193555]=-9.58312,[32193600]=-111.023,[32193601]=-23.8062,[32193602]=8.74744,[32193603]=65.4178,[32193624]=9.39992,[32193628]=83.7102,[32193697]=8.92299,[32238340]=-9.71346,[32238432]=-104.779,[32238528]=13.0371,[32239488]=-242.035,[32239490]=-270.393,[32239491]=-153.311,[32239492]=-169.153,[32239493]=-267.461,[32239536]=-86.4718,[32239541]=-56.59,[32239562]=-73.714,[32239563]=-100.709,[32239564]=-95.3492,[32239584]=-102.575,[32239586]=-311.131,[32239587]=-344.206,[32239588]=-165.324,[32239589]=-106.545,[32239610]=-205.785,[32239632]=-22.1233,[32239634]=-13.5656,[32239635]=-14.8225,[32239658]=-527.883,[32239660]=-288.739,[32239680]=-212.472,[32239682]=-375.301,[32239683]=-75.218,[32239684]=-233.711,[32239685]=-166.117,[32239730]=-19.4569,[32239731]=-4.47957,[32239733]=-19.2844,[32239755]=-156.706,[32239776]=-255.066,[32239778]=-999.655,[32239779]=-105.012,[32239780]=-240.372,[32239781]=-115.826,[32239800]=-70.1544,[32239803]=-99.8156,[32239827]=-2.90315,[32239851]=-391.207,[32239852]=-347.374,[32242944]=-62.1906,[32242946]=-63.4691,[32242948]=-3.67128,[32243019]=-58.8954,[32243020]=-47.6424,[32243040]=-26.0957,[32243041]=-101.018,[32243042]=-126.185,[32243043]=-18.8824,[32243044]=-46.5953,[32243045]=-30.0186,[32243064]=4.16635,[32243090]=-77.9365,[32243283]=13.2979,[32244096]=-56.238,[32244097]=-67.4827,[32244098]=-47.5598,[32244099]=-32.3744,[32244100]=-139.079,[32244101]=-10.0433,[32244120]=-1.40774,[32244144]=-69.3376,[32244147]=-2.36824,[32244170]=-96.5771,[32244171]=-105.042,[32244172]=35.0023,[32244192]=-69.0572,[32244193]=-31.6943,[32244194]=-58.5669,[32244195]=-60.8185,[32244196]=-52.5635,[32244197]=-59.3789,[32244216]=-2.76727,[32244217]=-5.75466,[32244240]=13.5142,[32244266]=-88.8943,[32244267]=-16.6162,[32244268]=-34.3162,[32244288]=-15.5349,[32244289]=-19.34,[32244290]=-28.8509,[32244313]=-20.0973,[32244363]=-50.0673,[32244384]=-35.9223,[32244385]=-80.2406,[32244386]=6.45964,[32244388]=-13.1937,[32244458]=-69.7151,[32244459]=-7.53713,[32244460]=2.57322,[32247264]=-0.321687,[32247552]=-26.8935,[32247553]=-15.5142,[32247554]=-60.788,[32247555]=1.45344,[32247557]=-1.17511,[32247627]=-4.61661,[32247648]=-11.7393,[32247649]=-7.10893,[32247650]=-36.5045,[32247651]=-27.5033,[32247652]=-33.1668,[32247653]=-63.9509,[32247673]=-4.65172,[32247696]=0.439483,[32247699]=-7.18764,[32247722]=-21.8537,[32247744]=-1.62182,[32247840]=-77.4972,[32247841]=25.963,[32248032]=-9.76975,[32248704]=54.3572,[32248705]=-1.01799,[32248706]=-58.205,[32248707]=4.52868,[32248708]=-27.2692,[32248709]=-14.4604,[32248728]=-2.54437,[32248778]=2.23596,[32248779]=9.48544,[32248800]=-10.9486,[32248801]=-11.8056,[32248802]=-70.9725,[32248803]=-22.1366,[32248804]=-6.12822,[32248805]=-7.8403,[32248875]=3.75619,[32248896]=47.4607,[32248897]=3.63152,[32248898]=26.2431,[32248920]=-56.8865,[32248971]=5.33405,[32248993]=75.6184,[32293632]=3.95345,[32293728]=-12.6357,[32294040]=-45.1816,[32294304]=-24.137,[32294400]=-58.432,[32294402]=-37.0465,[32294403]=-78.467,[32294405]=-112.364,[32294498]=-48.8141,[32294499]=-37.0164,[32294501]=-66.033,[32294596]=-22.503,[32294597]=-422.861,[32294618]=-556.312,[32294688]=-7.4713,[32294690]=-26.3247,[32294691]=-84.5983,[32294736]=-0.912158,[32294784]=-91.33,[32294786]=-89.4804,[32294787]=-167.279,[32294788]=-214.119,[32294789]=-53.4076,[32294808]=-70.1895,[32294810]=-439.272,[32294832]=-96.0752,[32294834]=-41.8166,[32294835]=-30.466,[32294859]=-108.014,[32294880]=-183.1,[32294882]=-623.336,[32294883]=-265.044,[32294884]=-32.2283,[32294885]=-88.5465,[32294904]=-139.489,[32294906]=-56.3771,[32294928]=-26.369,[32294930]=-11.4924,[32294931]=-13.7543,[32294932]=-90.0315,[32294955]=-99.7296,[32294956]=-485.729,[32294976]=-93.0587,[32294978]=-109.07,[32294980]=-51.8427,[32294981]=-44.6315,[32295024]=-6.43936,[32295050]=-7.75658,[32295051]=-585.476,[32295072]=-118.854,[32295074]=-399.609,[32295076]=-118.845,[32295077]=-103.675,[32295096]=-562.263,[32295146]=-163.782,[32297568]=2.27579,[32297907]=1.34958,[32297952]=-0.461775,[32297976]=-1.82888,[32298027]=-80.1719,[32298170]=-44.4897,[32298315]=1.86245,[32298336]=-28.8656,[32298337]=-3.12207,[32298338]=-163.361,[32298340]=-16.4883,[32298341]=-2.27945,[32298360]=-1.83676,[32298410]=-2.27299,[32298720]=-5.32988,[32298816]=-34.5861,[32299008]=-111.566,[32299009]=-102.749,[32299010]=-16.9099,[32299011]=-50.5571,[32299083]=-1.3766,[32299104]=-15.4479,[32299105]=-29.4887,[32299106]=-48.9605,[32299129]=-4.08637,[32299155]=-7.92168,[32299180]=-42.451,[32299200]=5.3141,[32299203]=3.30233,[32299296]=-92.3061,[32299298]=-6.36758,[32299299]=-0.546351,[32299392]=-102.815,[32299393]=-20.0693,[32299394]=-31.3235,[32299395]=-14.1199,[32299396]=-2.73735,[32299440]=-205.389,[32299443]=-72.855,[32299466]=-0.849907,[32299467]=-50.813,[32299468]=-181.739,[32299488]=-26.6514,[32299490]=-89.0888,[32299491]=-17.4295,[32299492]=-61.9083,[32299493]=-57.048,[32299516]=-4.92353,[32299517]=-1.82029,[32299536]=-10.9439,[32299540]=-17.9532,[32299562]=-5.3105,[32299564]=0.628809,[32299584]=5.63311,[32299585]=-15.6061,[32299586]=-56.697,[32299659]=0.930296,[32299680]=-25.9999,[32299681]=-0.0755013,[32299683]=-4.23362,[32299731]=-6.10229,[32299754]=-90.4114,[32299755]=7.56448,[32302081]=-154.868,[32302084]=-14.3983,[32302104]=-70.7231,[32302176]=-0.913434,[32302177]=-0.452033,[32302443]=-31.5716,[32302465]=-51.7324,[32302512]=-42.3414,[32302515]=-41.6578,[32302539]=3.02473,[32302560]=-71.4863,[32302561]=-0.326018,[32302562]=-25.8163,[32302564]=-44.0637,[32302611]=-19.8636,[32302635]=-7.9899,[32302656]=-8.01351,[32302680]=-10.2335,[32302731]=-20.5406,[32302776]=-55.977,[32302848]=-5.65695,[32302849]=6.54592,[32302851]=-71.1805,[32302922]=-92.5846,[32302923]=0.815402,[32302944]=-14.9843,[32302945]=-20.5768,[32302946]=-20.9324,[32302947]=-40.861,[32302948]=-42.0618,[32302949]=-24.4553,[32302968]=-21.1931,[32302969]=3.45248,[32302970]=-11.447,[32302992]=2.00582,[32302993]=-2.69525,[32302995]=-5.81909,[32302997]=-23.2848,[32303018]=-67.6665,[32303019]=-13.2557,[32303020]=-32.669,[32303115]=11.0626,[32303232]=-48.2773,[32303256]=-5.04645,[32303257]=2.84804,[32303284]=-7.21871,[32303333]=7.93503,[32303352]=4.04728,[32303402]=0.324518,[32303403]=-7.89789,[32303475]=4.29102,[32303520]=4.33466,[32303617]=44.4142,[32303618]=-26.212,[32303620]=14.9028,[32303667]=15.0074,[32303712]=0.608296,[32303714]=-12.4844,[32303787]=-1.44082,[32303808]=-5.96912,[32303809]=101.91,[32303856]=18.2356,[32303883]=19.1897,[32304001]=1.62842,[32304003]=-4.46861,[32304005]=8.26457,[32304051]=8.5883,[32304074]=-17.6211,[32304075]=21.2043,[32304097]=-47.4768,[32304098]=-71.5902,[32304099]=-17.559,[32304100]=1.22391,[32304101]=-12.0251,[32304120]=-0.555101,[32304121]=-20.923,[32304123]=-29.3134,[32304125]=0.806968,[32304144]=-13.65,[32304147]=-1.72418,[32304170]=-87.9743,[32304171]=-9.69443,[32304172]=-23.0485,[32304193]=17.6925,[32304196]=4.54219,[32304243]=40.0603,[32304244]=1.62866,[32304267]=10.1393,[32304288]=23.6106,[32304289]=20.6158,[32304312]=6.8609,[32304339]=23.8361,[32304364]=30.8843,[32348928]=-17.3559,[32349003]=-66.1174,[32349024]=-44.6867,[32349027]=-323.991,[32349028]=-64.3094,[32349075]=-1.81167,[32349098]=0.228942,[32349099]=-8.14011,[32349195]=-0.314913,[32350080]=-163.066,[32350082]=-143.404,[32350083]=-109.276,[32350084]=-332.466,[32350085]=-325.491,[32350104]=-102.893,[32350106]=-841.468,[32350107]=-88.7167,[32350128]=-25.5513,[32350130]=-53.7297,[32350131]=-7.32923,[32350133]=-133.827,[32350154]=-632.06,[32350155]=-109.879,[32350156]=-621.882,[32350176]=-84.9386,[32350178]=-376.258,[32350179]=-198.294,[32350180]=-189.463,[32350181]=-166.542,[32350202]=-271.606,[32350203]=-55.1626,[32350224]=-353.676,[32350226]=-4.23617,[32350227]=-8.147,[32350228]=-74.0843,[32350229]=-62.3117,[32350250]=-430.715,[32350251]=-86.6876,[32350252]=-249.392,[32350272]=-243.538,[32350274]=-109.617,[32350275]=-47.2667,[32350276]=-30.0742,[32350277]=-49.5068,[32350296]=-6.02634,[32350322]=-115.682,[32350323]=-103.823,[32350346]=-246.521,[32350347]=-467.987,[32350348]=-272.967,[32350368]=-229.061,[32350370]=-274.236,[32350371]=-88.5644,[32350372]=-460.651,[32350373]=-96.4967,[32350392]=-602.94,[32350394]=-161.596,[32350442]=-552.661,[32350443]=-400.745,[32350444]=-4.16225,[32353152]=3.89003,[32353537]=-31.9095,[32353539]=-14.2768,[32353584]=-3.36325,[32353610]=-46.2696,[32353611]=-53.7188,[32353612]=-33.7433,[32353632]=-16.4545,[32353633]=-24.2625,[32353634]=-1.36962,[32353637]=-28.3688,[32353656]=-41.8586,[32353657]=-12.3674,[32353680]=-38.1188,[32353682]=-36.6121,[32353683]=-1.22789,[32353684]=-9.46403,[32353706]=-68.4915,[32353707]=-58.2546,[32353708]=-24.1937,[32353779]=-0.09945,[32353898]=-40.4597,[32354355]=-3.58679,[32354688]=-94.3491,[32354689]=-51.4695,[32354690]=-187.123,[32354691]=-45.3787,[32354692]=-34.4382,[32354693]=-52.1842,[32354712]=-46.417,[32354714]=-21.6238,[32354736]=-28.9116,[32354737]=39.6734,[32354739]=-40.4363,[32354740]=-12.9323,[32354741]=-23.9464,[32354762]=-36.0788,[32354763]=-49.1294,[32354764]=-49.0995,[32354784]=-22.7372,[32354785]=-44.4353,[32354786]=-116.755,[32354787]=-3.86126,[32354788]=-88.8386,[32354789]=-53.8578,[32354809]=-63.4824,[32354810]=-68.2833,[32354832]=-3.50018,[32354834]=-77.2994,[32354835]=-18.3866,[32354836]=-14.7591,[32354858]=-42.1068,[32354859]=-49.0226,[32354860]=-29.1206,[32354880]=-0.0424949,[32354881]=-66.6478,[32354882]=-88.7914,[32354883]=0.204252,[32354884]=-11.8553,[32354954]=-0.889873,[32354955]=-55.1665,[32354956]=-34.805,[32354976]=-1.1074,[32354977]=-3.52354,[32354979]=-44.972,[32354981]=-33.2027,[32355001]=6.00758,[32355050]=-1.9474,[32355051]=-44.6538,[32355052]=-6.19948,[32357760]=2.43168,[32358144]=-10.5774,[32358145]=-16.0983,[32358146]=-15.2393,[32358147]=-29.3668,[32358149]=-40.7672,[32358168]=-2.03993,[32358169]=-30.7494,[32358171]=-1.48473,[32358192]=3.30497,[32358193]=-24.4754,[32358218]=-39.6342,[32358219]=-9.56071,[32358220]=-24.5096,[32358240]=1.51185,[32358241]=-28.1984,[32358242]=-62.6299,[32358243]=-30.681,[32358244]=-39.4111,[32358245]=-3.75867,[32358264]=1.21893,[32358265]=-5.66741,[32358266]=-30.4876,[32358269]=-3.40877,[32358288]=-5.01759,[32358289]=-21.6641,[32358290]=-11.6184,[32358291]=-22.4554,[32358292]=-40.4043,[32358293]=-16.0154,[32358314]=-55.6838,[32358315]=-12.4857,[32358316]=-27.2761,[32358360]=19.812,[32358411]=3.70215,[32358432]=8.63198,[32358507]=9.27731,[32359296]=-14.9291,[32359297]=-11.4565,[32359298]=7.03693,[32359299]=-2.77825,[32359300]=46.4027,[32359301]=167.11,[32359322]=-67.0062,[32359344]=16.4165,[32359345]=15.3384,[32359370]=-3.88271,[32359371]=2.93402,[32359372]=-24.2114,[32359392]=-19.0868,[32359393]=28.2097,[32359396]=-31.829,[32359397]=11.7953,[32359416]=-43.888,[32359417]=-44.3304,[32359440]=10.0882,[32359441]=0.54894,[32359466]=-83.1604,[32359467]=-7.64427,[32359468]=-5.62953,[32359488]=-0.292732,[32359489]=26.685,[32359490]=34.4819,[32359493]=-86.5492,[32359563]=-59.8417,[32359564]=19.0947,[32359584]=55.7236,[32359635]=2.26416,[32359659]=55.6297,[32359660]=8.98694,[32403552]=-224.583,[32404226]=-965.538,[32404320]=-43.4973,[32404395]=14.0405,[32404416]=4.85372,[32404704]=-20.6507,[32404706]=-216.203,[32404708]=-127.005,[32404800]=-15.7586,[32404992]=-91.4881,[32404994]=-55.2856,[32404995]=-409.057,[32404996]=-6.40923,[32405088]=-18.1466,[32405091]=-117.361,[32405093]=-595.958,[32405114]=-16.2256,[32405163]=-43.7058,[32405188]=-12.0401,[32405235]=-107.706,[32405282]=-353.802,[32405304]=-91.053,[32405331]=-244.354,[32405355]=-15.1539,[32405376]=-169.737,[32405378]=-216.028,[32405379]=-144.462,[32405380]=-347.152,[32405381]=-243.302,[32405402]=-129.18,[32405424]=-24.5261,[32405426]=-197.728,[32405427]=-35.6822,[32405450]=-385.005,[32405452]=-167.119,[32405472]=-78.9735,[32405474]=-498.354,[32405475]=-158.728,[32405476]=-193.752,[32405477]=-145.67,[32405546]=-129.265,[32405547]=-49.2838,[32405548]=-398.412,[32405568]=-79.0118,[32405570]=-212.605,[32405571]=-283.305,[32405572]=-19.4436,[32405573]=-31.1287,[32405616]=-19.9237,[32405643]=-84.0513,[32405644]=-0.294411,[32405664]=-132.769,[32405666]=-150.414,[32405667]=-50.093,[32405715]=-42.7828,[32405740]=-1024.29,[32408064]=1.55246,[32408160]=-86.4201,[32408449]=-7.39782,[32408450]=-4.82531,[32408544]=-27.4425,[32408545]=-82.8653,[32408546]=2.62497,[32408547]=-44.4531,[32408549]=2.01288,[32408832]=-7.04749,[32408833]=-2.407,[32408834]=-122.951,[32408835]=-6.54341,[32408836]=-41.6285,[32408837]=-74.1991,[32408906]=-95.7524,[32408908]=-37.5536,[32408928]=-53.2866,[32408929]=-82.4288,[32408930]=-28.6728,[32408931]=-32.0827,[32408932]=-82.7905,[32408933]=-4.0661,[32409171]=-25.8092,[32409218]=-26.3271,[32409312]=-39.6118,[32409316]=-37.8056,[32409504]=-0.810246,[32409600]=-28.8866,[32409601]=-80.2854,[32409602]=-23.1709,[32409603]=-29.8708,[32409604]=-89.3759,[32409605]=-79.5684,[32409696]=-14.2567,[32409697]=6.55956,[32409698]=-46.2887,[32409699]=-19.4164,[32409700]=-35.1938,[32409701]=-97.4706,[32409771]=-9.76334,[32409792]=2.15531,[32409794]=-112.151,[32409795]=6.0831,[32409816]=-38.5395,[32409843]=-3.50955,[32409984]=-44.2858,[32409985]=-41.6532,[32409986]=-87.2384,[32409987]=-56.7107,[32409988]=-21.9386,[32409989]=-36.6117,[32410033]=-100.968,[32410035]=-54.2863,[32410058]=-71.5991,[32410059]=-45.5971,[32410060]=-77.1543,[32410080]=-35.2918,[32410081]=-33.5469,[32410082]=-69.9425,[32410083]=-108.934,[32410084]=-45.1652,[32410085]=-35.37,[32410154]=-57.5673,[32410155]=-33.9852,[32410176]=-11.8138,[32410177]=-178.107,[32410178]=-21.0533,[32410180]=-93.2025,[32410272]=26.9219,[32410273]=-4.43871,[32410274]=-10.0401,[32410275]=-25.4096,[32410296]=-77.9306,[32410346]=-99.2244,[32410347]=-13.6318,[32412672]=-52.9406,[32412673]=-3.67618,[32412674]=-77.3825,[32412675]=-43.4453,[32412768]=-10.6707,[32412769]=-93.7654,[32412770]=-159.411,[32412771]=-1.40995,[32412843]=-38.6,[32413056]=2.29379,[32413057]=-9.57326,[32413058]=-99.4514,[32413059]=-47.5524,[32413060]=-5.58373,[32413061]=-81.4711,[32413080]=-36.8457,[32413152]=-15.2743,[32413153]=-31.4915,[32413154]=-115.192,[32413155]=-52.3403,[32413156]=-90.796,[32413157]=-63.4501,[32413227]=-5.7842,[32413248]=3.4963,[32413440]=-28.7538,[32413441]=-25.7054,[32413442]=-54.3556,[32413443]=-28.4253,[32413444]=-9.09491,[32413445]=-74.9394,[32413464]=-4.53274,[32413466]=-33.0696,[32413467]=-1.64538,[32413468]=-28.7656,[32413492]=-23.6843,[32413514]=-3.86281,[32413515]=4.16026,[32413516]=-61.7578,[32413536]=-14.0607,[32413537]=-16.504,[32413538]=-63.0199,[32413539]=-46.159,[32413540]=-25.7212,[32413541]=-72.4989,[32413561]=-18.6952,[32413562]=-20.6279,[32413563]=-3.82865,[32413584]=-0.513225,[32413587]=-0.193956,[32413589]=-3.21094,[32413611]=-15.7612,[32413612]=-5.09349,[32413728]=-3.44532,[32413824]=-14.6863,[32413825]=3.96514,[32413848]=-32.9914,[32413875]=-47.3357,[32413899]=-3.75797,[32413921]=-4.00668,[32413923]=-8.66164,[32413995]=1.52112,[32413996]=-3.04496,[32414016]=3.29821,[32414208]=2.43569,[32414209]=71.8987,[32414211]=35.6699,[32414212]=-7.68134,[32414282]=-73.1239,[32414283]=-92.6615,[32414304]=-10.1315,[32414305]=-30.49,[32414306]=-29.0918,[32414307]=-56.8271,[32414308]=-18.0044,[32414309]=-67.4146,[32414378]=-25.4367,[32414379]=-46.6148,[32414380]=-4.02799,[32414400]=11.7488,[32414401]=6.34272,[32414404]=2.52959,[32414451]=-19.6637,[32414475]=55.4305,[32414496]=33.5809,[32414592]=6.4598,[32414593]=-4.69128,[32414594]=-2.79062,[32414595]=-0.915244,[32414596]=-9.52222,[32414597]=-9.6676,[32414616]=1.59064,[32414640]=74.3896,[32414666]=-1.59503,[32414667]=41.0827,[32414668]=15.355,[32414688]=-28.0471,[32414689]=-5.88852,[32414690]=1.14544,[32414691]=-18.8891,[32414692]=-43.3283,[32414693]=-18.7388,[32414712]=10.4203,[32414736]=-8.70307,[32414739]=4.78215,[32414762]=-25.9253,[32414763]=30.3325,[32414784]=-4.12651,[32414785]=52.0504,[32414808]=30.9534,[32414835]=24.6824,[32414880]=8.5823,[32414881]=-9.20927,[32414905]=-13.7994,[32414954]=-23.8738,[32414955]=-23.8252,[32514720]=-7.66188,[32514912]=-11.7428,[32514914]=-123.429,[32515105]=-1.2907,[32515201]=-0.447637,[32515320]=-17.9083,[32515585]=-9.66539,[32515586]=-707.076,[32515587]=-105.241,[32515680]=-260.791,[32515681]=-23.9773,[32515682]=-46.7967,[32515683]=-2.18791,[32515704]=-706.864,[32515755]=-98.5227,[32515776]=-7.92109,[32515875]=-7.38946,[32515876]=2.24003,[32515968]=-608.925,[32515969]=-14.3347,[32515970]=-83.1169,[32515971]=-48.9147,[32515973]=-74.4896,[32515993]=-163.818,[32516016]=-593.415,[32516064]=-21.8145,[32516065]=-37.3265,[32516066]=-210.249,[32516067]=-592.367,[32516068]=-65.3999,[32516069]=-6.61351,[32516089]=-58.8355,[32516090]=-28.0542,[32516112]=-26.9588,[32516113]=-1.35354,[32516115]=-27.0326,[32516165]=-19.3752,[32516256]=-37.3952,[32516307]=-21.9951,[32519136]=-4.64888,[32519138]=-5.85182,[32519520]=-1.43427,[32519952]=-22.6202,[32520289]=-3.32232,[32520290]=3.89305,[32520389]=-2.05854,[32520576]=27.9298,[32520577]=-41.7073,[32520579]=-2.30684,[32520601]=-2.67946,[32520672]=-1.23191,[32520673]=-17.7602,[32520674]=-49.4193,[32520675]=3.30606,[32520677]=-4.47883,[32520697]=0.192818,[32520720]=-9.25477,[32520723]=-5.59867,[32520768]=0.263454,[32520819]=38.1672,[32520915]=23.4491,[32523361]=1.31646,[32523744]=0.0739158,[32523747]=0.0647076,[32523748]=-18.9409,[32523795]=0.97932,[32524128]=-4.66622,[32524129]=-7.52674,[32524131]=-2.19935,[32524132]=-2.67883,[32524152]=13.5522,[32524155]=-14.7072,[32524800]=59.8895,[32525184]=3.98128,[32525280]=3.91566,[32525281]=-1.63016,[32525304]=-0.244128,[32525331]=-6.83466,[32525332]=-4.42032,[32525378]=-5.47407,[32525381]=17.784,[32570208]=-15.3674,[32570209]=-169.77,[32570211]=-233.959,[32570401]=-7.52823,[32570405]=-28.5064,[32571264]=-60.8039,[32571265]=-240.103,[32571266]=-384.488,[32571267]=-265.028,[32571268]=-83.8123,[32571269]=-124.291,[32571292]=-37.2799,[32571312]=-67.117,[32571315]=-249.781,[32571338]=-44.3319,[32571340]=-250.165,[32571360]=-205.839,[32571361]=-195.962,[32571362]=-163.118,[32571363]=-174.39,[32571364]=-207.69,[32571365]=-78.2488,[32571385]=-8.49433,[32571409]=-84.5179,[32571434]=-259.468,[32571435]=-63.2759,[32571436]=-145.23,[32571457]=-27.6252,[32571458]=-150.511,[32571459]=-157.169,[32571460]=-56.1458,[32571461]=-716.167,[32571480]=-2.04629,[32571485]=-246.888,[32571506]=-3.46553,[32571507]=-486.244,[32571530]=-14.2658,[32571531]=-6.18365,[32571552]=-382.773,[32571553]=-83.8658,[32571554]=-76.1587,[32571556]=-209.245,[32571557]=-56.0215,[32571579]=10.4711,[32571603]=-423.993,[32574818]=-125.696,[32574821]=-23.4013,[32574892]=-24.0182,[32575008]=-63.5246,[32575873]=-28.7769,[32575874]=-166.859,[32575875]=-41.6211,[32575876]=-30.2026,[32575877]=-9.57482,[32575900]=-4.58802,[32575923]=-2.12857,[32575968]=-74.7424,[32575969]=-38.2198,[32575970]=-49.8172,[32575971]=-62.0776,[32575972]=-28.7254,[32575973]=-18.1698,[32575996]=-12.9469,[32576042]=-10.8342,[32576043]=-66.8819,[32576065]=-1.7386,[32576067]=-9.47849,[32576068]=-12.9302,[32576069]=-6.53146,[32576088]=-112.685,[32576089]=1.06809,[32576160]=-14.8055,[32576162]=-29.5999,[32576163]=-6.88114,[32576164]=31.0254,[32576184]=2.05996,[32576210]=-157.602,[32576211]=18.3145,[32579328]=8.90357,[32579330]=-2.2418,[32579331]=-2.62139,[32579333]=-1.13533,[32579403]=6.25874,[32579424]=-37.3062,[32579425]=-46.1129,[32579426]=-65.3803,[32579427]=-9.32616,[32579428]=-27.5024,[32579429]=-17.8673,[32579475]=-0.856435,[32579500]=11.5255,[32579520]=-7.52871,[32580480]=21.2423,[32580531]=-110.706,[32580555]=-73.978,[32580576]=-0.142243,[32580579]=2.68094,[32580580]=0.621139,[32580581]=-0.159469,[32580600]=-3.6613,[32580625]=-4.77256,[32580651]=-11.27,[32580673]=-33.2103,[32580697]=13.7432,[32580747]=8.63584,[32580769]=11.5659,[32580772]=18.8452,[32625408]=-35.6974,[32625505]=4.97074,[32625843]=-19.4341,[32625889]=-97.6048,[32625891]=-23.4798,[32626176]=-15.9423,[32626177]=-10.9764,[32626179]=-112.028,[32626201]=-12.3276,[32626272]=-31.5009,[32626273]=-9.42025,[32626274]=-285.531,[32626275]=-129.433,[32626277]=-48.286,[32626368]=-45.4567,[32626370]=-2.70098,[32626371]=-423.018,[32626464]=-28.7957,[32626466]=-502.824,[32626560]=-50.304,[32626561]=-232.883,[32626562]=-56.4017,[32626563]=-113.809,[32626564]=-74.1223,[32626565]=-212.264,[32626584]=-12.5652,[32626611]=-28.266,[32626657]=1.65926,[32626658]=-92.7423,[32626659]=-73.4489,[32626660]=-110.927,[32626680]=-766.936,[32626681]=-86.8712,[32626707]=-22.9803,[32626731]=-82.6248,[32626752]=-1.82278,[32626753]=-675.81,[32626754]=-7.4918,[32626757]=-140.447,[32626776]=-11.2427,[32626803]=-22.4807,[32626826]=-9.82932,[32626827]=-36.9943,[32626848]=-4.72029,[32626850]=-13.4644,[32626851]=-19.5129,[32629345]=-9.11499,[32629728]=-78.3908,[32629729]=-64.4578,[32629730]=-35.9578,[32629731]=-8.30143,[32630016]=-0.0700682,[32630112]=-53.1706,[32630113]=-35.2713,[32630114]=-40.5696,[32630208]=106.821,[32630497]=-79.9912,[32630784]=-95.0694,[32630785]=-67.4318,[32630786]=-76.0221,[32630787]=-0.776589,[32630788]=-8.5503,[32630880]=-147.069,[32630881]=-6.96836,[32630882]=-2.15756,[32630883]=-36.1965,[32630978]=-7.41091,[32631168]=-140.902,[32631172]=-66.0503,[32631192]=-6.20737,[32631219]=-15.3637,[32631264]=-3.9033,[32631265]=-14.1343,[32631266]=-75.0727,[32631267]=-32.9586,[32631268]=-16.1609,[32631269]=-15.5978,[32631288]=-5.30947,[32631315]=-21.3492,[32631339]=119.6,[32631361]=-107.12,[32631363]=-5.58482,[32631456]=-58.0398,[32631457]=-56.5633,[32633856]=-54.4366,[32633857]=-32.0885,[32633953]=-18.9303,[32633954]=-0.108924,[32634240]=-42.0266,[32634336]=-4.00068,[32634338]=-12.275,[32634339]=-4.19091,[32634341]=-6.52692,[32634411]=2.62686,[32634624]=-16.9385,[32634625]=4.49046,[32634699]=-64.6605,[32634720]=-30.1,[32634721]=-36.7388,[32634722]=-63.6513,[32634723]=-21.5972,[32634724]=-47.8137,[32634725]=-23.9029,[32634771]=3.49031,[32635032]=16.42,[32635104]=-13.6517,[32635200]=-81.1195,[32635392]=-15.4673,[32635393]=3.6626,[32635488]=-5.40023,[32635493]=-5.79432,[32635776]=-80.5256,[32635778]=-109.093,[32635781]=-75.3765,[32635873]=-4.27128,[32635874]=-76.3644,[32635875]=-9.74957,[32635876]=-12.4356,[32635923]=5.53584,[32680704]=-123.649,[32680705]=-57.0045,[32680708]=-46.8251,[32680755]=-27.2403,[32680800]=-142.625,[32680802]=-165.435,[32680805]=-29.0591,[32681856]=-212.682,[32681857]=-153.046,[32681858]=-232.586,[32681859]=-48.2411,[32681860]=-401.855,[32681861]=-200.81,[32681882]=-26.9416,[32681905]=-40.6997,[32681907]=-355.168,[32681931]=-94.5877,[32681952]=-284.054,[32681953]=-151.608,[32681954]=-370.535,[32681955]=-252.28,[32681956]=-173.801,[32681957]=-160.117,[32682000]=-16.0237,[32682003]=-147.853,[32682026]=-129.415,[32682027]=-64.7039,[32682028]=-92.457,[32682048]=-234.583,[32682049]=-18.6834,[32682050]=-4.40699,[32682051]=-86.1871,[32682052]=-50.396,[32682072]=-62.7651,[32682123]=-20.9876,[32682144]=-440.153,[32682145]=-116.731,[32682146]=-291.738,[32682147]=-105.23,[32682148]=-23.2739,[32685312]=-9.50078,[32685313]=-55.5066,[32685314]=-125.102,[32685316]=-30.6009,[32685317]=-38.8089,[32685408]=-59.8163,[32685409]=-30.7405,[32685410]=-68.1917,[32685411]=-44.4028,[32685412]=-68.1017,[32685600]=10.9042,[32686464]=-29.0282,[32686465]=-63.9139,[32686466]=-113.673,[32686467]=-64.8506,[32686468]=-16.7089,[32686469]=-42.6118,[32686540]=-61.9443,[32686560]=-53.2668,[32686561]=-65.3217,[32686562]=-76.203,[32686563]=-72.461,[32686564]=-38.3905,[32686565]=-39.8521,[32686608]=-34.2187,[32686611]=-6.25291,[32686634]=-43.4544,[32686636]=-2.4165,[32686656]=-37.9427,[32686657]=-5.3895,[32686658]=-34.5979,[32686659]=0.392581,[32686731]=4.83292,[32686752]=0.946434,[32686753]=-167.604,[32689920]=12.4349,[32689921]=-35.9493,[32689922]=-97.4711,[32689923]=-19.1244,[32689924]=-35.2213,[32689925]=-42.5552,[32689995]=-22.6969,[32689996]=-12.3891,[32690016]=-29.206,[32690017]=-18.0524,[32690018]=-41.1623,[32690019]=-28.1708,[32690020]=-25.9855,[32690021]=-65.2958,[32690067]=-32.9728,[32690091]=-7.44922,[32690092]=-13.9527,[32690112]=103.354,[32690208]=14.0295,[32690784]=-12.9159,[32691072]=15.9632,[32691073]=10.9175,[32691074]=-111.365,[32691076]=-25.4811,[32691077]=-26.4849,[32691096]=24.7945,[32691146]=-94.3678,[32691147]=5.36197,[32691168]=-25.7116,[32691169]=-17.9398,[32691170]=-15.4584,[32691171]=-42.9779,[32691172]=-21.612,[32691173]=-35.9529,[32691243]=1.13245,[32691244]=1.6466,[32691288]=-8.98803,[32691384]=14.7189,[32736288]=-0.514691,[32736384]=-13.5605,[32736387]=-188.164,[32736480]=-36.7243,[32736481]=-43.5736,[32736485]=-47.5649,[32736672]=-3.79032,[32736673]=-95.2192,[32736768]=-485.292,[32736769]=-73.7058,[32736770]=-212.1,[32736771]=-124.866,[32736772]=-263.4,[32736773]=-397.541,[32736865]=-96.6176,[32736866]=-217.351,[32736867]=-13.1014,[32736868]=-187.812,[32736869]=-536.316,[32736888]=-155.422,[32736960]=-116.38,[32736961]=-78.0326,[32736962]=-61.0114,[32736984]=-1.84954,[32737035]=-412.46,[32737056]=-13.276,[32737057]=-12.8536,[32737152]=-102.103,[32737153]=-125.123,[32737155]=-577.376,[32737156]=-65.7841,[32737157]=-554.384,[32737176]=-149.604,[32737177]=-389.559,[32737200]=-15.265,[32737248]=-482.809,[32737249]=-316.557,[32737250]=-589.815,[32737251]=-131.294,[32737252]=-30.1965,[32737253]=-371.885,[32737322]=-375.312,[32737324]=-132.986,[32737344]=-194.726,[32737346]=-965.515,[32737395]=2.56121,[32737418]=-83.7921,[32737419]=-8.65479,[32737440]=-98.0356,[32737442]=-39.8319,[32737445]=-28.2165,[32737464]=-48.6181,[32737514]=-62.3228,[32737515]=-74.6174,[32740224]=-27.4383,[32740225]=-42.2836,[32740321]=-29.7581,[32740323]=-71.7788,[32740324]=-6.98431,[32740608]=-119.378,[32740609]=-16.7082,[32740610]=-149.766,[32740611]=-1.51358,[32740613]=-69.8821,[32740705]=-7.98131,[32740706]=-3.70697,[32740707]=-55.6707,[32740708]=-8.36627,[32740728]=-91.0721,[32740800]=-87.8748,[32740992]=-20.3109,[32741088]=-18.5058,[32741089]=-4.4625,[32741281]=-68.6612,[32741376]=-9.58256,[32741377]=-20.1112,[32741378]=-28.3048,[32741379]=-37.2556,[32741381]=-83.0221,[32741400]=-136.831,[32741427]=-24.7873,[32741472]=-5.6911,[32741473]=-40.2189,[32741474]=-41.5032,[32741475]=-27.2568,[32741476]=-5.50967,[32741570]=-20.8666,[32741664]=-40.3067,[32741666]=-5.64654,[32741760]=-50.3281,[32741761]=-117.085,[32741762]=-143.813,[32741763]=-17.804,[32741764]=-72.8571,[32741765]=-33.0875,[32741784]=-103.069,[32741811]=-85.8175,[32741836]=-85.3944,[32741856]=-18.5718,[32741857]=-47.2864,[32741858]=-110.235,[32741860]=-48.5742,[32741931]=-17.1239,[32741952]=-73.6663,[32741953]=11.9097,[32741955]=-96.2914,[32742027]=0.0918132,[32742048]=-21.2718,[32742053]=-1.29032,[32744448]=0.914977,[32744450]=-72.705,[32744451]=-37.244,[32744545]=-43.225,[32744546]=-52.3227,[32744547]=-20.6375,[32744548]=-33.9062,[32744549]=-15.8766,[32744832]=-8.47006,[32744833]=-25.8826,[32744834]=-85.3363,[32744835]=-75.3079,[32744837]=-13.3813,[32744906]=-12.0748,[32744928]=-13.5346,[32744929]=-89.0046,[32744930]=-80.9888,[32744931]=-15.9642,[32744932]=-36.4307,[32744933]=-56.6309,[32745003]=-3.20422,[32745195]=-100.436,[32745216]=-27.7875,[32745217]=-62.5972,[32745218]=-47.2195,[32745220]=-59.0475,[32745221]=-62.2083,[32745241]=25.8932,[32745312]=-17.2734,[32745313]=-8.28164,[32745314]=-58.2262,[32745315]=-40.206,[32745316]=-18.9411,[32745317]=-54.1041,[32745336]=3.695,[32745386]=-48.5454,[32745387]=-12.9545,[32745408]=18.7421,[32745483]=-41.6536,[32745504]=14.5301,[32745600]=14.5543,[32745601]=-55.3912,[32745696]=-1.49055,[32745697]=29.5191,[32745720]=5.01628,[32745793]=-106.476,[32745843]=20.9437,[32745984]=-18.8603,[32745985]=-1.8546,[32745986]=-21.8086,[32745987]=-17.5348,[32745988]=-25.0193,[32745989]=0.933896,[32746008]=-40.7958,[32746009]=1.25143,[32746059]=-16.1608,[32746080]=-23.5705,[32746083]=-23.7806,[32746084]=-34.5755,[32746085]=-14.0263,[32746272]=-73.291,[32746347]=-53.1796,[32746368]=-45.0266,[32746369]=-11.8543,[32746370]=-116.853,[32746371]=-58.6747,[32746372]=-0.619242,[32746373]=7.25194,[32746464]=-30.7394,[32746465]=2.1223,[32746466]=-59.5106,[32746467]=-38.4745,[32746468]=-2.4623,[32746469]=-30.4942,[32746515]=-6.2416,[32746539]=4.58329,[32846309]=-101.354,[32846693]=23.4757,[32846763]=-0.0837648,[32847315]=-112.465,[32847384]=-26.8721,[32847456]=-178.432,[32847457]=-60.1829,[32847458]=-91.2419,[32847481]=-69.3546,[32847552]=-11.1579,[32847553]=-55.4772,[32847554]=-33.8679,[32847555]=-4.7891,[32847603]=-14.5752,[32847648]=-44.8451,[32847744]=-16.0988,[32847745]=-93.7333,[32847746]=-99.8869,[32847748]=-14.6511,[32847768]=-142.327,[32847770]=-168.196,[32847795]=-20.6777,[32847797]=-8.18078,[32847840]=-91.0544,[32847841]=-64.1874,[32847843]=-169.129,[32847844]=-64.4433,[32847845]=-364.929,[32847864]=-55.7843,[32847865]=-53.0535,[32847866]=-117.529,[32847867]=-18.6388,[32847889]=-15.4257,[32847891]=-48.2042,[32847893]=-22.878,[32847936]=-25.8616,[32847937]=-25.4628,[32847938]=-102.41,[32847939]=-107.41,[32847940]=-3.68424,[32847961]=-141.126,[32847962]=-146.668,[32847987]=-10.7437,[32848034]=-28.5824,[32848035]=-24.609,[32848056]=-31.8251,[32850912]=-9.15959,[32850987]=-7.02487,[32851201]=1.12725,[32851297]=-3.54603,[32851298]=-12.7084,[32851320]=-4.06962,[32851680]=-9.76729,[32852064]=-35.3516,[32852065]=-2.20129,[32852093]=-5.55753,[32852115]=-2.81278,[32852139]=-7.15743,[32852161]=5.02115,[32852256]=28.3029,[32852257]=-0.892309,[32852307]=-2.67813,[32852356]=5.12382,[32852427]=-13.1733,[32852448]=-11.0487,[32852451]=-2.37785,[32852452]=-3.07461,[32852472]=-2.18528,[32852496]=-4.20471,[32852500]=-3.35042,[32852640]=-27.3611,[32852641]=-14.2563,[32855424]=-42.5538,[32855520]=-2.76534,[32855521]=-127.835,[32855544]=-4.27936,[32855904]=-23.4129,[32855906]=-92.8586,[32855908]=-12.503,[32855909]=-5.90858,[32855952]=-14.53,[32855953]=-2.7645,[32856096]=10.8212,[32856288]=3.52674,[32856576]=143.483,[32856672]=-35.3898,[32856673]=-25.9238,[32856675]=-7.35748,[32856723]=2.66333,[32856768]=19.7458,[32856960]=104.773,[32857056]=5.45171,[32857057]=-4.20299,[32857058]=-108.408,[32857060]=-0.114437,[32857107]=4.46566,[32857152]=60.1107,[32857249]=5.41648,[32901984]=-13.1129,[32902011]=14.2912,[32903040]=-142.373,[32903041]=-54.2994,[32903042]=-95.4906,[32903043]=-82.5518,[32903044]=-92.7403,[32903045]=-37.2048,[32903064]=-11.3306,[32903066]=-965.561,[32903088]=-23.1981,[32903090]=-35.4632,[32903115]=-249.843,[32903116]=-118.751,[32903136]=-141.409,[32903137]=-298.278,[32903138]=-211.974,[32903139]=-310.492,[32903140]=-103.473,[32903141]=-164.238,[32903161]=-264.757,[32903184]=-36.5197,[32903210]=-374.166,[32903212]=-27.833,[32903232]=-87.168,[32903233]=-24.7089,[32903234]=-23.919,[32903235]=-87.0855,[32903236]=-65.2364,[32903237]=-14.6354,[32903256]=-25.1716,[32903257]=-8.22075,[32903258]=-16.2095,[32903280]=-1.74179,[32903328]=-108.595,[32903329]=-41.4548,[32903330]=-75.2149,[32903331]=-373.366,[32903332]=-107.907,[32903333]=-75.9005,[32903376]=-44.1663,[32903377]=-21.0968,[32903402]=-24.1319,[32903403]=-20.7508,[32903404]=-19.0176,[32906497]=-21.285,[32906571]=-28.2425,[32906592]=-2.06169,[32906593]=-59.0331,[32906594]=-208.129,[32906595]=-29.4718,[32906596]=-19.5335,[32906616]=-74.2853,[32906689]=-13.1499,[32907360]=-2.86175,[32907648]=-4.4893,[32907649]=-11.0799,[32907650]=-39.463,[32907651]=-67.4187,[32907653]=-27.4134,[32907672]=2.37714,[32907723]=-8.46644,[32907744]=-17.808,[32907745]=-35.4121,[32907746]=-133.263,[32907747]=-31.4196,[32907748]=-33.7175,[32907749]=-122.689,[32907768]=-9.32757,[32907818]=-300.553,[32907819]=-71.1133,[32907820]=-0.741799,[32907840]=5.11947,[32907841]=-57.2893,[32907843]=-37.1061,[32907845]=-59.3812,[32907891]=1.36571,[32907936]=-127.591,[32907937]=-0.930023,[32907938]=4.73032,[32907939]=-6.09626,[32911104]=-33.2771,[32911106]=-41.65,[32911107]=-22.6883,[32911108]=-2.52019,[32911200]=-34.0084,[32911201]=-13.8469,[32911202]=-166.756,[32911203]=-15.7538,[32911204]=-4.48886,[32911205]=-12.6682,[32911224]=-2.45237,[32911275]=-0.742733,[32911296]=17.9076,[32911392]=13.2172,[32912256]=62.8431,[32912257]=10.3937,[32912259]=10.3887,[32912260]=-7.20206,[32912331]=-5.97956,[32912352]=-22.1299,[32912353]=-52.0421,[32912354]=-93.8514,[32912355]=-68.9408,[32912356]=-36.9874,[32912357]=-6.99981,[32912377]=5.22148,[32912403]=3.85783,[32912427]=8.43019,[32912448]=75.068,[32912450]=5.9082,[32912453]=-10.6219,[32912472]=8.7903,[32912499]=72.7925,[32912544]=105.663,[32912595]=34.9964,[32956512]=-170.793,[32957281]=24.4283,[32957568]=-94.5618,[32957569]=-38.8349,[32957952]=-36.9059,[32958048]=-76.1094,[32958050]=-118.891,[32958145]=24.3808,[32958146]=-73.7375,[32958240]=-58.9005,[32958241]=-28.3638,[32958264]=-5.7885,[32958265]=-4.5272,[32958336]=-55.549,[32958337]=-145.899,[32958338]=-123.332,[32958339]=-265.983,[32958340]=-192.401,[32958341]=-374.509,[32958360]=-12.0634,[32958410]=-16.3788,[32958411]=-15.9924,[32958432]=-70.4104,[32958433]=-154.024,[32958434]=-89.6918,[32958435]=-82.3935,[32958436]=-113.647,[32958458]=-165.141,[32958460]=-195.772,[32958480]=-278.193,[32958482]=-39.0179,[32958506]=-26.8614,[32958507]=-383.393,[32958528]=-6.587,[32958529]=-24.417,[32958530]=-232.812,[32958532]=-7.92054,[32958579]=-15.3168,[32958624]=-60.1151,[32958625]=-102.568,[32958626]=-17.0028,[32958627]=-62.1001,[32961120]=-105.344,[32961409]=-19.8729,[32961505]=-10.9836,[32961792]=2.68575,[32961888]=-31.3634,[32961889]=0.14681,[32961890]=-258.876,[32962176]=-173.756,[32962177]=-2.01708,[32962200]=-6.94004,[32962273]=-6.23069,[32962464]=-48.2237,[32962561]=-35.5413,[32962562]=-31.6544,[32962565]=-17.5844,[32962656]=-1.41135,[32962657]=2.49144,[32962658]=-54.9596,[32962659]=-91.3854,[32962660]=-18.1765,[32962704]=-5.75349,[32962752]=0.21554,[32962753]=1.27916,[32962827]=0.118634,[32962848]=-36.916,[32962944]=-186.567,[32962945]=-8.50066,[32962946]=-10.1914,[32963041]=-51.7874,[32963042]=-80.8204,[32963043]=-44.2297,[32963044]=-31.262,[32963045]=-27.4555,[32963064]=-42.3461,[32963088]=-1.73634,[32963089]=-18.1154,[32963091]=-2.3661,[32963115]=-6.94497,[32965632]=-20.3768,[32965633]=-4.71351,[32965728]=-4.50662,[32965729]=-48.0057,[32965730]=-75.764,[32965731]=-41.208,[32965733]=-24.4576,[32966016]=-9.11508,[32966018]=-40.6263,[32966019]=-0.977921,[32966112]=-9.23992,[32966113]=-22.4978,[32966114]=-39.3752,[32966115]=-8.63216,[32966116]=-7.51802,[32966117]=-2.74783,[32966136]=-0.50337,[32966400]=-7.14526,[32966401]=-40.6926,[32966496]=-38.8512,[32966497]=-102.396,[32966498]=-66.8655,[32966499]=-10.6316,[32966501]=-24.6883,[32966520]=-1.0106,[32966784]=65.7279,[32966835]=-45.0742,[32966881]=-2.63251,[32966882]=-25.8235,[32967027]=3.349,[32967051]=2.57692,[32967169]=26.0075,[32967170]=67.4802,[32967171]=43.9795,[32967265]=21.6371,[32967361]=16.3951,[32967456]=4.03694,[32967459]=-34.3516,[32967557]=14.4395,[32967627]=2.11398,[32967648]=1.49927,[32967649]=6.6086,[32967650]=-2.06743,[32967652]=-10.5218,[32967653]=0.812957,[32967699]=2.66806,[32967723]=-36.2242,[32967744]=-68.9757,[32967840]=-22.255,[33012481]=-565.572,[33012484]=-733.919,[33012576]=-94.9566,[33012577]=-17.8772,[33012578]=-12.574,[33012579]=-87.6794,[33012580]=-1.73413,[33012581]=0.67882,[33012626]=-388.485,[33012651]=-424.106,[33013632]=-356.958,[33013633]=-129.508,[33013634]=-647.919,[33013635]=-139.907,[33013636]=-156.807,[33013637]=-617.361,[33013657]=-245.362,[33013684]=-148.447,[33013706]=-133.54,[33013707]=-20.6826,[33013728]=-224.078,[33013729]=-125.959,[33013730]=-355.849,[33013731]=-198.136,[33013732]=-208.832,[33013733]=-146.821,[33013803]=-44.4551,[33013824]=-14.1083,[33013825]=-166.537,[33013826]=-99.2291,[33013827]=-148.602,[33013828]=-201.872,[33013829]=-195.081,[33013898]=-14.3418,[33013920]=-75.2524,[33013921]=-78.4146,[33013922]=-129.76,[33013923]=-33.8568,[33013924]=-107.236,[33013925]=-338.452,[33013994]=-35.7489,[33013995]=-75.9702,[33013996]=-24.2316,[33017088]=-23.5423,[33017089]=-23.8009,[33017090]=-79.3074,[33017091]=-25.3116,[33017092]=-6.49754,[33017093]=-24.5661,[33017163]=-6.74725,[33017184]=-15.4595,[33017185]=-8.08863,[33017186]=-58.6365,[33017187]=-102.004,[33017189]=-31.7869,[33017259]=-3.46796,[33018240]=-100.451,[33018241]=-130.876,[33018242]=-60.6385,[33018243]=-51.5508,[33018244]=-38.2873,[33018245]=-36.6644,[33018265]=-9.95494,[33018314]=-71.8379,[33018316]=-7.07961,[33018336]=-51.3024,[33018337]=-68.5095,[33018338]=-83.0881,[33018339]=-55.9554,[33018340]=-26.5265,[33018341]=-34.323,[33018411]=-5.03956,[33018432]=-0.0659392,[33018433]=-26.1735,[33018434]=-104.048,[33018435]=-38.2051,[33018436]=-44.9321,[33018437]=0.7426,[33018528]=-19.3947,[33018529]=-110.818,[33018530]=-29.8768,[33018532]=-18.3371,[33018533]=-58.2553,[33021696]=-35.7393,[33021697]=-55.3494,[33021698]=-26.2249,[33021699]=-32.972,[33021700]=-37.7697,[33021701]=-12.2092,[33021720]=-4.91128,[33021770]=-12.7322,[33021792]=-6.11806,[33021793]=-36.2698,[33021794]=-151.015,[33021795]=-23.5992,[33021796]=-7.92645,[33021797]=-9.95632,[33021843]=4.68308,[33021866]=-49.488,[33021868]=0.306827,[33021984]=7.85403,[33022848]=6.14218,[33022849]=-15.5334,[33022850]=-5.44532,[33022851]=-19.4203,[33022852]=26.885,[33022853]=118.029,[33022922]=0.228643,[33022923]=-4.12822,[33022944]=-49.7696,[33022945]=-17.6705,[33022946]=-76.8324,[33022947]=-8.51595,[33022948]=-19.2178,[33022949]=8.8932,[33023040]=-31.6757,[33023041]=138.832,[33023042]=-5.0941,[33023064]=4.29432,[33023137]=47.4342,[33068160]=-146.271,[33068353]=-30.2227,[33068448]=-321.27,[33068545]=-73.4639,[33068546]=-281.559,[33068547]=-193.943,[33068640]=-282.913,[33068642]=-17.0757,[33068643]=-146.341,[33068644]=-120.504,[33068714]=-43.9754,[33068736]=-25.0906,[33068737]=-68.1983,[33068739]=-111.547,[33068760]=-12.5268,[33068832]=-124.399,[33068833]=-166.376,[33068834]=-46.5414,[33068929]=-60.3774,[33068931]=-211.486,[33068932]=-60.7883,[33068933]=-156.162,[33068978]=-249.895,[33068979]=-310.964,[33069002]=-153.513,[33069024]=-94.935,[33069025]=-68.4186,[33069026]=-270.239,[33069027]=-127.334,[33069028]=-74.744,[33069029]=-158.4,[33069100]=-24.5503,[33069120]=-78.3347,[33069121]=-100.082,[33069123]=-45.6508,[33069124]=-90.8168,[33069125]=-24.0879,[33069144]=-244.458,[33069218]=-81.627,[33069219]=-446.33,[33069265]=-134.813,[33072000]=2.75155,[33072002]=-28.6613,[33072096]=-16.3402,[33072097]=1.49635,[33072098]=-68.143,[33072288]=-33.8758,[33072384]=-33.6724,[33072385]=-5.64508,[33072460]=-4.47945,[33072482]=-25.8276,[33072485]=-10.5516,[33072768]=-19.5099,[33072769]=-84.3236,[33072770]=-58.9298,[33072771]=-110.807,[33072866]=-10.3396,[33072867]=-5.67853,[33072960]=12.4242,[33073056]=-0.660306,[33073152]=-47.9668,[33073153]=-12.9952,[33073154]=-151.933,[33073155]=-73.5993,[33073156]=-53.98,[33073157]=-26.4291,[33073203]=-3.23234,[33073248]=-53.7159,[33073249]=-1.08126,[33073250]=-104.534,[33073252]=-49.7051,[33073253]=-89.0031,[33073344]=5.07336,[33073440]=-7.79676,[33073443]=-64.6017,[33073536]=-22.1239,[33073537]=-43.4977,[33073538]=-187.778,[33073539]=-23.5196,[33073540]=-21.8174,[33073541]=-19.5892,[33073560]=-10.8781,[33073561]=0.114471,[33073611]=-117.07,[33073632]=-56.911,[33073633]=-36.5973,[33073635]=-20.0405,[33073636]=-20.2615,[33073637]=-85.2847,[33073656]=-38.4151,[33073680]=-14.123,[33073683]=-0.846775,[33073706]=-67.2096,[33073707]=-16.5116,[33073708]=-9.70462,[33073729]=-11.3129,[33073752]=-59.1655,[33073803]=1.81758,[33073824]=-34.5951,[33076224]=-65.3013,[33076227]=-31.6071,[33076228]=-10.7253,[33076229]=-44.0849,[33076320]=-50.7535,[33076322]=-28.0937,[33076324]=-66.1238,[33076325]=-11.9978,[33076608]=-43.984,[33076609]=-37.2285,[33076610]=-24.2003,[33076611]=-61.4424,[33076612]=-11.9431,[33076613]=-72.4061,[33076632]=-115.897,[33076656]=-0.366562,[33076704]=-17.01,[33076705]=-6.72828,[33076706]=-34.6096,[33076707]=-11.8789,[33076708]=-27.0576,[33076755]=-26.9375,[33076779]=-26.7805,[33076800]=3.64129,[33076896]=23.5109,[33076992]=-25.0188,[33076993]=-4.96716,[33076994]=-80.9594,[33076995]=-60.3049,[33076996]=-17.1777,[33076997]=-8.96953,[33077088]=-29.518,[33077089]=-7.20436,[33077090]=-79.8734,[33077091]=-11.1585,[33077092]=-62.9971,[33077093]=-17.1274,[33077139]=0.180044,[33077376]=-119.511,[33077377]=0.0834936,[33077378]=-3.88214,[33077427]=31.0742,[33077472]=-21.7503,[33077473]=-16.7443,[33077568]=-25.8147,[33077760]=-41.9193,[33077761]=-0.37103,[33077763]=-0.47002,[33077764]=38.9406,[33077784]=-20.3094,[33077856]=1.85484,[33077857]=-26.1345,[33077858]=-104.903,[33077859]=-24.1879,[33077861]=-7.12459,[33077880]=-41.9747,[33077952]=16.4681,[33078003]=2.13423,[33078048]=35.2133,[33078144]=11.6965,[33078145]=-10.19,[33078146]=-1.79677,[33078147]=2.35813,[33078149]=-132.783,[33078240]=3.6785,[33078241]=-33.6033,[33078242]=-49.2901,[33078243]=-10.2448,[33078244]=-44.059,[33078245]=-39.2151,[33078336]=21.4623,[33078507]=-17.7949,[33178464]=-8.98812,[33178752]=-93.476,[33179232]=-30.0133,[33179233]=-61.8547,[33179236]=-70.8548,[33179283]=-21.3239,[33179328]=5.43964,[33179424]=13.4751,[33179453]=-5.24547,[33179520]=-995.356,[33179521]=-78.9751,[33179571]=-48.1202,[33179616]=-21.4315,[33179617]=-29.7047,[33179618]=-86.784,[33179621]=-9.50929,[33179808]=-213.104,[33183072]=-19.3591,[33183360]=-1.53202,[33183840]=-3.07006,[33183936]=-5.1058,[33184417]=-68.3066,[33187296]=0.711973,[33187297]=-5.1288,[33187347]=-0.706607,[33187680]=-5.97429,[33188856]=-13.8193,[33188883]=4.83383,[33233760]=-134.714,[33233952]=-2.60178,[33234816]=-160.259,[33234817]=-160.203,[33234818]=-625.676,[33234819]=-89.9221,[33234820]=-1073.06,[33234821]=-264.541,[33234840]=-14.7957,[33234866]=-288.758,[33234891]=-11.3546,[33234912]=-76.6836,[33234913]=-18.8162,[33234914]=-215.156,[33234915]=-177.583,[33234916]=-135.24,[33234917]=-118.373,[33234963]=-14.5647,[33234986]=-95.3108,[33234987]=-125.368,[33234988]=-326.634,[33235008]=-446.475,[33235010]=-42.7257,[33235012]=-63.7916,[33235032]=-965.276,[33235059]=-37.0966,[33235083]=-48.6662,[33235104]=-233.315,[33235105]=-811.944,[33235106]=-108.084,[33235107]=-12.1704,[33235128]=-965.281,[33235155]=-110.238,[33237888]=-37.0365,[33238273]=-32.9561,[33238368]=-23.6126,[33238370]=-89.61,[33238371]=-18.2922,[33238372]=-16.2501,[33238373]=-25.8663,[33238392]=-77.864,[33239424]=-59.0108,[33239425]=-8.51197,[33239427]=-8.2683,[33239429]=-78.3963,[33239448]=-0.0109458,[33239498]=-34.4452,[33239499]=-7.26945,[33239520]=-72.5312,[33239521]=-34.9752,[33239522]=-114.215,[33239523]=-27.8893,[33239524]=-47.1823,[33239525]=-22.4844,[33239595]=-12.4933,[33239616]=1.56661,[33239617]=-46.4167,[33239667]=0.791658,[33239715]=-4.69818,[33239716]=-44.2205,[33242880]=-34.3139,[33242976]=-40.2773,[33242977]=-95.7359,[33242978]=-110.316,[33242979]=-8.76065,[33242980]=-33.7479,[33242981]=-10.478,[33243000]=-72.9252,[33243001]=-43.8191,[33243051]=0.701302,[33243052]=-7.02929,[33244034]=-189.43,[33244107]=3.14307,[33244128]=-7.2752,[33244129]=1.44219,[33244130]=-26.4851,[33244131]=3.804,[33244133]=-78.0474,[33244153]=-10.613,[33244179]=-0.0208552,[33244203]=4.16569,[33244394]=26.485,[33289058]=-89.3267,[33289728]=-71.1044,[33289730]=-13.0952,[33289825]=-16.2697,[33289920]=4.25309,[33289995]=-6.81101,[33290016]=-57.5638,[33290112]=-27.75,[33290113]=-105.257,[33290136]=-126.224,[33290137]=-35.6488,[33290208]=-32.4887,[33290209]=-734.972,[33290211]=-22.216,[33290304]=-14.1973,[33290400]=-96.1133,[33290401]=-890.93,[33290402]=-81.9114,[33293184]=-28.3017,[33293568]=-63.548,[33293569]=-16.8944,[33293666]=-23.434,[33293667]=-12.594,[33293952]=-1.20886,[33294432]=-48.1699,[33294437]=-21.8452,[33294507]=-43.2602,[33294528]=-108.558,[33294529]=-15.2683,[33294552]=-143.258,[33294720]=-12.6902,[33294721]=-112.685,[33294744]=-114.102,[33294816]=-20.0185,[33294817]=-33.597,[33294818]=-3.67757,[33294819]=5.4362,[33294864]=-6.7727,[33297888]=-39.0261,[33297889]=-13.166,[33297890]=-98.8868,[33298272]=-26.0953,[33298274]=-8.13737,[33298276]=-69.9488,[33298277]=-7.39262,[33298296]=-13.9247,[33299040]=-75.8173,[33299329]=-24.6255,[33299330]=2.66681,[33299424]=-2.04227,[33299425]=-75.7827,[33299426]=-6.39407,[33299427]=-21.628,[33299428]=-25.1678,[33299448]=-16.5827,[33344257]=-221.571,[33344258]=-197.263,[33344352]=-186.383,[33345408]=-107.411,[33345409]=-146.382,[33345410]=-460.664,[33345411]=-226.66,[33345412]=-558.689,[33345413]=-123.322,[33345459]=-29.085,[33345482]=-61.5811,[33345483]=-79.8765,[33345484]=-44.9429,[33345504]=-112.279,[33345505]=-800.364,[33345506]=-309.017,[33345507]=-123.675,[33345508]=-75.5009,[33345509]=-59.546,[33345578]=-85.2749,[33345579]=-41.4579,[33345600]=-32.5523,[33345651]=-63.8893,[33345696]=-10.3138,[33345697]=-0.882696,[33345698]=-589.314,[33345700]=-781.918,[33345701]=-296.945,[33345771]=-144.966,[33348864]=-78.7916,[33348865]=-87.6176,[33348866]=-74.0337,[33348867]=-48.3905,[33348868]=-58.3066,[33348888]=-49.6063,[33348915]=-12.9033,[33348960]=-39.3214,[33348961]=-19.6791,[33348962]=-38.7224,[33348963]=-16.6897,[33348964]=-55.7965,[33348965]=-73.1641,[33350016]=-145.797,[33350017]=-203.979,[33350018]=-150.404,[33350019]=-57.2642,[33350020]=-73.7752,[33350021]=-51.2309,[33350040]=-152.411,[33350041]=-99.8257,[33350064]=-73.2618,[33350091]=-18.4564,[33350092]=-36.3177,[33350112]=-93.535,[33350113]=-68.6386,[33350114]=-159.29,[33350115]=-49.4997,[33350116]=-38.9231,[33350117]=-38.6107,[33350186]=-71.6963,[33350188]=-64.7014,[33350209]=-8.22165,[33350304]=-160.821,[33350307]=37.2661,[33353472]=-73.4374,[33353473]=-22.559,[33353474]=-120.234,[33353475]=-31.5068,[33353476]=-17.7539,[33353477]=-34.6533,[33353497]=-26.5206,[33353548]=-33.6206,[33353568]=-31.5754,[33353569]=-68.4118,[33353570]=-21.4934,[33353571]=-36.0139,[33353572]=-35.9229,[33353573]=-32.3811,[33353643]=-39.5422,[33353644]=-5.80824,[33354528]=0.829393,[33354624]=-21.2007,[33354625]=-17.1905,[33354626]=-86.9707,[33354627]=-17.856,[33354628]=-77.4204,[33354629]=5.78762,[33354698]=-150.08,[33354720]=-78.8155,[33354721]=-26.3945,[33354722]=-51.4718,[33354723]=2.78945,[33354724]=-51.3617,[33354725]=-4.03647,[33354745]=-22.4839,[33354794]=3.01051,[33354795]=-62.7155,[33354912]=1.13398,[33399648]=-45.5721,[33400320]=-27.981,[33400321]=-118.231,[33400323]=-80.2423,[33400416]=-82.1204,[33400515]=3.31017,[33400704]=-733.71,[33400705]=-322.772,[33400706]=-6.18797,[33400800]=-14.923,[33400801]=-177.655,[33400802]=-730.836,[33400803]=-94.2072,[33400804]=-31.2522,[33400896]=-166.303,[33400992]=-1478.92,[33403488]=-6.99097,[33403777]=-15.1309,[33403872]=-54.1852,[33403873]=-5.37165,[33404160]=-1.79633,[33404256]=-6.42194,[33404280]=-117.73,[33404641]=-12.1665,[33404928]=-91.8426,[33404929]=-65.366,[33404930]=-106.463,[33404931]=-0.96325,[33404952]=-85.9243,[33405004]=-6.2694,[33405025]=-1.6138,[33405075]=-9.35685,[33405099]=-78.5601,[33405120]=-92.7031,[33405121]=-108.986,[33405312]=-157.278,[33405313]=-1.33939,[33405317]=-86.9158,[33405387]=-66.268,[33405409]=-11.4206,[33405410]=-62.6524,[33405412]=-67.1932,[33405504]=-158.679,[33405532]=-82.94,[33408001]=-12.9654,[33408384]=-61.441,[33408387]=-10.7689,[33408480]=-29.8428,[33408481]=-29.2606,[33408482]=-2.02508,[33408483]=-0.184016,[33408768]=2.47641,[33408769]=-45.8787,[33408770]=-82.4905,[33408772]=-43.1138,[33408843]=29.3278,[33408864]=-17.1992,[33408865]=-31.3642,[33408866]=-16.1485,[33408869]=-32.751,[33408939]=-25.0011,[33409152]=-42.9272,[33409536]=-54.2079,[33409587]=-11.0788,[33409634]=-4.915,[33409637]=-43.2876,[33409920]=-85.5281,[33409921]=-67.4438,[33409922]=-30.9373,[33409971]=-14.3687,[33410016]=1.31268,[33410017]=-19.9904,[33410018]=-99.5746,[33410020]=-37.2927,[33410040]=-4.47683,[33509931]=-129.913,[33510291]=-43.1645,[33510528]=-192.379,[33510720]=-19.0716,[33510913]=-27.0624,[33511008]=-107.732,[33511009]=-17.3167,[33511059]=-73.1855,[33511297]=-16.1866,[33511298]=-511.667,[33511392]=-13.2759,[33511393]=-10.2,[33511395]=-10.1443,[33511443]=-21.2547,[33511468]=-11.0292,[33511489]=-97.5761,[33511516]=-111.578,[33514899]=-1.41408,[33515232]=-3.61737,[33515234]=-9.33402,[33515904]=-6.57525,[33516000]=-70.8245,[33516001]=-7.05375,[33516051]=-3.48048,[33519072]=-3.23857,[33519073]=-4.56917,[33519456]=-6.77307,[33519457]=-0.901542,[33519458]=-17.2752,[33519461]=-7.49883,[33519532]=-8.2674,[33520512]=50.9259,[33520608]=-70.8545,[33520609]=-2.29004,[33565538]=-43.4022,[33565587]=-29.9485,[33565611]=5.73685,[33566592]=-254.291,[33566593]=-63.4237,[33566594]=-292.336,[33566595]=-152.383,[33566596]=-463.79,[33566597]=-409.083,[33566616]=-65.4993,[33566643]=-22.9366,[33566667]=-17.4954,[33566688]=-122.614,[33566689]=-76.1807,[33566690]=-154.859,[33566691]=-114.177,[33566692]=-187.199,[33566693]=-186.708,[33566739]=-36.7891,[33566763]=-119.812,[33566784]=-185.616,[33566785]=-164.727,[33566786]=-273.206,[33566788]=-106.056,[33566835]=-161.488,[33566858]=-457.579,[33566860]=-6.06413,[33566880]=-173.59,[33566881]=-97.4779,[33566882]=-204.861,[33566883]=-473.19,[33566904]=-123.377,[33566954]=-16.3981,[33570048]=-6.30665,[33570050]=-27.0896,[33570144]=-7.2009,[33570145]=-25.3145,[33570146]=-1.43033,[33570149]=-1.80589,[33570192]=-170.807,[33571201]=-20.0039,[33571202]=-115.475,[33571203]=-46.2771,[33571296]=-9.91698,[33571297]=-62.7805,[33571299]=-7.77531,[33571300]=-48.7554,[33571301]=-26.7147,[33571347]=-2.70874,[33571371]=-110.664,[33571395]=-16.1468,[33571489]=-84.8984,[33574656]=-39.4773,[33574657]=-7.59765,[33574658]=-48.5421,[33574660]=-49.1582,[33574661]=-8.65936,[33574752]=-8.25718,[33574753]=-17.2231,[33574754]=-1.71435,[33574755]=-22.1617,[33574756]=-1.92121,[33574757]=-27.2281,[33574826]=-74.3163,[33575808]=28.5845,[33575809]=-0.315131,[33575904]=-15.5292,[33575905]=-0.622195,[33575906]=-118.168,[33575907]=-23.5386,[33575908]=-41.9676,[33575909]=-24.3935,[33575952]=-1.1721,[33576001]=32.3156,[33576024]=-5.82422,[33576051]=23.0883,[33576097]=18.0046,[33576171]=64.8747,[33620833]=-11.5234,[33620837]=-111.003,[33621504]=-95.1055,[33621602]=-263.295,[33621604]=-41.4336,[33621605]=-1.95203,[33621889]=-91.776,[33621890]=-122.584,[33621891]=-26.6684,[33621938]=-13.7508,[33621984]=-39.7433,[33621988]=-92.2508,[33621989]=-39.428,[33622008]=-235.932,[33622032]=-42.1885,[33622035]=-130.709,[33622178]=-563.401,[33624960]=-1.78481,[33625440]=-5.20403,[33625441]=-3.31259,[33625442]=2.41076,[33625444]=-2.42739,[33626187]=-2.56689,[33626209]=-4.2873,[33626283]=-3.53077,[33626595]=-11.9077,[33626597]=-33.0914,[33626616]=-2.23386,[33626643]=-2.96814,[33626666]=-17.2822,[33629281]=-11.1813,[33629568]=-12.1238,[33629569]=-133.32,[33629570]=-27.3935,[33629571]=-19.4495,[33629572]=-64.5109,[33629573]=-16.9009,[33629952]=-23.8645,[33629953]=-25.3782,[33629954]=-76.6549,[33629955]=-48.4763,[33629956]=-19.2124,[33629957]=-11.5021,[33630000]=-29.0071,[33630048]=-90.8738,[33630049]=-9.73705,[33630050]=-17.0525,[33630051]=-10.6812,[33630052]=-1.44697,[33630053]=-49.345,[33630072]=-6.32717,[33630073]=-98.7768,[33630721]=18.1747,[33630816]=5.70386,[33630817]=-55.4891,[33630916]=112.279,[33631108]=39.8549,[33631200]=-6.1809,[33631201]=-0.667296,[33631203]=1.51663,[33631205]=-8.03881,[33631251]=2.16784,[33631296]=34.8194,[33676034]=-223.726,[33676129]=-92.2744,[33676130]=-154.341,[33676131]=-93.528,[33676202]=-56.6503,[33676203]=-87.3464,[33677184]=-215.857,[33677185]=-121.525,[33677186]=-242.536,[33677187]=-128.22,[33677188]=-106.285,[33677189]=-95.05,[33677258]=-85.6371,[33677260]=-27.0962,[33677280]=-145.966,[33677281]=-238.532,[33677283]=-303.39,[33677284]=-187.345,[33677285]=-430.179,[33677354]=-124.44,[33677355]=-129.124,[33677376]=-351.422,[33677377]=-585.064,[33677379]=-334.759,[33677380]=-33.7058,[33677451]=-84.9095,[33677472]=-52.8178,[33677473]=-117.092,[33677475]=-84.5983,[33677476]=-12.5261,[33677547]=-121.805,[33680640]=-28.6313,[33680642]=-70.5923,[33680643]=-51.7467,[33680666]=-13.8688,[33680737]=-19.4825,[33680738]=-110.576,[33680740]=0.355876,[33680811]=-19.5987,[33681792]=-103.032,[33681793]=-31.6837,[33681794]=-155.832,[33681795]=-42.9626,[33681796]=-50.6529,[33681797]=-80.2519,[33681816]=-20.2065,[33681843]=-65.2235,[33681866]=-127.204,[33681867]=-24.5951,[33681888]=-66.9392,[33681889]=-89.8572,[33681890]=-173.971,[33681891]=-81.4591,[33681892]=-52.1258,[33681893]=-45.1764,[33681962]=-56.3087,[33681963]=-55.6315,[33681964]=-58.315,[33684864]=-36.9478,[33685248]=-71.6845,[33685249]=-7.43105,[33685250]=-113.477,[33685251]=-25.8149,[33685252]=-66.5288,[33685253]=-57.7447,[33685299]=-22.2283,[33685344]=-56.6174,[33685345]=-27.8171,[33685346]=-85.3483,[33685347]=-72.3378,[33685348]=-18.9878,[33685349]=-15.9431,[33685536]=12.3763,[33686400]=-66.68,[33686401]=-66.1936,[33686402]=-98.9662,[33686403]=-80.9385,[33686404]=-5.25941,[33686405]=-26.2185,[33686474]=-38.929,[33686475]=-26.8587,[33686476]=0.582248,[33686496]=-37.1963,[33686498]=-53.5699,[33686499]=-30.9574,[33686500]=-27.9542,[33686501]=3.64292,[33686592]=53.5319,[33686688]=30.598,[33731424]=-84.4725,[33732096]=-54.7308,[33732098]=-209.319,[33732101]=-105.855,[33732192]=-101.031,[33732194]=-241.952,[33732195]=-10.4137,[33732289]=-17.5418,[33732481]=-93.2447,[33732482]=-63.7889,[33732483]=-54.0871,[33732485]=-156.116,[33732576]=-346.491,[33732578]=-719.456,[33732600]=-556.336,[33735553]=-1.89417,[33735937]=-6.63377,[33736320]=-179.153,[33736321]=-22.2194,[33736704]=-188.189,[33736705]=5.8508,[33736706]=-77.8203,[33736800]=-3.01928,[33736803]=-42.1922,[33736824]=1.55671,[33737089]=-90.1285,[33737112]=-28.6486,[33737163]=-1.56836,[33737186]=-27.2662,[33737187]=-12.8326,[33737188]=-53.5317,[33737280]=-45.0466,[33739776]=-6.10538,[33740160]=-57.7519,[33740161]=-19.4127,[33740162]=-50.7934,[33740163]=-40.1698,[33740164]=-27.7681,[33740165]=-6.28179,[33740256]=-0.495952,[33740259]=-4.38187,[33740544]=-31.8405,[33740545]=-39.6512,[33740546]=-48.5586,[33740547]=-16.0699,[33740548]=-36.0256,[33740549]=-42.1227,[33740640]=-1.04517,[33740641]=-117.931,[33740642]=-40.3119,[33740643]=-20.5361,[33740645]=-36.8341,[33741025]=-3.01401,[33741125]=135.355,[33741312]=-21.0003,[33741313]=-39.1476,[33741409]=-42.2542,[33741411]=-15.5419,[33741412]=-21.2363,[33741413]=3.83828,[33741432]=-1.56883,[33741604]=-26.1842,[33741889]=16.5917,[33841920]=112.675,[33841971]=67.7293,[33842259]=40.0269,[33842691]=79.5255,[33842693]=4.60038,[33842784]=32.1482,[33842880]=40.1211,[33842976]=49.0942,[33843075]=7.38203,[33843076]=89.7879,[33843096]=14.6026,[33843100]=47.6673,[33843120]=58.5414,[33843192]=27.5944,[33843219]=21.7704,[33843264]=24.1946,[33843269]=5.01477,[33843288]=10.6741,[33843315]=22.8928,[33843360]=14.1566,[33843364]=31.4551,[33843411]=12.7966,[33847104]=13.531,[33847296]=47.3069,[33847299]=2.56934,[33847488]=12.0014,[33847491]=37.952,[33847584]=81.7089,[33847588]=6.99534,[33847680]=123.767,[33847704]=9.27618,[33847731]=3.97451,[33847755]=10.5042,[33847776]=57.8108,[33847778]=70.0286,[33847800]=39.8874,[33847801]=48.5253,[33847872]=70.1631,[33847947]=28.6042,[33847968]=63.8668,[33847992]=125.059,[33848019]=73.767,[33851424]=49.8858,[33851448]=46.9041,[33851499]=50.7347,[33852192]=59.0757,[33852267]=49.1818,[33852288]=82.6703,[33852290]=82.7531,[33852312]=94.749,[33852317]=5.35221,[33852339]=83.1936,[33852363]=3.69774,[33852384]=148.09,[33852389]=17.214,[33852434]=64.6058,[33852481]=48.2044,[33852485]=31.8552,[33852651]=127.115,[33855744]=27.9615,[33855768]=6.33609,[33856224]=0.813646,[33856512]=27.3923,[33856608]=21.1424,[33856896]=25.1879,[33856901]=12.1706,[33856971]=10.5274,[33856992]=27.6966,[33856996]=22.9422,[33857016]=6.25643,[33857040]=5.79931,[33857067]=12.3829,[33857112]=31.8302,[33857186]=-7.07657,[33860352]=9.26839,[33860376]=16.4645,[33860427]=8.00977,[33860832]=40.0475,[33861120]=11.7051,[33861122]=1.90684,[33861123]=2.08152,[33861124]=1.83582,[33861216]=46.1797,[33861291]=35.2528,[33861504]=33.4936,[33861555]=1.90675,[33861579]=14.1627,[33861600]=34.264,[33861624]=42.2779,[33861649]=10.3669,[33861675]=49.3253,[33861700]=19.0541,[33861792]=1.10647,[33861867]=80.4489,[33864288]=53.5926,[33864672]=72.0519,[33865035]=226.75,[33865080]=71.5308,[33865440]=42.8386,[33865632]=4.56796,[33865728]=24.9609,[33865803]=39.4457,[33865824]=48.7975,[33865898]=28.9239,[33865899]=29.033,[33866112]=44.9717,[33866117]=3.848,[33866136]=40.7605,[33866163]=33.8988,[33866187]=40.3087,[33866208]=39.1875,[33866232]=35.7115,[33866259]=33.4313,[33866283]=51.1299,[33866304]=0.882192,[33866475]=3.97249,[33883680]=52.0613,[33883968]=28.6846,[33884352]=34.3753,[33884544]=1.76746,[33884640]=26.3649,[33884832]=-1.76304,[33888864]=15.1698,[33888960]=14.23,[33889056]=105.019,[33889248]=13.7782,[33889344]=27.6594,[33893381]=31.3232,[33893568]=25.4147,[33893669]=2.79364,[33893760]=30.5948,[33893762]=-3.05188,[33893856]=13.4159,[33897483]=18.0534,[33898368]=95.017,[33898443]=21.296,[33898464]=39.7844,[33898563]=17.9123,[33898565]=16.0655,[33898656]=41.9307,[33902976]=123.526,[33903000]=6.33051,[33903168]=77.825,[33903264]=76.4143,[33903315]=8.53758,[33906720]=43.9696,[33907584]=108.591,[33907680]=90.1598,[33907777]=75.4942,[33907876]=1.7745,[33907877]=4.31185,[33911040]=29.4485,[33911232]=31.7942,[33912192]=23.7672,[33912267]=-21.9372,[33912268]=37.2707,[33912292]=5.21818,[33912363]=9.87162,[33912387]=9.69564,[33912480]=-57.1405,[33912483]=-1.91575,[33915648]=18.4583,[33915651]=-1.03921,[33915840]=-2.61918,[33915843]=-1.67574,[33915845]=-0.790311,[33916801]=23.1243,[33916802]=6.20831,[33916875]=8.77605,[33916897]=33.7326,[33916898]=8.18337,[33916900]=10.3346,[33916920]=35.965,[33916971]=38.4566,[33916994]=-14.429,[33917067]=42.5398,[33917088]=57.3699,[33917163]=56.1247,[33920256]=38.8158,[33920331]=96.2495,[33920352]=80.6406,[33920427]=75.0505,[33920544]=88.7953,[33920619]=67.972,[33921408]=52.2298,[33921409]=6.4613,[33921410]=-65.0024,[33921412]=3.74098,[33921413]=1.89014,[33921432]=14.0986,[33921482]=2.95064,[33921483]=27.7466,[33921504]=42.6051,[33921506]=13.0406,[33921579]=27.7495,[33921580]=3.20538,[33921605]=15.7379,[33921675]=19.0144,[33921676]=12.6132,[33921696]=40.5166,[33921699]=24.6324,[33939840]=66.4339,[33939936]=33.5756,[33939960]=8.56473,[33940032]=35.2529,[33940035]=12.917,[33940128]=28.9225,[33940132]=2.1661,[33943296]=27.7339,[33944448]=114.049,[33944544]=68.0535,[33944546]=-76.302,[33944640]=64.453,[33944641]=2.71188,[33944736]=89.7952,[33944738]=2.06687,[33947904]=148.617,[33948000]=85.2431,[33948192]=55.1825,[33949056]=48.1785,[33949057]=8.36288,[33949061]=4.53144,[33949152]=48.1412,[33949153]=12.3744,[33949155]=22.1006,[33949157]=10.6514,[33949200]=6.0645,[33949252]=-68.7938,[33949253]=38.9909,[33949320]=-3.54159,[33949344]=60.3675,[33949347]=6.54909,[33949348]=9.57252,[33952851]=49.6392,[33953280]=78.2074,[33953283]=4.92093,[33953285]=19.8754,[33953472]=47.1129,[33953568]=36.5489,[33953573]=17.2457,[33953688]=24.2756,[33953715]=76.1931,[33953739]=54.5481,[33953856]=7.99199,[33953907]=8.67227,[33953976]=20.8992,[33957120]=0.412948,[33957888]=5.70801,[33957889]=3.49037,[33957985]=105.772,[33958059]=200.106,[33958080]=97.6636,[33958083]=3.39648,[33958176]=52.4425,[33958277]=85.5723,[33958296]=34.0055,[33958297]=1.43757,[33958300]=4.32236,[33958323]=29.3088,[33958346]=6.56332,[33958443]=92.0296,[33958464]=40.905,[33958515]=32.27,[33958539]=73.5276,[33958560]=221.116,[33958635]=11.2101,[33962091]=57.5508,[33962400]=4.60231,[33962592]=19.4204,[33962931]=2.87304,[33963072]=163.128,[33963073]=3.6062,[33963122]=6.78224,[33963217]=10.5619,[33963218]=16.0106,[33963219]=45.9535,[33963243]=44.5247,[33966336]=30.8554,[33966528]=39.5021,[33966603]=-5.25694,[33967104]=-8.82846,[33967155]=-27.4479,[33967180]=-46.7446,[33967488]=25.3601,[33967512]=14.1806,[33967515]=0.568645,[33967536]=-16.5562,[33967539]=2.80947,[33967562]=3.29836,[33967563]=-58.5995,[33967584]=31.7459,[33967635]=29.3172,[33967659]=28.7201,[33967680]=5.8323,[33967776]=0.809906,[33967824]=5.04584,[33967827]=-21.5396,[33970944]=10.3529,[33971042]=-158.732,[33971232]=2.26955,[33971328]=2.40177,[33971808]=7.18298,[33971832]=27.7679,[33971904]=45.1435,[33972028]=-5.52167,[33972096]=4.44336,[33972147]=2.49394,[33972171]=3.43713,[33972192]=30.5943,[33972243]=45.151,[33972267]=35.7084,[33972288]=57.895,[33972312]=8.57471,[33972337]=0.958971,[33972387]=-1.3959,[33972408]=15.5283,[33972459]=73.8394,[33972460]=2.4931,[33975456]=66.9581,[33975552]=75.7827,[33975576]=42.5735,[33975627]=45.8396,[33975672]=77.7872,[33975699]=60.6206,[33975723]=81.3309,[33975819]=30.0096,[33975936]=6.4497,[33976056]=4.18353,[33976321]=29.2254,[33976322]=2.45141,[33976416]=35.1298,[33976491]=3.35894,[33976608]=34.1395,[33976683]=15.4685,[33976704]=44.4731,[33976728]=30.4206,[33976752]=23.5694,[33976755]=-14.1249,[33976757]=-6.21695,[33976778]=16.5331,[33976779]=25.0652,[33976780]=15.1153,[33976800]=30.6335,[33976802]=2.03058,[33976804]=31.0256,[33976826]=14.2464,[33976851]=17.4152,[33976875]=55.9027,[33976920]=-2.20866,[33976971]=20.3814,[33976994]=28.5481,[33976996]=2.5919,[33977016]=20.4594,[33977066]=4.30728,[33977067]=33.7542,[33994752]=3.66001,[33994757]=3.49929,[33994944]=32.8449,[33995136]=6.30781,[33995163]=12.8191,[33995184]=8.34917,[33995236]=-122.765,[33995256]=13.1271,[33995424]=-144.81,[33999027]=-6.03047,[33999360]=18.3255,[33999456]=38.1706,[33999557]=1.14523,[33999648]=14.6928,[33999745]=25.9794,[33999792]=69.6378,[33999844]=-0.283303,[33999864]=-6.91526,[33999936]=42.1407,[34000032]=-8.35818,[34000036]=3.43594,[34003200]=111.31,[34003392]=39.2735,[34003920]=-17.0346,[34004256]=2.13904,[34004352]=40.2859,[34004354]=1.63074,[34004376]=3.05864,[34004400]=25.6381,[34004448]=19.5978,[34004450]=2.04593,[34004544]=9.88889,[34004572]=-25.0875,[34004641]=16.8744,[34007810]=86.2253,[34008960]=54.5802,[34008962]=73.097,[34008965]=5.39082,[34008984]=79.148,[34009011]=61.3995,[34009036]=26.0259,[34009056]=84.3321,[34009152]=22.8482,[34009154]=-7.3535,[34009176]=-10.5857,[34009203]=4.00868,[34009248]=35.5635,[34009276]=27.728,[34009323]=16.7839,[34012416]=8.73349,[34012420]=-0.0105902,[34012491]=-0.118575,[34013280]=127.525,[34013376]=57.2396,[34013472]=11.1047,[34013568]=36.2833,[34013573]=5.95862,[34013592]=34.6995,[34013619]=2.84708,[34013642]=6.27712,[34013664]=221.05,[34013665]=125.361,[34013713]=87.0485,[34013760]=64.7951,[34013764]=1.91991,[34013784]=79.0252,[34013809]=125.356,[34013835]=32.2495,[34013856]=68.1125,[34013857]=2.95705,[34013880]=3.84866,[34013931]=41.267,[34017312]=60.965,[34017387]=57.2078,[34017794]=26.1754,[34018176]=128.554,[34018200]=8.95555,[34018229]=22.5842,[34018251]=27.9103,[34018252]=15.0212,[34018274]=8.07931,[34018296]=127.02,[34018368]=145.16,[34018369]=3.32602,[34018419]=2.07576,[34018443]=32.4038,[34018464]=47.3028,[34018467]=28.2061,[34018488]=33.9087,[34018513]=3.03775,[34018515]=2.74064,[34018539]=30.0194,[34022784]=29.5668,[34022808]=0.833569,[34022859]=19.4267,[34022880]=33.2853,[34022976]=14.8947,[34023051]=13.7144,[34023072]=-68.4779,[34023098]=23.1699,[34026240]=-1.38975,[34026243]=-1.19058,[34026432]=-0.403113,[34026434]=-0.499623,[34027397]=16.591,[34027467]=4.09695,[34027488]=50.0163,[34027564]=40.5889,[34027608]=2.18042,[34027681]=17.6511,[34027704]=-15.7111,[34027754]=3.78424,[34027755]=4.63358,[34030848]=60.082,[34032074]=-12.152,[34032075]=2.04623,[34032096]=18.5896,[34032099]=0.681314,[34032170]=1.21672,[34032171]=21.0808,[34032193]=2.26382,[34032267]=1.08495,[34032292]=13.8554,[34032312]=-46.9009,[34032339]=8.10402,[34032363]=1.71058,[34032364]=1.01955,[34063371]=22.6293,[34063467]=7.68055,[34063684]=10.4918,[34063872]=55.1085,[34064160]=26.4534,[34064256]=41.2254,[34064261]=3.2339,[34064331]=38.1292,[34064448]=17.8499,[34064523]=17.3607,[34064546]=6.64407,[34064548]=17.8675,[34067712]=0.196057,[34068480]=13.6263,[34068672]=78.6517,[34068675]=11.3548,[34068768]=206.849,[34068864]=2.98664,[34068865]=42.27,[34068939]=13.1889,[34069056]=40.7653,[34069152]=36.1491,[34069176]=9.16557,[34069203]=39.0511,[34069227]=52.9815,[34072608]=51.9612,[34072632]=55.7435,[34073088]=137.195,[34073376]=5.10081,[34073472]=36.7369,[34073500]=24.8544,[34073547]=2.26419,[34073664]=52.7539,[34073688]=60.6228,[34073717]=1.5254,[34073739]=11.1878,[34073760]=28.3529,[34073762]=14.5036,[34077312]=9.68687,[34077387]=7.69877,[34077696]=4.92366,[34077701]=-152.687,[34077749]=-36.032,[34077771]=4.01139,[34077984]=-46.8054,[34077986]=4.62305,[34078155]=17.0074,[34078176]=24.8866,[34078227]=10.8462,[34078272]=8.73365,[34078347]=7.50598,[34082112]=6.49414,[34082304]=2.57079,[34082378]=-19.5946,[34082400]=27.5859,[34082496]=3.95021,[34082571]=5.0747,[34082597]=-7.23457,[34082689]=23.9551,[34082712]=3.43553,[34082784]=18.091,[34082859]=59.5366,[34082880]=1.83135,[34082931]=37.6304,[34083000]=32.9367,[34083026]=9.686,[34083051]=25.9577,[34086840]=-10.6786,[34086891]=-13.5685,[34086912]=3.48107,[34086987]=-85.385,[34087008]=13.2926,[34087009]=2.65608,[34087010]=2.19341,[34087083]=10.0555,[34087179]=-70.4698,[34087200]=24.1768,[34087201]=2.86278,[34087296]=-21.847,[34087297]=5.6539,[34087299]=5.81243,[34087320]=2.21787,[34087371]=-33.3833,[34087587]=32.7148,[34087635]=30.8257,[34109760]=7.17411,[34109808]=9.14113,[34110240]=-24.765,[34114179]=2.16172,[34114416]=3.92924,[34114562]=12.8792,[34114564]=1.64998,[34114752]=-54.753,[34114756]=3.04829,[34114853]=-1.55669,[34173888]=40.5417,[34173984]=53.6594,[34174008]=10.5106,[34174010]=13.6078,[34174272]=21.1008,[34174464]=69.5073,[34174660]=38.9924,[34174731]=7.0868,[34174848]=95.4508,[34174852]=34.3136,[34174968]=31.6694,[34174995]=25.9337,[34175043]=23.5587,[34175091]=28.3288,[34175136]=29.7519,[34175211]=26.4546,[34178304]=5.7035,[34178379]=4.62829,[34179072]=27.751,[34179076]=2.72703,[34179168]=195.097,[34179264]=2.54271,[34179360]=69.9921,[34179435]=14.9346,[34179456]=113.545,[34179457]=48.5858,[34179460]=2.13921,[34179461]=8.9187,[34179480]=7.154,[34179552]=35.0185,[34179627]=161.244,[34179648]=60.338,[34179699]=1.94494,[34179745]=5.59563,[34179749]=65.1566,[34179768]=48.1994,[34179792]=7.60395,[34179795]=124.307,[34179796]=7.03778,[34179819]=100.505,[34182963]=190.555,[34182987]=218.102,[34183275]=45.9961,[34183346]=10.7184,[34183347]=8.27244,[34183968]=1.96039,[34184064]=118.33,[34184066]=3.87713,[34184088]=18.4967,[34184139]=111.327,[34184160]=47.6456,[34184163]=9.59848,[34184165]=28.2716,[34184235]=15.0097,[34184256]=12.7961,[34184257]=10.0942,[34184258]=69.9273,[34184260]=3.80381,[34184280]=39.9687,[34184281]=5.34862,[34184282]=9.48211,[34184352]=29.8564,[34184376]=6.02298,[34187520]=11.4251,[34188290]=13.288,[34188363]=19.6681,[34188384]=7.9783,[34188674]=15.1494,[34188677]=80.3204,[34188696]=6.08127,[34188768]=25.6264,[34188773]=-39.6991,[34188792]=25.5811,[34188864]=8.91739,[34188868]=1.33999,[34189034]=4.49459,[34191840]=-67.2364,[34192180]=5.34039,[34192228]=-120.771,[34192514]=3.13275,[34192992]=7.84839,[34192994]=-61.3711,[34193067]=29.017,[34193184]=30.9504,[34193282]=27.6271,[34193304]=30.9545,[34193354]=-5.87288,[34193376]=32.8612,[34193380]=8.51134,[34193400]=13.5984,[34193427]=42.3278,[34193450]=40.3694,[34193451]=11.1405,[34193452]=5.51037,[34193472]=36.9786,[34193473]=10.2549,[34193476]=-1.08741,[34196064]=46.6191,[34196352]=49.9741,[34196448]=37.5724,[34196523]=60.4614,[34196544]=58.4724,[34196760]=57.791,[34196832]=34.9625,[34196907]=50.2152,[34197122]=4.23405,[34197124]=32.1098,[34197216]=48.4112,[34197291]=3.99316,[34197408]=3.51279,[34197504]=35.0137,[34197555]=4.91916,[34197600]=37.1454,[34197604]=1.08465,[34197650]=1.94097,[34197696]=36.2435,[34197792]=10.9222,[34197796]=0.250414,[34197888]=42.9282,[34197889]=4.87089,[34197912]=36.3962,[34197962]=6.07161,[34197984]=31.5237,[34197985]=2.37311,[34198011]=4.09341,[34198033]=2.10622,[34198035]=24.2656,[34198059]=23.4147,[34198084]=2.15005,[34198107]=2.10778,[34198176]=-1.88679,[34198177]=-4.85765,[34198224]=22.0239,[34198250]=4.31117,[34198251]=-10.2406,[34215456]=61.3058,[34215648]=1.08142,[34215936]=-11.5327,[34216224]=27.2534,[34216608]=35.6231,[34219488]=-19.8422,[34220736]=58.4357,[34220928]=-7.87381,[34220929]=3.49184,[34221024]=-3.71541,[34221120]=22.7784,[34221216]=3.18229,[34223712]=75.7613,[34224192]=69.3676,[34224768]=45.8796,[34224840]=8.36351,[34224864]=45.5115,[34225056]=29.9284,[34225080]=-3.1397,[34225152]=53.928,[34225153]=71.8027,[34225249]=3.4292,[34225251]=50.04,[34225536]=3.03816,[34225656]=7.79813,[34225728]=4.96747,[34229184]=17.1252,[34229280]=31.0668,[34230144]=92.6946,[34230195]=10.4957,[34230219]=25.037,[34230240]=104.678,[34230338]=21.7082,[34230410]=6.87837,[34230432]=49.4186,[34230507]=9.88936,[34234752]=69.0619,[34234757]=31.6038,[34234827]=5.84657,[34234828]=1.95096,[34234848]=19.6901,[34234948]=35.3966,[34235041]=69.6371,[34239552]=15.7746,[34239557]=5.15653,[34239648]=10.3908,[34239723]=26.7954,[34242816]=18.6827,[34243012]=17.7909,[34243968]=24.2747,[34243971]=8.92234,[34243973]=8.71547,[34244042]=23.8102,[34244069]=11.0547,[34244160]=31.8692,[34244162]=5.62491,[34244235]=23.6317,[34244256]=-8.75513,[34244258]=0.927402,[34244331]=-17.7975,[34247424]=25.9221,[34247428]=4.39272,[34247616]=-0.751509,[34248579]=52.8673,[34248580]=-102.865,[34248651]=6.94064,[34248672]=41.4903,[34248674]=6.75861,[34248768]=43.0586,[34248771]=0.656116,[34248772]=0.636704,[34248843]=0.435401,[34248864]=5.21905,[34248866]=2.11345,[34248867]=2.4688,[34252032]=81.0244,[34252128]=36.2115,[34252224]=47.6207,[34252779]=22.589,[34253184]=43.5515,[34253185]=33.3107,[34253186]=18.9111,[34253187]=3.5704,[34253188]=25.9433,[34253259]=43.0034,[34253280]=18.8935,[34253284]=2.00563,[34253285]=23.2874,[34253331]=2.43693,[34253355]=3.11069,[34253376]=-10.0475,[34253377]=21.5982,[34253379]=24.4912,[34253473]=10.0025,[34253475]=17.4666,[34253477]=0.841632,[34253523]=-18.1048,[34253547]=-23.6453,[34270464]=22.3809,[34270752]=63.7984,[34271617]=48.1208,[34271619]=3.47454,[34271713]=59.8928,[34271808]=38.5352,[34271909]=-67.1619,[34276224]=74.6028,[34276225]=5.87238,[34276228]=-1.47785,[34276229]=9.49608,[34276296]=3.86401,[34276320]=76.2485,[34276321]=6.2722,[34276322]=2.74835,[34276417]=25.9042,[34276418]=-1.47641,[34276488]=4.8676,[34276512]=44.2729,[34276513]=69.5082,[34276515]=-3.28605,[34279680]=69.9054,[34280832]=37.6733,[34280928]=44.4767,[34280931]=-3.57636,[34280933]=3.97812,[34281024]=70.0836,[34281025]=62.2752,[34281120]=48.7232,[34281121]=3.05626,[34281192]=5.34597,[34284480]=24.8763,[34284576]=25.6343,[34285248]=10.1575,[34285272]=11.5788,[34285323]=8.64686,[34285440]=93.2678,[34285445]=27.9712,[34285492]=14.8071,[34285632]=25.2403,[34285636]=34.7547,[34285683]=3.4537,[34285728]=45.7838,[34285803]=15.7919,[34289760]=192.363,[34290048]=39.372,[34290050]=2.94106,[34290096]=4.5022,[34290097]=4.25441,[34290099]=61.7658,[34290122]=1.81044,[34290123]=4.44051,[34290124]=6.05389,[34290168]=9.3948,[34290192]=7.24745,[34290195]=5.58538,[34290245]=12.4276,[34290315]=60.2812,[34290336]=82.1522,[34290360]=120.067,[34290411]=2.51296,[34294469]=6.08463,[34294661]=73.2462,[34294680]=163.478,[34294752]=10.2722,[34294754]=74.5129,[34294827]=11.3123,[34294828]=4.08931,[34294849]=7.29088,[34294850]=88.7469,[34294872]=5.81253,[34294899]=51.8509,[34294900]=4.10453,[34294923]=74.5143,[34294946]=19.531,[34294947]=3.11912,[34294968]=3.4101,[34294972]=1.42236,[34294996]=1.4108,[34295019]=38.3902,[34295020]=0.930417,[34298112]=18.669,[34298186]=7.82932,[34298304]=14.841,[34298328]=3.10293,[34298880]=21.8467,[34298931]=15.4713,[34299264]=21.6507,[34299266]=8.71343,[34299288]=-53.1998,[34299290]=18.8751,[34299315]=14.6567,[34299339]=22.018,[34299364]=33.7827,[34299384]=-3.42009,[34299386]=2.61482,[34299456]=21.1697,[34299461]=4.15046,[34299480]=7.17164,[34299552]=-0.763207,[34299554]=5.50176,[34302720]=29.7906,[34302723]=3.69089,[34302744]=7.45619,[34302795]=5.50631,[34303588]=15.6131,[34303659]=16.3299,[34303680]=0.717085,[34303704]=-14.0934,[34303755]=5.61463,[34303776]=15.3281,[34303872]=6.22862,[34303874]=20.2313,[34303875]=6.8745,[34303898]=19.0075,[34303901]=5.02954,[34303923]=27.5893,[34303946]=18.5166,[34303947]=25.5144,[34303948]=9.58584,[34303968]=44.0024,[34303992]=32.8472,[34304019]=37.0652,[34304042]=9.8436,[34304043]=20.8043,[34304088]=1.30673,[34304115]=54.7024,[34304164]=-13.2063,[34304184]=19.2803,[34304211]=0.329523,[34304234]=23.7403,[34304235]=23.6731,[34304236]=3.49744,[34307256]=56.3458,[34307328]=63.1947,[34307379]=47.46,[34307448]=55.9591,[34307499]=38.5354,[34307520]=39.9851,[34307595]=63.8786,[34308000]=1.39394,[34308147]=1.46407,[34308291]=10.0859,[34308384]=0.909554,[34308480]=32.5752,[34308481]=4.34937,[34308482]=4.19493,[34308485]=21.0148,[34308506]=22.5995,[34308531]=33.6135,[34308555]=36.2788,[34308556]=19.0659,[34308576]=26.4476,[34308600]=15.7275,[34308604]=2.05264,[34308651]=32.3426,[34308672]=34.0257,[34308676]=0.519392,[34308696]=18.9257,[34308720]=-5.97505,[34308746]=1.22176,[34308747]=-53.7395,[34308769]=23.7834,[34308771]=12.5053,[34308792]=33.4626,[34308816]=6.42271,[34308820]=0.222324,[34308843]=-2.13626,[34326720]=27.6688,[34326817]=38.5722,[34326912]=29.1059,[34326960]=5.6288,[34326985]=14.9221,[34330467]=-11.6973,[34331328]=55.5162,[34331520]=10.8421,[34331523]=-11.0641,[34335024]=7.02254,[34335456]=15.6236,[34335744]=52.4355,[34335792]=62.8921,[34336036]=3.19468,[34336128]=34.1097,[34336131]=4.14018,[34336176]=-1.47996,[34336177]=2.19817,[34336226]=9.69832,[34336272]=-3.507,[34336320]=2.56418,[34336369]=10.8346,[34336464]=11.6904,[34336488]=0.12098,[34339776]=34.7198,[34339851]=17.1774,[34339872]=84.4618,[34339923]=6.29659,[34340544]=14.3312,[34340736]=105.191,[34340760]=110.755,[34340789]=72.2949,[34340811]=32.4684,[34340832]=101.544,[34340856]=47.9052,[34340928]=-5.02821,[34340930]=6.3739,[34340956]=14.9581,[34340976]=22.1414,[34340980]=2.10328,[34341003]=12.6891,[34341024]=52.8717,[34341099]=12.3747,[34345344]=2.88878,[34345345]=25.2163,[34345348]=31.74,[34345349]=18.7737,[34345368]=42.5571,[34345395]=6.0441,[34345419]=25.156,[34345536]=20.679,[34345611]=18.6384,[34345632]=62.8045,[34345634]=10.0981,[34345656]=178.995,[34345683]=43.964,[34345707]=32.7754,[34349163]=46.6406,[34349760]=12.2547,[34350003]=39.9174,[34350026]=1.44066,[34350027]=5.38239,[34350072]=193.285,[34350099]=6.07978,[34350123]=13.2411,[34350144]=119.775,[34350145]=115.522,[34350172]=8.04709,[34350195]=23.0924,[34350219]=10.7112,[34350220]=0.759825,[34353629]=-26.872,[34354564]=16.2475,[34354635]=8.55824,[34354707]=3.18166,[34354731]=3.9328,[34354752]=20.5879,[34354850]=-35.5268,[34354923]=4.26251,[34358016]=13.6766,[34358067]=11.2881,[34358092]=-1.71019,[34358212]=-33.2687,[34359243]=7.38433,[34359339]=2.28638,[34359360]=54.1436,[34359364]=2.16955,[34359411]=1.48694,[34359435]=17.0332,[34359456]=-0.149496,[34359457]=1.12892,[34359459]=-48.0625,[34359530]=-2.43866,[34362624]=54.8736,[34362936]=63.3044,[34362987]=101.663,[34363179]=4.25826,[34363776]=-30.3264,[34363778]=16.4016,[34363781]=2.41045,[34363851]=4.74959,[34363896]=17.9375,[34363923]=13.281,[34363969]=-2.73202,[34364064]=3.16928,[34364066]=-5.11273,[34364067]=-11.3562,[34364115]=9.24212,[34364139]=18.9075,[34394784]=15.2015,[34395072]=33.902,[34395172]=9.96812,[34396032]=54.2134,[34396106]=24.406,[34396224]=18.1437,[34396299]=5.03283,[34396320]=29.8756,[34396395]=6.78549,[34396396]=17.863,[34399564]=0.0205252,[34400449]=57.4028,[34400640]=35.9374,[34400641]=2.88438,[34400642]=3.15983,[34400644]=12.6683,[34400691]=12.8187,[34400714]=10.9034,[34400832]=40.9223,[34400906]=2.12321,[34400907]=38.2284,[34400908]=10.4546,[34400933]=91.9749,[34401003]=31.255,[34404459]=57.1949,[34405056]=13.6228,[34405248]=44.7967,[34405299]=171.006,[34405323]=25.7301,[34405346]=21.9859,[34405440]=30.4348,[34405514]=1.24381,[34405536]=23.4578,[34405541]=12.6216,[34405611]=30.1764,[34408608]=14.3919,[34409856]=17.4525,[34409858]=-115.337,[34409931]=-22.3273,[34410048]=-27.959,[34410050]=4.74419,[34410123]=3.01227,[34413312]=9.1982,[34413601]=2.93326,[34414128]=-15.2382,[34414154]=38.4051,[34414176]=16.3503,[34414272]=5.90809,[34414273]=1.66466,[34414346]=1.0865,[34414368]=5.54911,[34414465]=8.41899,[34414560]=16.4784,[34414561]=65.7743,[34414584]=21.2415,[34414635]=47.3728,[34414661]=2.35963,[34414707]=1.8033,[34414731]=2.39884,[34414756]=10.3901,[34414827]=4.86007,[34417632]=44.8289,[34418112]=27.0283,[34418208]=71.9224,[34418592]=1.82954,[34418690]=4.99533,[34418712]=5.09035,[34418763]=2.48281,[34418784]=31.7982,[34418789]=1.79683,[34418976]=2.60928,[34418977]=-18.8449,[34419072]=5.27801,[34419075]=11.202,[34419096]=2.40862,[34419123]=1.19428,[34419168]=39.2773,[34419242]=1.16249,[34419243]=37.2544,[34419265]=10.0131,[34419267]=0.160237,[34419268]=2.14485,[34419288]=-13.6541,[34419338]=5.62386,[34419360]=28.1888,[34419434]=3.92236,[34419435]=16.0244,[34437674]=-161.449,[34441920]=11.1941,[34442043]=-32.5019,[34446528]=2.33037,[34446672]=-1.87148,[34446720]=-2.57113,[34505856]=5.42776,[34506240]=113.451,[34506336]=55.3012,[34506434]=58.2858,[34506528]=35.9089,[34506819]=5.77179,[34506821]=6.08528,[34506912]=14.2095,[34510848]=33.995,[34511040]=78.7697,[34511043]=10.6462,[34511136]=45.3711,[34511424]=34.7366,[34514304]=240.624,[34514592]=55.5511,[34514976]=41.0292,[34515456]=72.8375,[34515744]=161.551,[34515745]=5.78273,[34519680]=25.015,[34519776]=1.77635,[34520064]=1.02281,[34520115]=1.35162,[34520160]=39.3552,[34520353]=6.26782,[34520448]=9.57192,[34520523]=29.7534,[34520544]=44.655,[34520619]=13.0184,[34520620]=11.7627,[34520811]=-4.72377,[34524288]=2.71945,[34524770]=1.88471,[34524771]=37.4844,[34524864]=2.31029,[34524939]=2.83224,[34524960]=15.0291,[34525056]=8.40799,[34525107]=-0.0331441,[34525152]=16.8031,[34525157]=4.48567,[34525248]=44.7526,[34525250]=7.78715,[34528896]=4.59079,[34528971]=2.35585,[34529280]=35.6938,[34529284]=1.41143,[34529376]=50.9807,[34529546]=-1.12918,[34529569]=5.52229,[34529573]=26.3915,[34529665]=-4.16142,[34529669]=27.759,[34529715]=3.02584,[34529738]=3.92634,[34529739]=32.8351,[34529740]=-0.63321,[34529856]=6.5328,[34529931]=2.89415,[34530027]=2.67378,[34548384]=-190.394,[34552512]=39.3497,[34552705]=12.5926,[34552709]=-1.72269,[34552896]=3.23714,[34552992]=-10.8073,[34556160]=106.774,[34556736]=1.26809,[34556929]=1.86385,[34556933]=0.661135,[34557120]=18.7027,[34557123]=-2.56422,[34557312]=52.9972,[34557408]=-2.388,[34557600]=3.97798,[34562112]=24.0458,[34562208]=40.4988,[34570272]=59.4716,[34571424]=165.911,[34574592]=64.6747,[34574667]=52.6475,[34574691]=24.0728,[34575744]=7.98135,[34575745]=23.9122,[34575746]=-576.516,[34575820]=42.8271,[34575840]=11.0158,[34575841]=44.2441,[34575843]=9.96376,[34575845]=9.62619,[34575915]=20.2813,[34575938]=-108.512,[34575939]=-3.84156,[34575940]=32.4841,[34576032]=-224.497,[34576033]=-2.90305,[34576034]=-3.18344,[34576035]=-7.77769,[34576056]=-3.73615,[34576107]=-733.199,[34579200]=28.0495,[34579275]=23.2112,[34580354]=18.6447,[34580356]=13.6128,[34580357]=3.1552,[34580426]=-78.1525,[34580427]=3.1766,[34580428]=-26.9542,[34580452]=29.8746,[34580544]=55.0804,[34580548]=-10.7481,[34580641]=16.4199,[34580714]=-8.12428,[34580715]=-53.3169,[34583808]=103.471,[34583810]=4.21085,[34583883]=137.318,[34583904]=71.9265,[34584000]=51.1866,[34584075]=44.4643,[34584960]=19.1415,[34584961]=32.5287,[34584962]=-10.9244,[34584964]=21.9155,[34585011]=64.2344,[34585034]=-0.467494,[34585035]=-4.90452,[34585036]=3.04378,[34585056]=26.6145,[34585057]=2.56252,[34585058]=-29.5548,[34585060]=-2.68872,[34585107]=22.2437,[34585152]=33.8752,[34585203]=48.7448,[34585226]=-8.07942,[34585227]=62.6351,[34585248]=61.0215,[34585251]=26.4192,[34585323]=14.9212,[34602240]=57.6699,[34603392]=32.4813,[34603489]=19.1749,[34603584]=20.7413,[34603585]=-672.981,[34603680]=4.68718,[34608000]=24.7928,[34608096]=59.1102,[34608098]=-11.7037,[34608192]=2.77823,[34608195]=5.68893,[34608288]=-15.5106,[34608289]=17.7337,[34611456]=116.072,[34612608]=46.8912,[34612613]=2.20682,[34612704]=17.2216,[34612800]=35.2073,[34612802]=3.29732,[34612896]=78.4339,[34616832]=27.0968,[34617408]=7.32712,[34620292]=5.75884,[34621056]=3.3492,[34621152]=189.773,[34621248]=4.41749,[34621632]=76.0504,[34621728]=198.065,[34621875]=4.45246,[34625184]=50.5684,[34626048]=124.659,[34626340]=21.0973,[34626624]=6.60531,[34626627]=2.66429,[34626720]=172.248,[34630656]=32.0832,[34630755]=12.8039,[34630757]=41.4221,[34630851]=15.6612,[34631042]=-39.7641,[34631064]=90.5943,[34631136]=33.7818,[34631307]=19.2067,[34631329]=-1.20834,[34634788]=1.72224,[34634880]=-1.99765,[34635264]=4.52554,[34635360]=58.9418,[34635361]=5.62427,[34635384]=-19.9978,[34635552]=21.4435,[34635744]=30.5456,[34635840]=48.8743,[34635891]=27.4919,[34635916]=1.20402,[34638720]=68.0896,[34638816]=65.7595,[34638912]=36.7376,[34639104]=70.8093,[34639179]=62.5953,[34639584]=4.36911,[34639731]=14.0238,[34639776]=-7.86126,[34639872]=34.7424,[34639877]=0.379112,[34639968]=42.1658,[34640164]=4.65357,[34640235]=4.17323,[34640257]=21.2699,[34640352]=24.0236,[34640449]=2.93408,[34640522]=-0.661748,[34657536]=33.3386,[34657584]=26.5893,[34658688]=25.6068,[34658880]=5.22405,[34658976]=6.3375,[34663296]=-1.09648,[34663297]=22.7415,[34663392]=-9.58139,[34663488]=46.4666,[34663489]=6.72404,[34663584]=-0.198235,[34663585]=11.8893,[34663656]=0.368594,[34666752]=101.827,[34666944]=42.8881,[34667520]=19.0608,[34667521]=1.42077,[34667522]=-30.8784,[34667712]=19.8302,[34667736]=-1.63435,[34667904]=84.2319,[34667905]=3.10027,[34667907]=85.3325,[34667908]=101.022,[34667909]=101.022,[34667981]=-3.35228,[34668097]=11.8821,[34668099]=12.7706,[34668192]=24.7566,[34668194]=-1.02745,[34671552]=54.0095,[34672512]=93.6768,[34672517]=31.9146,[34672704]=10.4809,[34672707]=5.70421,[34672800]=31.6902,[34672802]=12.7485,[34675968]=7.11365,[34677125]=29.4802,[34677216]=183.374,[34677312]=88.665,[34677408]=55.493,[34677413]=4.44844,[34681728]=86.6131,[34681824]=136.892,[34681827]=4.79955,[34681920]=57.3998,[34682016]=46.6758,[34682017]=23.1972,[34685379]=-20.4461,[34686338]=32.8158,[34686387]=0.76502,[34686432]=3.72732,[34686531]=3.41755,[34690944]=27.4905,[34690947]=-87.1144,[34691019]=48.1008,[34691040]=26.7385,[34691136]=19.2172,[34691186]=1.37792,[34691187]=0.680284,[34691211]=12.2224,[34691232]=-6.34137,[34691281]=12.0132,[34694592]=38.5504,[34695552]=-41.656,[34695648]=1.9585,[34695744]=1.65088,[34695746]=-12.581,[34695819]=1.64498,[34695840]=-30.3644,[34695841]=5.50219,[34695842]=3.06849,[34695845]=1.73409,[34695888]=6.29943,[34695891]=-26.8178,[34727424]=90.8573,[34727712]=27.3498,[34727808]=22.0236,[34727811]=16.6866,[34731264]=0.137998,[34731267]=0.333508,[34732224]=14.4163,[34732320]=42.7899,[34732416]=11.4361,[34732704]=82.7163,[34735776]=54.4769,[34736160]=55.2604,[34736544]=52.8826,[34736640]=45.8611,[34736641]=3.77065,[34736928]=42.5689,[34737026]=26.8845,[34737027]=1.89977,[34737029]=15.1372,[34737312]=47.2657,[34737313]=2.05656,[34741728]=18.7484,[34741824]=6.68576,[34745715]=8.28522,[34746144]=-1.25819,[34746145]=1.15733,[34746218]=1.46276,[34746219]=-1.58179,[34746336]=21.8574,[34750176]=10.3284,[34750272]=-92.4754,[34750347]=-29.4042,[34750368]=-11.9947,[34750464]=-4.37956,[34750468]=13.3638,[34750469]=16.1901,[34750540]=4.04893,[34750560]=17.9984,[34750656]=14.2802,[34750731]=-9.13935,[34750755]=-1.31746,[34750848]=8.97654,[34750849]=4.7692,[34750923]=6.47192,[34751040]=-0.0683007,[34751136]=19.1488,[34769520]=4.06826,[34777776]=2.8227,[34778376]=3.23698,[34837152]=49.3259,[34837536]=26.3486,[34838091]=20.1028,[34838404]=92.2918,[34842624]=14.1514,[34842625]=7.68247,[34842912]=3.27144,[34843008]=57.2227,[34843032]=22.0906,[34843200]=24.8954,[34843296]=60.0097,[34843298]=6.73084,[34847424]=5.33133,[34847520]=2.92041,[34847856]=6.06219,[34851072]=21.6634,[34851840]=16.9904,[34851936]=16.7906,[34852032]=-3.15103,[34852179]=2.08745,[34852224]=83.4163,[34852321]=13.95,[34852416]=3.84778,[34855392]=-69.9936,[34855680]=18.232,[34856160]=22.1094,[34856164]=4.63172,[34856448]=44.3359,[34856544]=32.7325,[34856640]=58.3156,[34856832]=25.0643,[34856928]=26.4969,[34857120]=3.60988,[34860000]=65.0133,[34860384]=41.4839,[34860768]=1.86821,[34860771]=1.42301,[34860960]=1.40046,[34860961]=0.794387,[34860963]=0.332649,[34861056]=37.0195,[34861152]=33.639,[34861156]=1.58815,[34861248]=41.187,[34861272]=-92.5365,[34861344]=-27.9696,[34861440]=43.1075,[34861442]=2.69386,[34861536]=18.36,[34861538]=26.7486,[34861539]=24.1719,[34861541]=0.487347,[34861632]=0.659663,[34861731]=13.2799,[34861733]=-5.68695,[34879872]=21.9703,[34879970]=14.5352,[34883520]=2.93433,[34884480]=23.4116,[34884504]=9.97265,[34884600]=10.2162,[34884720]=3.11557,[34889184]=7.95294,[34892832]=88.0979,[34898307]=16.6654,[34898592]=29.6517,[34901760]=24.9551,[34903104]=153.88,[34903200]=2.39739,[34903201]=1.60819,[34906368]=9.20714,[34906561]=38.4262,[34906635]=33.6417,[34906656]=40.1505,[34906731]=10.4644,[34907232]=11.5773,[34907521]=33.8913,[34907524]=53.2896,[34907571]=7.90445,[34907617]=22.7267,[34907618]=16.0044,[34907713]=19.01,[34907714]=-232.475,[34907715]=-37.1797,[34907808]=-449.052,[34907809]=-18.0972,[34907811]=3.99059,[34910976]=28.4621,[34911076]=-75.1042,[34911172]=-2.17414,[34912128]=41.5009,[34912133]=25.5169,[34912203]=5.29792,[34912224]=29.8163,[34912226]=34.4866,[34912320]=50.9048,[34912323]=1.28427,[34912325]=2.79727,[34912395]=3.4353,[34912416]=8.65545,[34915584]=81.2624,[34915680]=43.5984,[34915776]=69.3266,[34916736]=31.8488,[34916739]=31.9541,[34916740]=22.6539,[34916760]=2.69048,[34916811]=6.12771,[34916832]=19.7849,[34916833]=-3.9172,[34916837]=21.4455,[34916907]=3.24029,[34916908]=7.82307,[34916928]=-6.96699,[34916929]=14.5041,[34917003]=1.98131,[34917026]=-4.73726,[34917027]=14.4175,[34917028]=-14.9284,[34917029]=-1.21132,[34934209]=24.4775,[34935168]=9.14057,[34935169]=47.0129,[34935264]=7.64028,[34935266]=15.8883,[34935336]=8.42566,[34935360]=17.7627,[34935459]=-19.7158,[34939776]=75.8935,[34939779]=6.21906,[34939780]=4.44539,[34939781]=7.69567,[34939848]=-3.6638,[34939872]=7.87372,[34939876]=-5.279,[34939877]=-27.1013,[34939968]=39.9641,[34939971]=15.9852,[34940064]=31.0396,[34944384]=36.2926,[34944386]=-1.87791,[34944387]=4.73891,[34944389]=-1.97746,[34944480]=12.0435,[34944481]=-2.7655,[34944483]=1.28431,[34944484]=4.63615,[34944577]=3.43639,[34944673]=2.4383,[34944674]=-9.42965,[34944676]=-2.70793,[34944744]=-13.4242,[34947744]=60.6883,[34948608]=25.467,[34948992]=16.196,[34952737]=15.1074,[34952741]=17.531,[34953217]=10.9586,[34953504]=4.24099,[34953792]=5.4565,[34953888]=47.316,[34957056]=34.1537,[34958016]=2.6334,[34958017]=4.94438,[34958400]=7.84443,[34961664]=11.6455,[34962432]=23.6062,[34962720]=24.5412,[34962818]=23.4812,[34962987]=4.03313,[34963008]=22.8498,[34965893]=4.11045,[34966272]=22.2775,[34966752]=20.8315,[34967115]=37.177,[34967136]=9.23665,[34967187]=6.10152,[34967232]=6.5741,[34967236]=-1.51233,[34967328]=13.3324,[34967425]=20.5682,[34967475]=-7.25392,[34967520]=21.4787,[34967595]=2.9716,[34970496]=52.4506,[34971168]=61.646,[34971552]=0.598032,[34971648]=31.4318,[34971699]=-0.814047,[34971723]=3.43209,[34971840]=-70.5634,[34971842]=7.50974,[34971936]=1.67146,[34972011]=0.317251,[34972032]=27.9638,[34972033]=7.90757,[34972034]=3.20295,[34972036]=9.45986,[34972037]=18.2001,[34972083]=1.30425,[34972128]=22.8336,[34972133]=1.84635,[34972177]=17.0215,[34972203]=11.1104,[34972227]=9.17501,[34972320]=17.2361,[34972324]=0.532436,[34972325]=9.73936,[34990469]=-15.1258,[34990561]=8.01326,[34990584]=4.89763,[34990752]=32.7024,[34993635]=-12.3994,[34999296]=30.4579,[34999776]=1.69326,[34999824]=10.1232,[34999850]=-5.35342,[34999944]=-12.0009,[34999968]=-0.732058,[35000040]=-0.579764,[35000044]=-4.35211,[35003424]=70.0513,[35003429]=19.0964,[35004293]=70.7006,[35004485]=29.2342,[35004581]=25.6498,[35008032]=20.6612,[35008896]=29.5075,[35008899]=2.29429,[35008900]=17.9041,[35008901]=62.8069,[35008971]=2.82335,[35009184]=197.998,[35009185]=5.46931,[35012352]=23.1951,[35013509]=81.4021,[35013600]=130.462,[35013696]=86.6715,[35013697]=10.3146,[35013796]=9.29392,[35018116]=-143.075,[35018305]=-10.5358,[35018306]=-41.8047,[35018307]=3.55822,[35018379]=7.11907,[35018400]=14.266,[35018401]=-27.2222,[35018402]=5.80324,[35018475]=15.2617,[35021568]=11.9721,[35021571]=-5.70092,[35021856]=10.7441,[35022912]=44.3617,[35022938]=1.77678,[35022963]=-7.8114,[35022987]=71.5993,[35023009]=-18.3663,[35023010]=-68.548,[35023011]=3.54273,[35026464]=75.2873,[35026488]=90.3588,[35027328]=7.20809,[35027332]=2.9789,[35027522]=27.7448,[35027616]=-23.9112,[35027621]=12.6149,[35027640]=1.16856,[35027667]=-19.3624,[35027669]=-0.431382,[35027691]=2.38154,[35027692]=3.27577,[35059200]=81.0633,[35059392]=17.4208,[35063810]=14.1756,[35063813]=17.0292,[35064000]=5.76721,[35064003]=4.63985,[35064005]=1.76636,[35064194]=30.2181,[35064243]=26.6922,[35064388]=29.7537,[35064435]=3.28966,[35064480]=37.1738,[35068608]=31.5948,[35068805]=4.32531,[35068898]=78.6861,[35068899]=15.5117,[35073217]=4.98682,[35073408]=24.1044,[35073411]=3.21226,[35073483]=3.06574,[35073504]=-9.54113,[35073505]=5.06989,[35073600]=-0.0690315,[35077344]=18.4838,[35077680]=-9.39949,[35077824]=8.8811,[35078116]=3.83672,[35078208]=-1.4766,[35078209]=6.07763,[35081088]=52.9808,[35082052]=-7.29014,[35082145]=-5.99796,[35082240]=11.5955,[35082434]=0.975559,[35082437]=1.96828,[35082529]=-14.3072,[35082531]=0.439809,[35082579]=-10.8905,[35082626]=2.51004,[35082652]=-6.02225,[35082720]=19.1164,[35082722]=7.85876,[35082817]=25.9989,[35082912]=26.9137,[35082915]=1.10988,[35082916]=2.98683,[35101128]=-24.1344,[35105713]=5.58667,[35110416]=1.28875,[35110632]=-3.41791,[35169794]=7.87632,[35178144]=47.0649,[35183616]=6.66577,[35184288]=11.8677,[35187074]=8.57902,[35188034]=3.44402,[35188608]=-7.56496,[35188609]=-2.98993,[35188827]=-11.1623,[35188896]=16.2891,[35192448]=10.8899,[35192832]=11.576,[35193408]=-0.543399,[35193412]=3.17126,[35211269]=13.8391,[35211648]=13.1649,[35211937]=9.55594,[35215968]=-0.342571,[35216160]=4.46962,[35216448]=48.0039,[35219712]=82.6349,[35219904]=46.6451,[35220867]=18.8767,[35238144]=41.3167,[35239297]=2.18433,[35239299]=44.8157,[35239392]=22.3885,[35239488]=-0.175441,[35239490]=-58.0676,[35239493]=-46.8658,[35239584]=13.3289,[35239585]=-260.269,[35239589]=-14.5142,[35242754]=42.4767,[35243904]=29.9388,[35243907]=5.36469,[35243909]=9.65652,[35243928]=24.0843,[35244000]=84.4669,[35244003]=8.82002,[35244024]=2.34358,[35244096]=59.3912,[35244192]=13.0928,[35244193]=-4.5358,[35244197]=15.5348,[35247360]=135.254,[35247361]=5.09113,[35247552]=55.256,[35247648]=50.4517,[35248512]=-6.51686,[35248513]=-14.9885,[35248514]=3.83891,[35248608]=12.8248,[35248610]=-7.49636,[35248611]=8.15156,[35248612]=11.4209,[35248704]=37.7202,[35248705]=17.7268,[35248709]=1.30013,[35248800]=44.3173,[35248801]=4.09511,[35248802]=-4.51648,[35265792]=33.413,[35266946]=29.6222,[35267040]=6.66201,[35267232]=-245.652,[35267236]=6.09983,[35267237]=1.39667,[35271552]=-12.5426,[35271553]=-9.40703,[35271555]=4.78704,[35271556]=-2.29575,[35271648]=-12.3228,[35271744]=50.6478,[35271840]=-20.2245,[35271841]=0.951125,[35271844]=-26.2187,[35275008]=113.838,[35275200]=50.5222,[35276160]=26.4519,[35276161]=-5.14777,[35276162]=20.3113,[35276164]=7.85278,[35276165]=2.77402,[35276256]=16.2757,[35276280]=2.7738,[35276328]=3.61214,[35276352]=41.5853,[35276353]=19.5996,[35276354]=3.99211,[35276356]=17.9409,[35276449]=26.0703,[35279808]=73.4461,[35289794]=3.47216,[35294880]=2.40127,[35298389]=1.15934,[35298456]=32.1168,[35298507]=35.4715,[35298816]=-10.8021,[35299104]=1.81487,[35299155]=1.38127,[35299296]=3.05532,[35299488]=3.76527,[35299539]=1.04563,[35299564]=12.4647,[35303808]=55.6931,[35303809]=-64.5701,[35304002]=8.382,[35304004]=-0.881574,[35327040]=9.19102,[35327184]=-0.157683,[35331072]=25.9794,[35331456]=2.7535,[35331459]=-17.8018,[35336068]=11.7227,[35336256]=7.92262,[35336259]=3.99033,[35345381]=6.23071,[35345472]=5.34864,[35345473]=5.29544,[35345643]=4.40883,[35348928]=-11.8509,[35348929]=-15.5625,[35348979]=-15.0863,[35349888]=20.8226,[35349939]=1.01873,[35349984]=2.82983,[35350227]=-48.2123,[35354497]=5.51879,[35354547]=-47.2202,[35354688]=1.20524,[35354739]=0.909323,[35354784]=-9.48838,[35354834]=-12.4941,[35354835]=-14.887,[35359104]=-84.661,[35359296]=6.87076,[35359392]=-44.1486,[35359393]=-52.8562,[35359395]=5.25785,[35359440]=-82.7205,[35359441]=-31.009,[35359442]=1.08271,[35359443]=-10.3204,[35394434]=0.555194,[35410155]=0.785833,[35413632]=-112.053,[35414016]=9.76849,[35414021]=4.03713,[35414112]=1.3943,[35414355]=-13.6047,[35414424]=2.88176,[35414597]=6.7192,[35414643]=9.07103,[35414692]=-4.74236,[35414762]=1.70185,[35433168]=1.83498,[35442096]=3.61322,[35506176]=3.80343,[35506515]=164.034,[35510882]=10.7516,[35514336]=23.2079,[35514624]=27.2095,[35514795]=28.4574,[35515392]=19.1149,[35515780]=51.2529,[35515872]=-86.4477,[35515874]=17.8941,[35515923]=10.5149,[35515968]=2.97538,[35516066]=-10.4295,[35518848]=16.5531,[35519232]=11.1698,[35519283]=13.6251,[35519424]=-14.2172,[35519616]=5.36307,[35520000]=15.2868,[35520003]=4.12832,[35520289]=-34.3961,[35520384]=12.2169,[35520388]=2.35936,[35520531]=4.18757,[35520576]=1.18274,[35523456]=56.9237,[35523461]=5.3819,[35523552]=53.739,[35523840]=4.00443,[35523844]=11.2478,[35523845]=8.64406,[35523916]=5.2038,[35524224]=23.871,[35524512]=2.39172,[35524608]=40.4796,[35524705]=2.46737,[35524706]=-1.64912,[35524708]=2.31449,[35524800]=0.314691,[35524896]=2.85203,[35524897]=-19.3319,[35524994]=42.9308,[35525088]=21.6516,[35525091]=2.1983,[35525282]=-10.9457,[35525284]=-1.59358,[35542368]=14.0612,[35543424]=37.8409,[35543520]=1.77503,[35543688]=0.805078,[35547072]=3.82106,[35547648]=-18.9615,[35548032]=-5.61001,[35548106]=-1.91375,[35548128]=10.227,[35552736]=2.33346,[35552737]=2.74447,[35562144]=181.657,[35569920]=4.15036,[35569925]=22.0852,[35570016]=13.8673,[35570112]=39.808,[35570208]=10.2978,[35570209]=36.0921,[35571074]=25.17,[35571075]=33.5435,[35571147]=28.9431,[35571168]=5.74909,[35571170]=-556.482,[35571172]=-167.607,[35571242]=19.3235,[35571267]=15.9659,[35571360]=-81.0134,[35571361]=-44.6606,[35571363]=-83.8083,[35571364]=-245.863,[35571365]=19.8163,[35574528]=23.0382,[35574629]=-7.35606,[35574720]=-4.52715,[35574723]=4.93453,[35574725]=-4.95548,[35575680]=4.96793,[35575682]=26.623,[35575684]=22.2923,[35575685]=-3.88096,[35575755]=34.3941,[35575776]=4.71177,[35575777]=4.24342,[35575779]=35.4654,[35575851]=31.4746,[35575872]=6.99731,[35575873]=7.87159,[35575875]=-4.05145,[35575968]=-15.0166,[35575969]=18.9939,[35575970]=-7.89734,[35579136]=70.0317,[35579211]=57.6761,[35580288]=23.8639,[35580289]=22.6639,[35580290]=24.2195,[35580291]=21.4341,[35580292]=31.5707,[35580293]=23.5379,[35580339]=38.3925,[35580362]=32.8001,[35580384]=6.51165,[35580385]=3.98818,[35580386]=3.44646,[35580387]=24.5451,[35580388]=14.0643,[35580459]=17.3308,[35580480]=25.6789,[35580483]=6.46426,[35580484]=1.42974,[35580555]=67.112,[35580576]=13.4096,[35580577]=-36.7222,[35580578]=-14.6884,[35580579]=0.610692,[35580580]=5.17042,[35580581]=-3.55367,[35597760]=19.7866,[35598720]=-241.253,[35598721]=-89.9357,[35598722]=13.2437,[35598724]=22.8584,[35598793]=31.6732,[35598794]=-22.7293,[35598795]=62.5277,[35598818]=-8.67791,[35598819]=-480.562,[35598889]=16.9805,[35598892]=1.35055,[35598913]=15.4327,[35598916]=0.740446,[35598985]=24.3722,[35599008]=13.185,[35602368]=4.96644,[35603328]=-25.8949,[35603329]=3.64609,[35603332]=3.30998,[35603352]=-3.63058,[35603400]=20.9002,[35603425]=3.91462,[35603426]=4.88539,[35603427]=8.58834,[35603429]=8.20673,[35603497]=8.91832,[35603521]=-21.611,[35603524]=-1.54827,[35603592]=-21.7287,[35603616]=-7.19459,[35603617]=-12.8389,[35603618]=-11,[35603619]=5.99411,[35603620]=-15.0532,[35603689]=-6.59907,[35607936]=19.4043,[35607938]=14.3862,[35607939]=27.8724,[35607989]=-5.1584,[35608008]=-3.49279,[35608011]=28.2979,[35608032]=6.62997,[35608033]=-13.2582,[35608036]=-2.31742,[35608106]=0.659317,[35608107]=1.03698,[35608128]=70.3397,[35608130]=-1.08918,[35608131]=11.7316,[35608132]=5.87619,[35608133]=-9.23103,[35608224]=-22.4928,[35608229]=-2.04537,[35608296]=-4.27448,[35612427]=2.4558,[35625984]=21.3714,[35626181]=1.06021,[35626368]=13.6779,[35626563]=3.49583,[35629445]=4.97452,[35629728]=8.64063,[35630400]=1.54128,[35630592]=7.34088,[35630688]=3.51353,[35630691]=4.51913,[35630786]=-1.98013,[35630787]=1.16908,[35630880]=-22.8434,[35630976]=4.72939,[35630978]=1.32529,[35631171]=-10.7344,[35631264]=-3.94883,[35631267]=-2.23134,[35634816]=14.9378,[35635200]=34.1945,[35635249]=1.07056,[35635275]=11.3113,[35635392]=3.13001,[35635396]=0.881184,[35635584]=20.253,[35635588]=21.7505,[35635680]=17.727,[35635872]=19.4455,[35635874]=-65.525,[35635923]=-0.185342,[35635946]=10.7824,[35654016]=-73.2394,[35654040]=7.95835,[35654064]=-55.7255,[35658312]=-14.4744,[35658696]=6.39849,[35658816]=-2.44176,[35663236]=-8.85945,[35663304]=-6.75658,[35663328]=-14.731,[35663376]=-6.69006,[35663520]=-3.46986,[35672449]=3.82399,[35672452]=2.99436,[35677156]=14.6494,[35680512]=11.4262,[35680704]=6.08403,[35680706]=4.00167,[35681666]=13.9563,[35681738]=36.1247,[35681740]=3.43868,[35681856]=-5.86582,[35681858]=-128.292,[35681861]=2.37614,[35681931]=14.9734,[35681952]=-1414.93,[35681953]=-4.1257,[35681954]=13.5894,[35681955]=6.58248,[35681957]=23.54,[35682000]=-64.6247,[35682003]=-78.4088,[35682026]=8.33667,[35682027]=-51.5904,[35685120]=3.05243,[35685312]=-42.2441,[35685363]=-24.4785,[35685412]=3.05205,[35686272]=6.8866,[35686273]=-6.72123,[35686275]=21.6707,[35686276]=13.8967,[35686277]=28.9979,[35686347]=31.148,[35686464]=-4.48712,[35686465]=2.7375,[35686466]=-9.75201,[35686468]=1.01609,[35686469]=16.4306,[35686512]=-10.2829,[35686515]=1.95176,[35686516]=-4.76567,[35686539]=2.55234,[35686560]=28.4247,[35686561]=-89.533,[35686562]=-4.10538,[35686564]=-0.585655,[35686565]=23.4425,[35686608]=-96.6445,[35686611]=-51.7516,[35686612]=-16.0118,[35686613]=-26.1588,[35686634]=30.6678,[35686636]=5.87972,[35690016]=83.97,[35690880]=33.6155,[35690881]=22.28,[35690884]=-0.72922,[35690885]=4.40931,[35690978]=11.8201,[35691072]=37.8774,[35691074]=3.38556,[35691075]=11.0175,[35691168]=17.6105,[35691169]=20.7214,[35691170]=3.77649,[35691171]=-19.1143,[35691173]=0.160397,[35691216]=-58.1439,[35691217]=-32.5227,[35691219]=-48.4533,[35691242]=-32.6105,[35691244]=18.9215,[35722944]=22.3486,[35723019]=17.1728,[35727364]=22.0282,[35736576]=3.97506,[35736960]=8.34567,[35737152]=1.25964,[35740320]=6.19604,[35740416]=-1.52622,[35740417]=-1.88148,[35740704]=3.84941,[35740707]=4.89857,[35741184]=3.22143,[35741472]=-16.2636,[35741760]=0.16161,[35741761]=-6.3013,[35741811]=-6.23983,[35741858]=4.2516,[35741861]=-1.88591,[35741932]=-20.6011,[35745696]=-4.58185,[35745792]=-18.3593,[35745816]=6.34505,[35745984]=0.700921,[35745988]=-5.5639,[35746059]=0.219812,[35746084]=-3.5056,[35746131]=-2.68766,[35746177]=7.77851,[35746181]=1.80031,[35746200]=1.90306,[35746368]=22.0912,[35746464]=26.5859,[35746468]=6.2437,[35746515]=-2.06602,[35768736]=-4.90638,[35768784]=-41.1946,[35773992]=-5.08403,[35774184]=-2.66049};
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
local function ae_before_tutorial_frame(n){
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

// Only ordinary keys. Original tutorial state/actors determine the current task.
local ae_tut_water_phase=-1,ae_tut_water_old=-1,ae_tut_water_gain=0,ae_tut_water_left=true;
local function ae_marisa_water_keys(p,e){
    local motion=ar(p,"motion",""),phase=an(e,"com_count"),x=an(p,"x");
    // The human demonstration holds absorption, then RELEASES C to emit the
    // shower. Pressing C during spell_upper cuts that native action short.
    if(motion=="spell_upper")return [];
    if(phase>=5)return ["RIGHT"];
    local wet=an(p,"water_pre_charge"),full=an(p,"water_charge_max",1000);
    if(wet>=full)return [];
    if(motion=="water_charge" || motion=="water_charge_air")return ["C"];
    local dx=an(e,"com_val")+272-x;
    if(aa(dx)>4)return [dx>0?"RIGHT":"LEFT"];
    if(an(ar(::getroottable(),"_vpad1"),"button3")>0)return [];
    return [an(e,"x")>=x?"RIGHT":"LEFT","C"];
}
local function ae_tutorial_keys(n,p,e){
    local lesson=an(e,"com_val"),x=an(p,"x"),y=an(p,"y");
    if(lesson==3200){
        // Graze the points in this teaching arena, rather than running into its right wall.
        local dx=lesson+320-x,keys=[];
        if(aa(dx)>18)keys.append(dx>0?"RIGHT":"LEFT");
        if(y>115)keys.append("UP");
        if(n%110<90)keys.append("Z");
        return keys;
    }
    if(lesson==3840){
        // First cross the camera trigger. Then stand at the actual water source.
        local phase=an(e,"com_count"),wet=an(p,"water_pre_charge"),keys=[];
        if(AE_ROLE=="marisa"){
            if(phase<2)return ["RIGHT"];
            return ae_marisa_water_keys(p,e);
        }
        if(phase!=ae_tut_water_phase){
            ae_tut_water_phase=phase;ae_tut_water_left=true;ae_tut_water_old=wet;ae_tut_water_gain=n;
        }
        if(wet>ae_tut_water_old)ae_tut_water_gain=n;
        ae_tut_water_old=wet;
        // One fountain can run dry while the other holds the remaining water.
        if(phase==2 && n-ae_tut_water_gain>90){ae_tut_water_left=!ae_tut_water_left;ae_tut_water_gain=n;}
        local target=lesson+(phase==2?(ae_tut_water_left?224:320):352),dx=target-x;
        if(aa(dx)>2)keys.append(dx>0?"RIGHT":"LEFT");
        // Hold absorption until the tutorial observes full water; premature
        // release/repress can cast before its full-water condition is seen.
        local absorb=phase==2 || aa(dx)<=2 && n%160<130;
        if(absorb)keys.append("C");
        return keys;
    }
    if(lesson==4480){
        // The preceding spell target stays present until the next arena is entered.
        if(an(e,"com_count")<1)return ["RIGHT"];
        return option_keys(n,p,e,0);
    }
    return null;
}
function frame(n){
    local original=ae_before_tutorial_frame(n);
    local c=ar(ar(::getroottable(),"scene"),"contents"),s=ar(c,"story_event");
    if(ar(s,"player_char")!=AE_ROLE || ar(s,"event_id")!="tutorial_"+AE_ROLE)return original;
    local obj=ar(ar(c,"battle_stage"),"obj"),p=ar(obj,"player"),e=ar(obj,"enemy");
    if(ar(p,"enable_input")!=true || an(s,"scene_id",-1)!=1)return original;
    local keys=ae_tutorial_keys(n,p,e);
    if(keys==null)return original;
    // Preserve the original controller's diagnostics/stop commands, not its old input.
    if(original!=null)foreach(key in original)if(typeof key=="string" && key.find("@")==0)keys.append(key);
    if(n%240==0)keys.append("@STAGE7 AE3_TUTORIAL role="+AE_ROLE+" lesson="+an(e,"com_val")+
        " phase="+an(e,"com_count")+" clear="+an(e,"clear_count")+" x="+an(p,"x")+
        " water="+an(p,"water_pre_charge"));
    return keys;
}
