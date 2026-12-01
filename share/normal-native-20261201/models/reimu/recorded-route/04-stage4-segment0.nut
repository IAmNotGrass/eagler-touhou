local practice_code=0;
local practice_stage=4,practice_slot=1,practice_native=true;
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
local wait_for=1471;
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
local AE_TARGET=4;
local AE_PRACTICE=false;
local AE_LAST_STAGE=6;
local AE_WIN="reimu_stage4_win";
local AE_NEXT="reimu_stage5";
local AE_ENDING="ending/reimu";
local AE_SEED=1947865;
local AE_EPSILON=0.5;
local AE_ALLOWED=0;
local AE_NEAR=110;
local AE_FAR=230;
local AE_DURATION=24;
local AE_CHARGE=90;
local AE_CAUTION=70;
local AE_CRITICAL=40;
local AE_GUARD=true;
local AE_PALETTE=[0,1,2,3,4,5];
local AE_CHECKPOINT={["stage"]=3.0,["phase"]=2.0,["ehp"]=-5.0,["emax"]=300.0,["hp"]=60.0,["shield"]=0.0,["water"]=0.0,["water_max"]=1000.0,["stock"]=0.0,["energy"]=0.0,["enabled"]=0.0,["event"]="reimu_stage3_win",["continues"]=0.0,["px"]=1010.0,["py"]=223.0,["ex"]=1209.5,["ey"]=160.35,["com"]=0.0,["attack"]=0.0,["frame"]=27960};
local AE_EVALUATION=false;
local AE_Q={[127411776]=4.08154,[127411827]=1.11958,[127412064]=1.09913,[127412160]=23.9911,[127412161]=5.58491,[127412211]=5.06105,[127412235]=1.78878,[127412544]=9.76306,[127412928]=1.79941,[127412933]=-5.4872,[127412952]=4.35504,[127413003]=7.53264,[127413312]=10.8291,[127413313]=1.15627,[127413360]=3.20187,[127413361]=2.66052,[127413363]=17.7689,[127439424]=4.61529,[127439808]=13.6226,[127440964]=23.5843,[127441008]=2.1764,[127464000]=13.0465,[127467456]=23.3053,[127467460]=-2.00018,[127467507]=-8.27651,[127468608]=35.8584,[127468611]=2.6791,[127468632]=11.8356,[127468657]=0.613194,[127468659]=0.823578,[127468683]=-0.684913,[127491648]=3.4199,[127495104]=1.85643,[127495176]=4.04541,[127519298]=4.43393,[127519320]=18.9658,[127521985]=1.23231,[127522036]=3.21494,[127522368]=15.904,[127522392]=-2.1795,[127522416]=2.55507,[127522418]=3.60262,[127522419]=2.22162,[127522443]=4.18273,[127522752]=27.8092,[127522753]=7.33798,[127522755]=1.42152,[127522800]=2.03362,[127522802]=0.861661,[127522803]=14.0437,[127522805]=23.2011,[127522827]=7.51907,[127523520]=5.81415,[127523521]=5.41177,[127523523]=1.99226,[127523524]=1.4488,[127523544]=5.68143,[127523549]=2.9754,[127523571]=-13.0061,[127523595]=16.875,[127523904]=46.9699,[127523905]=-6.82585,[127523906]=-2.29827,[127523907]=3.73485,[127523928]=12.5348,[127523931]=2.36371,[127523952]=4.6917,[127523954]=-13.2504,[127523955]=12.1286,[127523978]=22.6097,[127523979]=25.3791,[127546972]=4.00626,[127550064]=1.41297,[127550092]=2.36946,[127550400]=7.45829,[127550402]=1.35428,[127550405]=1.89016,[127551216]=4.5543,[127551552]=6.12585,[127551556]=2.59336,[127551624]=4.51657,[127578048]=24.2012,[127578051]=0.0733153,[127578052]=1.63025,[127578072]=-5.31679,[127578075]=-1.01509,[127578099]=-30.877,[127578122]=-8.31317,[127578123]=21.0182,[127579200]=20.8562,[127579202]=8.60492,[127579203]=3.53302,[127579205]=6.01721,[127579224]=6.61619,[127579228]=1.84238,[127579248]=4.20494,[127579250]=-1.59112,[127579251]=7.82889,[127579253]=2.32379,[127579274]=25.2837,[127579275]=34.6941,[127579276]=0.593793,[127605696]=1.02317,[127605768]=1.63307,[127606920]=5.57811,[127629888]=21.8215,[127629889]=18.0489,[127632576]=39.3388,[127632580]=3.43949,[127632960]=-1.32888,[127632961]=1.53325,[127633035]=14.2299,[127633344]=35.9112,[127633346]=1.97461,[127633348]=3.46926,[127633368]=3.13504,[127633395]=-20.3892,[127633419]=0.830151,[127633780]=6.44843,[127634112]=54.6652,[127634113]=9.57859,[127634114]=-13.128,[127634115]=4.19296,[127634117]=18.8539,[127634163]=-5.05406,[127634186]=1.78864,[127634496]=25.7154,[127634497]=0.424298,[127634498]=19.8656,[127634499]=13.2419,[127634500]=9.18943,[127634501]=13.4204,[127634523]=10.1957,[127634544]=-13.8735,[127634547]=9.04888,[127634548]=6.08957,[127634571]=7.63521,[127634572]=3.35436,[127660610]=7.13345,[127661376]=4.57388,[127661380]=5.94115,[127661762]=5.95837,[127661808]=27.0691,[127661832]=2.39838,[127740096]=3.31875,[127740480]=4.31905,[127743170]=1.37686,[127743552]=19.7521,[127743553]=2.07713,[127743578]=3.06017,[127743603]=4.22188,[127743627]=1.42365,[127743936]=4.8221,[127743939]=1.1263,[127743941]=0.540579,[127743960]=15.0751,[127743987]=3.13437,[127744011]=23.7871,[127744320]=-3.64786,[127744704]=-4.21578,[127744728]=1.33243,[127744779]=2.31633,[127745088]=25.1942,[127768128]=4.44846,[127768152]=2.35806,[127768176]=3.07718,[127771224]=2.5459,[127771584]=10.5842,[127771608]=3.74544,[127772427]=2.43028,[127772736]=14.6105,[127799232]=8.72523,[127799233]=2.73738,[127799283]=3.10703,[127800384]=11.2166,[127800385]=3.71393,[127800435]=1.44302,[127826880]=10.9321,[127826884]=3.29456,[127828032]=4.91156,[127828080]=1.89545,[127851072]=10.3281,[127851096]=3.91215,[127851098]=4.26575,[127851147]=19.7926,[127853787]=5.48572,[127854144]=1.89175,[127854149]=0.8987,[127854168]=4.02372,[127854195]=3.87202,[127854219]=1.47682,[127854432]=13.2913,[127854433]=2.0817,[127854456]=4.11831,[127854480]=2.50524,[127854481]=2.85449,[127854483]=8.09014,[127854507]=4.18777,[127854528]=19.5098,[127854555]=2.22942,[127854579]=-0.555682,[127854603]=16.7483,[127854604]=1.87281,[127854915]=6.39869,[127855296]=-1.03389,[127855299]=4.9279,[127855344]=1.78109,[127855347]=3.8225,[127855348]=-0.986546,[127855370]=1.65947,[127855680]=24.8623,[127855681]=5.40341,[127855683]=3.336,[127855685]=11.1117,[127855704]=13.638,[127855705]=-3.7406,[127855729]=-4.96431,[127855730]=3.97727,[127855731]=13.2282,[127855755]=14.4161,[127878720]=9.14089,[127881792]=5.87927,[127881816]=3.09233,[127882176]=-13.0477,[127882200]=2.06873,[127882248]=3.44009,[127882944]=3.90515,[127882946]=3.66007,[127882992]=2.67451,[127883352]=14.0914,[127883356]=1.95812,[127883376]=18.2339,[127883400]=5.71291,[127906368]=1.5454,[127906392]=2.02734,[127906442]=2.54149,[127909824]=9.78777,[127909825]=1.05455,[127909828]=-8.50027,[127909848]=1.08635,[127909873]=2.45734,[127909875]=4.24909,[127909898]=2.14595,[127909899]=-0.0326417,[127910976]=18.5213,[127910978]=2.21244,[127910980]=2.79408,[127910981]=15.0895,[127911000]=14.5531,[127911004]=1.86423,[127911025]=7.68387,[127911027]=1.23686,[127911029]=-1.34231,[127911050]=-9.3283,[127911051]=18.0162,[127911052]=6.95769,[127937472]=1.14821,[127938701]=2.90915,[127961280]=22.2183,[127961664]=7.06201,[127964352]=1.93906,[127964403]=2.53641,[127964736]=16.1946,[127964737]=1.70715,[127964738]=0.605323,[127964741]=2.2313,[127964786]=3.05406,[127964787]=10.5745,[127964811]=1.94635,[127965120]=-7.93859,[127965121]=2.55281,[127965124]=0.0850452,[127965169]=-4.52151,[127965171]=-4.48087,[127965195]=7.88858,[127965888]=70.9637,[127965889]=25.5314,[127965891]=15.108,[127965892]=2.05947,[127965916]=0.235286,[127965936]=23.9616,[127965939]=3.21758,[127965963]=2.53635,[127966272]=48.5486,[127966274]=8.13123,[127966275]=11.4944,[127966276]=-4.88004,[127966277]=9.68073,[127966296]=1.4826,[127966320]=1.26248,[127966323]=7.07603,[127966346]=4.50763,[127966347]=0.281614,[127992384]=8.61968,[127992386]=-13.6056,[127992408]=2.34652,[127993536]=32.8511,[127993586]=2.56202,[128075352]=9.35302,[128075712]=7.21559,[128076484]=-5.48612,[128102592]=1.62352,[128103384]=2.12925,[128104560]=6.64309,[128132160]=-1.48615,[128132162]=-12.4139,[128158272]=6.57888,[128158708]=-10.8594,[128159808]=3.59712,[128185920]=4.03435,[128185924]=2.14706,[128186304]=-2.60103,[128186688]=-3.00305,[128186691]=-9.45799,[128187072]=7.68903,[128187075]=11.9234,[128187076]=15.4342,[128187077]=1.45334,[128187096]=0.786695,[128187121]=-12.451,[128187123]=2.2668,[128187124]=3.53474,[128187459]=1.53508,[128213952]=0.924121,[128213957]=1.81004,[128213976]=3.53166,[128214384]=2.11148,[128214388]=2.75955,[128214720]=-3.01756,[128214769]=5.87405,[128241600]=-4.44127,[128241601]=18.4282,[128241675]=1.47819,[128242752]=24.2813,[128242754]=-3.7639,[128242755]=4.4768,[128242756]=0.251723,[128242757]=5.32985,[128242802]=4.99116,[128242803]=3.96957,[128242827]=2.79402,[128269248]=11.0185,[128270400]=11.8051,[128270401]=2.69524,[128270402]=6.82242,[128296128]=2.08966,[128296129]=2.80557,[128296512]=9.76348,[128296516]=0.740625,[128296896]=17.7107,[128297282]=8.90898,[128297304]=2.23536,[128297331]=6.87161,[128297664]=3.50399,[128297669]=17.4549,[128298048]=4.35511,[128298050]=2.49172,[128298052]=10.0167,[128298053]=0.0257549,[128298099]=1.09569,[128403648]=2.54462,[128407104]=19.785,[128407106]=0.636768,[128407108]=1.04125,[128407109]=1.9131,[128407392]=12.5423,[128407396]=0.598086,[128407923]=-9.53922,[128408307]=-4.80843,[128434800]=2.64412,[128435520]=1.89843,[128435904]=1.83569,[128435956]=1.09262,[128436288]=-1.18359,[128436336]=1.32015,[128459333]=7.05184,[128462688]=2.69072,[128462859]=0.0123879,[128463936]=-9.86647,[128463940]=2.90885,[128491632]=1.27961,[128514244]=4.20665,[128517600]=0.803323,[128517696]=3.02572,[128517771]=2.0217,[128517984]=2.81932,[128517985]=2.31889,[128518080]=11.0592,[128518082]=2.33731,[128518084]=1.00247,[128518464]=8.29916,[128518488]=-4.76902,[128518848]=-7.87824,[128518849]=-6.39031,[128518899]=-10.3801,[128519232]=3.78968,[128519236]=-0.105775,[128545728]=6.63677,[128546112]=1.44395,[128546520]=4.91804,[128546544]=0.821033,[128572992]=1.9823,[128573376]=-7.308,[128573381]=0.0908485,[128574528]=45.3733,[128574529]=6.4216,[128574530]=2.23259,[128574533]=3.50528,[128574552]=3.19156,[128574579]=1.64307,[128601024]=8.38062,[128602176]=6.28026,[128624832]=17.1764,[128628192]=1.06856,[128628288]=6.69393,[128628289]=1.97169,[128628290]=0.719131,[128628291]=1.56613,[128628672]=-1.6196,[128629440]=11.3439,[128629443]=13.4804,[128629464]=-5.33875,[128629824]=9.93369,[128629827]=5.78218,[128629875]=3.85861,[128657088]=4.16649,[128768064]=4.52243,[128795712]=14.5117,[128795716]=1.58169,[128822208]=0.691365,[128822256]=-13.4331,[128849472]=2.47362,[128850288]=2.70768,[128850625]=2.06556,[128850677]=2.69982,[128851008]=1.58248,[128851011]=2.0746,[128905152]=-1.07545,[128905153]=0.276215,[128905155]=0.12345,[128906304]=8.54574,[128906305]=1.32842,[128906306]=-11.3274,[128906307]=1.83756,[128960064]=22.2053,[128960139]=5.89799,[128960448]=0.58863,[128960857]=1.90337,[128961600]=2.71158,[129071475]=-7.64557,[129099888]=-7.78555,[129155136]=2.42522,[129155184]=-8.29702,[129155186]=-12.5619,[129155189]=2.30346,[129177792]=7.11395,[129182403]=2.37391,[129209712]=-13.6272,[129210096]=1.39641,[129210122]=3.16442,[129210432]=3.20068,[129233472]=1.50579,[129236832]=11.9899,[129236834]=6.1676,[129236836]=1.77735,[129236837]=-1.16507,[129236928]=0.0465079,[129238080]=6.53597,[129238154]=-12.4625,[129291840]=6.47874,[129292224]=2.54986,[129293376]=0.283838,[129393024]=15.8726,[129393408]=11.3513,[129394176]=23.9044,[129394179]=9.85126,[129394181]=3.15614,[129394560]=13.0009,[129394565]=0.241285,[129397248]=2.38647,[129397251]=-4.11585,[129397632]=35.5736,[129397634]=4.50866,[129397635]=9.48732,[129397636]=12.2045,[129397637]=13.2285,[129397656]=2.78633,[129397683]=1.07644,[129398016]=49.0735,[129398018]=11.7843,[129398091]=-0.850353,[129398400]=28.398,[129398784]=35.7743,[129398787]=3.03532,[129398789]=3.67887,[129399168]=12.4607,[129399169]=4.60291,[129399173]=9.56954,[129399216]=2.7247,[129399219]=3.5523,[129399243]=1.24348,[129399244]=0.125333,[129400323]=6.71699,[129406464]=1.94034,[129406848]=5.49705,[129406853]=1.44522,[129406872]=1.67721,[129407232]=20.7631,[129407256]=1.00913,[129408000]=-19.6189,[129408024]=-30.8904,[129408051]=1.34992,[129408075]=-16.7135,[129408384]=-15.0305,[129408432]=-26.5647,[129408435]=-8.06233,[129408436]=4.80082,[129408459]=-11.3644,[129411456]=-4.38072,[129411461]=-17.4857,[129411480]=3.27772,[129411507]=2.8545,[129411840]=-0.432496,[129411841]=-2.77874,[129411843]=4.64131,[129411844]=-6.96011,[129411864]=-21.74,[129412224]=7.5081,[129412227]=2.06588,[129412273]=2.70103,[129412608]=9.6831,[129412609]=-4.61426,[129412610]=1.74632,[129412611]=-4.53336,[129412612]=-5.76821,[129412659]=1.16104,[129412683]=2.1102,[129412992]=-12.6424,[129412993]=3.37663,[129412994]=5.53242,[129412995]=16.2566,[129412996]=1.24274,[129413016]=4.15987,[129413019]=2.0932,[129413041]=2.77671,[129413043]=-1.88998,[129413045]=1.58977,[129413067]=6.44811,[129416064]=-0.236734,[129416448]=-18.0514,[129416499]=-1.07315,[129416832]=-3.81976,[129416856]=0.252379,[129417216]=-22.6934,[129417291]=-7.60289,[129417600]=-15.8529,[129417601]=0.365123,[129417624]=-10.0673,[129417651]=-5.96894,[129417653]=-3.35403,[129417675]=-4.25492,[129434496]=2.52602,[129434882]=0.186522,[129434904]=4.13867,[129435648]=-11.9749,[129436032]=-16.024,[129438720]=-0.544608,[129439128]=-3.27559,[129439488]=3.51833,[129439872]=3.53764,[129440256]=5.32231,[129440280]=1.41728,[129440307]=6.10134,[129440640]=8.642,[129440643]=1.10901,[129440645]=4.58293,[129440688]=4.04573,[129445272]=0.588683,[129445296]=-1.79564,[129448704]=3.1138,[129449856]=19.1054,[129453312]=11.9368,[129453313]=5.84956,[129453317]=5.94321,[129453363]=2.53142,[129454464]=5.2866,[129454465]=3.46912,[129462528]=11.6499,[129463680]=13.2355,[129463682]=-17.6016,[129463684]=1.99056,[129466752]=0.810685,[129467136]=5.39234,[129467523]=0.729643,[129467904]=-5.44378,[129468288]=-8.12482,[129468289]=-6.08092,[129468290]=-12.7749,[129468291]=3.49951,[129468292]=0.960894,[129468293]=4.03951,[129468339]=-1.06758,[129468363]=-7.59369,[129471744]=-7.45921,[129471795]=-1.41636,[129472896]=-3.68875,[129472897]=2.26172,[129472898]=-8.99813,[129472899]=0.42825,[129494784]=1.29185,[129494808]=2.74005,[129495216]=1.85833,[129495936]=0.0851369,[129500544]=0.0856766,[129503232]=2.42671,[129503691]=3.41447,[129504000]=3.55213,[129504051]=2.19176,[129505152]=-3.6849,[129505155]=5.73321,[129505156]=1.50903,[129505176]=-5.40088,[129505203]=4.38107,[129507840]=0.589701,[129508224]=-1.95891,[129508225]=4.75535,[129508275]=1.61489,[129508298]=2.25202,[129508299]=15.315,[129508608]=28.5173,[129508613]=5.85845,[129508632]=25.597,[129508636]=9.11555,[129508637]=3.82727,[129508659]=22.0797,[129508683]=5.22188,[129509376]=27.781,[129509400]=3.6898,[129509402]=4.79857,[129509427]=25.8928,[129509428]=4.94999,[129509451]=4.52317,[129509452]=3.25746,[129509760]=24.9412,[129509763]=1.73896,[129509784]=5.06586,[129509786]=9.33879,[129509789]=0.805365,[129509810]=5.59633,[129509811]=11.2336,[129509812]=2.39616,[129509835]=13.8179,[129517440]=3.2732,[129517464]=1.76803,[129518232]=2.32367,[129518592]=10.0733,[129518642]=22.5664,[129518643]=-9.42339,[129518976]=-16.159,[129519026]=3.25085,[129519027]=-6.57497,[129519050]=-28.816,[129519051]=-14.9223,[129521664]=3.36891,[129521688]=4.43433,[129522048]=9.7296,[129522053]=-28.5701,[129522098]=-32.0193,[129522099]=6.52891,[129522100]=-23.0968,[129522432]=-4.72358,[129522456]=-0.299409,[129522483]=-28.9161,[129522507]=-18.4463,[129522816]=-21.2856,[129522840]=-16.1863,[129523200]=-10.3661,[129523202]=1.23546,[129523204]=0.244481,[129523205]=1.39813,[129523224]=-44.042,[129523227]=-3.39681,[129523228]=2.73501,[129523250]=-13.2091,[129523251]=-12.189,[129523275]=6.90389,[129523584]=-10.2252,[129523585]=2.87011,[129523587]=-0.146313,[129523589]=1.08469,[129523608]=2.25159,[129523609]=-0.20953,[129523611]=-0.934068,[129523612]=-4.26182,[129523633]=3.22357,[129523634]=-12.54,[129523635]=1.20714,[129523658]=-20.5752,[129523659]=7.81814,[129526680]=-0.203318,[129527040]=-23.5088,[129527064]=-3.9929,[129527091]=-1.86058,[129527808]=-5.39582,[129527811]=-0.1783,[129527832]=-12.0588,[129527860]=-13.1374,[129528192]=-16.4126,[129528195]=0.00830187,[129528216]=-3.88649,[129528217]=-9.53193,[129528221]=-1.9251,[129528240]=0.134469,[129528241]=0.00619147,[129528243]=-19.6178,[129528266]=-6.05672,[129528267]=1.80819,[129545112]=3.2943,[129546240]=-8.73433,[129546624]=-2.62309,[129549696]=0.97659,[129549720]=4.49142,[129550104]=1.69905,[129550848]=9.0431,[129550872]=10.9843,[129550877]=-1.49204,[129550898]=-1.74344,[129551232]=1.70857,[129551235]=1.46608,[129551237]=-14.0351,[129551280]=6.33863,[129554691]=-12.8836,[129555456]=2.55253,[129555480]=1.95228,[129559347]=19.6921,[129559371]=10.5817,[129560067]=2.55644,[129560088]=8.86475,[129560448]=2.23422,[129560499]=26.0832,[129560500]=2.44484,[129560522]=7.75787,[129560523]=0.962319,[129563520]=-1.45522,[129563904]=22.699,[129563928]=11.718,[129563929]=22.0204,[129563931]=-9.56301,[129563933]=-2.53829,[129563955]=7.15437,[129565056]=20.472,[129565059]=12.5893,[129565060]=1.58463,[129565080]=8.28175,[129565107]=9.5008,[129565130]=4.23135,[129565131]=4.34267,[129565132]=10.9334,[129572760]=2.47131,[129574272]=2.40379,[129574347]=2.05991,[129574348]=3.36996,[129577803]=-6.49228,[129578880]=1.52545,[129578884]=-2.68738,[129578885]=1.70234,[129578931]=-16.1986,[129578932]=1.01001,[129578955]=-9.90458,[129578956]=0.277973,[129582336]=-0.817148,[129582341]=-0.0627473,[129582387]=-27.3813,[129582411]=-5.60594,[129582412]=-4.48416,[129583488]=-12.9914,[129583512]=0.137644,[129583539]=-26.9214,[129583563]=-22.0148,[129601920]=4.38519,[129605376]=1.3751,[129605448]=5.37226,[129606528]=2.72235,[129606576]=-12.186,[129606600]=3.62049,[129611211]=-0.22672,[129614208]=29.3891,[129614592]=24.7259,[129614667]=5.26462,[129615360]=13.7049,[129615362]=8.97024,[129615365]=5.78568,[129615411]=11.5097,[129615744]=20.0984,[129615748]=1.91446,[129618432]=18.4435,[129618816]=39.6986,[129618818]=-6.62275,[129618820]=0.371186,[129618840]=5.22809,[129618891]=11.1585,[129619200]=18.7958,[129619203]=1.47973,[129619224]=0.781271,[129619275]=0.259872,[129619586]=6.99457,[129619968]=29.7782,[129619969]=16.0234,[129619973]=11.1494,[129620352]=28.8036,[129620353]=7.53176,[129620354]=4.80815,[129620355]=3.41662,[129620356]=3.62107,[129620357]=0.255271,[129620376]=5.12934,[129628875]=3.94926,[129629184]=11.9772,[129632256]=1.57694,[129632307]=4.38328,[129632640]=6.55015,[129632715]=-12.6391,[129633024]=-5.38982,[129633048]=0.39217,[129633075]=-0.36317,[129633435]=-3.5767,[129633436]=-4.6754,[129633792]=17.7527,[129633795]=-0.611098,[129633816]=-4.27515,[129633843]=8.07343,[129633867]=-7.41015,[129634176]=0.507709,[129634178]=-28.5996,[129634179]=-10.1219,[129634180]=1.4066,[129634200]=0.00224221,[129634227]=-2.1667,[129634251]=0.815449,[129637248]=-4.36323,[129637251]=-5.71031,[129637632]=-14.7567,[129637683]=-28.2379,[129638016]=-1.95141,[129638400]=8.74211,[129638403]=-1.16832,[129638424]=0.822791,[129638451]=-10.5912,[129638476]=0.613442,[129638784]=-33.7554,[129638785]=1.44081,[129638832]=-11.2537,[129638835]=-21.7165,[129638859]=2.23766,[129656832]=5.91518,[129659976]=2.06746,[129660672]=0.782783,[129660744]=0.58263,[129661440]=5.279,[129661824]=1.45879,[129661872]=2.90288,[129665328]=-14.0023,[129666048]=4.37253,[129724800]=34.2462,[129725184]=5.7463,[129725568]=10.9183,[129725573]=8.42781,[129725952]=11.0047,[129725955]=3.07579,[129725956]=0.911407,[129726027]=0.717597,[129726336]=15.3749,[129726339]=2.8708,[129726341]=2.65753,[129729024]=9.60857,[129729408]=48.7319,[129729409]=-0.589753,[129729411]=-3.932,[129729483]=0.834187,[129729792]=39.8537,[129729796]=-1.72887,[129729797]=3.067,[129729816]=4.68787,[129730176]=7.35748,[129730181]=2.39694,[129730560]=29.2722,[129730561]=7.60699,[129730563]=3.42016,[129730564]=6.9578,[129730565]=9.82784,[129730635]=0.427377,[129730944]=11.3141,[129730945]=-0.378937,[129730946]=3.74668,[129731018]=2.2649,[129731019]=1.72906,[129738240]=1.477,[129738624]=26.5905,[129738648]=3.99227,[129739008]=1.33428,[129739059]=8.99421,[129739392]=-7.46426,[129739397]=-11.8748,[129739776]=29.1907,[129739779]=-5.84215,[129739780]=-22.5216,[129740160]=-2.26897,[129740163]=2.59702,[129740165]=1.95299,[129740184]=-19.6038,[129740234]=3.36289,[129742899]=2.32324,[129743232]=-9.98131,[129743256]=-18.1129,[129743261]=-1.55788,[129743307]=1.65158,[129743616]=-10.9221,[129743617]=-13.3125,[129743618]=-13.8702,[129743640]=-3.57862,[129743667]=-4.91605,[129743691]=-11.9821,[129744000]=6.73251,[129744005]=2.68291,[129744024]=1.56855,[129744384]=-7.77816,[129744385]=-20.4684,[129744386]=3.64544,[129744388]=1.81522,[129744408]=8.89026,[129744435]=1.44657,[129744459]=-9.44015,[129744768]=6.29732,[129744770]=-0.147707,[129744771]=1.58287,[129744772]=4.9577,[129744773]=3.33343,[129744792]=1.34993,[129744795]=-6.82566,[129744816]=-6.78422,[129744819]=3.32084,[129744842]=1.33027,[129744843]=2.89749,[129747840]=-23.1888,[129748224]=0.981694,[129748225]=2.20624,[129748227]=2.85752,[129748275]=-0.636584,[129748608]=-8.77191,[129748683]=0.344454,[129748992]=-4.04728,[129748994]=-11.5939,[129748997]=-13.6129,[129749376]=-28.266,[129749378]=0.0483259,[129749400]=-14.1193,[129749424]=-4.73972,[129749427]=-1.67624,[129767808]=8.00057,[129770880]=1.81644,[129771264]=-0.685801,[129772032]=17.7152,[129772033]=3.75109,[129772416]=7.82274,[129772418]=2.19283,[129772444]=2.66657,[129781632]=7.51735,[129785088]=33.3826,[129786240]=4.78195,[129786315]=2.2766,[129793920]=3.17904,[129794304]=1.45999,[129795456]=1.66838,[129798528]=-0.420637,[129798913]=-12.5521,[129798936]=1.89403,[129799680]=2.59119,[129800064]=9.5087,[129800065]=-2.28541,[129800067]=2.43681,[129800068]=3.10512,[129800138]=0.899724,[129803520]=0.789633,[129803595]=-1.02913,[129804672]=3.8306,[129804673]=1.30734,[129804723]=-0.68912,[129832320]=2.41632,[129832325]=2.80782,[129835416]=5.60698,[129835776]=3.11061,[129835800]=3.94379,[129835851]=8.01912,[129836544]=7.92826,[129836595]=2.07394,[129836928]=8.8752,[129836930]=2.66896,[129836932]=2.45882,[129836933]=1.93785,[129836952]=2.18673,[129836955]=0.44038,[129837002]=-7.20393,[129837003]=11.3783,[129840000]=8.59735,[129840024]=16.5079,[129840051]=14.2556,[129840384]=14.0018,[129840408]=6.99221,[129840413]=0.16832,[129840435]=31.0739,[129840459]=21.2572,[129840460]=5.66031,[129841152]=8.89466,[129841154]=1.86268,[129841157]=4.36376,[129841176]=6.30154,[129841180]=5.69092,[129841203]=5.67218,[129841536]=41.7828,[129841537]=1.39451,[129841538]=6.54865,[129841560]=3.24938,[129841562]=8.38945,[129841565]=-0.622273,[129841587]=4.27439,[129841610]=4.99607,[129841611]=13.1085,[129849267]=1.74728,[129849984]=2.27659,[129850373]=-18.2416,[129850397]=11.7846,[129850752]=-7.57035,[129850800]=0.31821,[129850802]=-27.3086,[129850827]=2.99071,[129850828]=2.49177,[129853824]=-7.24617,[129853848]=-16.3713,[129853899]=2.90687,[129854208]=-25.2055,[129854209]=-12.9202,[129854232]=2.02338,[129854259]=1.11646,[129854282]=-20.0157,[129854283]=-4.22905,[129854284]=-13.5819,[129854592]=2.49788,[129854595]=1.22221,[129854618]=-16.1027,[129854976]=-9.74812,[129854977]=-9.44623,[129854979]=-12.2614,[129854980]=-4.69889,[129854981]=-14.3775,[129855000]=6.28128,[129855027]=-2.0605,[129855029]=-8.95034,[129855051]=3.36149,[129855052]=4.26939,[129855360]=3.26544,[129855361]=-1.78537,[129855362]=-2.37838,[129855384]=-9.38478,[129855385]=1.23175,[129855388]=-7.89796,[129855409]=2.82012,[129855411]=8.71057,[129855412]=2.222,[129855413]=20.0723,[129855435]=-2.50074,[129858483]=-1.68775,[129858816]=-17.9311,[129858840]=1.13981,[129858865]=-0.0517728,[129858866]=-8.85425,[129858891]=0.423354,[129859200]=0.825685,[129859203]=-6.18751,[129859224]=-23.3737,[129859584]=-4.5039,[129859589]=-0.940892,[129859608]=1.25731,[129859635]=-14.9542,[129859659]=0.615753,[129859968]=-18.1234,[129859973]=-0.570738,[129859992]=6.02797,[129859995]=0.725689,[129860019]=-14.5671,[129860043]=-0.580294,[129860044]=-1.45168,[129881472]=-4.2792,[129881520]=5.69154,[129881856]=-10.868,[129881904]=-6.33386,[129881928]=3.94223,[129882624]=1.01386,[129882629]=3.99508,[129882648]=3.13902,[129882672]=3.56422,[129883008]=8.72099,[129883012]=1.28338,[129883057]=5.4349,[129886128]=-6.89166,[129887620]=1.32484,[129892224]=19.2351,[129892299]=-12.9577,[129892300]=13.2041,[129895320]=-12.029,[129895680]=17.1254,[129895704]=9.53272,[129895731]=12.1531,[129895755]=4.74085,[129896832]=26.5709,[129896833]=9.54438,[129896856]=37.2791,[129896859]=4.71556,[129896861]=8.74262,[129896882]=-2.44864,[129896883]=9.14516,[129896906]=16.3882,[129896907]=2.15663,[129909504]=-0.373908,[129909528]=2.59687,[129909555]=0.178594,[129909556]=-6.88028,[129909579]=2.09892,[129910656]=-3.28458,[129910659]=0.492236,[129910661]=3.27399,[129910680]=0.838298,[129910683]=1.91198,[129910706]=-20.4301,[129910707]=-2.55076,[129910708]=2.93685,[129910731]=-13.7612,[129910732]=2.22639,[129914112]=-4.02839,[129914187]=-17.0482,[129915264]=-5.45098,[129915288]=-2.29542,[129915315]=-17.926,[129915317]=-10.8591,[129915338]=-25.443,[129915339]=-29.6255,[129915340]=-12.8797,[129933768]=3.01984,[129937176]=2.74297,[129937224]=4.40508,[129938304]=12.5312,[129938329]=4.18107,[129938353]=2.50163,[129942937]=-0.267526,[129947136]=17.1603,[129947138]=9.30046,[129947140]=3.12442,[129947520]=17.2472,[129947525]=8.42026,[129950592]=-1.36344,[129950616]=7.01127,[129950643]=3.92414,[129950667]=20.3569,[129950976]=27.4183,[129950978]=20.8143,[129950979]=-3.94764,[129951360]=9.21864,[129951362]=5.59101,[129951744]=31.2268,[129951746]=7.07126,[129951749]=7.55407,[129951768]=4.24135,[129951819]=1.29934,[129952128]=36.6304,[129952131]=8.97046,[129952203]=1.79625,[129952204]=2.42151,[129960576]=3.03291,[129960581]=-20.578,[129960650]=3.34368,[129960652]=-26.6863,[129960960]=1.8356,[129961346]=-22.3714,[129964083]=1.25243,[129964416]=-4.38085,[129964491]=-1.94923,[129964824]=3.70037,[129965184]=-0.773287,[129965568]=15.7645,[129965616]=0.0887184,[129965619]=3.72127,[129965620]=3.54761,[129965642]=8.96646,[129965643]=1.69967,[129965644]=0.267867,[129965952]=5.98051,[129965954]=1.30483,[129965955]=2.98029,[129965957]=2.78071,[129966003]=2.96593,[129966026]=-0.0305675,[129969024]=-4.32875,[129969075]=-6.94782,[129969459]=-14.3207,[129970176]=-5.59057,[129970180]=1.27137,[129970251]=-13.905,[129970560]=-17.897,[129970564]=-6.91134,[129970609]=-15.1721,[129970610]=-10.699,[129970611]=-14.7076,[129970613]=-7.63125,[129988681]=4.55476,[129991728]=2.70105,[129992448]=5.12558,[129992837]=-0.986694,[129993216]=7.89445,[129993291]=7.19724,[129993600]=11.4859,[129997824]=1.27103,[129997851]=2.00202,[129997896]=0.96047,[130056960]=28.757,[130056961]=11.1066,[130060800]=2.11691,[130061184]=8.48277,[130061188]=11.0951,[130061568]=13.9213,[130061573]=14.4735,[130061952]=3.95305,[130062336]=5.31163,[130070400]=2.46033,[130071552]=0.729438,[130071936]=0.776247,[130075013]=-0.577225,[130075392]=6.60357,[130075443]=-0.728717,[130075776]=2.27433,[130076160]=-11.8493,[130076184]=1.47121,[130076544]=-0.233301,[130076545]=4.82064,[130076549]=2.18291,[130076568]=1.15686,[130076595]=-1.832,[130081152]=-0.950644,[130081203]=0.0806117,[130099584]=2.22028,[130103448]=3.52204,[130103808]=0.626191,[130103832]=7.09907,[130104192]=-9.03774,[130104196]=-13.989,[130108416]=3.32793,[130125696]=1.93139,[130126080]=9.99512,[130127233]=-4.06274,[130127280]=1.09844,[130130688]=6.89486,[130131840]=-8.14831,[130131843]=2.40425,[130131844]=-7.83619,[130131915]=0.274242,[130135296]=-7.48277,[130136448]=-8.21595,[130154952]=-6.12857,[130159488]=1.22042,[130166784]=3.16607,[130168704]=1.71636,[130171392]=2.76548,[130171776]=7.72859,[130171777]=0.623922,[130172160]=17.9442,[130172544]=2.95745,[130172928]=6.22545,[130172933]=3.61563,[130180992]=3.0166,[130182218]=-4.13269,[130182219]=1.77474,[130182603]=1.39821,[130185600]=6.97083,[130185624]=-17.8296,[130185651]=2.57913,[130186008]=2.2768,[130186368]=-25.6337,[130186419]=0.390064,[130186443]=-13.3782,[130186752]=-2.06946,[130186755]=2.14437,[130187136]=-17.4675,[130187160]=2.03295,[130187184]=-10.6661,[130187187]=-5.20373,[130187211]=-4.74581,[130190621]=-9.81496,[130190643]=-18.5925,[130191360]=-13.2458,[130191361]=-8.40812,[130191411]=-10.0078,[130191435]=-4.70397,[130191744]=-4.80358,[130191745]=-8.07269,[130191796]=-11.9123,[130212864]=-0.437302,[130213248]=0.73253,[130213297]=3.45111,[130213632]=1.04128,[130213660]=2.89988,[130214400]=1.91477,[130214402]=2.00097,[130214784]=2.43945,[130214808]=-9.05848,[130214834]=-18.3758,[130214860]=1.52514,[130219392]=4.32954,[130219394]=-13.5804,[130224000]=-0.892572,[130224002]=12.0846,[130224005]=3.29436,[130227072]=-3.81682,[130227456]=3.0996,[130227457]=-5.44162,[130228608]=11.218,[130228610]=0.111133,[130228611]=4.95364,[130237824]=1.83695,[130242432]=0.839344,[130242434]=-0.591814,[130242436]=2.77841,[130245888]=-1.01587,[130247040]=-2.95916,[130247044]=-0.203815,[130265472]=12.1362,[130265477]=5.0045,[130265496]=6.49603,[130268928]=5.67463,[130270080]=4.95342,[130270081]=3.17282,[130270082]=2.72512,[130270084]=-11.3977,[130270152]=4.86531,[130270155]=1.27086,[130278912]=5.20019,[130278913]=1.6832,[130278915]=3.23763,[130281989]=14.3636,[130282368]=7.86712,[130283520]=3.60788,[130283904]=4.56278,[130297035]=-11.9517,[130297803]=-6.2137,[130301568]=-1.50648,[130301952]=0.0831489,[130302338]=-0.237388,[130389120]=1.19953,[130389123]=4.00488,[130392579]=3.68106,[130392960]=7.10512,[130392963]=6.80689,[130392964]=4.56901,[130392965]=6.80406,[130393728]=12.8378,[130394112]=6.6762,[130394496]=5.70538,[130402176]=1.91699,[130402944]=-15.6206,[130402948]=1.49258,[130403712]=2.51812,[130403715]=1.93543,[130403717]=3.28483,[130406784]=-19.6421,[130406785]=-10.1409,[130406859]=-5.60847,[130407168]=-16.1575,[130407192]=1.57659,[130407552]=5.21926,[130407936]=-19.8479,[130407938]=-5.42452,[130407960]=1.74431,[130408011]=1.33679,[130408320]=4.88748,[130408325]=1.36271,[130408369]=-2.10586,[130408395]=-2.72185,[130411851]=-1.32333,[130412952]=-2.9691,[130412979]=-1.12286,[130434432]=6.3768,[130434433]=-3.69962,[130434456]=1.25484,[130434816]=-1.46175,[130435202]=2.2753,[130435636]=1.67013,[130435968]=-0.248173,[130436016]=-4.64104,[130436040]=-3.26995,[130445184]=1.58094,[130462464]=-8.80145,[130462515]=3.03312,[130463616]=-2.28428,[130463617]=1.03343,[130468228]=0.76236,[130468275]=-1.05553,[130491264]=-1.88027,[130495872]=0.752003,[130500096]=1.49088,[130500483]=1.46298,[130503168]=3.6044,[130503552]=9.72672,[130504321]=0.135058,[130504704]=3.7693,[130505090]=8.6561,[130512384]=2.28867,[130512768]=17.7274,[130513920]=-13.887,[130517400]=-13.9459,[130517760]=-7.98309,[130518144]=1.74621,[130518528]=-3.65964,[130518531]=1.38253,[130518552]=1.04614,[130518603]=-4.14801,[130518987]=0.281168,[130521984]=-5.66093,[130522368]=-4.02181,[130522776]=-8.11066,[130523136]=-6.08987,[130523137]=1.34166,[130523141]=-0.615629,[130523160]=-4.97376,[130523520]=-1.97305,[130523521]=1.01514,[130523524]=0.546465,[130523571]=-0.533663,[130541184]=-3.27394,[130541188]=-31.7616,[130541208]=-4.27702,[130545024]=2.72481,[130545432]=2.08599,[130546176]=-2.61072,[130546560]=2.52499,[130546609]=2.53266,[130549632]=-5.26106,[130551216]=1.00194,[130555776]=16.4269,[130555778]=3.17827,[130559232]=7.65782,[130560384]=3.66507,[130560385]=-0.283591,[130568448]=13.6999,[130573056]=6.66825,[130574208]=6.78669,[130574259]=-6.00324,[130577664]=-2.85023,[130578432]=-2.21638,[130578816]=-4.55061,[130601856]=0.520681,[130601904]=3.26369,[130606464]=-0.321219,[130611101]=-18.3859,[130614144]=2.26655,[130627968]=-1.96006,[130628019]=-2.80482,[130629120]=-0.909289,[130629125]=1.68533,[130629144]=1.45223,[130629171]=-0.83978,[130629195]=0.376603,[130629504]=3.7199,[130629555]=-10.6784,[130632576]=-7.64879,[130633728]=-8.56978,[130634112]=-11.5542,[130634163]=-1.33389,[130652544]=3.50171,[130657152]=2.23833,[130661376]=0.558552,[130661379]=0.290416,[130724741]=8.56478,[130724760]=3.71734,[130724787]=10.2914,[130725888]=-0.248272,[130738565]=-0.462091,[130738944]=3.09071,[130738947]=4.02356,[130739712]=0.40461,[130744325]=-6.15864,[130795392]=-2.37201,[130795394]=1.68471,[130849920]=-10.6018,[130849971]=1.64134,[130850308]=-8.08078,[130850355]=-1.19825,[130853760]=-36.7203,[130891008]=-7.12924,[130892160]=2.62879,[130892163]=3.16254,[130905984]=0.24137,[130905985]=2.12667,[130906059]=1.62226,[130942464]=0.992614,[130960512]=1.8345,[130960897]=-1.54585,[130960900]=-6.16479,[130965504]=0.0409609,[131056512]=12.6365,[131070336]=-13.6554,[131070337]=-7.73051,[131070720]=-7.37862,[131071872]=-13.5509,[131071896]=1.03115,[131076504]=-3.80346,[131098368]=4.02617,[131104200]=-0.391867,[131127219]=-7.8682,[131127244]=-10.3221,[131131776]=-4.95591,[131131851]=-2.95246,[131154816]=-4.55392,[131163648]=0.616546,[131180928]=-5.91399,[131182130]=-14.0198,[131185536]=-3.07997,[131185920]=-1.71044,[131186688]=-2.23806,[131186739]=-1.72433,[131219328]=10.3551,[131219403]=4.10177,[131222784]=5.90251,[131236608]=3.95055,[131236683]=5.13614,[131237763]=0.776141,[131237764]=0.54188,[131265408]=0.968628,[131265412]=1.28191,[131265480]=0.730532,[131297739]=-0.671399,[131324928]=-0.0923571,[131383872]=8.36666,[131383875]=2.49554,[131384256]=-1.17599,[131384280]=15.084,[131384331]=5.40728,[131384452]=15.2654,[131384832]=21.8425,[131385024]=4.56512,[131385076]=2.94077,[131385408]=1.50902,[131385411]=1.98127,[131385458]=4.94014,[131388480]=9.15995,[131388555]=2.12217,[131388864]=7.69956,[131388939]=0.924539,[131389632]=18.8523,[131389706]=10.8492,[131390016]=13.198,[131390018]=8.42793,[131397555]=-0.299384,[131397888]=5.53795,[131398080]=8.29723,[131398707]=-18.2181,[131398848]=8.73111,[131398923]=1.26555,[131399040]=0.503148,[131399232]=3.11025,[131399234]=-204.82,[131399256]=-18.9114,[131402112]=2.18819,[131402304]=3.20567,[131403264]=3.7595,[131403315]=1.70194,[131403456]=5.51656,[131403648]=-3.3308,[131403653]=-20.1448,[131403699]=4.46517,[131403844]=6.06241,[131403864]=4.26948,[131403915]=5.39314,[131426328]=-26.6458,[131426354]=3.39487,[131426688]=5.40647,[131426928]=5.75037,[131430216]=3.30758,[131430336]=9.21579,[131431176]=2.36569,[131431344]=2.94907,[131439552]=5.53725,[131440704]=4.44173,[131445312]=8.3247,[131452804]=4.39353,[131453184]=6.86373,[131453376]=6.39781,[131453952]=3.23971,[131454336]=-2.95162,[131454340]=0.800717,[131454528]=2.38358,[131457408]=1.47048,[131457792]=-12.3323,[131457795]=-11.9954,[131457988]=1.94436,[131458944]=2.43402,[131458968]=3.21963,[131459136]=-3.91324,[131481984]=6.38428,[131481987]=2.03237,[131481988]=3.22756,[131482176]=6.20554,[131494080]=2.72377,[131494464]=20.6534,[131494539]=1.55378,[131494707]=4.90729,[131494848]=5.62121,[131494850]=18.6586,[131494853]=-0.55986,[131494923]=14.2716,[131495427]=2.03271,[131495616]=4.45476,[131495667]=3.03241,[131495668]=2.32346,[131495859]=3.10947,[131495883]=2.99693,[131496000]=5.86618,[131496024]=2.74032,[131496048]=2.33106,[131496051]=14.633,[131496075]=2.30945,[131499072]=13.3191,[131499123]=7.78418,[131499147]=1.26229,[131499456]=0.643971,[131499460]=1.07453,[131499507]=29.2298,[131500224]=4.45712,[131500608]=11.987,[131500613]=5.77074,[131500632]=8.77001,[131500659]=8.01154,[131500683]=7.459,[131500684]=5.79708,[131508480]=12.398,[131508504]=9.04447,[131508531]=2.07918,[131508533]=-1.06955,[131508554]=6.53658,[131508672]=5.31769,[131509248]=-22.2477,[131509250]=-0.710359,[131509299]=1.75199,[131509323]=0.967019,[131509440]=-9.46418,[131509491]=-155.639,[131509515]=-4.36464,[131509632]=-15.9343,[131509656]=11.0305,[131509660]=1.95726,[131509661]=4.1792,[131509680]=-20.1089,[131509683]=11.1459,[131509707]=5.64402,[131509824]=5.1976,[131509828]=-89.9385,[131509848]=2.53779,[131509874]=16.5428,[131509877]=0.383958,[131509899]=-9.4662,[131509922]=5.50884,[131512704]=3.23466,[131512755]=2.2277,[131512947]=2.45715,[131513088]=5.41866,[131513112]=8.46151,[131513137]=-23.2886,[131513139]=2.18211,[131513163]=6.33217,[131513280]=4.70156,[131513304]=5.53381,[131514240]=3.94275,[131514264]=2.40725,[131514290]=-26.5313,[131514291]=-7.77351,[131514315]=1.48722,[131514336]=1.73327,[131514432]=2.78255,[131536152]=3.86114,[131537136]=2.95466,[131537304]=3.92642,[131537472]=-7.74326,[131541744]=-12.8177,[131541916]=3.93914,[131549952]=6.11509,[131550027]=5.94035,[131550144]=13.4718,[131550168]=5.22178,[131550219]=-11.0947,[131551104]=8.18773,[131551107]=10.5215,[131551152]=2.15725,[131551155]=1.82081,[131551179]=2.28396,[131551296]=10.6304,[131551299]=0.124918,[131551320]=9.26383,[131551347]=4.48509,[131551370]=14.7548,[131551371]=4.17443,[131551372]=7.74933,[131554776]=22.0211,[131554803]=6.11303,[131555904]=7.88789,[131555955]=6.41606,[131555980]=1.74393,[131563776]=10.1363,[131563778]=3.49719,[131563780]=1.66281,[131563800]=1.6293,[131563827]=-10.3019,[131563851]=-24.4203,[131563896]=2.29427,[131563947]=2.8747,[131563968]=0.501611,[131564019]=3.75077,[131564928]=15.1739,[131564931]=0.974564,[131564933]=-1.76726,[131564952]=3.33426,[131564955]=1.71204,[131564956]=3.92667,[131564976]=2.28247,[131564979]=-2.94559,[131565002]=-47.7031,[131565003]=-5.96989,[131565075]=4.34235,[131565099]=6.06174,[131565120]=3.60121,[131565144]=5.41019,[131565146]=15.948,[131565171]=0.949651,[131565195]=5.75052,[131568003]=2.06226,[131568384]=-4.6257,[131568387]=-0.0995125,[131568408]=6.90995,[131568435]=5.60838,[131568458]=-13.4439,[131568459]=-18.8813,[131568480]=3.74861,[131568576]=5.02018,[131568627]=4.57817,[131568651]=3.09843,[131568672]=-15.4801,[131569536]=5.60617,[131569560]=2.26966,[131569561]=1.30075,[131569587]=-5.28732,[131569610]=8.05846,[131569611]=3.20539,[131569683]=2.61088,[131569728]=5.48149,[131569752]=1.05925,[131569779]=1.43967,[131569803]=0.682424,[131592581]=3.30328,[131592768]=3.10548,[131592771]=2.46321,[131592816]=7.86213,[131592840]=4.6343,[131597376]=2.96379,[131597400]=3.86005,[131605056]=15.965,[131605440]=7.76091,[131605515]=0.691621,[131606208]=43.5805,[131606211]=4.87565,[131606212]=-1.16572,[131606259]=18.7083,[131606400]=5.54499,[131606592]=11.3406,[131609280]=13.0572,[131609664]=33.0635,[131609688]=17.2369,[131609715]=9.70796,[131610048]=1.12337,[131610072]=1.22584,[131610816]=9.92936,[131611200]=34.8047,[131611253]=6.69228,[131618304]=1.97614,[131618688]=-11.5885,[131618712]=3.34092,[131618715]=-0.682458,[131618716]=0.0343136,[131618736]=1.7549,[131618763]=0.860703,[131619072]=9.7487,[131619096]=0.905035,[131619120]=1.49256,[131619123]=5.2605,[131619147]=1.99211,[131619264]=-37.2103,[131619648]=2.23453,[131619840]=9.79546,[131619842]=11.1398,[131619845]=3.25216,[131619891]=1.23629,[131620032]=-17.6991,[131620036]=1.7059,[131620224]=0.561211,[131620226]=3.88812,[131620227]=2.78542,[131620229]=0.947848,[131620252]=4.88723,[131620253]=0.676499,[131620274]=-28.056,[131620275]=4.78274,[131620277]=-20.4641,[131620299]=-11.4169,[131620320]=5.05356,[131620371]=3.93715,[131620416]=-27.6597,[131620440]=-75.9618,[131620467]=0.248348,[131620490]=3.42355,[131620512]=4.60046,[131622912]=-3.38744,[131623296]=7.40368,[131623320]=2.68113,[131623347]=9.94992,[131623680]=10.027,[131623682]=-30.8876,[131623704]=9.14459,[131623731]=6.52569,[131623733]=-8.35989,[131623755]=4.65542,[131623872]=2.14073,[131623896]=2.51999,[131623968]=1.50298,[131624448]=11.6025,[131624472]=4.073,[131624544]=3.23576,[131624832]=-24.9413,[131624833]=1.72632,[131624835]=1.446,[131624837]=2.87135,[131624883]=-10.3651,[131624928]=2.90848,[131624952]=2.215,[131625024]=7.86268,[131625048]=6.08173,[131625099]=2.33122,[131625120]=3.04196,[131646336]=5.18736,[131646720]=5.01869,[131647488]=6.35445,[131647491]=4.10927,[131647872]=5.10308,[131647896]=1.89301,[131648064]=-7.38614,[131648113]=2.37968,[131650944]=7.09522,[131651352]=5.17876,[131652096]=6.64426,[131652480]=5.05032,[131652528]=3.88585,[131652672]=2.27012,[131652720]=3.40434,[131715648]=4.31619,[131715650]=1.88632,[131715653]=3.13205,[131716032]=49.7663,[131716611]=11.7935,[131716800]=14.7695,[131716803]=0.262041,[131716804]=3.44081,[131716992]=10.6551,[131717184]=15.5071,[131719872]=3.74169,[131720256]=21.1268,[131720280]=1.69168,[131720307]=1.09287,[131720640]=23.4558,[131720691]=9.39923,[131721408]=42.4905,[131721411]=0.298104,[131721483]=0.771388,[131721792]=36.9281,[131721795]=6.61284,[131729280]=-5.39709,[131729664]=-5.26777,[131729666]=-28.2548,[131729739]=-0.499807,[131729907]=1.66701,[131730048]=-35.6126,[131730240]=0.6662,[131730243]=0.891123,[131730264]=1.66526,[131730432]=-7.87398,[131730624]=20.8255,[131730816]=-3.43252,[131730840]=0.321324,[131731008]=17.6834,[131733888]=2.88351,[131734080]=4.34937,[131734272]=9.09165,[131734296]=2.25752,[131734301]=1.24486,[131734347]=3.70234,[131734538]=3.81289,[131735424]=-5.95656,[131735448]=-14.1306,[131735499]=1.47729,[131735616]=5.44882,[131756568]=0.974021,[131756592]=0.730388,[131756736]=2.69899,[131756928]=-7.81401,[131757315]=1.28879,[131757317]=-10.2587,[131757504]=11.9589,[131758469]=5.79531,[131758512]=2.1753,[131758656]=4.38537,[131758660]=-5.90828,[131758704]=3.72341,[131761921]=0.696128,[131761992]=3.52587,[131762304]=3.02543,[131763264]=15.3831,[131763341]=7.52814,[131771328]=4.88015,[131771333]=13.9923,[131772363]=2.98142,[131772480]=7.56889,[131772483]=4.19079,[131772555]=5.2554,[131775936]=37.5614,[131785152]=1.89189,[131786304]=2.93741,[131786306]=-26.2272,[131789568]=6.13808,[131789592]=3.19,[131789784]=3.72212,[131790720]=-3.60802,[131790724]=2.00675,[131813760]=0.422008,[131813764]=-28.9469,[131813952]=-3.23249,[131817216]=2.70544,[131818560]=11.8845,[131818632]=5.80331,[131826240]=4.57866,[131826291]=3.06723,[131826624]=34.844,[131826675]=21.1242,[131826699]=2.30092,[131826700]=7.11257,[131827008]=3.83012,[131827392]=0.222728,[131827395]=1.61636,[131827443]=3.1339,[131827584]=3.27726,[131827658]=1.14004,[131827659]=3.38893,[131827776]=2.40211,[131827780]=1.83567,[131827805]=2.51301,[131827824]=2.51024,[131827827]=10.0928,[131827828]=5.63405,[131827851]=18.6436,[131830872]=1.28575,[131830923]=5.11078,[131831232]=6.60592,[131831256]=3.68208,[131831283]=3.61136,[131832000]=0.520462,[131832409]=3.39364,[131832435]=2.44787,[131832458]=7.9848,[131839874]=-14.1329,[131839923]=-2.19175,[131839947]=1.8572,[131840093]=0.93736,[131840139]=1.1954,[131840256]=7.17006,[131840258]=-26.6986,[131840259]=5.52653,[131840261]=4.29614,[131840285]=-19.4336,[131840304]=2.14201,[131840307]=3.17303,[131840331]=-20.3197,[131840448]=10.4075,[131840472]=8.88562,[131840544]=3.81209,[131840640]=2.10706,[131841024]=2.2248,[131841075]=1.41256,[131841099]=-11.8692,[131841100]=-0.754484,[131841216]=-35.867,[131841267]=-204.758,[131841408]=10.1414,[131841459]=-0.685624,[131841460]=2.27341,[131841482]=7.06648,[131841600]=-26.3921,[131841624]=-0.39287,[131841628]=-19.1617,[131841648]=3.72857,[131841651]=-17.1649,[131841674]=-19.076,[131841675]=10.1392,[131844288]=3.08924,[131844480]=2.82637,[131844531]=1.59169,[131844555]=-0.338873,[131844556]=-0.415096,[131844672]=1.35679,[131844696]=3.34173,[131844723]=1.69873,[131844747]=3.14772,[131844864]=5.6854,[131844865]=3.14014,[131844888]=6.92656,[131844915]=6.84843,[131844939]=6.58272,[131845131]=0.725315,[131845632]=7.10803,[131845637]=3.03442,[131845656]=5.16846,[131845683]=4.00036,[131845872]=3.14056,[131846016]=6.38762,[131846020]=2.05371,[131846040]=4.97639,[131846064]=-21.2955,[131846066]=8.55264,[131846067]=6.61742,[131846091]=2.87363,[131846208]=4.19389,[131846328]=4.73421,[131867904]=-2.07691,[131867976]=-0.626851,[131868148]=3.51757,[131869272]=9.50326,[131869276]=4.77907,[131872200]=2.82048,[131873664]=2.7532,[131873736]=1.93916,[131873856]=25.7267,[131873928]=7.00042,[131881920]=3.11043,[131881944]=12.8735,[131881971]=26.1454,[131883072]=9.85138,[131883096]=15.7681,[131883123]=8.35802,[131883146]=25.8757,[131883147]=26.013,[131886528]=15.9223,[131886532]=1.41518,[131886552]=24.0062,[131886579]=2.32148,[131886603]=0.807308,[131887680]=15.4511,[131887684]=13.5743,[131887731]=15.994,[131887732]=2.4948,[131887755]=10.3942,[131895552]=3.72209,[131895576]=-0.115072,[131895603]=-1.48972,[131895604]=-5.4098,[131895605]=-6.32319,[131895627]=7.81447,[131895628]=5.73475,[131895795]=4.72892,[131896320]=2.88713,[131896704]=5.74131,[131896707]=-4.4132,[131896708]=1.03232,[131896709]=-10.1074,[131896728]=0.804191,[131896730]=3.41924,[131896754]=-18.2675,[131896755]=2.87009,[131896779]=-7.80569,[131896780]=0.0420752,[131896800]=2.46351,[131896803]=0.943472,[131896851]=2.99041,[131896875]=5.33631,[131896896]=7.67317,[131896898]=-125.77,[131896920]=-20.3478,[131896944]=9.85312,[131896947]=-65.2658,[131896948]=3.96134,[131896970]=-26.9174,[131896971]=0.104161,[131896992]=3.68057,[131900160]=5.16471,[131900184]=0.567868,[131900211]=3.03792,[131900235]=10.0627,[131900280]=2.32404,[131900331]=5.50818,[131900352]=1.65326,[131900355]=0.967503,[131900403]=1.81759,[131900427]=2.20264,[131900448]=4.43914,[131900523]=-9.61532,[131901312]=1.26492,[131901313]=2.23107,[131901314]=0.700529,[131901316]=1.79786,[131901336]=6.75064,[131901337]=1.88091,[131901360]=0.546698,[131901363]=1.77717,[131901364]=1.4502,[131901365]=4.92621,[131901387]=11.7849,[131901388]=2.38448,[131901432]=2.71184,[131901483]=1.31779,[131901555]=-1.70867,[131901579]=1.77071,[131923200]=-1.92937,[131923224]=-3.26902,[131923440]=4.30214,[131924356]=-0.623296,[131924549]=9.16366,[131924592]=9.00637,[131927880]=2.25603,[131929008]=2.95685,[131936832]=11.2189,[131936907]=1.17887,[131937216]=0.924141,[131937984]=36.1898,[131938200]=7.19341,[131938368]=12.5205,[131941440]=14.7211,[131941824]=12.4825,[131942592]=33.4653,[131942976]=14.1917,[131942981]=12.1738,[131943000]=5.68205,[131943027]=9.42865,[131950464]=-17.4296,[131950488]=2.89941,[131950848]=10.354,[131950852]=3.74354,[131950872]=-3.88862,[131950899]=0.0243333,[131950901]=-1.79485,[131951040]=9.28194,[131951428]=2.91749,[131951452]=2.54037,[131951616]=18.6463,[131951618]=8.71728,[131951640]=7.42809,[131951691]=8.16942,[131951808]=-40.0607,[131951811]=1.29675,[131951812]=-20.4223,[131951856]=0.721207,[131951859]=2.96678,[131951928]=0.893982,[131952000]=6.24531,[131952002]=3.315,[131952004]=1.18051,[131952026]=4.94988,[131952051]=5.89803,[131952075]=-3.13162,[131952120]=0.102767,[131952192]=9.01417,[131952195]=-57.7543,[131952196]=-100.087,[131952288]=3.60517,[131955072]=12.2436,[131955096]=3.31911,[131955120]=2.56111,[131955168]=2.46078,[131955264]=5.1998,[131955288]=2.51336,[131955456]=3.53431,[131955480]=0.733036,[131955507]=2.37618,[131955531]=4.04102,[131955552]=-1.87866,[131955603]=3.39985,[131955648]=10.1972,[131956224]=5.85846,[131956225]=0.9699,[131956226]=-13.7131,[131956227]=3.27389,[131956228]=4.0977,[131956229]=-21.3156,[131956248]=0.780754,[131956275]=1.93027,[131956298]=-27.3217,[131956344]=3.83047,[131956608]=-7.49883,[131956610]=4.59685,[131956612]=0.783468,[131956613]=1.91948,[131956632]=2.53246,[131956636]=1.36312,[131956659]=4.2922,[131956683]=1.03129,[131956800]=13.4204,[131956824]=2.4067,[131956875]=0.932386,[131956896]=2.99542,[131978112]=2.22077,[131978496]=1.69543,[131979264]=9.10706,[131979312]=11.8833,[131979336]=8.06728,[131979482]=8.61437,[131979504]=6.64388,[131979840]=-10.1101,[131979841]=6.15506,[131979843]=4.23559,[131979888]=4.74027,[131982720]=3.71185,[131983296]=3.97535,[131984448]=2.9844,[131984453]=4.42959,[131984520]=2.89251,[132047040]=3.25456,[132047812]=7.47959,[132048651]=3.01456,[132053186]=6.92491,[132062208]=1.33229,[132066072]=3.13928,[132066240]=2.54295,[132066432]=1.7253,[132067013]=-6.70369,[132067416]=-5.11821,[132089496]=-3.77183,[132089525]=-2.88999,[132090240]=5.45673,[132090290]=-4.93215,[132094080]=2.25928,[132094680]=3.08717,[132095112]=4.01931,[132104256]=4.76641,[132107715]=1.15091,[132116736]=-13.959,[132116739]=5.25856,[132116741]=3.80083,[132117890]=4.97727,[132118080]=-16.3425,[132121344]=4.88883,[132122688]=2.20417,[132145536]=1.61137,[132145560]=4.20023,[132158016]=6.67019,[132159243]=4.07927,[132162240]=4.71976,[132163008]=6.52085,[132163393]=1.02723,[132164160]=4.48364,[132171648]=2.92546,[132171699]=-1.11165,[132172037]=1.18485,[132172419]=-23.9404,[132172800]=-16.7233,[132172824]=1.37294,[132172851]=2.42751,[132173184]=-1.77346,[132173189]=2.49517,[132173304]=2.42353,[132173376]=-114.946,[132176256]=4.00189,[132176472]=3.31638,[132176640]=-0.16803,[132176856]=3.04787,[132177408]=4.732,[132177600]=-7.17676,[132177792]=1.31559,[132177843]=1.26009,[132177986]=2.87821,[132199296]=22.6025,[132213533]=3.62236,[132214656]=22.8499,[132214848]=11.2302,[132218309]=9.04626,[132219456]=1.82139,[132227328]=-8.8073,[132227330]=1.54215,[132227377]=0.127335,[132227379]=-1.85526,[132227403]=-18.7511,[132227424]=1.75203,[132227520]=3.24752,[132227522]=-33.606,[132227595]=1.44055,[132228480]=10.8435,[132228482]=6.47148,[132228483]=1.51002,[132228484]=1.27013,[132228528]=-3.53004,[132228555]=1.93216,[132228576]=2.01166,[132228672]=-3.03047,[132231936]=14.1097,[132231937]=-0.378034,[132231987]=1.66098,[132233088]=-8.02289,[132233092]=1.98018,[132233139]=1.57875,[132256133]=2.53353,[132256200]=5.18109,[132268418]=6.36977,[132269760]=6.41726,[132269952]=2.38253,[132273600]=1.42011,[132274368]=9.09821,[132274752]=4.39527,[132281856]=1.14233,[132281907]=1.50615,[132282240]=-0.868257,[132282245]=0.0748633,[132283392]=1.76429,[132283397]=2.5595,[132283776]=3.07122,[132283852]=0.411167,[132283874]=3.16195,[132286848]=2.98339,[132286872]=3.75855,[132287232]=3.26073,[132288005]=1.89845,[132288192]=0.72884,[132311043]=7.07981,[132316032]=5.1195,[132379200]=10.6532,[132379972]=4.47534,[132380352]=1.53854,[132380355]=0.31317,[132384192]=5.6859,[132384576]=0.415846,[132384960]=3.83302,[132385344]=4.98295,[132392832]=-4.55455,[132393024]=6.16193,[132393025]=7.08646,[132393408]=8.73365,[132394613]=2.97176,[132420096]=0.541817,[132420291]=2.06538,[132420480]=-5.96205,[132420672]=3.71809,[132421080]=4.83503,[132422208]=2.06718,[132425880]=2.31815,[132449664]=5.0625,[132453312]=1.77339,[132454272]=2.62291,[132454276]=2.03327,[132476928]=1.66052,[132477314]=0.575697,[132477509]=1.57637,[132489792]=4.42232,[132489793]=5.13892,[132490560]=0.432241,[132490562]=0.588913,[132490945]=2.76804,[132491328]=7.26218,[132503040]=0.39587,[132503237]=1.57497,[132503667]=2.1847,[132503808]=0.248915,[132503859]=0.580996,[132503883]=-0.148688,[132504581]=1.0696,[132504651]=1.22053,[132504768]=1.82115,[132505152]=2.47141,[132505155]=0.980084,[132505176]=2.28191,[132505227]=2.88834,[132507648]=-1.54171,[132508032]=2.381,[132508491]=1.60617,[132508608]=6.27661,[132508800]=1.77068,[132509568]=2.80918,[132509592]=0.580535,[132545472]=4.35092,[132546624]=7.56278,[132546626]=5.30057,[132546629]=13.1729,[132550080]=20.8223,[132550083]=2.92763,[132559104]=7.66959,[132559106]=-7.23204,[132559108]=-0.925394,[132559179]=-0.136403,[132559200]=1.99312,[132559296]=8.73704,[132560256]=-0.857713,[132560257]=1.34814,[132560258]=3.70377,[132560259]=2.2425,[132560260]=1.05749,[132560261]=1.16611,[132560331]=-13.8671,[132560352]=3.89415,[132560448]=-7.4503,[132560449]=-51.0155,[132560451]=-43.7888,[132560452]=12.4514,[132560472]=1.74271,[132560544]=0.832527,[132563712]=2.56338,[132563763]=-27.7316,[132563904]=-5.21068,[132563908]=1.27507,[132564864]=11.7584,[132564868]=3.5349,[132565011]=2.13928,[132565056]=-2.21746,[132565080]=3.6408,[132565131]=1.39932,[132565152]=1.23554,[132565203]=1.62735,[132586752]=-2.50786,[132586944]=5.60946,[132586992]=3.30533,[132588096]=10.3157,[132588097]=0.0998358,[132592704]=3.76788,[132604992]=6.35378,[132605376]=4.62985,[132614451]=-0.164853,[132614787]=1.60733,[132615168]=-6.00815,[132615219]=0.726926,[132615265]=-26.772,[132615365]=-28.7086,[132615456]=0.668275,[132615578]=1.55555,[132615603]=0.0357871,[132615744]=0.493619,[132615843]=-15.5047,[132615916]=-11.807,[132618240]=-1.99777,[132618243]=-2.59786,[132619008]=0.357276,[132619104]=1.88094,[132619200]=3.84747,[132619776]=3.36276,[132619800]=2.54509,[132619851]=2.22249,[132620160]=2.35308,[132620427]=1.8388,[132642984]=3.23204,[132643012]=4.20618,[132780291]=5.21704,[132781440]=0.780724,[132781443]=2.41141,[132781444]=3.14561,[132784896]=-0.466624,[132822528]=2.65715,[132823104]=0.285057,[132823109]=3.32942,[132834816]=-1.43191,[132835584]=17.4738,[132836544]=0.396215,[132836545]=0.542476,[132836736]=0.561545,[132836737]=1.03911,[132840192]=1.06598,[132863616]=-31.4698,[132877056]=4.71007,[132878213]=1.64608,[132878400]=3.18532,[132878403]=0.137746,[132878452]=0.208453,[132881856]=24.9087,[132890904]=3.8884,[132892032]=12.0841,[132892056]=3.80838,[132892224]=-8.79177,[132895488]=2.17663,[132896640]=0.901472,[132950400]=2.9273,[132950789]=1.29819,[132951936]=0.902924,[133042752]=2.5798,[133158336]=4.89405,[133167456]=2.60672,[133168128]=0.969599,[133194816]=2.85367,[133195968]=5.46461,[133210176]=21.3217,[133210179]=7.90525,[133210251]=9.53799,[133213632]=15.2309,[133213636]=3.76417,[133222752]=2.53398,[133223808]=1.77215,[133223837]=-7.62318,[133224000]=9.51539,[133224075]=7.34157,[133227456]=1.67782,[133228416]=3.41885,[133228467]=4.32795,[133228608]=2.79442,[133250496]=7.26734,[133251456]=-10.8244,[133265088]=2.11885,[133277980]=-0.616751,[133279296]=1.38586,[133283712]=1.54268,[133374336]=17.7499,[133374340]=3.47614,[133374720]=12.3452,[133375488]=17.7397,[133375563]=2.84525,[133375872]=6.25484,[133375876]=3.02698,[133375877]=7.22025,[133375947]=2.28247,[133388160]=-133.422,[133388211]=-12.6815,[133388544]=-13.8787,[133388546]=3.21462,[133388548]=2.66554,[133388595]=-17.4099,[133388619]=1.65412,[133389312]=-4.14445,[133389696]=-69.9258,[133389698]=-25.818,[133389699]=-39.5292,[133389701]=-9.62863,[133389720]=-5.97281,[133389747]=-9.36764,[133415808]=2.39646,[133415856]=-197.306,[133416192]=2.56576,[133417344]=6.37433,[133417392]=2.53202,[133417394]=-8.46186,[133417396]=1.93673,[133431168]=8.93153,[133443840]=-2.40751,[133444608]=-4.56273,[133444992]=-32.9018,[133444994]=4.005,[133444995]=-0.17682,[133472688]=2.37945,[133484928]=0.475145,[133485002]=8.82868,[133485003]=10.4346,[133485312]=1.45018,[133485336]=0.288739,[133485363]=2.64082,[133485387]=0.378308,[133486080]=2.50382,[133486104]=6.92986,[133486131]=3.21022,[133486464]=15.1841,[133486469]=0.3584,[133486515]=0.485635,[133486516]=2.32863,[133486539]=3.31483,[133486540]=4.08619,[133498368]=-11.8726,[133498752]=-1.10214,[133498776]=-159.522,[133498800]=-88.973,[133498803]=-14.9462,[133499136]=-50.8334,[133499160]=0.805653,[133499187]=-66.3701,[133499188]=1.47964,[133499211]=-5.99467,[133499906]=0.299884,[133499955]=-4.29446,[133499979]=2.26251,[133500288]=-44.8424,[133500293]=-12.6385,[133500312]=-12.4517,[133500336]=3.50816,[133500339]=-201.047,[133500341]=0.0818331,[133500362]=-12.5749,[133500363]=-22.7222,[133503360]=0.247182,[133503744]=0.0849255,[133503769]=0.0423432,[133503795]=2.05818,[133504896]=-0.098368,[133504897]=1.32437,[133504947]=-0.542278,[133526400]=4.28485,[133526832]=-0.609618,[133527554]=-135.228,[133527580]=-118.29,[133527602]=2.14228,[133527936]=1.15576,[133527989]=-7.41587,[133528008]=0.133575,[133531080]=-0.284859,[133532208]=-17.4933,[133540608]=0.699812,[133540683]=2.08447,[133541784]=0.657252,[133541835]=6.34864,[133554432]=-26.0632,[133554436]=1.89584,[133554456]=-0.766199,[133554459]=-17.9601,[133554480]=1.12169,[133554483]=-105.67,[133554506]=-43.5199,[133554507]=-355.936,[133554508]=-89.9427,[133555584]=-62.2108,[133555586]=-47.004,[133555608]=-0.950482,[133555632]=-29.8452,[133555634]=-12.2894,[133555635]=-66.4508,[133555636]=-33.4851,[133555637]=-21.8131,[133555658]=-133.673,[133555659]=-174.07,[133555660]=-57.7754,[133559040]=0.128902,[133559091]=-17.6872,[133559115]=-16.2983,[133560243]=-36.3152,[133560267]=-90.0025,[133560268]=-10.8088,[133582132]=-2.77676,[133583280]=-1.93554,[133583281]=-15.0545,[133583304]=-21.7252,[133586736]=-8.78403,[133587888]=-9.02542,[133587912]=-4.92652,[133595520]=13.0201,[133596672]=37.9982,[133596701]=7.91058,[133596723]=5.24594,[133596747]=8.83946,[133597056]=13.1091,[133609344]=-1.26869,[133609419]=-170.365,[133609728]=-67.6994,[133609732]=-155.647,[133609779]=-43.5216,[133610163]=-3.29766,[133610496]=-42.2703,[133610499]=-55.942,[133610500]=-100.107,[133610547]=-105.717,[133610880]=-75.2793,[133610884]=-7.28342,[133610885]=-21.5319,[133610904]=1.34691,[133610928]=-16.3251,[133610931]=-53.4087,[133610933]=-33.1995,[133610954]=-6.35604,[133610955]=-26.2567,[133610956]=-30.072,[133614003]=-14.8649,[133614336]=-8.54394,[133614411]=-9.55531,[133615108]=0.461446,[133615488]=-15.6145,[133615489]=-5.09107,[133615512]=-24.9049,[133636992]=-35.8125,[133637040]=-52.0845,[133637064]=-0.393299,[133637376]=-4.47536,[133638144]=2.95382,[133638168]=-204.756,[133638192]=-34.9646,[133638216]=3.84697,[133638221]=-155.638,[133638528]=-4.68484,[133638552]=-3.56757,[133638576]=-12.5528,[133706112]=0.220463,[133706880]=4.79463,[133706884]=3.68703,[133707264]=22.0786,[133707267]=4.36816,[133707648]=14.1656,[133707650]=0.768332,[133707651]=2.99192,[133707652]=2.6949,[133707653]=3.43181,[133707696]=1.52332,[133719936]=-215.08,[133719987]=-22.877,[133720320]=-50.8117,[133720371]=-10.9483,[133721139]=-39.6882,[133721472]=-236.903,[133721474]=0.459429,[133721500]=1.1246,[133721546]=-15.9705,[133724928]=1.53597,[133747584]=-84.5088,[133747968]=-4.35945,[133748016]=-204.941,[133748736]=-96.7991,[133748784]=2.30184,[133749121]=-11.3508,[133749172]=3.10491,[133762944]=1.76982,[133775616]=0.228463,[133776768]=2.14228,[133776843]=-5.32418,[133781376]=0.213082,[133804441]=-10.211,[133804464]=-6.9747,[133804488]=-9.14645,[133804493]=-12.004,[133816704]=0.425837,[133816755]=0.580391,[133817088]=1.90342,[133817112]=2.6161,[133817472]=1.7872,[133818240]=15.3896,[133818264]=9.62759,[133818269]=2.13884,[133818291]=13.9768,[133818292]=10.9664,[133818315]=11.9247,[133830528]=-46.4833,[133830579]=-5.71509,[133830603]=-73.0813,[133830912]=-187.679,[133830936]=-145.437,[133830963]=-47.0731,[133830987]=-43.895,[133831680]=-47.654,[133831685]=0.276073,[133831728]=-12.8943,[133831731]=-38.663,[133831755]=1.33908,[133832064]=-16.8833,[133832066]=-6.35387,[133832088]=-140.614,[133832091]=-29.7818,[133832112]=-24.0873,[133832115]=-63.6338,[133832139]=-23.8033,[133835160]=-30.4411,[133835520]=-7.85708,[133835524]=-5.99503,[133835595]=0.201949,[133836672]=-0.799535,[133836720]=0.756628,[133836723]=-23.6109,[133858248]=-51.4604,[133859376]=-28.2373,[133859785]=-0.0101112,[133862832]=-0.344025,[133872408]=0.794722,[133872459]=1.89021,[133873536]=16.2465,[133873562]=1.12058,[133873611]=0.133932,[133886208]=-64.7005,[133886259]=-62.1873,[133886261]=-3.28691,[133886283]=-89.3014,[133886284]=-5.16138,[133886981]=1.63452,[133887360]=-5.99606,[133887363]=-24.8656,[133887411]=-286.248,[133887412]=-204.752,[133887413]=-199.652,[133887434]=-44.5495,[133887435]=-211.808,[133887436]=-45.2807,[133890816]=-3.7939,[133890867]=-7.31585,[133890891]=-19.5687,[133891968]=-1.69676,[133891992]=2.2494,[133892019]=-13.6761,[133892043]=-9.92235,[133913904]=-1.89232,[133913928]=-1.49636,[133918512]=0.327716,[133927296]=13.9864,[133927680]=0.592643,[133928064]=3.30991,[133928448]=23.8705,[133928453]=0.339679,[133928472]=9.35957,[133928522]=6.90852,[133928523]=4.1183,[133928524]=5.32317,[133928832]=35.0243,[133928834]=5.18806,[133928836]=7.46576,[133940787]=-2.18777,[133941120]=-51.5043,[133941144]=-1.53647,[133941171]=-2.02252,[133941504]=-45.5435,[133941508]=0.251592,[133941528]=-144.457,[133941552]=-19.9923,[133941554]=-31.0231,[133941555]=-44.5839,[133941556]=-23.6009,[133941579]=-39.3265,[133941888]=-5.0421,[133941939]=-3.8554,[133942272]=-62.5412,[133942274]=-2.99407,[133942275]=-30.0675,[133942276]=-52.1531,[133942277]=-76.1015,[133942296]=-2.93032,[133942299]=-40.2566,[133942323]=-109.469,[133942347]=-230.129,[133942656]=-305.672,[133942659]=-2.3852,[133942660]=-1.65525,[133942661]=-2.58259,[133942683]=-39.5376,[133942706]=-224.049,[133942707]=-75.1369,[133942709]=0.564022,[133942731]=-53.0361,[133942732]=-30.6185,[133945779]=-11.3207,[133945803]=-30.8105,[133946112]=-3.5638,[133946163]=-8.43383,[133946187]=-17.8373,[133947264]=-1.62003,[133947314]=-30.4118,[133947315]=-20.7009,[133968816]=-27.108,[133968840]=0.724097,[133969152]=-0.0814191,[133969176]=-29.3382,[133969200]=-3.62284,[133969968]=-3.10644,[133969992]=5.08543,[133970304]=5.63884,[133970328]=1.42797,[133970352]=1.08193,[133973376]=-13.9628,[133973424]=0.152688,[133974532]=-13.3183,[134038272]=0.200092,[134039040]=5.56438,[134039041]=3.91206,[134039475]=3.88202,[134051712]=-5.88403,[134052096]=-4.06188,[134052864]=-0.204368,[134053248]=1.63548,[134080132]=-21.2151,[134080176]=-25.515,[134080512]=-78.0951,[134080515]=-16.1469,[134080896]=-89.924,[134094336]=2.98027,[134107392]=0.0577728,[134136264]=0.871296,[134148480]=0.608921,[134162304]=1.13573,[134162328]=-17.0137,[134162355]=-7.70854,[134162688]=-112.189,[134162739]=-0.632012,[134163456]=-0.120737,[134163507]=-10.7526,[134163509]=-14.1174,[134163531]=-1.25824,[134163840]=-4.53078,[134163845]=2.32598,[134163891]=-5.98731,[134163892]=-4.52437,[134166912]=-2.56245,[134167680]=1.08713,[134168064]=0.333763,[134205312]=1.88484,[134217984]=-19.414,[134217987]=0.0213026,[134218033]=-155.353,[134218035]=-100.027,[134219136]=-45.9909,[134219141]=-9.5803,[134219186]=-31.6546,[134219187]=-255.079,[134219189]=-24.0809,[134219211]=-67.7782,[134222592]=-29.4262,[134222643]=-10.6117,[134223744]=0.141554,[134223749]=-0.631047,[134223795]=-2.56129,[134246784]=-11.4648,[134251441]=-11.8448,[134272896]=-4.83934,[134273280]=-12.9538,[134273304]=-9.86828,[134273331]=-23.9364,[134273355]=-145.539,[134274048]=-1.94591,[134274050]=-17.5852,[134274099]=-2.52962,[134274432]=-73.7913,[134274456]=-204.756,[134274481]=-3.02111,[134274483]=-3.61581,[134277938]=-21.1983,[134278272]=1.35624,[134279091]=-31.0362,[134300928]=-8.86461,[134300976]=-22.4984,[134369664]=0.314575,[134370048]=0.435997,[134370432]=7.63278,[134370816]=3.42533,[134371200]=-0.0698809,[134383539]=-30.0705,[134383872]=-39.1333,[134384691]=-51.9943,[134388096]=0.291144,[134389632]=0.305468,[134439168]=0.826347,[134439219]=-29.7647,[134439243]=-2.5592,[134440320]=-0.287141,[134479872]=0.780037,[134480640]=0.306194,[134481792]=6.2507,[134494081]=0.646331,[134494131]=-3.08311,[134494464]=-1.12046,[134494515]=-35.3507,[134494899]=-16.5853,[134495232]=-25.2117,[134495237]=-4.05821,[134495616]=-24.1213,[134495667]=-66.1173,[134498688]=0.889253,[134499072]=-23.1587,[134499840]=-0.417095,[134500224]=0.424791,[134521728]=-28.3628,[134537088]=4.99974,[134549376]=-1.99089,[134549427]=-4.02593,[134549760]=-47.6374,[134549784]=-7.51156,[134549811]=-21.0902,[134549812]=-1.64504,[134550912]=-41.2029,[134550915]=-3.03096,[134550916]=0.0514802,[134550917]=-10.3858,[134550936]=-21.4875,[134550963]=-37.6707,[134550987]=-4.31836,[134554368]=-2.89988,[134554419]=-5.11484,[134555520]=-0.482169,[134555595]=-17.9641,[134578564]=0.814047,[134592002]=3.51078,[134592005]=0.578468,[134592384]=4.12359,[134604672]=-48.6406,[134604677]=-204.768,[134604723]=-30.0408,[134605080]=-21.8451,[134605107]=-17.3928,[134605491]=-12.6282,[134605875]=-103.768,[134606208]=-20.9397,[134606232]=-67.6132,[134606259]=-51.5904,[134606283]=-32.1104,[134609664]=-23.4394,[134610432]=-24.4981,[134610483]=-32.2035,[134610816]=-9.60606,[134610819]=-18.6419,[134633880]=2.94996,[134637312]=-11.0664,[134744088]=-51.9813,[134881536]=-47.9764,[134881587]=-81.9962,[134881611]=-44.3992,[134882688]=5.74487,[134882690]=1.72336,[134882692]=-30.8483,[134882693]=-40.6664,[134882739]=0.94781,[134882741]=-118.304,[134882762]=-6.94171,[134882763]=-5.2991,[134886144]=-4.54138,[134886195]=-5.94471,[134887346]=-3.33933,[134938059]=-4.55041,[135046707]=-39.5357,[135047424]=-9.85284,[135047859]=-68.3828,[135102771]=-114.099,[135102795]=-197.405,[135103920]=-89.9466,[135103923]=-259.707,[135163392]=1.2822,[135200640]=2.31758,[135200643]=0.0683621,[135200715]=1.92137,[135213363]=-166.527,[135213387]=-204.759,[135214464]=-8.67175,[135214538]=-232.768,[135268224]=0.78111,[135269042]=-204.802,[135269427]=-259.739,[135269451]=-3.10764,[135269835]=-7.48893};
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
