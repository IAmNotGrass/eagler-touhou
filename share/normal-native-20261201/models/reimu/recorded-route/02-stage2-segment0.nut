local practice_code=0;
local practice_stage=2,practice_slot=1,practice_native=true;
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
local wait_for=1459;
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
local AE_TARGET=2;
local AE_PRACTICE=false;
local AE_LAST_STAGE=6;
local AE_WIN="reimu_stage2_win";
local AE_NEXT="reimu_stage3";
local AE_ENDING="ending/reimu";
local AE_SEED=1924281;
local AE_EPSILON=0.15;
local AE_ALLOWED=0;
local AE_NEAR=110;
local AE_FAR=230;
local AE_DURATION=24;
local AE_CHARGE=90;
local AE_CAUTION=70;
local AE_CRITICAL=40;
local AE_GUARD=true;
local AE_PALETTE=[0,1,2,3,4,5];
local AE_CHECKPOINT={["stage"]=1.0,["phase"]=1.0,["ehp"]=-4.0,["emax"]=120.0,["hp"]=100.0,["shield"]=1.0,["water"]=760.0,["water_max"]=1000.0,["stock"]=0.0,["energy"]=0.0,["enabled"]=0.0,["event"]="reimu_stage1_win",["continues"]=0.0,["px"]=989.0,["py"]=319.0,["ex"]=1184.0,["ey"]=167.125,["com"]=0.0,["attack"]=0.0,["frame"]=9000};
local AE_EVALUATION=false;
local AE_Q={[63701376]=16.1962,[63701760]=122.139,[63701784]=30.731,[63702528]=41.8613,[63702530]=3.10406,[63702916]=-6.02486,[63702917]=1.24376,[63702936]=4.22883,[63702938]=-5.33695,[63702939]=22.3355,[63705984]=64.5904,[63706369]=43.6469,[63707136]=85.037,[63707137]=29.063,[63707520]=36.1307,[63707521]=2.30828,[63707523]=37.0735,[63707524]=1.10692,[63707525]=24.1562,[63707548]=10.0065,[63707549]=24.197,[63707571]=56.8033,[63707595]=25.378,[63710979]=-0.190243,[63710981]=2.93554,[63711000]=-0.148548,[63711744]=24.8229,[63712128]=9.37075,[63712130]=9.10294,[63712203]=20.0585,[63715588]=53.2133,[63715608]=4.20408,[63715968]=-6.6643,[63716352]=21.0608,[63716355]=15.1516,[63716356]=15.8684,[63716738]=16.9249,[63716739]=30.3938,[63716740]=24.6657,[63716787]=-24.7448,[63716811]=1.58509,[63719811]=0.762727,[63720192]=45.8969,[63720195]=32.5853,[63720576]=13.4524,[63720579]=7.85418,[63720581]=55.3065,[63720963]=12.6282,[63720964]=17.751,[63721344]=10.5781,[63721345]=2.1135,[63721346]=8.58922,[63721347]=0.973149,[63721349]=21.2504,[63721368]=33.1535,[63721395]=18.5953,[63721419]=3.9975,[63721420]=-17.3151,[63724032]=6.55639,[63724417]=21.2919,[63724800]=5.70447,[63724802]=0.412948,[63724803]=3.70389,[63724824]=1.463,[63724851]=1.57158,[63725184]=-10.5449,[63725188]=-8.09492,[63725569]=0.646064,[63725572]=-16.3294,[63725573]=1.67279,[63725953]=9.7514,[63725955]=4.16425,[63725956]=2.50617,[63725957]=5.20413,[63725976]=13.2905,[63726001]=-8.73193,[63726003]=2.2565,[63743616]=13.8758,[63744385]=10.0164,[63747888]=7.47632,[63748608]=26.6854,[63748992]=8.15252,[63752833]=0.49867,[63753216]=23.9924,[63753219]=0.316435,[63753600]=1.9886,[63753604]=-11.2587,[63757056]=148.475,[63757058]=-1.45971,[63757059]=66.9243,[63757060]=149.544,[63757131]=3.22392,[63758208]=39.6164,[63758210]=13.6771,[63758213]=60.3046,[63758283]=3.09681,[63758284]=-2.20032,[63761664]=47.5672,[63761668]=41.549,[63761692]=13.4435,[63761712]=1.48553,[63761738]=19.3275,[63761739]=37.988,[63762816]=52.4078,[63762817]=76.599,[63762819]=0.641521,[63762821]=29.6714,[63762891]=22.8101,[63762892]=27.1247,[63766272]=9.40121,[63766347]=2.34924,[63767424]=39.3385,[63767427]=-2.55911,[63767448]=32.3049,[63767475]=0.997492,[63767498]=-4.12313,[63767500]=7.55072,[63770880]=26.1754,[63770884]=-3.88366,[63772032]=-20.9656,[63772034]=-166.597,[63772035]=-66.0066,[63772036]=-147.407,[63772037]=7.51325,[63772056]=-0.850922,[63772080]=8.62261,[63772085]=-36.8539,[63772106]=3.40472,[63775489]=62.1889,[63775491]=-13.2202,[63775492]=-6.54157,[63775538]=15.4559,[63775539]=2.68143,[63775873]=12.6391,[63776640]=-0.938136,[63776641]=0.983003,[63776642]=1.50381,[63776643]=11.19,[63776644]=4.44042,[63776645]=-4.65561,[63776667]=7.89785,[63776716]=7.24741,[63780096]=9.61144,[63780097]=-0.606636,[63780098]=-66.7446,[63780100]=3.22279,[63780120]=4.27554,[63780171]=1.57486,[63780172]=-0.62991,[63781248]=-3.59798,[63781249]=2.78874,[63781250]=-15.1836,[63781251]=-13.3517,[63781252]=13.8387,[63781253]=-7.42395,[63781272]=11.8885,[63781322]=-1.08385,[63781324]=1.06,[63798528]=2.05051,[63799296]=3.24256,[63799680]=29.8423,[63799681]=50.8649,[63799682]=-1.02443,[63799683]=22.9832,[63799684]=-84.5031,[63799685]=51.2197,[63804288]=29.5186,[63804289]=63.7288,[63804290]=27.3966,[63804291]=34.133,[63804292]=42.5679,[63804293]=42.3508,[63804312]=22.8417,[63804360]=7.15828,[63807745]=12.9246,[63807747]=-1.3928,[63808896]=3.40303,[63808897]=12.3417,[63808899]=-2.36434,[63808900]=1.97326,[63808901]=3.85302,[63808969]=13.2244,[63811973]=51.3482,[63812352]=10.637,[63812376]=8.83162,[63812427]=8.24001,[63812739]=37.4988,[63813122]=15.3027,[63813124]=1.11807,[63813504]=0.805157,[63813506]=31.9403,[63813507]=31.881,[63813508]=-1.9917,[63813528]=26.4428,[63813552]=34.4615,[63813556]=16.0763,[63816219]=5.4359,[63816243]=1.62215,[63816579]=70.7237,[63816581]=27.6369,[63816651]=18.4445,[63816963]=75.5757,[63816964]=33.5495,[63816985]=7.39922,[63817011]=31.4186,[63817034]=-1.15747,[63817035]=42.3805,[63817345]=26.2905,[63817731]=38.7043,[63817733]=19.0266,[63818112]=4.27154,[63818113]=28.2912,[63818114]=62.9396,[63818115]=43.4798,[63818116]=42.1718,[63818117]=36.8479,[63818136]=32.3305,[63818137]=92.9316,[63818140]=14.0202,[63818141]=4.48235,[63818162]=22.0697,[63818164]=15.0508,[63818165]=38.6732,[63818186]=43.801,[63818187]=8.16803,[63818188]=61.0139,[63821568]=40.1057,[63821616]=-0.193676,[63821619]=3.50718,[63821642]=15.4116,[63821643]=2.27475,[63822027]=17.9323,[63822336]=8.65883,[63822337]=6.41617,[63822340]=7.22878,[63822410]=10.4091,[63822721]=7.7621,[63822723]=19.8983,[63822724]=9.57487,[63822746]=15.8707,[63822770]=5.54245,[63822771]=37.1874,[63822794]=18.0976,[63822795]=35.4511,[63826176]=-6.30731,[63826179]=0.613127,[63826180]=-77.5096,[63826227]=53.1128,[63826560]=1.35495,[63826944]=27.6797,[63826946]=-48.7708,[63826947]=-48.053,[63826971]=10.1332,[63826972]=5.24353,[63826995]=-2.20534,[63827328]=-6.15483,[63827330]=-52.3212,[63827331]=2.9091,[63827332]=5.19343,[63827333]=-53.234,[63827354]=18.8375,[63827378]=53.0644,[63827379]=4.43983,[63827381]=-14.8047,[63827403]=-2.74111,[63827404]=-5.28711,[63830401]=7.29305,[63830784]=-10.9966,[63830785]=1.19044,[63830786]=5.95818,[63830788]=-9.80448,[63830789]=-4.54103,[63830808]=-18.594,[63830832]=1.70173,[63830836]=-4.24908,[63830837]=18.0042,[63830859]=2.04946,[63830860]=41.703,[63831168]=-37.624,[63831169]=8.0879,[63831172]=-0.148897,[63831173]=8.05138,[63831552]=-13.5642,[63831553]=-24.6921,[63831554]=-13.1707,[63831556]=-44.9276,[63831578]=-2.69715,[63831603]=-38.3948,[63831627]=-45.9203,[63831936]=-16.7301,[63831937]=-38.1976,[63831938]=-64.3294,[63831939]=-31.7007,[63831940]=-18.991,[63831941]=-32.9901,[63831960]=-14.0272,[63831963]=-0.525399,[63831964]=7.48817,[63831965]=12.1339,[63831984]=-4.60336,[63831985]=5.86169,[63831986]=-40.1443,[63831987]=0.910111,[63831989]=18.2569,[63832010]=-0.254584,[63832011]=-14.9469,[63832012]=-54.2245,[63834625]=-1.83758,[63834626]=-23.7134,[63834627]=-0.680112,[63834675]=-1.34431,[63835008]=3.60211,[63835009]=-30.4492,[63835010]=-59.3969,[63835012]=1.06638,[63835033]=-0.662939,[63835036]=-0.856519,[63835083]=0.464084,[63835392]=0.850664,[63835393]=-36.7943,[63835394]=-20.806,[63835395]=-17.3373,[63835396]=-1.988,[63835397]=-19.8017,[63835416]=-5.51646,[63835417]=11.5507,[63835441]=7.40974,[63835467]=8.01561,[63835468]=-2.08905,[63835777]=15.1452,[63835779]=-0.97831,[63835780]=-1.49933,[63835824]=-7.09286,[63836160]=2.48675,[63836161]=-26.2843,[63836163]=-23.7511,[63836209]=-0.165785,[63836213]=-11.8462,[63836544]=-10.2019,[63836545]=-19.9879,[63836546]=-0.642977,[63836547]=-19.0661,[63836548]=-17.9573,[63836549]=-12.4992,[63836568]=0.173111,[63836569]=-5.87925,[63836570]=-41.0291,[63836571]=-11.7678,[63836572]=-14.3341,[63836573]=0.733453,[63836592]=-14.5105,[63836593]=-9.95153,[63836594]=-3.30656,[63836595]=-5.66106,[63836596]=-14.7825,[63836597]=-42.1509,[63836618]=-19.4025,[63836619]=-0.833439,[63836620]=-41.8478,[63853824]=2.14662,[63854212]=-1.78969,[63854640]=25.7383,[63854976]=35.095,[63854980]=-4.88399,[63854981]=-59.4139,[63855005]=11.4091,[63855028]=11.7868,[63858074]=-1.35254,[63858432]=89.5638,[63858433]=36.015,[63858434]=-30.2593,[63858480]=26.6687,[63858504]=9.70925,[63858816]=16.8547,[63859200]=17.0726,[63859585]=29.6833,[63859608]=2.26863,[63859610]=53.961,[63859612]=32.6171,[63859632]=26.3615,[63859656]=35.9149,[63860784]=1.36097,[63862272]=6.70091,[63862320]=0.868517,[63862659]=2.94114,[63863064]=0.606553,[63863066]=0.0821833,[63863113]=17.2515,[63863472]=8.78764,[63864192]=-0.466685,[63864193]=5.45104,[63864195]=5.80759,[63864216]=9.52159,[63864240]=-15.5245,[63864244]=-18.51,[63864264]=-3.93225,[63867648]=29.8862,[63867651]=-0.172767,[63867652]=-1.00731,[63867653]=3.58683,[63867672]=26.7296,[63867699]=47.9401,[63867722]=-14.4023,[63867723]=-14.5845,[63867724]=2.3732,[63868800]=21.2061,[63868802]=34.2909,[63868803]=-67.2177,[63868804]=-6.04999,[63868824]=14.4547,[63868826]=-18.2263,[63868848]=21.6532,[63868850]=4.81988,[63868853]=-39.4051,[63868874]=-14.1264,[63868875]=-12.7122,[63868876]=-9.46273,[63872256]=70.9169,[63872258]=4.12969,[63872259]=21.5343,[63872260]=41.7567,[63872261]=53.6272,[63872280]=43.1803,[63872284]=15.6318,[63872305]=22.3128,[63872306]=14.008,[63872307]=40.8996,[63872331]=21.0218,[63872332]=36.7558,[63873408]=68.8668,[63873409]=33.5737,[63873410]=1.90499,[63873411]=20.8119,[63873412]=12.2098,[63873413]=47.3862,[63873432]=16.5381,[63873433]=18.1543,[63873435]=14.5038,[63873456]=34.0277,[63873457]=84.1044,[63873458]=31.3268,[63873459]=13.1155,[63873460]=7.0564,[63873482]=2.44255,[63873483]=32.3415,[63873484]=13.0377,[63876864]=7.31399,[63876866]=-0.993039,[63876867]=7.29524,[63876912]=4.59919,[63876915]=-11.8308,[63876938]=3.48479,[63876939]=0.736279,[63876940]=9.18424,[63877633]=2.22437,[63877635]=11.3249,[63878016]=39.757,[63878018]=-4.07908,[63878040]=11.5681,[63878043]=5.15176,[63878044]=9.3558,[63878045]=19.1199,[63878064]=20.7941,[63878065]=32.4261,[63878066]=15.1504,[63878090]=-10.1446,[63878091]=0.94293,[63878092]=10.956,[63881472]=-22.1316,[63881474]=-14.9557,[63881475]=-27.9763,[63881476]=-50.1679,[63881477]=0.768681,[63881546]=-13.8044,[63881547]=-25.7438,[63881548]=-19.8766,[63882624]=-156.095,[63882626]=-749.044,[63882627]=-68.9434,[63882628]=-136.877,[63882629]=-81.5909,[63882648]=-40.6961,[63882651]=-48.8659,[63882652]=-71.8548,[63882653]=-120.05,[63882672]=-164.424,[63882674]=-142.541,[63882675]=-117.238,[63882676]=-188.847,[63882677]=-59.6245,[63882698]=-113.453,[63882699]=-144.632,[63882700]=-105.352,[63885701]=-22.3209,[63886080]=5.95559,[63886081]=1.50294,[63886083]=-16.4222,[63886084]=-11.122,[63886085]=-12.1165,[63886105]=-4.01886,[63886106]=-25.1933,[63886108]=2.12014,[63886129]=-16.0724,[63886131]=6.31347,[63886132]=2.5968,[63886154]=-31.5809,[63886155]=-58.4024,[63886156]=-14.2524,[63887232]=-82.3481,[63887233]=-20.7303,[63887234]=-67.2854,[63887235]=-58.7614,[63887236]=-14.3347,[63887237]=-58.4591,[63887256]=10.6353,[63887258]=-139.049,[63887259]=-43.661,[63887260]=-4.5019,[63887280]=-36.8002,[63887281]=-31.105,[63887282]=-66.7862,[63887283]=-29.7644,[63887284]=-65.1389,[63887285]=-7.43213,[63887306]=-53.2563,[63887307]=-56.7239,[63887308]=-17.036,[63890688]=-20.1712,[63890689]=-12.9053,[63890690]=-70.5469,[63890692]=-20.8053,[63890693]=-27.8158,[63890712]=-2.22114,[63890713]=-8.71444,[63890715]=1.20752,[63890716]=-29.0013,[63890736]=-9.19824,[63890740]=-2.9001,[63890741]=-7.79336,[63890762]=-56.1114,[63890763]=-17.1257,[63890764]=-17.4206,[63891840]=-37.7913,[63891841]=-27.7955,[63891842]=-63.7618,[63891843]=-53.1239,[63891844]=-49.3077,[63891845]=-19.6197,[63891864]=-16.3469,[63891865]=-39.1522,[63891866]=-75.2302,[63891867]=-21.859,[63891868]=-22.008,[63891869]=-30.1869,[63891888]=-15.9493,[63891889]=-31.1886,[63891890]=-53.947,[63891891]=-29.6911,[63891892]=-32.5918,[63891893]=-28.9648,[63891914]=-27.1347,[63891915]=-32.7944,[63891916]=-28.622,[63909941]=7.39845,[63910272]=-119.953,[63910273]=6.58333,[63910275]=-54.6891,[63910296]=1.63353,[63910299]=17.42,[63910300]=-5.25452,[63910344]=9.98383,[63910348]=-2.57995,[63911498]=13.5364,[63913730]=-3.58473,[63913776]=3.59876,[63913777]=-69.3092,[63913800]=19.368,[63914880]=4.91177,[63914881]=-5.24,[63914882]=-47.2675,[63914884]=-18.2553,[63914885]=28.1531,[63914907]=-0.744132,[63914908]=-3.0527,[63914909]=40.7305,[63914928]=11.2395,[63914929]=-22.2726,[63914930]=-1.94214,[63914931]=6.93326,[63914952]=6.02956,[63914957]=27.8747,[63918337]=-12.4088,[63918360]=2.68368,[63918384]=-11.9977,[63918408]=-4.65814,[63918411]=-12.5801,[63919152]=3.24292,[63919489]=0.870659,[63919490]=-4.79668,[63919493]=-7.97775,[63919513]=6.00069,[63919536]=1.39972,[63919537]=-5.35293,[63919540]=-0.673141,[63919560]=-24.6963,[63919561]=5.09961,[63919562]=-10.5252,[63919563]=-5.77271,[63919564]=-4.29954,[63919565]=-11.8387,[63922176]=52.2365,[63922562]=-3.89179,[63922564]=54.0991,[63922635]=-0.253102,[63922944]=-22.0551,[63922948]=30.8061,[63923019]=-1.35823,[63923330]=-3.60284,[63923712]=-24.9448,[63923716]=-175.847,[63923787]=8.37224,[63924096]=-38.7615,[63924098]=-6.22885,[63924099]=-29.9133,[63924101]=-8.28514,[63924170]=-27.445,[63924172]=1.30089,[63926784]=19.5113,[63926785]=7.51703,[63926786]=10.0719,[63926788]=7.39631,[63927168]=32.8599,[63927169]=22.491,[63927171]=7.37669,[63927172]=9.39415,[63927552]=39.5205,[63927553]=19.6948,[63927556]=-1.7735,[63927557]=21.201,[63927626]=22.4086,[63927627]=21.0022,[63927628]=16.1148,[63928322]=17.5473,[63928323]=1.48968,[63928324]=-1.75239,[63928345]=15.8605,[63928349]=12.481,[63928394]=-5.6938,[63928704]=27.0811,[63928705]=4.56779,[63928706]=-7.30475,[63928707]=10.8747,[63928708]=13.3825,[63928709]=-7.11564,[63928752]=9.9884,[63928755]=-6.54113,[63928778]=-15.0138,[63928779]=13.7396,[63928780]=1.85751,[63931392]=-0.634878,[63931393]=6.11616,[63931395]=-1.04152,[63931776]=4.34323,[63932162]=0.974928,[63932163]=2.95768,[63932165]=17.3601,[63932213]=5.66112,[63932236]=23.5784,[63932928]=-8.76368,[63932929]=2.65078,[63932933]=-1.28217,[63933002]=-26.2467,[63933313]=-3.08728,[63933314]=3.40794,[63933315]=-10.1198,[63933316]=-6.91534,[63933317]=7.73845,[63933387]=-1.65925,[63936384]=-30.5434,[63936386]=-43.5719,[63936408]=-33.211,[63936412]=-101.86,[63936432]=-123.654,[63936434]=-17.6629,[63936435]=-191.069,[63936768]=-24.2328,[63936770]=-21.9738,[63936771]=-40.8104,[63936772]=-48.4572,[63936773]=-66.8323,[63936818]=-32.5389,[63936842]=0.60152,[63936843]=0.427247,[63936844]=3.34576,[63937536]=-57.2773,[63937538]=-32.8397,[63937539]=-18.2401,[63937562]=-1.95837,[63937584]=25.0677,[63937612]=30.0575,[63937920]=-258.281,[63937922]=-141.31,[63937923]=-361.592,[63937924]=-237.888,[63937925]=-258.186,[63937944]=-119.451,[63937946]=-3.4559,[63937949]=-124.959,[63937968]=-65.9774,[63937972]=-19.1582,[63937973]=-85.0001,[63937994]=-47.5265,[63937995]=-69.0362,[63937996]=-45.0098,[63940992]=-25.9858,[63940993]=-6.67246,[63940995]=-75.609,[63941016]=-8.79948,[63941376]=-22.0613,[63941377]=-6.10417,[63941379]=-35.1061,[63941380]=-17.6212,[63941381]=-24.8306,[63941401]=5.58253,[63941424]=2.17564,[63941427]=-9.16408,[63941450]=1.96122,[63941451]=-33.6622,[63941760]=-39.7952,[63941761]=4.82864,[63941762]=-15.6362,[63941764]=-11.5317,[63941784]=-26.4984,[63941808]=-40.3355,[63941809]=-23.6045,[63941834]=-62.7443,[63941836]=-63.7712,[63942144]=-64.8975,[63942145]=-47.569,[63942146]=-71.614,[63942147]=-44.1676,[63942148]=-38.4554,[63942149]=-56.025,[63942168]=-34.9647,[63942170]=-95.2981,[63942192]=-98.2487,[63942197]=1.23015,[63942219]=-14.37,[63942220]=-23.694,[63942528]=-37.2236,[63942529]=-23.962,[63942530]=-59.4578,[63942531]=-36.2617,[63942532]=-37.928,[63942533]=-41.6546,[63942552]=-17.5481,[63942553]=-12.5982,[63942554]=10.5411,[63942555]=-30.788,[63942557]=-39.325,[63942576]=-29.4133,[63942577]=-92.0228,[63942578]=-85.7923,[63942579]=-95.7203,[63942580]=-31.9157,[63942581]=-32.8024,[63942602]=-98.8136,[63942603]=-33.3648,[63942604]=-71.3301,[63945216]=-125.998,[63945217]=-12.2212,[63945220]=-29.2848,[63945240]=-41.1564,[63945600]=-5.22967,[63945601]=-12.3861,[63945602]=-8.93783,[63945603]=-33.7548,[63945604]=-64.4708,[63945605]=-64.4995,[63945626]=1.90967,[63945628]=0.949113,[63945651]=0.214848,[63945676]=-28.0467,[63945984]=-22.998,[63945985]=-0.214696,[63945986]=-76.392,[63945987]=-38.0082,[63945989]=-1.78629,[63946010]=-6.98035,[63946013]=-0.674394,[63946034]=0.630432,[63946035]=-9.48825,[63946037]=-3.77669,[63946058]=3.20723,[63946060]=-1.10697,[63946368]=-14.4733,[63946369]=-27.4319,[63946370]=-35.8518,[63946372]=0.0319074,[63946373]=-3.67759,[63946443]=-0.10958,[63946752]=-11.6566,[63946753]=-19.626,[63946755]=-19.0475,[63946756]=-51.6701,[63946757]=-8.92635,[63946776]=-60.4956,[63946778]=-45.5449,[63946780]=-26.7161,[63946801]=2.81844,[63946802]=-62.1921,[63946828]=-22.589,[63947136]=-42.0818,[63947137]=-55.9273,[63947138]=-51.1331,[63947139]=-54.7487,[63947140]=-37.6641,[63947141]=-47.8105,[63947160]=-4.87677,[63947161]=-18.4303,[63947162]=-58.9883,[63947163]=-29.1147,[63947184]=-6.2693,[63947185]=-11.5432,[63947186]=-41.258,[63947187]=-20.7952,[63947188]=-43.9623,[63947189]=-8.09489,[63947210]=-38.7959,[63947211]=-24.4205,[63947212]=-29.9826,[63964800]=7.53105,[63965185]=16.3965,[63965187]=-17.392,[63965188]=-14.1012,[63965232]=-0.88527,[63965568]=-16.7157,[63965569]=-3.24124,[63965570]=-31.3216,[63965571]=-91.373,[63965572]=-11.7344,[63965573]=-3.42674,[63965596]=9.12957,[63965618]=-194.777,[63965640]=-4.82417,[63969025]=-44.6844,[63969026]=-7.22636,[63969049]=-42.6862,[63969410]=-141.675,[63969797]=18.8773,[63969841]=12.8811,[63969842]=13.5427,[63970178]=3.11238,[63970180]=-20.5658,[63970203]=-90.7475,[63970224]=-60.507,[63970229]=4.41853,[63970248]=-23.722,[63970253]=-21.8873,[63972916]=1.27876,[63973300]=0.629959,[63973632]=-1.86467,[63973635]=0.427505,[63974019]=10.1409,[63974424]=-31.8527,[63974428]=-24.2716,[63974448]=-62.2222,[63974784]=-17.5783,[63974785]=-5.62676,[63974786]=-7.28943,[63974787]=-22.3425,[63974809]=-2.68937,[63974832]=-41.2273,[63974833]=-34.5781,[63974856]=-8.49522,[63974858]=-41.764,[64033541]=21.1462,[64034304]=18.0278,[64034309]=11.3846,[64034688]=20.8168,[64034690]=31.318,[64034691]=-0.00611262,[64034692]=3.26533,[64034712]=17.3234,[64034739]=6.31419,[64034763]=5.08001,[64034764]=2.82509,[64037763]=5.65393,[64037764]=56.8087,[64038144]=74.5938,[64038145]=5.93193,[64038147]=8.47588,[64038148]=61.9822,[64038192]=45.3239,[64038220]=20.464,[64038915]=5.92111,[64038917]=115.729,[64039296]=52.5138,[64039297]=41.6875,[64039299]=31.2613,[64039300]=16.8167,[64039301]=9.89913,[64039320]=17.0289,[64039372]=10.3739,[64042368]=3.63349,[64042752]=1.37696,[64042802]=4.44525,[64043904]=74.1965,[64047360]=16.778,[64048128]=-37.2288,[64048130]=31.8995,[64048133]=9.83289,[64048512]=24.0172,[64048514]=22.0822,[64048538]=2.71436,[64051587]=4.32876,[64051968]=63.3378,[64051971]=28.3887,[64051973]=4.13829,[64052357]=3.2209,[64052737]=47.2348,[64052739]=-24.0336,[64052740]=19.7752,[64052741]=3.25995,[64053122]=24.5321,[64053123]=18.1999,[64053124]=14.076,[64053196]=17.4775,[64056192]=10.0986,[64056194]=-0.382446,[64056195]=9.70821,[64056576]=4.35417,[64056578]=11.1931,[64056581]=-21.7311,[64056602]=-5.46324,[64056629]=-1.6754,[64056960]=2.84926,[64057346]=6.58014,[64057348]=-1.15773,[64057349]=4.68552,[64057728]=-0.320275,[64057731]=2.64508,[64057752]=-0.130905,[64057779]=0.52404,[64057802]=-1.17829,[64057803]=3.58039,[64079616]=32.8154,[64079617]=26.5892,[64080384]=3.7829,[64080385]=15.6604,[64080768]=20.9478,[64083456]=6.78518,[64084224]=-1.1871,[64084992]=0.189273,[64088832]=43.1328,[64088885]=4.74033,[64088907]=5.69053,[64089984]=-21.4195,[64089986]=18.2049,[64089989]=-101.786,[64090058]=-2.80834,[64090059]=-6.34024,[64090060]=-207.772,[64093440]=58.5038,[64093441]=87.314,[64093443]=10.2137,[64093444]=32.9286,[64093515]=32.5719,[64094592]=28.7515,[64094593]=53.1945,[64094595]=0.181066,[64094597]=71.0032,[64094666]=-8.62117,[64094667]=56.4888,[64094668]=9.23679,[64098051]=6.51623,[64098052]=9.18891,[64098072]=4.07742,[64099200]=12.5699,[64099205]=0.75421,[64099251]=2.90612,[64099275]=4.96722,[64099276]=17.7121,[64102659]=16.1909,[64102660]=-0.0615442,[64102661]=8.68947,[64102730]=-6.34235,[64103808]=9.89941,[64103810]=-163.958,[64103811]=-37.9379,[64103812]=-54.672,[64103813]=-2.5311,[64103835]=3.58997,[64103882]=-8.40206,[64103883]=-12.8624,[64103884]=2.70722,[64106496]=1.26935,[64107265]=2.33049,[64107268]=22.5084,[64107269]=-0.942449,[64107288]=4.00843,[64107315]=4.39084,[64107339]=27.7732,[64108416]=5.81942,[64108417]=15.3879,[64108418]=-8.58034,[64108419]=-48.8113,[64108420]=-7.31673,[64108421]=-56.9207,[64108440]=4.65305,[64108467]=1.80154,[64108490]=-76.5368,[64108491]=9.86891,[64108492]=5.17177,[64111872]=8.13346,[64111873]=32.4631,[64111874]=-48.2718,[64111876]=-22.3927,[64111877]=2.88511,[64111897]=-10.4258,[64111900]=-2.01277,[64111948]=-10.2499,[64113024]=3.50833,[64113025]=-20.8959,[64113026]=-65.0104,[64113027]=-2.41499,[64113028]=-0.985474,[64113029]=-1.10238,[64113072]=3.01583,[64113075]=-0.814528,[64113098]=-2.08038,[64113099]=-18.3531,[64113100]=-3.37544,[64130307]=7.4363,[64130308]=1.5642,[64131456]=36.1737,[64131457]=62.8847,[64131458]=32.2448,[64131459]=38.1848,[64131460]=6.94113,[64131461]=54.1831,[64131533]=53.6321,[64134912]=42.9778,[64134913]=35.893,[64136064]=33.7439,[64136065]=22.5925,[64136066]=-24.6625,[64136069]=55.8192,[64136088]=26.2167,[64136112]=-0.0786104,[64136139]=13.8377,[64139520]=8.0734,[64139521]=-1.55094,[64139523]=-0.033079,[64139524]=0.671615,[64139525]=17.4078,[64140672]=0.526659,[64140673]=27.2037,[64140675]=-18.0226,[64140676]=-1.46389,[64140677]=-0.748104,[64144128]=44.4796,[64144132]=18.0963,[64144133]=5.98231,[64144152]=0.158126,[64144154]=0.233936,[64144202]=-4.55599,[64144203]=8.167,[64144512]=13.1273,[64144901]=20.928,[64145280]=-46.5751,[64145282]=50.3848,[64145284]=42.7441,[64145304]=6.47716,[64145328]=6.29556,[64145330]=57.6258,[64145331]=36.9778,[64145354]=48.0464,[64145355]=17.0749,[64148352]=93.3745,[64148355]=25.5978,[64148428]=12.7788,[64148736]=42.1043,[64148737]=17.5375,[64148738]=11.8608,[64148739]=73.0023,[64148740]=28.8161,[64148741]=26.0028,[64148761]=33.4525,[64148763]=73.4695,[64148785]=30.9122,[64148786]=15.0488,[64148787]=10.4218,[64148789]=20.9667,[64148811]=13.7214,[64148812]=42.1023,[64149505]=58.0009,[64149507]=8.4699,[64149509]=0.123783,[64149888]=44.1478,[64149890]=46.4391,[64149891]=35.3464,[64149892]=17.2223,[64149893]=18.5671,[64149912]=42.6169,[64149913]=13.0542,[64149914]=5.53379,[64149917]=18.9167,[64149936]=47.9531,[64149937]=26.3134,[64149938]=64.6117,[64149939]=39.1752,[64149940]=9.68346,[64149962]=18.9258,[64149963]=47.9716,[64149964]=20.8572,[64152576]=10.8214,[64152960]=5.61645,[64153344]=13.553,[64153368]=13.684,[64153395]=28.9434,[64153396]=3.52365,[64153420]=42.0918,[64154113]=57.284,[64154116]=1.98337,[64154117]=38.1852,[64154496]=53.9534,[64154499]=6.90941,[64154520]=32.706,[64154523]=4.64447,[64154525]=4.58489,[64154547]=2.13151,[64154570]=1.46497,[64154572]=8.20023,[64157568]=-9.50879,[64157570]=0.638599,[64157573]=-17.0591,[64157955]=4.88284,[64157957]=17.7568,[64157976]=-2.00073,[64157979]=11.0333,[64158026]=-47.0034,[64159104]=-311.584,[64159106]=-59.5297,[64159107]=-5.69144,[64159108]=-51.9974,[64159109]=-34.9788,[64159130]=2.19851,[64159132]=-42.6294,[64159152]=6.81602,[64159154]=19.9437,[64159155]=0.568476,[64159180]=-25.186,[64162176]=-9.39503,[64162177]=12.1292,[64162227]=-21.8955,[64162564]=16.7019,[64162565]=6.82148,[64162584]=3.01422,[64162588]=-7.29552,[64162609]=25.3099,[64162612]=-58.7148,[64162635]=18.4405,[64162636]=2.49926,[64162944]=2.36721,[64162946]=-0.893194,[64162996]=8.74415,[64163018]=9.66274,[64163019]=-53.2382,[64163329]=8.55812,[64163330]=-74.8513,[64163332]=-42.463,[64163333]=-12.0654,[64163352]=-33.9077,[64163402]=5.80838,[64163403]=-9.93503,[64163712]=11.3005,[64163713]=17.8005,[64163714]=-9.46113,[64163715]=-21.4065,[64163716]=1.45337,[64163717]=-7.33655,[64163736]=-15.7881,[64163737]=-41.2515,[64163738]=-141.764,[64163740]=-2.60934,[64163741]=-2.72603,[64163760]=7.60754,[64163761]=-13.5477,[64163762]=23.9216,[64163763]=0.150078,[64163764]=12.2134,[64163765]=-4.70675,[64163786]=-8.10238,[64163787]=-39.6832,[64163788]=-12.6145,[64166400]=-8.46986,[64166402]=-10.4096,[64166405]=-2.04524,[64166424]=-15.7109,[64166425]=2.76987,[64166451]=-2.57731,[64166784]=-30.5573,[64166785]=-51.0749,[64166786]=-5.69279,[64166788]=-3.38556,[64166789]=-54.3489,[64166812]=-1.0025,[64166835]=-6.23117,[64167168]=-65.3875,[64167169]=-34.7498,[64167170]=-69.1245,[64167171]=-0.386481,[64167172]=-65.4608,[64167173]=-37.468,[64167192]=-14.8465,[64167194]=-9.7478,[64167216]=-2.75487,[64167217]=-17.5599,[64167218]=-5.68431,[64167219]=2.58246,[64167221]=-1.03515,[64167242]=-4.45206,[64167243]=-9.12972,[64167244]=-2.78188,[64167552]=-0.703258,[64167627]=-2.69195,[64167628]=-4.69858,[64167936]=-0.49974,[64167937]=-27.9519,[64167938]=-14.4466,[64167940]=-56.3656,[64167985]=9.22761,[64168320]=-40.8512,[64168321]=-11.598,[64168322]=-36.0465,[64168323]=-51.5001,[64168324]=-58.6722,[64168325]=-30.0247,[64168344]=-10.0272,[64168345]=-0.405419,[64168346]=-27.8399,[64168347]=-5.59815,[64168348]=-38.5071,[64168349]=-8.01853,[64168369]=-11.9539,[64168370]=0.0210199,[64168371]=-4.044,[64168394]=-44.2214,[64168395]=-25.7711,[64168396]=-27.7401,[64185600]=28.7076,[64185604]=-27.0989,[64185672]=1.29174,[64186368]=-0.435396,[64186370]=20.4932,[64186416]=-1.13404,[64186754]=40.9767,[64186800]=-3.17602,[64189443]=15.3749,[64190208]=42.5456,[64190209]=7.00465,[64190283]=4.66498,[64190592]=20.9759,[64190976]=-5.70703,[64190977]=8.34446,[64190981]=3.19,[64191361]=35.8162,[64191363]=13.9094,[64191365]=6.25166,[64191385]=19.7297,[64191386]=11.4859,[64191410]=31.1738,[64191411]=10.497,[64194048]=2.42448,[64194051]=-0.662963,[64194481]=-45.887,[64194483]=-49.8102,[64194504]=2.61363,[64194821]=4.97018,[64194840]=-5.51371,[64194865]=17.557,[64195227]=10.6172,[64195656]=5.59439,[64195969]=2.56406,[64195971]=12.9881,[64195992]=-13.9798,[64195993]=-0.52472,[64195994]=-6.11679,[64195996]=-1.35918,[64195997]=-5.31508,[64196017]=-1.32887,[64196018]=-6.4114,[64199424]=26.6469,[64199427]=8.7563,[64199429]=1.5202,[64199448]=4.88317,[64199451]=-36.9006,[64199453]=-2.29782,[64199476]=-0.568734,[64199499]=-5.76523,[64199500]=0.449904,[64200576]=-17.4082,[64200578]=13.6677,[64200579]=-4.33369,[64200581]=-47.9395,[64200600]=67.523,[64200602]=-0.192163,[64200603]=0.931065,[64200624]=3.39341,[64200626]=5.73341,[64200627]=0.643484,[64200628]=2.42338,[64200629]=-0.80056,[64200650]=-115.634,[64200651]=-362.219,[64200652]=-13.5758,[64203267]=3.60356,[64204032]=59.1904,[64204033]=39.536,[64204034]=1.97592,[64204035]=28.3539,[64204036]=3.22827,[64204037]=15.3592,[64204056]=36.5634,[64204058]=6.64329,[64204060]=25.8027,[64204061]=56.2979,[64204081]=12.3002,[64204082]=4.1741,[64204083]=45.3619,[64204084]=34.053,[64204106]=5.60914,[64204107]=5.07571,[64204108]=29.5219,[64204800]=64.1914,[64204801]=6.48814,[64204803]=7.68352,[64205184]=30.7746,[64205185]=47.4444,[64205186]=-0.372304,[64205187]=1.34208,[64205188]=19.8836,[64205189]=35.9089,[64205208]=28.0247,[64205209]=66.6642,[64205210]=46.5559,[64205211]=0.624915,[64205213]=18.4402,[64205232]=34.7441,[64205233]=70.6598,[64205234]=20.6858,[64205235]=31.4041,[64205236]=26.381,[64205237]=17.4931,[64205258]=-1.83332,[64205259]=20.9115,[64205260]=5.08327,[64208640]=10.6409,[64208641]=9.27866,[64208644]=3.99004,[64208645]=40.8131,[64208664]=28.4245,[64208691]=23.2508,[64208715]=10.8243,[64209408]=96.7192,[64209482]=3.47045,[64209483]=4.06121,[64209792]=31.52,[64209793]=7.67178,[64209794]=23.83,[64209795]=3.86654,[64209796]=1.23171,[64209816]=34.9843,[64209817]=51.285,[64209820]=2.04246,[64209840]=6.958,[64209841]=39.7018,[64209843]=8.24966,[64209844]=9.76073,[64209866]=-8.94934,[64209867]=9.33968,[64209868]=-21.9588,[64213250]=-142.847,[64213251]=-251.584,[64213252]=-4.16143,[64213253]=-56.297,[64213275]=2.67486,[64213299]=-3.64812,[64213324]=-68.0609,[64214400]=-61.7139,[64214402]=-164.057,[64214403]=-157.374,[64214404]=-44.9295,[64214405]=-153.301,[64214426]=-32.2066,[64214427]=-109.892,[64214450]=-539.787,[64214451]=-37.9402,[64214452]=-55.9062,[64214474]=-98.5382,[64214475]=-94.8765,[64214476]=-319.116,[64217856]=-80.1158,[64217857]=-3.79815,[64217858]=-99.4539,[64217859]=-3.05394,[64217860]=-14.6541,[64217861]=6.31862,[64217880]=-12.3186,[64217883]=1.39259,[64217904]=-10.5245,[64217906]=-136.91,[64217907]=-52.7951,[64217909]=-78.5648,[64217930]=-35.0763,[64217931]=-15.2427,[64217932]=-27.7413,[64219008]=-37.2216,[64219009]=-37.3235,[64219010]=-82.077,[64219011]=-7.25562,[64219012]=-10.8247,[64219013]=-30.9251,[64219032]=-9.41643,[64219033]=-16.8212,[64219034]=-43.0033,[64219035]=-32.741,[64219036]=-7.65651,[64219037]=-13.9985,[64219056]=-46.9299,[64219057]=6.56903,[64219058]=-55.7729,[64219060]=-104.721,[64219082]=-83.7061,[64219083]=-26.8842,[64219084]=-28.7033,[64222081]=-15.8849,[64222464]=-20.2056,[64222465]=-13.7622,[64222466]=-114.194,[64222467]=-45.5733,[64222468]=-14.2612,[64222469]=-20.5012,[64222489]=-5.42597,[64222512]=-1.32623,[64222514]=-2.86705,[64222515]=-12.6152,[64222517]=-5.48984,[64222538]=-34.5873,[64222539]=-18.7715,[64222540]=-32.7769,[64223616]=-42.8112,[64223617]=-59.1183,[64223618]=-75.3113,[64223619]=-33.0306,[64223620]=-42.7148,[64223621]=-43.9684,[64223641]=-16.1711,[64223642]=-64.4866,[64223643]=-42.1456,[64223644]=1.54345,[64223664]=-22.1759,[64223665]=-48.3867,[64223666]=-48.0473,[64223667]=-37.9692,[64223668]=-39.3012,[64223669]=-40.5691,[64223690]=-57.7799,[64223691]=-49.3064,[64223692]=-55.5117,[64240971]=-87.1382,[64240973]=26.9472,[64242048]=-10.4705,[64242049]=-55.8401,[64242050]=-41.9419,[64242052]=10.5438,[64242053]=3.65621,[64242072]=6.20725,[64242100]=-13.555,[64242120]=20.7069,[64242123]=-69.4191,[64242125]=9.32331,[64245504]=38.1757,[64245509]=25.9974,[64245530]=12.2315,[64245581]=25.9222,[64246656]=-8.83993,[64246658]=-2.31893,[64246659]=-3.04278,[64246661]=21.6889,[64246681]=11.726,[64246685]=32.5782,[64246704]=1.75161,[64246708]=-14.9279,[64246709]=-5.54684,[64246728]=8.86514,[64246730]=-111.093,[64246731]=-73.7186,[64246732]=0.697292,[64246733]=19.9549,[64250112]=-9.49427,[64250113]=3.83473,[64250136]=1.03096,[64250141]=-0.642356,[64250162]=-3.02561,[64250163]=0.460016,[64250165]=-0.344489,[64250185]=10.639,[64250186]=-17.0414,[64250188]=-5.73788,[64251264]=-11.0186,[64251265]=-6.68389,[64251266]=-23.8691,[64251267]=-11.7255,[64251268]=-14.8526,[64251269]=-3.04599,[64251288]=-13.9836,[64251291]=-25.7424,[64251293]=-4.42603,[64251312]=-25.3146,[64251313]=1.79458,[64251314]=-1.29569,[64251316]=-9.74775,[64251336]=-27.9342,[64251338]=-47.6618,[64251340]=-14.6031,[64251341]=0.83622,[64253954]=-2.08176,[64254339]=1.47288,[64254363]=3.84882,[64254722]=-20.4237,[64254723]=21.2398,[64254724]=-8.51416,[64254725]=-3.65193,[64254773]=-107.382,[64254794]=-0.658738,[64254795]=40.6395,[64254796]=-2.8975,[64255104]=6.11884,[64255107]=17.6115,[64255108]=9.66319,[64255154]=4.89272,[64255488]=1.91203,[64255491]=8.70867,[64255872]=-68.4308,[64255874]=-11.6271,[64255875]=-41.6699,[64255876]=-58.3665,[64255877]=-7.82371,[64255924]=1.7702,[64255946]=-255.349,[64255947]=-34.9861,[64255948]=-168.805,[64258560]=11.3076,[64258944]=18.4695,[64258945]=18.5431,[64258947]=26.0386,[64258949]=13.398,[64259328]=41.4681,[64259329]=22.7383,[64259330]=3.04015,[64259331]=11.4612,[64259332]=18.0114,[64259352]=3.55217,[64259379]=24.7705,[64259402]=0.288867,[64259404]=16.4345,[64260096]=-1.39682,[64260097]=-2.45898,[64260100]=-23.162,[64260101]=-1.67222,[64260170]=-2.74661,[64260480]=18.8508,[64260481]=-2.46708,[64260482]=24.3038,[64260483]=0.14036,[64260484]=-11.2379,[64260485]=0.591991,[64260504]=40.2768,[64260528]=-5.42384,[64260554]=-10.2155,[64260555]=7.89397,[64260556]=0.239297,[64263168]=6.7783,[64263172]=8.57767,[64263556]=8.65858,[64263557]=12.0831,[64263936]=30.0595,[64263937]=7.12109,[64263960]=32.2252,[64263987]=9.0831,[64264012]=3.23291,[64264320]=3.32514,[64264709]=17.8206,[64264779]=-0.994551,[64265088]=-10.1679,[64265089]=0.527739,[64265090]=-7.8257,[64265093]=-2.43799,[64265112]=2.56946,[64265139]=5.15034,[64265163]=8.69488,[64265164]=3.21039,[64267776]=-44.2256,[64267778]=-8.72513,[64267800]=-0.922309,[64268163]=-2.03988,[64268211]=-5.13758,[64268544]=-74.1747,[64268546]=-1.85277,[64268549]=-113.121,[64268572]=-113.838,[64268592]=-70.1952,[64268595]=-92.3467,[64268618]=-186.04,[64268619]=-66.905,[64268620]=-20.038,[64268928]=-150.357,[64268930]=-141.046,[64268980]=-58.0747,[64269312]=-35.7615,[64269316]=-0.724402,[64269317]=-628.837,[64269338]=-77.2447,[64269360]=-74.3713,[64269364]=-3.82237,[64269388]=-51.0253,[64269696]=-100.569,[64269698]=-307.592,[64269699]=-70.1332,[64269700]=-237.74,[64269701]=-129.936,[64269722]=-233.31,[64269724]=8.23689,[64269746]=-78.7086,[64269747]=-17.3397,[64269748]=-29.5053,[64269749]=-12.1757,[64269771]=-79.6971,[64269772]=-576.95,[64272770]=-29.9129,[64272772]=6.60325,[64272773]=-39.0899,[64272792]=-28.7791,[64272793]=-11.5475,[64272795]=-4.55036,[64272819]=0.337793,[64272842]=-36.4006,[64272843]=-48.7088,[64273152]=-44.4158,[64273153]=14.8159,[64273154]=-93.0523,[64273157]=-37.7443,[64273176]=-22.5654,[64273200]=-39.1269,[64273203]=-15.3089,[64273226]=-40.346,[64273227]=-31.7567,[64273228]=-14.597,[64273537]=1.06907,[64273541]=-71.5045,[64273587]=7.33642,[64273610]=-80.1306,[64273920]=-73.863,[64273921]=-49.4897,[64273922]=-55.3391,[64273923]=-70.6001,[64273924]=-83.2661,[64273925]=-36.4808,[64273944]=0.686067,[64273947]=0.676291,[64273968]=-24.2395,[64273969]=-71.1711,[64273970]=-10.9108,[64273971]=-47.0149,[64273994]=-80.5319,[64273995]=13.3992,[64273996]=3.48417,[64274304]=-77.6474,[64274305]=-57.9906,[64274306]=-47.6594,[64274307]=-3.09013,[64274308]=-37.3851,[64274309]=-54.0709,[64274328]=-1.81827,[64274329]=-30.483,[64274331]=-23.0048,[64274332]=-9.39909,[64274352]=-43.549,[64274353]=-10.2613,[64274355]=10.7537,[64274356]=-20.91,[64274378]=-15.5633,[64274379]=-60.8679,[64274380]=-81.8451,[64276992]=6.51935,[64276993]=-27.0736,[64276997]=-38.1231,[64277042]=-16.0497,[64277376]=-12.0018,[64277377]=-43.9598,[64277378]=-45.5079,[64277379]=-30.0517,[64277380]=-45.3285,[64277381]=-8.87031,[64277401]=-29.6241,[64277403]=-44.2911,[64277404]=-29.7639,[64277405]=-35.4194,[64277424]=-45.1273,[64277425]=-21.921,[64277450]=-72.3779,[64277451]=-87.6661,[64277452]=-11.2798,[64277760]=-27.6114,[64277761]=-20.5624,[64277762]=-81.7293,[64277763]=-20.2413,[64277764]=-42.039,[64277765]=-26.7189,[64277784]=-2.27242,[64277785]=-21.4608,[64277786]=-36.812,[64277787]=-4.21463,[64277788]=-12.862,[64277809]=-38.6376,[64277810]=-93.2586,[64277811]=-4.75909,[64277812]=-48.4727,[64277834]=-139.549,[64277835]=-33.0228,[64277836]=-54.9883,[64278144]=-1.70395,[64278145]=-54.1481,[64278146]=-73.452,[64278147]=-15.6358,[64278168]=-38.2578,[64278169]=-21.5762,[64278195]=-4.86583,[64278219]=2.5537,[64278528]=-49.2486,[64278529]=-56.3494,[64278530]=-88.6693,[64278531]=-53.2324,[64278532]=-74.0028,[64278533]=-80.4209,[64278552]=-21.5753,[64278553]=-63.3057,[64278554]=-26.8776,[64278577]=-2.33257,[64278579]=-42.6333,[64278602]=-0.976061,[64278603]=-99.5881,[64278604]=-44.0162,[64278912]=-70.1179,[64278913]=-68.0826,[64278914]=-63.3268,[64278915]=-60.5533,[64278916]=-59.1957,[64278917]=-56.4127,[64278936]=-3.55919,[64278937]=-48.3913,[64278938]=-137.047,[64278939]=-49.7753,[64278940]=-30.043,[64278941]=-82.6347,[64278960]=-8.01645,[64278961]=-34.5596,[64278962]=-110.921,[64278963]=-30.6132,[64278964]=-36.9893,[64278965]=-63.4138,[64278986]=-78.6652,[64278987]=-45.3142,[64278988]=-52.1598,[64295424]=-38.1922,[64295812]=-51.0989,[64296264]=-0.316929,[64296580]=-5.83793,[64296604]=-18.0544,[64296648]=-24.8474,[64296961]=30.5279,[64297344]=-4.4291,[64297345]=-118.986,[64297347]=2.73081,[64297348]=-14.1828,[64297349]=-7.44781,[64297373]=42.5258,[64297392]=4.2312,[64297393]=-295.482,[64297396]=-4.52346,[64297417]=54.6992,[64297418]=11.7077,[64297420]=11.9703,[64297421]=11.7824,[64300107]=12.3129,[64301570]=-40.381,[64301572]=2.40176,[64301593]=-10.0632,[64301595]=-13.1573,[64301953]=-35.8581,[64301954]=-22.1254,[64301955]=-5.62737,[64301957]=30.2337,[64301981]=-1.39187,[64302000]=-11.5864,[64302002]=-29.8318,[64302004]=-0.325509,[64302024]=7.49051,[64302026]=-8.22805,[64305024]=-28.1348,[64305025]=1.54109,[64305072]=-34.9549,[64305408]=0.0933599,[64305410]=-16.7923,[64305413]=0.576406,[64305432]=0.774771,[64305436]=-10.7217,[64305456]=-15.6381,[64305457]=-52.6592,[64305458]=-114.251,[64305459]=-114.216,[64305460]=-80.2965,[64305461]=-47.527,[64305480]=-20.3321,[64305483]=-26.6465,[64305792]=-9.03332,[64305793]=-30.2801,[64306176]=-3.42736,[64306178]=-38.5764,[64306201]=8.16549,[64306224]=-39.4738,[64306251]=-23.7248,[64306253]=4.3975,[64306560]=-8.15186,[64306561]=-1.45742,[64306562]=-11.9192,[64306563]=-34.2637,[64306564]=-0.494488,[64306584]=0.613811,[64306589]=-3.75157,[64306608]=6.50871,[64306611]=-30.6291,[64306632]=-16.7913,[64306634]=-8.68187,[64306636]=-2.81965,[64364928]=12.5274,[64365696]=29.8943,[64366080]=24.0935,[64366084]=23.8023,[64366464]=-24.4646,[64369922]=0.474097,[64369924]=63.4456,[64370309]=20.8439,[64370688]=4.52542,[64370693]=24.2961,[64371072]=16.4038,[64371073]=18.3037,[64371074]=51.2144,[64371077]=58.9423,[64374532]=3.38392,[64375755]=8.3863,[64379141]=85.2073,[64379520]=13.1105,[64379904]=-8.73639,[64379905]=2.07829,[64380288]=2.03649,[64383363]=16.0305,[64383744]=58.6046,[64383749]=-6.56416,[64384512]=38.2513,[64384515]=10.0521,[64384564]=21.0449,[64384897]=10.4934,[64384901]=31.7855,[64387972]=-1.49286,[64387973]=0.525298,[64388352]=2.35555,[64388354]=-2.94504,[64389120]=6.44645,[64389122]=-11.9504,[64389123]=-5.12488,[64389504]=11.6516,[64407168]=1.61692,[64407939]=16.2003,[64410624]=-16.925,[64411008]=2.67541,[64412162]=-5.01393,[64412544]=6.28707,[64412545]=-22.1298,[64415236]=3.77769,[64420608]=47.3169,[64420612]=13.4047,[64421762]=15.0189,[64421764]=2.45108,[64425216]=3.84951,[64425217]=77.4935,[64426368]=2.70464,[64426369]=67.7853,[64426371]=25.5773,[64426372]=9.25164,[64429824]=0.513822,[64429828]=-6.28415,[64430978]=17.7635,[64434432]=3.97952,[64434437]=-19.9884,[64435584]=-19.1236,[64435585]=3.28436,[64435587]=-2.82462,[64435588]=0.100022,[64435589]=12.761,[64435635]=-50.3071,[64435659]=-16.8237,[64435660]=-25.5815,[64439040]=-4.49836,[64439041]=-20.2747,[64439043]=-1.33977,[64440192]=10.9712,[64440194]=15.8212,[64440195]=25.4966,[64440196]=-42.9647,[64440197]=19.5938,[64440243]=9.37235,[64440266]=4.72404,[64440267]=21.1006,[64442882]=-13.5384,[64443648]=4.90458,[64443651]=-39.8491,[64443652]=-15.4284,[64443653]=-15.3027,[64443723]=0.0218999,[64443724]=-0.846344,[64444800]=-19.4685,[64444801]=-4.22446,[64444802]=3.49576,[64444804]=-7.13441,[64444805]=6.05837,[64444824]=-58.3528,[64463232]=15.4401,[64463233]=6.40637,[64463234]=18.446,[64463235]=19.2461,[64463236]=-2.95612,[64463237]=8.00936,[64463304]=5.19567,[64466688]=36.7892,[64466689]=-23.6602,[64466691]=5.41079,[64466692]=-32.8679,[64466693]=2.27247,[64467840]=42.5063,[64467841]=13.9638,[64467842]=13.5097,[64467843]=11.7792,[64467845]=-15.1861,[64467868]=4.3165,[64467912]=29.7703,[64472448]=4.97276,[64472452]=-5.67056,[64472453]=-4.70074,[64475137]=7.60778,[64475520]=82.9388,[64475523]=5.96681,[64475524]=55.5883,[64475904]=19.1022,[64475905]=121.253,[64475907]=174.877,[64475908]=88.6172,[64476677]=28.4117,[64477056]=3.61791,[64477080]=5.75658,[64477084]=7.4674,[64477107]=9.67733,[64477108]=-1.5925,[64479744]=28.3562,[64480128]=23.1309,[64480133]=4.06257,[64480157]=23.0078,[64480181]=24.7044,[64480203]=39.2511,[64480512]=147.169,[64480513]=129.517,[64480515]=125.137,[64480516]=105.748,[64480517]=111.51,[64481280]=49.7507,[64481281]=13.6537,[64481282]=4.05569,[64481283]=13.0699,[64481355]=17.6639,[64481664]=29.4898,[64481669]=9.91309,[64484736]=-0.144032,[64485120]=19.7343,[64485888]=26.2265,[64485889]=-3.22637,[64486272]=0.888629,[64489348]=-50.9563,[64489728]=55.3484,[64489729]=61.4639,[64489731]=78.0317,[64489733]=55.417,[64489752]=29.8604,[64490113]=-18.8509,[64490116]=-63.3594,[64490117]=-23.9693,[64490496]=-5.2914,[64490498]=-410.298,[64490520]=-18.8849,[64490547]=1.74449,[64490882]=2.75173,[64490883]=13.8254,[64490907]=8.3074,[64490908]=0.418441,[64490909]=5.08601,[64490931]=-4.42819,[64490933]=-6.70652,[64490954]=-556.543,[64490955]=-0.580378,[64490956]=-6.77107,[64493568]=0.959485,[64493952]=0.909125,[64494336]=34.3441,[64494337]=47.2392,[64494340]=25.2165,[64494384]=21.671,[64494388]=5.94301,[64494411]=-1.0762,[64494412]=4.92609,[64494720]=-27.2274,[64494721]=-10.2968,[64494722]=16.317,[64495104]=-17.7194,[64495105]=2.02836,[64495107]=-71.6977,[64495108]=-20.0086,[64495489]=-13.1081,[64495490]=11.5484,[64495491]=-13.6029,[64495492]=-29.462,[64495493]=-37.3954,[64495516]=-0.337014,[64495539]=-17.1152,[64495540]=4.29667,[64495562]=27.1022,[64498176]=5.93128,[64498560]=0.152812,[64498562]=-34.5392,[64498564]=-16.5238,[64498944]=-2.14931,[64498945]=-10.3734,[64498947]=-5.80747,[64498949]=9.94068,[64498995]=-5.23846,[64499019]=-2.19796,[64499328]=-28.5337,[64499329]=-0.118938,[64499712]=-4.24207,[64499713]=-12.2606,[64499714]=-19.005,[64499715]=-26.2886,[64499716]=-1.62128,[64499741]=-4.97929,[64500097]=-1.07164,[64500098]=-1.13959,[64500099]=-18.7999,[64500101]=-14.0577,[64500124]=0.30391,[64500148]=-1.75826,[64500149]=5.48415,[64500171]=-11.5162,[64517380]=44.459,[64517424]=38.533,[64517448]=15.2287,[64518528]=4.86277,[64518529]=-100.216,[64518532]=-0.192581,[64521988]=52.2207,[64522008]=40.8615,[64522368]=10.9889,[64522752]=-0.961136,[64522755]=31.5135,[64522800]=-9.63546,[64523137]=-4.41962,[64523138]=-89.1561,[64523140]=6.6706,[64523141]=4.28594,[64526208]=2.57407,[64526640]=-16.4403,[64526641]=1.70118,[64526977]=8.41662,[64527024]=-39.7586,[64527362]=-1.63433,[64527365]=7.34027,[64527744]=15.9354,[64527746]=-7.20816,[64527747]=-3.3503,[64527792]=2.31058,[64530818]=2.11623,[64531200]=99.1204,[64531201]=125.05,[64531203]=46.136,[64531204]=124.102,[64531205]=78.3406,[64532352]=-37.8915,[64532353]=-32.2919,[64532354]=-26.502,[64532355]=-18.3802,[64532356]=-145.283,[64532357]=11.0105,[64532403]=-2.34423,[64532426]=-19.7776,[64535808]=61.0087,[64535809]=43.1967,[64535810]=6.66576,[64535811]=50.9093,[64535812]=29.9015,[64535813]=76.3581,[64536580]=-4.82217,[64536960]=86.8265,[64536961]=24.9608,[64536962]=12.1842,[64536963]=-12.3866,[64536964]=5.28651,[64536965]=43.6148,[64540416]=-1.31977,[64540417]=-0.0145183,[64540419]=-0.30741,[64540420]=6.42801,[64541568]=12.8667,[64541569]=21.9604,[64541570]=-4.9148,[64541571]=6.90943,[64541573]=27.0594,[64545024]=-10.4178,[64545025]=-28.5836,[64545028]=-104.525,[64545029]=-19.7222,[64545048]=7.63919,[64545073]=-3.94511,[64545099]=0.367249,[64545408]=-10.2572,[64546176]=-88.4044,[64546177]=-74.2482,[64546178]=-112.863,[64546179]=-80.0883,[64546180]=-71.8211,[64546181]=-88.5109,[64546200]=-7.41569,[64546201]=-65.4634,[64546202]=-82.7669,[64546204]=-50.9494,[64546224]=-63.2077,[64546226]=-93.6875,[64546227]=0.45905,[64546250]=25.1501,[64549632]=-21.9222,[64549633]=-45.0033,[64549634]=-59.7302,[64549635]=-30.0799,[64549636]=-8.60999,[64549683]=-1.90487,[64550784]=-15.177,[64550785]=-10.2776,[64550786]=-87.6793,[64550787]=-22.3506,[64550788]=-2.71813,[64550789]=-30.1697,[64550808]=-0.650318,[64550809]=-9.49598,[64550810]=-77.6913,[64550832]=-71.9615,[64550833]=-8.20795,[64550835]=-8.56613,[64550836]=4.06146,[64550837]=-28.7261,[64550858]=-25.0255,[64550859]=0.616494,[64550860]=-41.2182,[64554240]=-18.506,[64554241]=-19.7395,[64554242]=-32.8163,[64554243]=-11.8367,[64554244]=-14.4082,[64554245]=-4.94364,[64555392]=-36.9488,[64555393]=-28.4662,[64555394]=-68.2575,[64555395]=-31.2238,[64555396]=-60.6361,[64555397]=-23.2542,[64555416]=-53.5651,[64555419]=-55.9416,[64555420]=-16.6902,[64555421]=-18.385,[64555440]=-13.5974,[64555441]=-2.57684,[64555442]=-26.1889,[64555443]=-24.8621,[64555466]=-52.1046,[64555467]=-3.03541,[64555468]=-4.14808,[64573824]=-63.7052,[64573825]=-82.1416,[64573826]=-85.5165,[64573827]=-36.2605,[64573828]=19.9366,[64573829]=-12.4172,[64573872]=2.18191,[64573877]=-88.6574,[64573896]=-16.1411,[64573898]=-21.1116,[64573899]=-4.78856,[64573900]=-19.0574,[64577280]=23.7164,[64577281]=3.66036,[64577328]=15.3329,[64577352]=3.42396,[64578432]=3.5167,[64578433]=-0.608283,[64578435]=-101.109,[64578436]=-7.1678,[64578437]=-1.40425,[64578456]=-10.2678,[64578457]=7.58016,[64578458]=1.06405,[64578461]=-127.552,[64578485]=40.6137,[64578506]=-6.16947,[64581893]=-10.7801,[64581915]=-2.16825,[64583040]=-18.0016,[64583041]=-13.0775,[64583042]=-13.0006,[64583043]=-14.4574,[64583045]=10.3257,[64583064]=-0.692801,[64583065]=-23.4856,[64583066]=-2.52842,[64583068]=-4.00091,[64583088]=8.1029,[64583089]=-2.74934,[64583112]=-10.8923,[64583113]=12.7898,[64585728]=46.5077,[64585731]=8.58154,[64586113]=23.3328,[64586116]=-5.8892,[64586117]=64.5504,[64586496]=35.025,[64586499]=27.6623,[64586570]=-12.0342,[64586880]=20.4979,[64587266]=-131.83,[64587267]=-59.5312,[64587648]=2.56786,[64587652]=-48.4134,[64587653]=-0.890581,[64590336]=20.6806,[64590339]=8.6823,[64590720]=10.419,[64590721]=48.4506,[64590724]=13.3234,[64591104]=34.9525,[64591105]=8.16536,[64591106]=-17.4695,[64591107]=46.5942,[64591108]=12.4979,[64591109]=60.9131,[64591488]=32.5614,[64591492]=-6.54623,[64591872]=59.1286,[64591873]=20.6846,[64591875]=-13.618,[64591898]=7.527,[64592257]=5.2719,[64592259]=2.33514,[64592261]=28.1686,[64595329]=3.75537,[64595331]=4.80496,[64595332]=-0.325831,[64595713]=-15.4606,[64596480]=3.45454,[64596484]=-0.396661,[64596864]=40.183,[64596867]=-13.1979,[64599937]=-9.65755,[64600320]=2.7748,[64600322]=-83.1854,[64600704]=-7.81884,[64601088]=-65.5551,[64601089]=-67.6663,[64601091]=-55.7946,[64601092]=-31.1401,[64601112]=-48.2693,[64601113]=-29.9268,[64601139]=13.495,[64601140]=7.38351,[64601163]=29.2763,[64601472]=-39.8791,[64601473]=-163.981,[64601474]=-53.1007,[64601477]=-75.5386,[64601496]=-52.4231,[64601501]=-13.3949,[64601546]=42.3579,[64601547]=-4.4748,[64604160]=2.47257,[64604544]=-65.8769,[64604545]=4.47029,[64604546]=-35.3331,[64604547]=-47.9671,[64604549]=1.75644,[64604595]=0.521689,[64604928]=-10.7762,[64604929]=-16.2138,[64604930]=-34.6213,[64604931]=-6.32101,[64604932]=-38.2968,[64604933]=-1.83268,[64604957]=-2.5157,[64604976]=-0.876642,[64605004]=3.4629,[64605312]=9.13789,[64605313]=-9.51723,[64605314]=-11.1356,[64605696]=-32.6761,[64605697]=-53.1596,[64605698]=11.7636,[64605699]=-68.0245,[64605700]=-69.7807,[64605701]=-39.0941,[64605721]=-76.2666,[64605723]=-73.0999,[64605725]=-29.824,[64605744]=-7.04021,[64605770]=44.9672,[64605772]=-9.52632,[64606080]=-39.7416,[64606081]=-60.461,[64606082]=-78.2874,[64606083]=-53.2647,[64606084]=-43.2239,[64606085]=-19.656,[64606104]=-29.251,[64606105]=0.293423,[64606106]=2.70816,[64606109]=-9.24284,[64606128]=-65.347,[64606129]=1.14301,[64606130]=-22.0094,[64606131]=-84.2485,[64606132]=-40.7669,[64608768]=-11.52,[64608769]=0.824656,[64608770]=-1.75288,[64608792]=-36.7972,[64608794]=-1.5268,[64609152]=-69.1006,[64609154]=-58.8767,[64609155]=-15.1512,[64609156]=-44.3412,[64609157]=-13.1156,[64609205]=-75.2302,[64609537]=-0.999534,[64609539]=-17.4034,[64609560]=-7.97425,[64609584]=-3.85535,[64609587]=-1.54475,[64609610]=-4.41717,[64609611]=-0.975156,[64609920]=-4.17092,[64609921]=-21.7492,[64609924]=-5.36134,[64609945]=6.13575,[64609971]=2.92808,[64610304]=-36.7787,[64610305]=-33.3917,[64610306]=-24.7091,[64610307]=-62.6482,[64610308]=-11.1063,[64610309]=-58.0884,[64610330]=-43.2697,[64610355]=-0.174135,[64610688]=-31.5151,[64610689]=-65.9897,[64610690]=-36.664,[64610691]=-9.27331,[64610692]=-37.31,[64610693]=-59.36,[64610712]=-13.9973,[64610716]=-26.1897,[64610717]=-10.6204,[64610736]=6.22824,[64610762]=-23.7862,[64610763]=-12.7994,[64610764]=-29.9433,[64628736]=-15.3564,[64628737]=-19.892,[64628784]=-0.696205,[64629120]=-120.235,[64629121]=-15.263,[64629168]=-6.88306,[64629170]=-67.2259,[64632192]=-2.25816,[64632240]=0.339486,[64632576]=15.0946,[64632965]=-29.5876,[64633344]=-1.42281,[64633345]=-7.05113,[64633368]=16.2392,[64633393]=-0.202745,[64633394]=-38.6165,[64633728]=-43.7204,[64633731]=-26.6021,[64633732]=-0.378129,[64633777]=-3.33003,[64636824]=0.880824,[64637189]=3.64602,[64637616]=6.88458,[64637952]=-16.4104,[64637953]=-2.48635,[64637976]=-14.7833,[64638336]=-5.08688,[64638337]=-31.1406,[64638338]=-68.3785,[64638339]=-12.8276,[64638340]=-6.37363,[64638341]=0.170184,[64638360]=0.15754,[64638363]=-40.0579,[64697091]=60.3644,[64697856]=-0.440924,[64701312]=91.6911,[64701314]=1.23732,[64701316]=8.74712,[64701317]=26.6232,[64701696]=82.5529,[64701697]=31.0379,[64701699]=7.27561,[64701701]=29.7791,[64701747]=15.5638,[64702464]=81.1237,[64702465]=6.18772,[64702466]=1.86223,[64702848]=32.9249,[64702853]=10.7913,[64707077]=4.05857,[64707147]=0.11517,[64711680]=18.4559,[64711681]=-30.9391,[64712065]=14.7314,[64712066]=45.5575,[64712115]=12.5785,[64712116]=9.97992,[64715136]=7.65722,[64715520]=3.90785,[64716289]=18.6615,[64716290]=5.02896,[64716673]=5.18312,[64716674]=18.676,[64716677]=9.51376,[64716747]=26.3044,[64719365]=7.25101,[64719745]=11.8638,[64719768]=1.36309,[64720128]=1.71286,[64720132]=-1.0215,[64720133]=-11.0705,[64720202]=-30.2072,[64720204]=2.04599,[64720896]=0.630744,[64720946]=0.797298,[64720947]=2.98239,[64721280]=-28.373,[64721282]=-2.39177,[64721285]=-2.00874,[64721355]=-24.9678,[64738948]=19.0416,[64739712]=-16.3767,[64739715]=-12.7727,[64743219]=-0.0497495,[64743552]=14.3586,[64743938]=11.7916,[64747392]=3.34091,[64747776]=-2.77492,[64748929]=-2.63592,[64748930]=10.5816,[64748976]=-0.39513,[64752384]=34.7477,[64752388]=19.6567,[64753536]=31.0366,[64753540]=-0.00364976,[64756992]=85.8807,[64756993]=11.0521,[64756995]=41.3639,[64756997]=22.4755,[64758144]=82.6963,[64758145]=11.3337,[64758149]=9.01285,[64761603]=17.9227,[64761604]=15.1238,[64761605]=5.14872,[64766211]=30.5443,[64766282]=-1.73444,[64767360]=-531.017,[64767361]=-27.0225,[64767362]=-175.531,[64767363]=-68.3606,[64767364]=-0.670101,[64767384]=-156.069,[64767434]=-34.88,[64767435]=-50.0103,[64770816]=7.05612,[64770820]=5.36174,[64770821]=2.95084,[64771968]=19.129,[64771969]=9.73783,[64771970]=-3.92998,[64771971]=-60.4176,[64771972]=-43.8202,[64772042]=-41.1019,[64775424]=0.667868,[64775425]=2.88325,[64775427]=11.4055,[64775448]=0.958236,[64775498]=-42.4429,[64776577]=-39.4155,[64776579]=-5.68512,[64776580]=-0.12125,[64776581]=4.06239,[64776650]=-51.59,[64793856]=0.76902,[64793860]=10.7514,[64795009]=-20.574,[64795011]=-18.2359,[64795013]=-12.6736,[64795084]=21.998,[64798465]=-2.50223,[64798466]=-3.82447,[64799232]=0.349209,[64799619]=34.2694,[64799620]=-25.0436,[64799621]=30.8266,[64799664]=12.8559,[64803072]=-2.84467,[64803074]=-10.7703,[64803075]=2.00792,[64803076]=1.83692,[64804225]=-16.1923,[64804226]=5.22724,[64804227]=-14.9881,[64804228]=-33.6601,[64804229]=-7.25465,[64807299]=70.6678,[64807301]=6.39384,[64807680]=86.8448,[64807681]=49.8205,[64807683]=93.6782,[64807684]=59.5326,[64807685]=103.326,[64808448]=-0.529794,[64808449]=5.23321,[64808451]=2.68141,[64808833]=3.61321,[64808837]=-2.48571,[64811520]=36.9665,[64811525]=7.07489,[64811906]=19.8079,[64811907]=2.74954,[64811908]=16.915,[64811909]=30.6652,[64812288]=98.6527,[64812289]=87.3251,[64812291]=41.9674,[64812293]=92.0189,[64812672]=10.7832,[64813056]=3.54796,[64813057]=51.3167,[64813058]=1.97348,[64813060]=1.58251,[64813444]=-13.9312,[64816513]=9.16807,[64817668]=3.8097,[64817669]=2.74802,[64818049]=6.21472,[64821120]=-22.3626,[64821122]=-110.058,[64821171]=-4.28291,[64821504]=7.33992,[64821505]=30.5269,[64821507]=37.7486,[64821508]=-8.97197,[64821528]=-131.245,[64821888]=-38.9679,[64821962]=12.3531,[64822272]=-2.46755,[64822274]=-838.09,[64822656]=-43.7139,[64822658]=-27.4578,[64822659]=-13.6896,[64822660]=-39.0346,[64822661]=3.62994,[64822680]=11.7699,[64822707]=17.2541,[64825344]=3.19757,[64825728]=9.05936,[64825752]=-25.8471,[64826112]=31.2834,[64826113]=40.8411,[64826115]=-1.5371,[64826116]=71.2596,[64826117]=18.2588,[64826136]=26.0529,[64826161]=33.8514,[64826497]=2.86212,[64826880]=0.104786,[64826882]=16.3404,[64826885]=-33.3328,[64826954]=13.4615,[64827265]=-1.93934,[64827266]=-25.936,[64827267]=11.8848,[64827268]=-6.48947,[64827269]=-0.933625,[64827291]=6.89673,[64827292]=-3.32233,[64827312]=7.2468,[64827316]=8.14553,[64827317]=4.46728,[64827338]=12.0083,[64830003]=-17.2778,[64830337]=-0.587387,[64830338]=-9.09715,[64830340]=0.0345656,[64830341]=6.6425,[64830360]=-10.6494,[64830361]=-2.33274,[64830411]=-1.61771,[64830720]=15.2469,[64830724]=-7.4196,[64830725]=4.2793,[64830745]=21.286,[64830747]=-0.999661,[64830768]=-7.28365,[64830771]=0.494969,[64831104]=-8.58158,[64831108]=-28.7817,[64831153]=-51.2434,[64831488]=-32.7511,[64831491]=8.84214,[64831536]=2.4533,[64831539]=-2.70198,[64831872]=-10.4773,[64831873]=-58.255,[64831874]=-13.8902,[64831875]=-3.15967,[64831876]=-33.7298,[64831877]=-53.0694,[64831896]=3.6533,[64831899]=-6.82517,[64831901]=-29.5425,[64831946]=-3.82032,[64831947]=-0.274471,[64848770]=-5.5087,[64849152]=5.61168,[64849155]=44.496,[64849176]=-63.3792,[64849177]=-13.0787,[64849923]=23.5456,[64849924]=3.2939,[64850308]=-3.70131,[64850328]=-17.9776,[64850352]=9.96634,[64853424]=12.7597,[64853760]=42.7344,[64853808]=46.6077,[64853813]=35.0929,[64854145]=20.7165,[64854529]=26.3014,[64854532]=10.139,[64854552]=-76.9795,[64854913]=27.4917,[64854915]=32.5983,[64854916]=10.3122,[64854917]=6.65993,[64857600]=1.98729,[64857984]=1.56427,[64857987]=1.88745,[64857988]=-4.25058,[64858369]=11.479,[64858370]=-6.11359,[64858371]=14.6622,[64858372]=24.1522,[64858373]=19.5883,[64858392]=8.00129,[64858416]=-0.983232,[64858800]=-37.1382,[64859137]=11.601,[64859139]=1.57123,[64859140]=-0.6992,[64859160]=-2.98552,[64859520]=-5.45184,[64859521]=-7.99805,[64859522]=-9.09598,[64859523]=-0.748318,[64859525]=-17.5475,[64862976]=34.5496,[64862977]=5.6031,[64862979]=21.2013,[64862980]=-81.7552,[64864128]=3.94593,[64864129]=8.81771,[64864130]=7.02883,[64864131]=-7.0967,[64864132]=-22.7166,[64864133]=12.8871,[64867584]=66.8112,[64867585]=58.7787,[64867586]=1.11283,[64867587]=37.4254,[64867588]=10.9707,[64867589]=30.838,[64868352]=16.9156,[64868736]=57.6511,[64868737]=47.7064,[64868738]=11.0904,[64868739]=23.2468,[64868740]=15.6106,[64868741]=36.707,[64868811]=-4.61939,[64872192]=22.6306,[64872193]=6.66438,[64872195]=14.3148,[64872196]=4.40975,[64872244]=18.8689,[64872960]=47.8536,[64873344]=23.6885,[64873346]=-7.10124,[64873347]=2.98731,[64873348]=-8.80991,[64876800]=-66.9811,[64876801]=-122.442,[64876802]=-49.3612,[64876804]=-5.90874,[64876805]=-53.1715,[64876849]=12.7933,[64877570]=35.8448,[64877952]=-352.295,[64877953]=-130.312,[64877954]=-151.196,[64877955]=-187.035,[64877956]=-256.592,[64877957]=-204.521,[64877980]=-2.47665,[64878004]=-47.6392,[64878026]=-124.138,[64878027]=-40.9045,[64881408]=-55.5667,[64881409]=-1.6837,[64881411]=0.342901,[64881412]=15.7334,[64881413]=-28.5675,[64881432]=16.8977,[64881456]=-33.0327,[64881459]=0.0997464,[64882176]=-24.35,[64882252]=0.417833,[64882560]=-31.1814,[64882561]=-50.5812,[64882562]=-74.9221,[64882563]=-15.8549,[64882564]=-25.7387,[64882565]=-56.9756,[64882584]=-10.0352,[64882585]=-28.5467,[64882586]=0.240815,[64882587]=-5.81321,[64882609]=17.3087,[64882610]=-68.3887,[64882611]=-4.68662,[64882612]=-21.1041,[64882613]=8.88911,[64882634]=-71.2947,[64882635]=-68.9303,[64882636]=-14.6958,[64886016]=-24.239,[64886017]=-11.8041,[64886018]=-11.435,[64886019]=-9.56834,[64886020]=-20.4647,[64886021]=-14.0904,[64886040]=-15.5604,[64886043]=-30.4655,[64886064]=-1.75134,[64886091]=-0.351188,[64886784]=-14.1423,[64887168]=-63.5093,[64887169]=-75.2281,[64887170]=-42.508,[64887171]=-71.2824,[64887172]=-45.9655,[64887173]=-66.3678,[64887192]=-75.5394,[64887193]=-1.51032,[64887196]=-31.9824,[64887197]=-0.516097,[64887216]=-35.1383,[64887217]=-39.8396,[64887218]=-43.1263,[64887219]=-7.65527,[64887220]=-59.7105,[64887221]=1.6195,[64887242]=-24.91,[64887243]=-32.7771,[64887244]=-27.6682,[64904453]=-64.2551,[64904472]=20.9201,[64905600]=-14.5339,[64905601]=-72.557,[64905602]=-20.4432,[64905604]=-70.9899,[64905605]=-59.0006,[64905624]=-675.121,[64905625]=10.5014,[64905626]=-19.8108,[64905628]=-170.509,[64905650]=7.55488,[64905651]=16.2764,[64905653]=12.0742,[64905673]=27.6591,[64905675]=33.52,[64909056]=0.554265,[64909057]=8.37279,[64909104]=33.0734,[64910208]=-0.338454,[64910209]=-2.49993,[64910210]=56.5712,[64910211]=10.8136,[64910212]=-12.9776,[64910213]=12.0425,[64910232]=-5.63551,[64910233]=34.4928,[64910234]=-39.8918,[64910236]=-14.8451,[64910237]=13.4398,[64910256]=15.5148,[64910259]=7.26467,[64910284]=16.263,[64911360]=1.70318,[64911362]=6.40055,[64911384]=2.23088,[64911432]=7.80819,[64913664]=-5.09451,[64913665]=-11.4799,[64913669]=-1.12766,[64913688]=-13.1611,[64913712]=-11.5892,[64913713]=1.95715,[64913739]=0.738286,[64914816]=-22.3561,[64914817]=-11.6761,[64914818]=-46.2273,[64914819]=-60.2736,[64914820]=-27.8999,[64914821]=-11.8063,[64914840]=-23.5439,[64914841]=-5.76897,[64914842]=-19.4681,[64914843]=-8.9887,[64914845]=-6.77596,[64914864]=-31.1954,[64914865]=-8.63814,[64914866]=-35.3233,[64914867]=-29.6799,[64914868]=-14.5721,[64914869]=13.1083,[64914888]=-5.296,[64917507]=4.92956,[64917889]=2.98986,[64917890]=-0.32743,[64917893]=8.85504,[64918272]=-12.2254,[64918275]=-0.941006,[64918277]=29.0233,[64918661]=3.07811,[64919040]=-38.2923,[64919041]=2.21017,[64919042]=-33.1671,[64919043]=-10.447,[64919044]=-76.6253,[64919045]=4.02759,[64922112]=33.7564,[64922117]=3.93442,[64922496]=16.7033,[64922498]=4.39205,[64922499]=19.8369,[64922500]=17.4537,[64922501]=-0.193255,[64922880]=41.3725,[64922882]=7.72038,[64922884]=-2.1576,[64922885]=67.8552,[64923264]=-8.59362,[64923269]=-6.61193,[64923648]=6.0779,[64923649]=24.0467,[64923650]=-17.5349,[64923651]=7.03951,[64924032]=15.3173,[64924033]=0.067613,[64924035]=-0.19866,[64924036]=-20.9553,[64924037]=30.3514,[64927105]=58.371,[64927106]=1.14798,[64927488]=19.3368,[64927489]=3.92467,[64927492]=3.83866,[64927873]=2.58057,[64928256]=23.8949,[64928257]=3.96899,[64928640]=-2.68528,[64928641]=7.49612,[64928642]=-31.5448,[64928644]=7.39062,[64928645]=10.9709,[64931329]=3.48594,[64931352]=-6.70139,[64931403]=-7.84763,[64931717]=-0.459571,[64931736]=0.358835,[64931739]=-18.0787,[64932096]=-125.323,[64932098]=-116.034,[64932099]=-83.7405,[64932101]=-6.07056,[64932125]=0.582238,[64932147]=-63.785,[64932480]=-105.88,[64932864]=-70.8072,[64932865]=2.27225,[64932866]=-128.219,[64932867]=-137.82,[64932868]=-274.055,[64932938]=-1.16403,[64932939]=-3.43581,[64933248]=-52.6318,[64933249]=-15.2093,[64933250]=-298.894,[64933251]=-150.575,[64933252]=-130.403,[64933253]=-438.309,[64933272]=-244.496,[64933274]=-108.556,[64933275]=-19.9369,[64933299]=4.28341,[64933323]=2.53353,[64933324]=-136.646,[64935936]=-7.80675,[64935937]=-8.0115,[64935939]=-11.4253,[64936320]=10.9063,[64936324]=-50.7684,[64936325]=-7.47644,[64936395]=2.45193,[64936704]=-68.7034,[64936705]=-0.586464,[64936706]=-9.63292,[64936707]=-26.7464,[64936709]=-59.8663,[64936728]=-18.5423,[64936779]=-0.0421939,[64936780]=-0.403812,[64937088]=8.51161,[64937089]=-23.2189,[64937091]=-109.42,[64937092]=-52.9096,[64937112]=-27.1724,[64937140]=0.492645,[64937141]=4.89051,[64937164]=4.33386,[64937472]=-63.321,[64937473]=-8.92571,[64937474]=-80.0137,[64937475]=-62.5596,[64937476]=-41.0479,[64937477]=-70.0851,[64937498]=16.2742,[64937520]=2.9359,[64937546]=-28.3992,[64937547]=-16.4022,[64937856]=-37.2969,[64937857]=-19.1534,[64937858]=-54.7168,[64937859]=-12.2206,[64937860]=-57.1733,[64937861]=-44.4595,[64937880]=-7.94613,[64937885]=-6.81149,[64937904]=1.97469,[64937909]=-3.94347,[64937930]=-94.3274,[64937931]=-22.0144,[64937932]=-10.2843,[64940544]=-24.7699,[64940545]=-30.5987,[64940546]=-0.227642,[64940549]=-7.65153,[64940928]=-26.5253,[64940929]=-60.7834,[64940930]=-57.4643,[64940931]=-74.1269,[64940932]=-59.731,[64940933]=-24.5658,[64940952]=1.66208,[64940953]=-0.71733,[64940954]=-1.35173,[64940956]=-34.393,[64941002]=-32.591,[64941003]=-0.858203,[64941312]=-135.77,[64941313]=-137.786,[64941314]=-31.8046,[64941315]=-32.5297,[64941316]=-51.4457,[64941317]=-10.945,[64941336]=2.42965,[64941360]=-7.11299,[64941363]=-23.7747,[64941386]=-2.70394,[64941387]=-33.3414,[64941388]=-6.98406,[64941697]=-4.39011,[64941698]=-98.4006,[64941699]=-61.8836,[64941700]=-28.0906,[64941720]=-29.5667,[64941721]=-34.7312,[64941745]=-47.8966,[64942080]=-55.8792,[64942081]=-62.5441,[64942082]=-64.891,[64942083]=-62.788,[64942084]=-61.5419,[64942085]=-65.1417,[64942104]=-20.9844,[64942107]=-3.58975,[64942129]=-6.75527,[64942131]=-48.2821,[64942132]=-4.9658,[64942155]=-2.88891,[64942464]=-64.819,[64942465]=-79.534,[64942466]=-72.8573,[64942467]=-70.8796,[64942468]=-111.218,[64942469]=-99.1797,[64942488]=-64.3808,[64942489]=-0.277431,[64942492]=-3.15681,[64942493]=-46.1854,[64942515]=-12.4904,[64942517]=-0.538113,[64942538]=-2.28501,[64942539]=-0.234247,[64942540]=-93.4676,[64959024]=-67.1291,[64959361]=-35.5501,[64960128]=-36.0061,[64960152]=-36.0014,[64960512]=17.3797,[64960514]=-20.1473,[64960516]=-5.12273,[64960538]=-79.6599,[64960560]=-17.2356,[64960564]=-21.0143,[64960896]=-32.3284,[64960897]=-59.9438,[64960898]=-6.20846,[64960899]=-9.8789,[64960900]=-3.34631,[64960901]=-32.5647,[64960972]=5.87003,[64963968]=2.973,[64963973]=4.21775,[64964016]=11.3044,[64964352]=7.68218,[64964784]=-17.2286,[64964787]=-22.5856,[64965122]=5.91043,[64965124]=11.7519,[64965125]=19.9254,[64965144]=-11.1677,[64965505]=0.112594,[64965506]=32.2786,[64965507]=7.16506,[64965509]=4.62419,[64965528]=6.58128,[64965530]=-40.4643,[64965552]=-6.44007,[64965553]=-27.0624,[64965554]=11.98,[64965555]=-22.7718,[64968576]=1.83552,[64968600]=-51.1655,[64968601]=-14.6769,[64968629]=-34.5707,[64968960]=0.14397,[64968964]=-10.5637,[64968984]=0.0605782,[64968989]=-0.669987,[64969008]=0.0119956,[64969009]=-4.3089,[64969011]=-1.20633,[64969012]=-3.08422,[64969013]=-7.34374,[64969345]=-10.5835,[64969395]=-14.3554,[64969396]=-28.2886,[64969728]=-5.2328,[64969731]=-13.0603,[64969752]=-3.0145,[64969753]=-4.00033,[64970112]=-6.58093,[64970113]=-9.38971,[64970114]=-41.5361,[64970115]=-49.6363,[64970116]=-17.9367,[64970117]=-7.55161,[64970136]=-4.56799,[64970139]=-17.8235,[64970160]=-22.2825,[64970163]=-11.9559,[65028864]=15.7672,[65028865]=17.3288,[65034245]=42.3131,[65047300]=5.76545,[65047301]=28.4659,[65047371]=14.8542,[65052672]=-1.51912,[65074945]=25.8197,[65075016]=12.7004,[65075021]=7.41182,[65075330]=-3.69939,[65075715]=-2.89232,[65076098]=-4.36723,[65079937]=25.4381,[65080320]=-2.56078,[65084160]=20.1683,[65084161]=17.3871,[65084164]=51.8141,[65088768]=63.6674,[65088772]=42.6058,[65088773]=23.0504,[65088844]=8.06893,[65089920]=17.3251,[65093377]=0.735618,[65097984]=-43.9285,[65097985]=13.2293,[65099137]=-589.178,[65099140]=9.58243,[65099161]=-128.941,[65099211]=-15.091,[65102593]=-15.7191,[65102597]=1.52814,[65103747]=38.9411,[65103749]=0.754411,[65103819]=-23.6835,[65107205]=1.7294,[65108352]=-46.9765,[65108354]=-7.4123,[65108357]=-7.60805,[65108426]=8.8939,[65108427]=6.30603,[65125632]=-0.944838,[65125680]=-1.21242,[65126784]=2.21153,[65126785]=2.31545,[65126832]=-4.78171,[65130244]=48.8637,[65130264]=-29.9915,[65130288]=-17.3643,[65130312]=-22.8169,[65131392]=22.5596,[65131393]=-11.8696,[65131394]=-31.0704,[65131395]=33.2677,[65131397]=-5.49673,[65131441]=-2.947,[65136000]=-2.46497,[65136001]=-0.134293,[65136002]=2.05803,[65136004]=-6.95064,[65139456]=54.2989,[65139460]=66.3229,[65139461]=74.5891,[65140225]=0.389615,[65140226]=-2.12002,[65140229]=4.66884,[65143683]=14.2862,[65143731]=8.34363,[65144064]=55.2738,[65144067]=21.4471,[65144069]=16.3671,[65144834]=-0.194667,[65144836]=29.8462,[65148673]=21.5918,[65148675]=81.4117,[65148676]=13.0918,[65149440]=10.9997,[65152896]=-54.5576,[65153280]=85.4938,[65153281]=92.6255,[65153283]=50.914,[65153284]=35.8045,[65154048]=11.8663,[65154052]=-72.4656,[65154072]=5.87986,[65154435]=-3.64409,[65154436]=-29.5403,[65157888]=58.7421,[65157889]=52.3215,[65157891]=62.4418,[65157892]=47.567,[65157963]=6.3309,[65157964]=3.78979,[65158273]=-60.5179,[65158296]=-104.639,[65158656]=-12.668,[65158657]=5.08978,[65158680]=-2.27894,[65158682]=-111.636,[65158683]=-79.6063,[65159040]=-1.95188,[65159043]=-27.2093,[65159044]=-13.8768,[65159064]=-7.65333,[65159069]=-4.60219,[65162112]=0.488412,[65162115]=-9.02368,[65162496]=54.4094,[65162497]=49.2906,[65162498]=1.42,[65162499]=-8.61776,[65162501]=20.8281,[65162520]=1.93946,[65163264]=-30.6527,[65163265]=-12.7447,[65163266]=-0.482615,[65163267]=-42.7093,[65163315]=0.196655,[65163648]=-56.2038,[65163649]=-2.25947,[65163651]=-3.96979,[65163652]=-9.63329,[65163653]=-10.4646,[65180929]=67.085,[65180932]=62.6136,[65180933]=14.5744,[65185536]=23.1475,[65185537]=67.2675,[65185539]=65.7659,[65185540]=47.1724,[65185541]=2.91607,[65185608]=5.43515,[65185612]=6.95107,[65186305]=-117.48,[65186309]=11.3627,[65186352]=4.47313,[65186690]=-18.2266,[65186691]=12.9505,[65186760]=1.4555,[65186765]=-0.406351,[65190147]=6.95067,[65190148]=17.5159,[65190912]=-4.85578,[65190961]=-56.0369,[65190984]=-2.02698,[65191298]=-8.36627,[65194753]=41.7333,[65194755]=51.9675,[65194756]=65.507,[65195906]=-33.776,[65195909]=-14.8107,[65199360]=32.4293,[65199362]=-1.73809,[65199363]=18.8361,[65199364]=57.328,[65199365]=26.5,[65199436]=20.2143,[65200512]=-2.91623,[65200513]=-0.144049,[65200514]=0.998447,[65200515]=0.307323,[65200517]=1.56215,[65200587]=11.2427,[65203968]=0.20808,[65203969]=15.1423,[65203970]=-3.3362,[65203971]=-2.30118,[65203973]=3.60532,[65204019]=0.38489,[65204043]=0.88147,[65205121]=8.55846,[65205122]=13.4797,[65205123]=9.48519,[65208576]=-23.5384,[65208577]=-2.13521,[65208579]=-14.5786,[65208581]=-5.92851,[65208600]=0.370427,[65209728]=-67.141,[65209729]=-119.441,[65209730]=-48.2534,[65209731]=-237.545,[65209732]=-6.27824,[65209733]=-87.4339,[65209753]=-133.768,[65209803]=-31.4393,[65213184]=3.86497,[65213185]=40.6746,[65213187]=-4.70287,[65213188]=52.8487,[65213189]=44.2088,[65213234]=-2.73396,[65214336]=-36.4329,[65214337]=-23.2878,[65214338]=-60.3696,[65214339]=-44.2616,[65214340]=-30.0013,[65214341]=-32.2239,[65214360]=-13.0924,[65214362]=-46.2442,[65214388]=-33.8605,[65214411]=0.630994,[65214412]=-13.6363,[65217793]=-76.3814,[65217795]=-16.8277,[65217796]=13.3611,[65217819]=-0.791256,[65217868]=-7.43621,[65218944]=-61.8109,[65218945]=-64.3375,[65218946]=-51.2791,[65218947]=-40.9327,[65218948]=-32.5477,[65218949]=-57.6881,[65218968]=-0.598267,[65218995]=-0.756403,[65219018]=-23.6461,[65219019]=-6.27066,[65219020]=-51.2211,[65236224]=-1.5645,[65236228]=-2.02776,[65237377]=-7.74321,[65237378]=37.9144,[65237379]=-24.4279,[65237380]=-23.6722,[65237381]=9.7068,[65237400]=-0.151016,[65237425]=-56.5337,[65237429]=12.9743,[65240835]=39.3111,[65240837]=1.59388,[65240857]=15.455,[65240881]=15.4075,[65240904]=1.92877,[65241984]=-75.8708,[65241985]=-34.8766,[65241986]=-100.681,[65241987]=-21.3142,[65241988]=-3.81023,[65241989]=-43.3815,[65242009]=17.9501,[65242033]=-123.559,[65242034]=-10.4008,[65242036]=11.259,[65242056]=-0.192262,[65242057]=-1.93183,[65242058]=1.9105,[65245440]=-3.489,[65245443]=-9.0935,[65245491]=1.85163,[65246592]=-16.0078,[65246593]=-45.8871,[65246594]=-6.19071,[65246595]=-12.4802,[65246596]=-17.3702,[65246597]=-18.6862,[65246619]=-7.39854,[65246620]=-1.16214,[65246640]=-11.7463,[65246642]=-56.1383,[65246644]=-19.2726,[65246668]=-0.76127,[65250053]=69.7837,[65250816]=38.7029,[65254272]=42.1378,[65254277]=25.006,[65254656]=51.5436,[65254658]=1.76857,[65254661]=12.0617,[65255040]=32.0059,[65255425]=4.29345,[65255429]=28.532,[65255808]=15.0916,[65259264]=16.569,[65260032]=-0.395208,[65263872]=17.9939,[65263875]=53.8588,[65264640]=-34.5549,[65264641]=9.3375,[65264643]=7.51648,[65264715]=-25.9492,[65265024]=-28.9929,[65265026]=-417.15,[65265027]=-54.0632,[65265028]=-33.7369,[65265029]=-93.5038,[65265072]=-32.4773,[65267712]=-1.94355,[65267715]=-2.43534,[65267717]=0.719527,[65268097]=-1.28934,[65268100]=-1.02595,[65268147]=0.53371,[65268171]=0.389824,[65268481]=19.0928,[65268484]=-5.04658,[65268866]=-91.586,[65268867]=-32.8364,[65268869]=-87.9057,[65269248]=-51.7004,[65269249]=-8.88547,[65269250]=-56.2273,[65269251]=-16.1305,[65269252]=-13.6073,[65269253]=-4.8185,[65269272]=-13.3402,[65269299]=5.91966,[65269300]=-66.9047,[65269323]=3.17953,[65269632]=-57.5059,[65269633]=-36.093,[65269634]=-28.5081,[65269635]=-27.5319,[65269636]=-47.951,[65269637]=-16.2401,[65269656]=-22.655,[65269659]=-0.785649,[65269681]=5.09399,[65269706]=-29.4066,[65269707]=-5.94724,[65272320]=-1.39191,[65272323]=-2.92784,[65272344]=-13.3198,[65272704]=-7.73362,[65272705]=-55.6359,[65272706]=-13.5548,[65272707]=-1.96582,[65272708]=-0.785985,[65272709]=-23.335,[65272730]=-4.02124,[65273088]=-3.62333,[65273089]=-22.9611,[65273090]=-22.6899,[65273091]=-5.3876,[65273092]=-13.1661,[65273112]=-45.4887,[65273113]=5.78821,[65273138]=-59.7269,[65273139]=-10.3861,[65273856]=-68.8975,[65273857]=-3.93558,[65273858]=-47.2762,[65273859]=-24.4817,[65273860]=-8.25684,[65273880]=-36.5145,[65274240]=-59.6362,[65274241]=-24.9357,[65274242]=-2.50951,[65274243]=-50.5111,[65274244]=-48.1964,[65274245]=-51.3155,[65274264]=-4.94036,[65274290]=-46.7673,[65291520]=-5.76389,[65291904]=4.57439,[65291906]=-5.4626,[65291907]=-2.88429,[65292288]=3.1899,[65292290]=9.91323,[65292292]=7.77186,[65292338]=-3.03587,[65292672]=-58.8909,[65292674]=-102.024,[65292675]=-10.2017,[65292723]=0.312083,[65295744]=-7.65717,[65295745]=36.1387,[65295746]=-11.8977,[65296128]=19.0281,[65296896]=-60.5815,[65296897]=6.9747,[65296898]=-64.7132,[65296900]=-22.5502,[65296901]=-67.8699,[65296949]=-81.8433,[65297280]=-71.5611,[65297281]=-3.92794,[65297282]=-8.30405,[65297283]=-10.0174,[65297284]=-28.202,[65297285]=-42.0515,[65297305]=-5.88973,[65297306]=-2.99961,[65297307]=-46.0657,[65297330]=43.8032,[65300736]=-14.2049,[65300737]=2.85088,[65300741]=-4.19318,[65300784]=1.82214,[65301120]=18.1382,[65301124]=15.93,[65301507]=-1.40519,[65301509]=-42.6844,[65301528]=-11.1863,[65301888]=-38.8494,[65301889]=-11.305,[65301890]=-30.2148,[65301891]=-27.5048,[65301892]=-8.52058,[65301893]=-8.49106,[65301913]=-0.659344,[65301915]=-6.46968,[65301916]=-1.13687,[65301917]=-0.90663,[65301936]=-64.762,[65360331]=6.11181,[65361408]=0.16119,[65361413]=0.0661318,[65364864]=10.7814,[65366016]=12.3552,[65375616]=7.75663,[65379073]=33.1324,[65379148]=18.762,[65379459]=4.36991,[65379841]=3.08745,[65380227]=4.6946,[65384448]=-1.43128,[65384449]=0.891845,[65384833]=-1.51432,[65403265]=6.26121,[65406720]=78.285,[65406721]=20.1437,[65406723]=18.9152,[65407872]=-1.70787,[65410948]=0.0812541,[65411331]=-10.1197,[65412096]=13.571,[65415936]=21.0533,[65415937]=8.67319,[65415940]=34.4089,[65420545]=4.43628,[65420568]=12.5805,[65420619]=15.0586,[65426304]=5.17239,[65429760]=-64.3001,[65430916]=-9.93823,[65430917]=6.21992,[65430936]=-74.2408,[65434371]=-1.25463,[65434372]=32.1289,[65434444]=5.19862,[65435520]=14.9049,[65435521]=6.43384,[65435522]=-49.8645,[65435523]=17.3069,[65435524]=10.1868,[65435596]=7.81598,[65438976]=0.0669485,[65439027]=1.46069,[65439052]=2.50337,[65440128]=4.57155,[65440129]=1.46037,[65440132]=-1.14685,[65440202]=-0.287893,[65440203]=-8.10484,[65440204]=-3.34108,[65458564]=-6.65397,[65458608]=-2.82212,[65458632]=-54.9087,[65462017]=38.6159,[65463168]=17.5491,[65463169]=7.87072,[65463170]=-2.11202,[65463171]=-37.3147,[65463172]=34.3043,[65463173]=-0.182825,[65463240]=1.10121,[65466624]=-63.0281,[65466628]=-10.1209,[65466696]=-44.9445,[65467776]=-6.9921,[65467777]=-18.5955,[65467778]=-29.4493,[65467779]=-6.7563,[65467780]=-6.45548,[65467781]=-5.45912,[65467800]=-0.850833,[65467848]=-0.303241,[65467849]=-1.32629,[65467850]=-4.19339,[65467851]=-2.2057,[65467853]=-22.2252,[65470848]=-1.53691,[65471232]=47.7878,[65475456]=4.07474,[65475459]=8.59179,[65475461]=22.7239,[65475844]=26.7625,[65476608]=21.4707,[65476609]=15.2011,[65476611]=24.4042,[65476992]=2.65294,[65480448]=5.73383,[65481220]=4.87564,[65481600]=7.29452,[65485056]=92.2655,[65485057]=64.2645,[65485059]=-6.87342,[65485060]=10.7717,[65485061]=10.3346,[65486208]=11.1032,[65486211]=-26.6993,[65486212]=-33.3194,[65486232]=-70.7371,[65486260]=-298.47,[65489664]=108.655,[65489665]=-21.7085,[65489667]=13.2385,[65489668]=34.0682,[65489669]=64.3408,[65489739]=56.8173,[65490435]=-14.0626,[65490437]=-32.7184,[65490816]=-12.5061,[65490817]=-60.6352,[65490819]=-3.69433,[65490864]=-2.6749,[65490891]=3.14736,[65493888]=0.222527,[65493889]=-6.90016,[65493912]=0.0394551,[65494273]=42.2121,[65494275]=37.3153,[65494276]=12.8136,[65494277]=5.96286,[65494296]=2.00184,[65494297]=4.38089,[65494323]=9.15077,[65495040]=12.3742,[65495044]=0.666874,[65495069]=-46.1814,[65495424]=8.51507,[65495427]=-17.2979,[65495428]=-2.91163,[65512704]=90.0687,[65512705]=20.9674,[65512707]=19.9513,[65512709]=47.0386,[65512752]=14.8007,[65513472]=13.7477,[65513856]=-10.4958,[65513857]=1.47919,[65513859]=-44.8991,[65513860]=-8.03205,[65513904]=1.88631,[65516953]=10.1202,[65517312]=96.6083,[65517360]=42.9263,[65518083]=17.457,[65518104]=4.07211,[65518465]=33.1181,[65518466]=7.12987,[65518467]=5.17838,[65518469]=6.67456,[65518488]=2.44251,[65518517]=3.94673,[65521536]=-18.4621,[65521612]=-1.18863,[65521920]=26.9718,[65521923]=9.65663,[65521924]=1.03209,[65521944]=15.5701,[65522304]=-0.964385,[65522305]=-2.11984,[65522309]=-1.4235,[65522688]=-12.6331,[65522691]=-4.42759,[65522692]=-1.8569,[65522713]=-1.07918,[65523074]=0.930669,[65523075]=-6.6377,[65523077]=0.0217036,[65523125]=-5.6184,[65526528]=34.6878,[65526529]=19.2716,[65526530]=-6.33981,[65526533]=50.9924,[65527680]=-15.2043,[65527681]=1.11336,[65527682]=-32.3267,[65527683]=-7.52671,[65527684]=-32.6913,[65531136]=25.9235,[65531137]=28.1097,[65531139]=64.7679,[65531140]=42.1428,[65531141]=61.5018,[65531187]=22.9173,[65532288]=17.6826,[65532289]=37.759,[65532291]=13.7666,[65532292]=11.0321,[65532293]=27.6394,[65532363]=1.58524,[65532364]=2.06307,[65535744]=27.5691,[65535747]=24.1541,[65535748]=10.3493,[65535749]=11.0661,[65535795]=1.34813,[65535819]=1.77027,[65536896]=3.55395,[65536897]=-0.589299,[65536900]=4.4708,[65536901]=6.43573,[65540352]=8.20112,[65540355]=70.2777,[65540356]=-76.7186,[65540357]=-60.2077,[65540379]=17.6888,[65541504]=-438.914,[65541505]=-247.744,[65541506]=-224.454,[65541508]=-231.589,[65541509]=-422.626,[65541528]=3.2419,[65541529]=16.6726,[65541552]=-640.172,[65541553]=-86.3423,[65541555]=-6.15962,[65541579]=1.11147,[65541580]=-130.799,[65544960]=4.23607,[65544961]=-27.732,[65544963]=63.1657,[65544964]=-2.13353,[65544965]=-9.76061,[65545036]=1.46777,[65546112]=-71.1583,[65546113]=-100.568,[65546114]=-88.9086,[65546115]=-30.6982,[65546116]=-52.5103,[65546117]=-38.5751,[65546162]=-3.60777,[65546163]=-5.21953,[65546186]=-45.3024,[65546187]=-47.2239,[65546188]=-8.54066,[65549568]=-24.8137,[65549569]=0.169711,[65549570]=-58.3645,[65549571]=-8.59043,[65549572]=-59.3963,[65549573]=-11.1664,[65549644]=1.10733,[65550336]=0.841811,[65550720]=-67.6818,[65550721]=-70.4775,[65550722]=-58.8465,[65550723]=-56.0748,[65550724]=-57.5086,[65550725]=-50.9362,[65550744]=-55.7904,[65550745]=-88.3385,[65550746]=-13.8127,[65550747]=-5.00936,[65550771]=-10.5211,[65550794]=-14.4464,[65550795]=-7.0563,[65550796]=-16.9507,[65568000]=12.3818,[65568001]=6.18073,[65568002]=-46.4621,[65568003]=-42.4179,[65569152]=-134.694,[65569153]=-157.593,[65569155]=-57.1565,[65569156]=-50.8741,[65569157]=-122.988,[65569176]=-129.331,[65569177]=2.93519,[65569200]=-1.70666,[65569201]=-62.7106,[65569224]=-1.74607,[65572612]=126.912,[65572613]=-7.62318,[65572633]=21.0072,[65572656]=3.97637,[65573760]=-14.8304,[65573762]=-27.3749,[65573763]=-23.3441,[65573764]=-5.22504,[65573787]=-10.5412,[65573788]=-17.6068,[65573812]=24.8597,[65573813]=19.5636,[65573836]=9.81974,[65574936]=3.7933,[65574960]=4.93097,[65574984]=2.91262,[65576832]=-7.14666,[65577216]=-9.21777,[65577220]=9.18827,[65577221]=-26.0658,[65577240]=-45.8038,[65577241]=-11.571,[65578368]=-33.8592,[65578369]=-70.8301,[65578370]=-86.764,[65578371]=-22.1721,[65578372]=-37.1556,[65578373]=-14.0533,[65578392]=3.08559,[65578394]=-11.57,[65578397]=-9.89202,[65578416]=-11.2031,[65578440]=-10.2155,[65581441]=18.1797,[65581444]=0.940467,[65581827]=2.86112,[65581828]=64.6232,[65582592]=19.478,[65586050]=-2.26512,[65586051]=16.184,[65586432]=28.4198,[65586435]=14.4012,[65587200]=31.9135,[65587201]=30.2255,[65587204]=5.89798,[65587586]=7.07712,[65591040]=5.92493,[65592197]=9.03818,[65595649]=-67.8538,[65595723]=-69.1069,[65596417]=-99.1232,[65596419]=-247,[65596421]=-3.08087,[65596440]=2.43151,[65596465]=-3.13082,[65596468]=-31.8846,[65596491]=-24.2557,[65596800]=-4.68678,[65596801]=-16.5789,[65596824]=-92.9689,[65596848]=-137.774,[65596851]=-6.97125,[65599872]=3.44678,[65599875]=-4.79694,[65600256]=-20.9164,[65600259]=-20.6836,[65600261]=-39.2794,[65600280]=4.51938,[65600285]=2.30601,[65600331]=0.159261,[65600641]=-29.2589,[65600691]=5.28722,[65601024]=-8.8681,[65601025]=-31.7491,[65601026]=-13.1317,[65601027]=-60.3971,[65601028]=-27.2108,[65601029]=-49.4464,[65601053]=-57.5084,[65601099]=-5.35966,[65601408]=-57.5778,[65601409]=-67.4576,[65601410]=-30.1326,[65601412]=-69.818,[65601413]=-15.478,[65601432]=-105.006,[65601482]=0.547076,[65601483]=1.33872,[65604864]=-77.8847,[65604865]=-3.60702,[65604869]=-24.6969,[65604915]=0.734004,[65605248]=-43.4066,[65605249]=-16.8929,[65605272]=-8.40357,[65605632]=-66.5754,[65605633]=-2.24814,[65605634]=-13.767,[65605635]=-60.3424,[65605636]=-36.0453,[65605656]=-2.7193,[65605657]=-33.6475,[65605658]=-44.4355,[65605680]=-2.18619,[65605681]=-1.75781,[65605682]=-19.9189,[65605683]=-0.895015,[65605684]=-6.45029,[65606016]=-52.4409,[65606017]=-54.9477,[65606018]=-65.0299,[65606019]=-45.0551,[65606020]=-64.9306,[65606021]=-37.3799,[65606043]=-24.294,[65606064]=-9.51607,[65606065]=-14.1847,[65606067]=-4.06303,[65606090]=-1.90502,[65606091]=-1.16163,[65623683]=-13.2464,[65624064]=2.123,[65624065]=-4.12772,[65624068]=-13.0151,[65624069]=-7.75079,[65624448]=-51.8056,[65624450]=-31.5575,[65624451]=-21.4001,[65624452]=-46.1732,[65624453]=-63.6396,[65624472]=-13.7266,[65624473]=-28.1273,[65624497]=-5.26006,[65627521]=14.1193,[65627929]=13.3288,[65627953]=16.7668,[65628290]=-20.3956,[65628338]=-4.10083,[65628673]=-9.82306,[65628674]=1.07556,[65628675]=-15.5814,[65628697]=9.09268,[65629056]=-24.131,[65629057]=-9.80331,[65629058]=-56.672,[65629059]=5.70739,[65629060]=-28.0858,[65629061]=-0.222483,[65629080]=-5.5561,[65629108]=-3.98962,[65631744]=0.135262,[65632152]=-42.2871,[65632512]=-2.9104,[65632514]=-17.6761,[65632896]=-7.60608,[65632897]=-6.32224,[65632898]=-6.36376,[65632920]=-63.4024,[65632944]=-23.0764,[65633280]=-47.3217,[65633281]=-3.42855,[65633304]=-9.62452,[65633306]=-15.0085,[65633332]=-33.4571,[65633664]=-83.0313,[65633665]=-10.5569,[65633666]=-48.4547,[65633667]=-42.348,[65633668]=-25.3726,[65633669]=-55.81,[65633688]=-15.4908,[65633690]=-17.9676,[65633692]=-2.66927,[65633712]=-9.25794,[65633713]=-23.5406,[65633715]=-3.06365,[65692416]=-4.43946,[65692418]=-0.33803,[65692419]=-0.727547,[65693184]=-2.41149,[65693568]=-1.92476,[65694771]=2.93396,[65694772]=1.21821,[65698176]=-0.200024,[65698177]=-0.215596,[65698181]=-0.179534,[65705860]=-89.0975,[65706240]=-3.30285,[65706243]=-13.0663,[65706244]=-27.051,[65706245]=-3.24436,[65706624]=-12.0863,[65706626]=-10.8702,[65707008]=-54.0305,[65707010]=-200.296,[65707011]=-91.559,[65707013]=-226.697,[65707392]=-284.191,[65707394]=-506.623,[65707395]=-176.742,[65707396]=-481.378,[65707397]=-390.858,[65707416]=2.56273,[65707419]=1.31537,[65707442]=-59.182,[65707468]=-4.95738,[65710848]=-4.6334,[65710849]=1.8043,[65710852]=-10.1751,[65711617]=-3.28619,[65712001]=2.45747,[65712005]=-18.2604,[65712024]=-3.28513,[65712075]=-4.17364,[65733889]=16.0373,[65733891]=-0.95468,[65733892]=-5.3351,[65733893]=6.26495,[65733912]=-0.219607,[65734272]=0.604671,[65734273]=-0.424565,[65734656]=-21.7705,[65734659]=-92.4159,[65735040]=-163.312,[65735041]=-470.277,[65735042]=-268.747,[65735043]=-221.524,[65735044]=-155.189,[65735045]=-238.389,[65735064]=-98.1857,[65735067]=-17.3731,[65735069]=-3.41524,[65735088]=-32.8457,[65735090]=-218.978,[65738496]=17.11,[65739267]=-46.2383,[65739648]=-17.9247,[65739653]=-0.874423,[65739696]=4.3212,[65747716]=22.9931,[65747786]=-25.063,[65747788]=-34.3391,[65748482]=-1.44027,[65748866]=0.906575,[65748938]=-9.7765,[65748939]=-2.13889,[65753475]=-0.1171,[65761536]=-186.578,[65761540]=-167.405,[65761541]=6.83117,[65761922]=-15.8194,[65762688]=-433.343,[65762690]=-399.054,[65762691]=-161.675,[65762692]=-322.341,[65762693]=-321.662,[65762736]=-51.9541,[65762739]=-153.863,[65762762]=-496.845,[65762763]=-98.5386,[65762764]=-49.0779,[65766144]=2.591,[65766145]=5.8162,[65766149]=-26.0195,[65767296]=-65.1248,[65767298]=-91.0948,[65767299]=-77.3095,[65767300]=-55.6693,[65767301]=-63.4947,[65767370]=-20.912,[65767371]=-13.851,[65770752]=-40.501,[65770753]=-11.936,[65771906]=-12.8581,[65789184]=-11.8339,[65789236]=-154.009,[65790336]=-20.043,[65790337]=-120.204,[65790338]=-385.502,[65790339]=-129.794,[65790340]=-163.256,[65790341]=-552.706,[65790363]=5.49866,[65790385]=-38.5094,[65790386]=-18.7691,[65791489]=7.70021,[65794944]=-2.67227,[65794947]=-33.7657,[65794948]=-18.7452,[65794972]=-0.557589,[65795016]=0.746937,[65802699]=-11.7457,[65803008]=-6.99296,[65803010]=-11.8382,[65803011]=-5.16889,[65803032]=-0.270739,[65803060]=-3.69901,[65803082]=-10.6118,[65803083]=-0.556729,[65803084]=-19.701,[65803850]=-3.02625,[65804160]=-10.2147,[65804165]=-6.19888,[65804235]=-13.0654,[65816448]=-2.49805,[65816832]=-3.31663,[65816835]=-108.391,[65816836]=-97.6521,[65816837]=-67.5265,[65816856]=-51.3065,[65816880]=-10.8744,[65816883]=-117.04,[65816906]=-7.23717,[65816907]=-173.253,[65817216]=-26.4243,[65817242]=-22.937,[65817244]=-17.4555,[65817600]=-121.461,[65817602]=-133.333,[65817603]=-20.127,[65817604]=-183.68,[65817605]=-149.287,[65817648]=-111.109,[65817652]=-14.4482,[65817674]=-126.667,[65817984]=-220.76,[65817986]=-213.075,[65817987]=-119.465,[65817988]=-236.517,[65817989]=-82.6954,[65818010]=-94.7611,[65818011]=-179.329,[65818012]=-8.70013,[65818013]=-25.1906,[65818032]=-208.037,[65818034]=-1312.6,[65818035]=-505.98,[65818036]=-31.6241,[65818037]=-325.237,[65818058]=-721.052,[65818059]=-246.781,[65818060]=-232.79,[65821056]=8.01259,[65821440]=-3.47841,[65821441]=-37.504,[65821442]=-36.483,[65822208]=-23.8712,[65822209]=-15.0079,[65822210]=-11.3132,[65822211]=-9.27024,[65822593]=-4.25824,[65822594]=-0.846834,[65822595]=-87.9959,[65822596]=-0.418822,[65822641]=-8.25583,[65822643]=-22.6051,[65822666]=-245.099,[65826048]=4.90001,[65827201]=-4.53212,[65827274]=-16.3035,[65844481]=-4.19649,[65844484]=-3.38697,[65844504]=1.3692,[65844508]=-6.30455,[65844552]=-48.1757,[65845249]=-18.4978,[65845250]=-389.628,[65845253]=-154.897,[65845272]=-8.79926,[65845296]=-52.4995,[65845632]=-184.729,[65845633]=-321.187,[65845635]=-385.966,[65845636]=-144.699,[65845637]=-22.7414,[65845658]=-19.238,[65845659]=-26.3918,[65845680]=-53.8504,[65845705]=-78.3097,[65849856]=-0.710463,[65850240]=-15.0606,[65850241]=2.83954,[65850242]=-4.39905,[65858304]=-22.6043,[65858307]=-58.1818,[65858308]=-31.3286,[65858328]=-0.805031,[65858330]=-11.1033,[65858332]=-0.585216,[65858355]=-2.32766,[65858378]=-22.5973,[65858379]=-39.5653,[65859456]=-7.51285,[65859458]=-42.6807,[65859459]=-9.61319,[65859460]=-11.6034,[65859480]=-21.4904,[65859504]=-30.0151,[65859530]=-212.743,[65859532]=-48.7764,[65872128]=-2.58335,[65872130]=-35.0781,[65872131]=-3.25612,[65872202]=-106.766,[65872203]=0.673659,[65872896]=-49.758,[65873280]=-111.982,[65873282]=-43.3993,[65873284]=-254.815,[65873285]=-151.35,[65873306]=-299.822,[65873309]=-86.5932,[65873328]=-102.19,[65873331]=-125.814,[65873333]=-35.9413,[65873354]=-721.868,[65873355]=-160.441,[65873356]=-243.157,[65876736]=-16.633,[65876761]=-4.46667,[65876787]=-6.49963,[65876789]=-0.685993,[65876811]=-42.4066,[65877889]=-34.1994,[65877890]=-63.6406,[65877891]=-48.6347,[65877892]=-33.934,[65877893]=-30.886,[65877936]=-7.45825,[65877939]=-3.03406,[65877962]=-37.4279,[65877963]=-26.1276,[65877964]=-7.05746,[65881344]=11.9243,[65881395]=-4.10573,[65882496]=-1.15239,[65882571]=-1.85025,[65899776]=1.79865,[65899781]=-30.6118,[65899848]=-38.1983,[65899851]=-40.1724,[65900929]=-15.1161,[65900930]=-70.4099,[65900931]=-77.9635,[65900933]=-291.076,[65900952]=-68.5654,[65900955]=-23.8383,[65900957]=-7.58649,[65900977]=-517.143,[65900978]=-33.1943,[65901000]=0.626124,[65901001]=-74.268,[65905537]=-3.22736,[65905589]=-19.7103,[65905608]=-1.55705,[65905609]=-1.85007,[65905611]=-2.69459,[65913216]=-34.7674,[65913240]=-13.5649,[65913600]=-11.8928,[65913602]=-18.8567,[65913603]=-3.88082,[65913604]=-3.03192,[65913675]=-49.8699,[65914370]=-93.0082,[65914392]=-2.36808,[65914396]=-1.86332,[65914752]=-19.7568,[65914754]=-74.7132,[65914755]=-39.7453,[65914756]=-33.8994,[65914757]=-46.9248,[65914827]=-2.20561,[65919363]=0.28287,[65927042]=-116.838,[65927424]=-21.6765,[65927426]=-10.2468,[65927475]=-0.973633,[65927808]=-10.7958,[65928192]=-303.848,[65928194]=-282.027,[65928196]=-276.379,[65928197]=-197.388,[65928216]=-14.6445,[65928240]=-100.059,[65928576]=-249.401,[65928578]=-599.15,[65928579]=-148.664,[65928580]=-443.93,[65928581]=-318.709,[65931648]=7.77245,[65932032]=2.76871,[65932035]=3.57861,[65932036]=-10.5918,[65932800]=-4.24634,[65932824]=-1.57828,[65933184]=-7.9654,[65933185]=-44.5148,[65933186]=-33.7185,[65933187]=-7.71143,[65933188]=-11.3472,[65933208]=-6.29783,[65933234]=-30.7937,[65933235]=-23.4477,[65937793]=-9.81668,[65955072]=-54.8632,[65955480]=-52.1733,[65955842]=-117.362,[65955845]=-134.121,[65955912]=-21.7479,[65956224]=-96.818,[65956225]=-110.79,[65956226]=-181.784,[65956227]=-124.603,[65956228]=-25.5022,[65956248]=-25.4526,[65956249]=-31.9715,[65956296]=-10.8824,[65959299]=-2.31285,[65960448]=-1.54045,[65960449]=-1.22289,[65960832]=-33.1141,[65960904]=-55.4455,[66024196]=-4.44215,[66024576]=-15.1363,[66024627]=-1.80505,[66024962]=-3.24688,[66025344]=-14.2217,[66025346]=-8.32717,[66037632]=-14.794,[66037634]=-821.932,[66037635]=-72.2741,[66038016]=-213.424,[66038018]=-28.6375,[66038019]=-21.6541,[66038020]=-26.8518,[66038021]=-1.93442,[66038040]=-21.7966,[66038400]=-39.4986,[66038402]=-34.7102,[66038403]=-133.729,[66038784]=-329.336,[66038786]=-542.142,[66038788]=-145.698,[66038789]=-171.087,[66038832]=-8.83522,[66038835]=-10.2712,[66038859]=-43.5736,[66038860]=-22.7756,[66039168]=-408.282,[66039170]=-815.132,[66039171]=-224.748,[66039172]=-229.943,[66039173]=-423.924,[66039192]=-122.372,[66039194]=-55.0509,[66039195]=-102.957,[66039196]=-32.7149,[66039216]=-30.7029,[66039218]=-83.5017,[66039244]=-65.3211,[66042675]=9.261,[66043008]=-45.9385,[66043009]=-1.42854,[66043058]=-37.0366,[66043393]=-45.0412,[66043394]=-3.97955,[66043396]=-0.88235,[66043416]=-0.693986,[66043443]=3.23923,[66043778]=-230.666,[66043779]=-37.7939,[66043780]=-23.1184,[66043781]=-130.541,[66043800]=-50.2953,[66043801]=-36.0886,[66065280]=-91.6179,[66065664]=10.1394,[66065666]=-111.421,[66066048]=1.19683,[66066050]=-84.718,[66066072]=3.2451,[66066073]=-44.7724,[66066432]=-32.0356,[66066433]=-155.078,[66066436]=-129.08,[66066437]=-89.6746,[66066456]=-5.21963,[66066816]=-602.954,[66066817]=-424.454,[66066818]=-675.305,[66066819]=-231.177,[66066820]=-246.047,[66066821]=-319.976,[66066840]=-3.58061,[66066864]=-10.4563,[66066865]=-97.3851,[66066867]=-9.99187,[66066869]=-0.627668,[66067969]=4.85302,[66070272]=-7.55236,[66070276]=10.9305,[66070656]=-38.2869,[66071040]=-7.95545,[66071041]=1.39917,[66071045]=-27.8625,[66071424]=-13.3705,[66071425]=0.279376,[66071472]=4.83968,[66071473]=0.192935,[66079491]=9.56929,[66079492]=-9.75287,[66079493]=11.7615,[66080640]=-44.779,[66080642]=-47.9473,[66080644]=-50.6583,[66080645]=-5.035,[66080714]=-38.1471,[66080715]=-8.86311,[66093312]=-129.341,[66093314]=-244.115,[66093315]=-69.0508,[66093316]=-59.534,[66093317]=-81.5091,[66094464]=-426.803,[66094466]=-655.725,[66094467]=-372.671,[66094468]=-360.081,[66094469]=-350.918,[66094490]=-172.142,[66094491]=-234.047,[66094538]=-170.464,[66094539]=-26.7153,[66097920]=-19.0968,[66097921]=-64.6314,[66097922]=-27.4717,[66097923]=-9.81279,[66097924]=-19.2732,[66099072]=-38.4848,[66099073]=-110.826,[66099074]=-50.6996,[66099075]=-67.6569,[66099076]=-96.7211,[66099077]=-82.5645,[66099096]=-2.6945,[66099098]=-24.6998,[66099123]=-22.0012,[66102528]=-30.8312,[66102529]=-1.98067,[66102530]=-53.2071,[66103681]=-5.90474,[66103755]=-7.29426,[66120576]=-9.0172,[66120960]=1.78594,[66120961]=-10.2295,[66120965]=-0.190302,[66121034]=-556.384,[66122112]=-167.034,[66122113]=-325.389,[66122114]=-1097.58,[66122115]=-54.0234,[66122116]=-383.357,[66122117]=-515.759,[66122136]=-48.3782,[66122137]=-8.3071,[66122140]=-9.16817,[66122161]=-11.4533,[66122184]=-248.233,[66122185]=-26.4323,[66122187]=-186.523,[66125568]=-0.856151,[66125569]=-47.738,[66126720]=-15.8837,[66126721]=-7.67795,[66126722]=-26.2103,[66126744]=-8.28782,[66126745]=1.00278,[66126792]=4.79125,[66134402]=-41.0951,[66134787]=-10.5487,[66134788]=-4.66805,[66134835]=-2.21784,[66134837]=-2.83456,[66135552]=-36.4648,[66135939]=-14.4436,[66135962]=-2.67543,[66135963]=-4.77473,[66147891]=-12.619,[66148224]=-32.1006,[66148226]=-367.46,[66148227]=-5.8286,[66148229]=-36.297,[66148608]=-383.831,[66148610]=-52.1106,[66148611]=-554.587,[66148612]=-293.286,[66148613]=-144.723,[66148632]=-322.519,[66148637]=-118.78,[66148660]=-22.2187,[66148682]=-179.088,[66148683]=-129.667,[66148992]=-42.9089,[66148994]=-66.4403,[66149376]=-224.763,[66149378]=-1082.4,[66149379]=-141.929,[66149380]=-286.028,[66149381]=-543.661,[66149405]=-100.702,[66149424]=-42.1092,[66149426]=-265.712,[66149450]=-34.7304,[66149451]=-227.344,[66149760]=-343.146,[66149762]=-737.626,[66149763]=-450.151,[66149764]=-166.201,[66149765]=-347.447,[66149788]=-107.802,[66149789]=-86.2051,[66149808]=-267.659,[66149810]=-468.197,[66149811]=-94.3047,[66149813]=-125.009,[66149834]=-375.899,[66149836]=-152.651,[66152448]=-2.98465,[66152832]=-62.6157,[66153216]=-62.0158,[66153221]=-1.28644,[66153264]=-98.9672,[66153265]=-21.8917,[66153267]=-74.9025,[66153291]=-34.5048,[66153624]=-2.8794,[66153985]=-15.44,[66153986]=-69.1648,[66153987]=-61.0014,[66154010]=-38.8548,[66154011]=-82.207,[66154035]=-1.06609,[66154368]=-75.2087,[66154373]=-35.3136,[66154392]=-32.8053,[66154416]=-79.2309,[66154419]=-13.7957,[66154421]=-56.6514,[66154442]=-26.5764,[66154443]=-180.35,[66154444]=-2.76929,[66157440]=-30.8532,[66157464]=-0.512752,[66157824]=2.76731,[66157899]=-38.2002,[66158643]=-17.3045,[66158977]=-1.45773,[66175872]=-109.488,[66176256]=-323.747,[66176257]=-556.331,[66176259]=-4.18161,[66176260]=-18.1902,[66176280]=-137.717,[66176283]=-19.7963,[66176304]=-21.5876,[66176640]=2.5221,[66176641]=-710.729,[66176689]=-556.341,[66177024]=-95.5872,[66177025]=-11.8551,[66177026]=-14.1516,[66177097]=-9.71069,[66177408]=-251.149,[66177409]=-124.154,[66177410]=-541.135,[66177411]=-127.337,[66177412]=-116.154,[66177413]=-131.091,[66177432]=-14.3726,[66177434]=-22.4158,[66177456]=-76.4475,[66177457]=-10.4684,[66177459]=-86.188,[66177461]=-13.8122,[66177480]=-22.5714,[66177483]=-272.313,[66177484]=-43.0395,[66177485]=-103.197,[66180868]=-9.85366,[66181681]=-11.472,[66182017]=0.248317,[66182040]=-1.14695,[66182068]=-1.23432,[66182088]=-7.2855,[66190080]=-10.5589,[66190084]=-41.6404,[66190085]=-59.4298,[66190128]=-54.5146,[66190131]=-14.7741,[66190154]=-68.0309,[66190156]=-62.2618,[66191232]=-101.628,[66191234]=-91.8007,[66191235]=-88.2204,[66191236]=-61.6529,[66191256]=-2.87142,[66191280]=-6.47711,[66191307]=-54.2732,[66191308]=-57.2248,[66203904]=-212.851,[66203906]=-113.522,[66203907]=-45.8337,[66203908]=-136.032,[66203909]=-349.477,[66203932]=-10.1633,[66203952]=-13.4375,[66203955]=-29.2997,[66203980]=-218.917,[66204339]=-54.5984,[66205056]=-344.545,[66205058]=-631.242,[66205059]=-303.185,[66205060]=-209.462,[66205061]=-245.719,[66205080]=-22.2548,[66205082]=-436.86,[66205084]=-326.567,[66205085]=-461.461,[66205104]=-205.876,[66205106]=-66.1025,[66205107]=-92.1304,[66205130]=-371.697,[66205131]=-515.594,[66205132]=-160.647,[66208516]=-0.321886,[66208536]=-27.591,[66208537]=-4.01754,[66208538]=-79.7973,[66208560]=-5.31471,[66208561]=-18.5392,[66208586]=-131.343,[66208587]=-23.0039,[66208588]=-22.1206,[66209664]=-26.6787,[66209667]=-74.5974,[66209668]=-5.18088,[66209669]=-12.9787,[66209688]=-15.868,[66209689]=-65.3429,[66209690]=-7.26889,[66209715]=-11.0029,[66209717]=-20.3147,[66209738]=-120.492,[66209739]=-69.4206,[66213120]=-4.30278,[66213144]=-4.76397,[66213169]=7.50421,[66213196]=-0.35276,[66214273]=-0.920337,[66214348]=-12.1549,[66231552]=-134.836,[66231576]=-39.4103,[66231580]=-72.1048,[66231601]=-7.58689,[66231624]=1.29128,[66231628]=-321.465,[66232704]=-162.43,[66232705]=-238.958,[66232706]=-193.69,[66232707]=-133.128,[66232708]=-168.261,[66232709]=-92.7457,[66232732]=-130.51,[66232733]=-33.2096,[66232753]=-28.3699,[66232754]=-44.5368,[66232755]=-137.366,[66232777]=-22.4247,[66232779]=-241.02,[66232780]=-73.5706,[66233859]=-53.3596,[66236160]=-1.41245,[66236161]=-44.5597,[66236933]=-6.33292,[66237313]=-10.1394,[66237314]=-6.16624,[66237361]=-1.45057,[66237386]=-2.86888,[66240769]=7.13735,[66244995]=-36.0419,[66244997]=-44.1553,[66245376]=-89.7393,[66245378]=-54.1581,[66245380]=-2.66801,[66246144]=-39.1801,[66246146]=-9.12845,[66246149]=-41.9668,[66246530]=-100.01,[66246531]=-146.068,[66246532]=-58.6648,[66246533]=-22.5466,[66258820]=-88.7621,[66258869]=-49.031,[66258892]=-11.3699,[66259200]=-424.588,[66259202]=-38.3314,[66259203]=-115.403,[66259204]=-118.368,[66259205]=-18.2651,[66259584]=-56.9157,[66259588]=-182.283,[66259612]=-29.1617,[66259968]=-91.1251,[66259970]=-937.613,[66259971]=-746.794,[66259972]=-97.9592,[66259973]=-513.421,[66259992]=-13.9461,[66260016]=-333.182,[66260018]=-50.7082,[66260044]=-85.916,[66260352]=-237.283,[66260354]=-603.325,[66260355]=-227.982,[66260356]=-413.811,[66260357]=-365.009,[66260378]=-31.1809,[66260381]=-20.4359,[66260403]=-25.286,[66260426]=-113.891,[66260427]=-248.97,[66260428]=-198.439,[66263424]=-19.4188,[66263426]=-1.5868,[66263427]=0.372053,[66263429]=-2.21239,[66263808]=-45.8665,[66263809]=-104.36,[66263810]=-1.42112,[66263811]=-11.3572,[66263813]=-14.8593,[66263832]=-99.0566,[66263858]=-100.838,[66263859]=0.9896,[66263883]=-1.24433,[66264194]=-91.6,[66264576]=-28.97,[66264577]=-27.0175,[66264579]=-165.084,[66264600]=-28.0902,[66264960]=-66.9835,[66264961]=-27.9287,[66264962]=-114.794,[66264963]=-6.61287,[66264965]=-67.0425,[66264984]=-59.0807,[66264988]=-40.9269,[66265011]=-23.2488,[66268032]=1.50273,[66268037]=1.97584,[66268416]=-5.47642,[66268467]=-26.196,[66269184]=-11.712,[66269568]=-47.8996,[66286848]=-133.328,[66286849]=-7.20987,[66286853]=-16.8336,[66286873]=-175.374,[66286896]=-21.6395,[66286920]=-119.816,[66287616]=-152.852,[66287618]=-214.011,[66287620]=-50.2525,[66287621]=-30.525,[66287640]=-17.5071,[66287688]=-18.9435,[66288000]=-234.565,[66288001]=-234.422,[66288002]=-313.708,[66288003]=-141.418,[66288004]=-277.482,[66288005]=-59.8086,[66288024]=-145.068,[66288025]=-115.81,[66288026]=-479.475,[66288027]=-26.599,[66288029]=-27.755,[66288048]=-101.393,[66288073]=-29.2146,[66288077]=-7.69705,[66291072]=-1.80229,[66291120]=-1.43683,[66291456]=-32.5483,[66291459]=-1.41426,[66291483]=2.23668,[66291504]=-133.108,[66291528]=-1.0057,[66292225]=-113.909,[66292226]=-34.0064,[66292272]=-138.272,[66292608]=-66.2961,[66292612]=-48.8926,[66292613]=-2.45257,[66292632]=-33.4386,[66292656]=-7.32891,[66292661]=-61.1714,[66292683]=1.30462,[66355968]=-1.96864,[66355971]=-4.73309,[66356043]=-1.54069,[66357120]=0.339694,[66357888]=1.44005,[66369792]=2.37422,[66369793]=-1.26086,[66369796]=-7.40519,[66369797]=5.236,[66370944]=-194.947,[66370945]=-202.615,[66370947]=-70.3636,[66370948]=-41.5003,[66370949]=-38.426,[66370968]=-40.2149,[66371019]=0.0906248,[66374016]=3.47908,[66375554]=-0.733711,[66397490]=-111.802,[66398208]=-3.68395,[66398280]=-58.3575,[66398592]=-54.1274,[66398593]=-479.255,[66398594]=-55.674,[66398596]=-25.723,[66398616]=-27.2175,[66403201]=-17.7554,[66411264]=-2.52698,[66411268]=-2.93011,[66412416]=-9.51839,[66415872]=9.42244,[66417024]=-0.116941,[66425088]=-6.08311,[66425090]=-13.1922,[66425092]=-0.507194,[66426241]=-646.909,[66426242]=-580.95,[66426243]=-261.647,[66426245]=-315.926,[66429697]=-29.5276,[66430848]=-70.5569,[66430851]=-18.3362,[66434304]=-9.11591,[66452402]=-25.1629,[66453888]=-134.84,[66453889]=-273.308,[66453890]=-958.96,[66453891]=-53.1732,[66453892]=-51.7772,[66453912]=-422.109,[66453962]=-11.1998,[66453964]=-4.80874,[66458497]=-119.616,[66458498]=-42.7304,[66466176]=-4.24755,[66466177]=-8.81326,[66466180]=-7.39396,[66466560]=-1.65698,[66480001]=-1.14976,[66480384]=-239.714,[66480385]=-6.47045,[66481153]=-37.9704,[66481154]=-152.911,[66481155]=-26.6421,[66481536]=-275.137,[66481537]=-92.5279,[66481539]=-211.436,[66481540]=-330.645,[66484992]=11.4698,[66485376]=-7.28643,[66485760]=-2.54202,[66485789]=-20.9505,[66485835]=-26.8399,[66486145]=-32.4716,[66490752]=-2.37597,[66508033]=9.84185,[66508801]=-21.4146,[66508802]=-18.9778,[66509184]=-276.581,[66509185]=-110.108,[66509188]=-100.582,[66509189]=-73.8204,[66509209]=-53.0687,[66509213]=-100.322,[66509233]=-55.817,[66509234]=-29.3908,[66513408]=-0.318463,[66513796]=-42.1831,[66521472]=-9.67032,[66521856]=-24.7392,[66521857]=-17.6573,[66523009]=-153.785,[66523010]=-166.484,[66523011]=-10.2467,[66523013]=-19.8881,[66523083]=-4.05765,[66523084]=-3.30923,[66526464]=-18.363,[66535680]=-67.291,[66535681]=-29.8111,[66535682]=-71.6512,[66535683]=-60.7286,[66536832]=-201.827,[66536834]=-150.838,[66536835]=-261.02,[66536836]=-126.52,[66536837]=-209.673,[66536859]=-20.0067,[66536880]=-24.944,[66536907]=-45.9484,[66540288]=-7.39379,[66540291]=-38.6064,[66540292]=-47.167,[66541440]=-5.47874,[66541441]=-43.673,[66541442]=-2.88156,[66541443]=-62.8817,[66541444]=-46.585,[66541445]=-9.3404,[66544899]=1.49204,[66564480]=-149.169,[66564481]=-149.741,[66564483]=-111.999,[66564484]=-148.259,[66564485]=-296.869,[66564505]=-35.5471,[66564508]=-19.9709,[66564530]=-25.685,[66569090]=-33.8433,[66569091]=-13.2806,[66576768]=-18.506,[66576819]=-14.1091,[66576843]=-3.27266,[66577152]=-29.1911,[66577153]=-9.1748,[66577154]=-22.6517,[66577920]=-49.6405,[66577921]=-37.7713,[66578304]=-15.2091,[66578308]=-28.7507,[66582912]=0.0761657,[66590593]=-0.918337,[66590976]=-13.1735,[66591744]=-60.9474,[66591745]=-264.865,[66591746]=-514.299,[66591747]=-13.2873,[66591748]=-44.0175,[66591749]=-11.7533,[66592128]=-142.577,[66592129]=-26.9138,[66592130]=-14.8398,[66592133]=-240.587,[66596352]=-1.42918,[66596357]=-4.28699,[66618624]=-29.0904,[66619393]=-295.791,[66619394]=-173.396,[66619396]=-27.7905,[66619397]=-95.7053,[66619416]=-6.73196,[66619776]=-118.354,[66619777]=-135.593,[66619778]=-389.746,[66619779]=-165.375,[66619780]=-216.182,[66619781]=-112.249,[66619800]=-477.088,[66619801]=-21.9664,[66619824]=-132.594,[66619828]=-3.32788,[66624388]=-31.7458,[66624456]=-15.6388,[66687745]=1.46848,[66687749]=-2.46565,[66688513]=-13.5059,[66688514]=-0.618035,[66688896]=-11.6193,[66688897]=-2.20676,[66688898]=-0.844715,[66688900]=-1.72166,[66688944]=-0.435329,[66688947]=-1.41143,[66693122]=-1.25862,[66693123]=-1.00107,[66701185]=-293.974,[66701568]=-65.2373,[66701569]=-67.4615,[66701571]=-34.6937,[66701572]=-48.7024,[66701573]=-19.2684,[66701616]=-30.633,[66701952]=-155.556,[66701953]=-42.8314,[66701954]=-839.932,[66701955]=-40.9546,[66701957]=-69.1176,[66701977]=-52.5739,[66702027]=-17.594,[66702336]=-271.594,[66702337]=-167.06,[66702338]=-18.0984,[66702339]=-324.505,[66702340]=-148.014,[66702341]=-147.386,[66702385]=-2.68278,[66702720]=-288.319,[66702721]=-359.541,[66702722]=-902.825,[66702723]=-365.234,[66702724]=-552.843,[66702725]=-697.348,[66702744]=-62.8888,[66702746]=-555.243,[66703872]=7.08024,[66705792]=2.59145,[66705793]=-11.1898,[66705794]=-9.23014,[66706177]=0.0137173,[66706200]=-18.9122,[66706560]=-16.4095,[66706565]=-1.44836,[66706584]=-1.84716,[66706944]=-138.388,[66706945]=-0.686479,[66706949]=-31.0768,[66706968]=-37.4737,[66707328]=-18.7936,[66707329]=-18.0887,[66707332]=-108.795,[66707333]=-91.1203,[66707379]=-21.0077,[66707403]=-0.146919,[66710785]=-1.23868,[66711938]=-32.1109,[66729220]=1.36831,[66729221]=3.8896,[66729601]=-26.7352,[66729984]=-92.6449,[66729985]=-377.752,[66729986]=-779.148,[66729987]=-114.312,[66729988]=-115.717,[66729989]=-27.8028,[66730368]=-388.007,[66730369]=-64.0938,[66730370]=-287.03,[66730371]=-636.614,[66730373]=-166.196,[66730392]=-12.9546,[66730393]=-13.1293,[66730416]=-248.364,[66733824]=-1.55137,[66734592]=-6.444,[66734979]=-14.9605,[66743091]=3.11905,[66744193]=-12.0942,[66744194]=-8.21007,[66744195]=-2.62338,[66744196]=-4.30741,[66756864]=-202.066,[66756865]=-287.939,[66756866]=-229.884,[66756867]=-185.716,[66756868]=-143.512,[66756869]=-154.079,[66756892]=-0.932955,[66756893]=-147.236,[66757632]=-29.7718,[66757637]=-77.3134,[66758016]=-311.589,[66758017]=-340.153,[66758018]=-721.74,[66758019]=-366.432,[66758020]=-189.997,[66758021]=-246.007,[66758040]=-49.4996,[66758044]=-77.3538,[66758066]=-2.35132,[66758067]=-50.1395,[66759171]=1.84857,[66761472]=-74.8006,[66761473]=-29.3538,[66761474]=-35.4014,[66761475]=-27.7563,[66761476]=-75.1384,[66761477]=-4.51251,[66762240]=-49.9708,[66762242]=-36.7823,[66762624]=-181.398,[66762625]=-89.6081,[66762626]=-224.808,[66762627]=-43.8474,[66762628]=-119.751,[66762629]=-114.093,[66762648]=-2.59649,[66762674]=-69.6259,[66762698]=-9.99111,[66765696]=-16.9326,[66766081]=-37.8733,[66766082]=-1.78767,[66766083]=5.54487,[66766104]=-21.8126,[66767235]=-34.7067,[66767237]=-17.9637,[66784512]=-270.842,[66784513]=-198.297,[66784514]=-265.413,[66784515]=-5.24718,[66784517]=-4.03237,[66785664]=-242.835,[66785665]=-640.139,[66785666]=-309.024,[66785667]=-580.105,[66785668]=-224.234,[66785669]=-197.957,[66785688]=-112.801,[66785689]=-246.78,[66785713]=-38.0325,[66789120]=-10.7079,[66789124]=-25.6239,[66790272]=-113.848,[66790274]=-106.947,[66790275]=-23.6655,[66790276]=-28.7436,[66790277]=-18.8524,[66790297]=-80.1748,[66793728]=-29.4005,[66797952]=-12.9119,[66797953]=-13.115,[66797957]=-3.78761,[66798336]=3.79448,[66798338]=-32.278,[66798339]=2.01776,[66799104]=-45.8272,[66799109]=-10.5096,[66799488]=-28.4046,[66799493]=-86.3618,[66811776]=-209.283,[66811777]=-18.4998,[66811779]=-116.614,[66812160]=-192.623,[66812161]=-301.276,[66812162]=-334.756,[66812163]=-224.264,[66812164]=-82.0815,[66812165]=-86.416,[66812184]=-32.4477,[66812210]=-22.5215,[66812211]=-17.5401,[66812545]=-304.722,[66812547]=-70.3914,[66812549]=-581.584,[66812928]=-178.326,[66812929]=-193.703,[66812930]=-202.627,[66812931]=-528.246,[66812932]=-241.264,[66812933]=-294.464,[66812954]=-11.9118,[66812979]=-3.4714,[66812981]=-31.9564,[66813312]=-258.187,[66813313]=-228.273,[66813314]=-402.731,[66813315]=-233.715,[66813316]=-388.2,[66813317]=-293.074,[66813336]=-43.016,[66813338]=-297.072,[66813339]=-60.9861,[66813341]=-28.8734,[66813363]=-92.0621,[66814467]=1.05263,[66816384]=-0.426034,[66816385]=-1.70109,[66816386]=-5.84426,[66816388]=-0.368147,[66816768]=-65.8907,[66816769]=-43.6362,[66816770]=-36.4189,[66816771]=-86.7196,[66816773]=-23.158,[66816796]=-1.13651,[66817537]=-46.6581,[66817538]=-161.917,[66817560]=1.72224,[66817920]=-54.615,[66817921]=-39.346,[66817922]=-92.8002,[66817923]=-144.473,[66817924]=-91.6871,[66817925]=-56.352,[66817945]=-8.20571,[66817948]=-23.6629,[66817970]=-3.7817,[66817995]=-28.8903,[66820992]=-61.5223,[66821380]=1.14316,[66822528]=-23.0268,[66822531]=-8.94565,[66839428]=-38.8417,[66839448]=-43.0505,[66839808]=-63.279,[66839809]=-127.99,[66839810]=-157.843,[66839811]=-32.7629,[66839812]=-70.8443,[66839813]=-26.522,[66839836]=1.10123,[66840194]=-849.081,[66840197]=-34.3703,[66840576]=-551.217,[66840577]=-26.7176,[66840578]=-389.646,[66840579]=-72.1329,[66840580]=-170.953,[66840581]=-250.826,[66840600]=-31.1366,[66840602]=-79.221,[66840624]=-78.2435,[66840652]=-13.3931,[66840960]=-290.629,[66840961]=-282.224,[66840962]=-863.529,[66840963]=-250.501,[66840964]=-195.777,[66840965]=-257.617,[66840986]=-84.1609,[66841008]=-161.305,[66841009]=-68.8061,[66841010]=-690.442,[66841011]=-173.695,[66841037]=-81.1251,[66844419]=-20.5738,[66844420]=-21.6593,[66844421]=-93.162,[66845232]=-4.8383,[66845568]=-19.9351,[66845569]=-8.19313,[66845593]=-84.7192,[66845595]=-60.7213,[66845617]=-2.63464,[66845620]=-30.1979,[66849025]=-29.4129,[66849793]=-33.3234,[66850176]=-23.524,[66853248]=-1.27526,[66853249]=-5.05902,[66853632]=-23.7454,[66853633]=-104.32,[66853635]=-46.166,[66853636]=-16.1685,[66854784]=-98.6525,[66854785]=-4.68137,[66854786]=-111.307,[66854788]=-268.585,[66854789]=-66.1586,[66867456]=-329.129,[66867457]=-111.564,[66867458]=-406.75,[66867459]=-311.794,[66867460]=-248.869,[66867461]=-157.117,[66867480]=-10.2767,[66867507]=6.66485,[66868224]=-55.7366,[66868608]=-188.285,[66868609]=-286.815,[66868610]=-312.036,[66868611]=-241.146,[66868612]=-366.391,[66868613]=-188.546,[66868656]=-126.434,[66868659]=-20.4692,[66868661]=-34.1967,[66868683]=-38.5707,[66868684]=-27.0019,[66869760]=1.40217,[66872064]=-40.5405,[66872065]=-29.2292,[66872066]=-68.4124,[66872067]=-55.2151,[66872068]=-10.8541,[66872069]=-20.3553,[66872115]=-0.938919,[66873216]=-49.766,[66873217]=-150.404,[66873218]=-157.208,[66873219]=-59.5411,[66873220]=-77.7781,[66873221]=-58.0116,[66873240]=-3.06058,[66873241]=-26.0174,[66873244]=-1.43105,[66873264]=-10.3278,[66873265]=-4.86693,[66873290]=-4.15968,[66876672]=-24.9496,[66876673]=-10.8807,[66876675]=-40.6524,[66876677]=-12.7339,[66876723]=-2.30179,[66876747]=2.50935,[66895104]=-26.361,[66895105]=-23.6307,[66895107]=-186.017,[66895108]=-106.222,[66895133]=-0.722863,[66896256]=-205.453,[66896257]=-306.738,[66896258]=-332.576,[66896259]=-255.965,[66896260]=-212.575,[66896261]=-210.908,[66896280]=-82.9753,[66896281]=-47.1995,[66896285]=-188.084,[66896304]=-100.268,[66896305]=-82.2202,[66896328]=-85.6562,[66899712]=-42.9242,[66899713]=-24.7152,[66900864]=-3.08751,[66900865]=-66.8642,[66900866]=-281.201,[66900867]=-56.7838,[66900868]=-33.7728,[66900869]=-22.451,[66900888]=-0.469909,[66900892]=-11.1539,[66900936]=-3.52876,[66904320]=-52.408,[66905472]=-60.2154,[66905522]=-33.478,[66905523]=-2.45559,[66908165]=-7.65157,[66908544]=0.873617,[66908545]=-15.668,[66908930]=-15.4763,[66908931]=-40.9549,[66909697]=-10.9754,[66909698]=-106.067,[66909701]=-8.38585,[66910080]=-158.411,[66910081]=-15.9946,[66910083]=-8.45934,[66921985]=-5.18692,[66922011]=-67.1111,[66922368]=-56.1055,[66922369]=-64.0501,[66922372]=-242.73,[66922392]=-61.8217,[66922752]=-245.53,[66922753]=-214.823,[66922757]=-192.538,[66923136]=-85.8541,[66923137]=-596.706,[66923520]=-425.268,[66923521]=-395.887,[66923522]=-405.238,[66923523]=-271.679,[66923524]=-587.294,[66923525]=-287.05,[66923569]=-142.678,[66923904]=-573.49,[66923905]=-251.219,[66923906]=-175.252,[66923907]=-520.668,[66923908]=-509.75,[66923909]=-223.436,[66923928]=-29.8213,[66923929]=-93.0627,[66923931]=-127.308,[66923952]=-4.4508,[66923953]=-104.43,[66923955]=-103.249,[66923980]=-67.6699,[66926977]=-27.3303,[66927360]=-35.2227,[66927361]=-16.2278,[66927362]=-36.503,[66927363]=-31.3291,[66927365]=-11.8438,[66927745]=-18.0513,[66928132]=-10.4196,[66928153]=-23.5558,[66928154]=-40.4354,[66928179]=-10.5048,[66928512]=-318.856,[66928513]=-54.6951,[66928515]=-101.865,[66928516]=-123.894,[66928517]=-109.412,[66928563]=-33.2199,[66928587]=-9.88762,[66931968]=-0.793447,[66932352]=-22.7106,[66932736]=-66.8175,[66933120]=-45.0814,[66949632]=-51.049,[66950016]=-56.7371,[66950040]=-64.4559,[66950043]=-37.1863,[66950400]=-615.174,[66950402]=-316.258,[66950425]=-27.745,[66950428]=-296.121,[66950811]=-21.2137,[66950813]=-26.4838,[66950832]=-79.3491,[66951168]=-487.108,[66951169]=-161.647,[66951170]=-347.039,[66951171]=-20.1722,[66951172]=-696.433,[66951173]=-220.506,[66951193]=-255.318,[66951194]=-157.718,[66951218]=-63.4216,[66951552]=-475.643,[66951554]=-284.46,[66951555]=-264.752,[66951556]=-240.561,[66951557]=-155.044,[66951576]=-164.806,[66951577]=-149.861,[66951578]=-90.2706,[66951579]=-117.401,[66951580]=-202.319,[66951581]=-24.7937,[66951600]=-35.7542,[66951601]=-42.3194,[66951603]=-205.717,[66951604]=-32.5143,[66951605]=-20.0833,[66951624]=-11.2912,[66954624]=-8.53096,[66954625]=-11.9778,[66955008]=-43.9739,[66955009]=-55.9414,[66955033]=1.19912,[66955036]=-66.3044,[66955058]=-50.482,[66955776]=-151.873,[66955777]=-88.5886,[66955779]=-2.70044,[66955781]=-10.2193,[66955824]=-7.83628,[66955852]=-6.3076,[66956161]=-40.9111,[66956162]=-75.4322,[66956163]=-53.774,[66956164]=-33.6261,[66956184]=-39.4737,[66956185]=-202.42,[66956208]=-33.9295,[66956232]=-8.46299,[66960768]=-27.6425,[66983883]=-9.99204,[67011458]=-0.677903,[67021442]=1.89503,[67032961]=-15.411,[67033344]=4.42967,[67033345]=-6.01186,[67033395]=-11.7569,[67033728]=-90.2977,[67034113]=-59.866,[67034496]=-5.94189,[67034498]=-10.8489,[67034571]=-6.40407,[67037952]=8.63097,[67038720]=-9.7641,[67038721]=-35.257,[67061064]=3.43269,[67062144]=-33.4162,[67062149]=-8.14228,[67088644]=-26.1626,[67089792]=-221.183,[67089793]=-63.3829,[67089794]=-509.859,[67089796]=-272.371,[67089797]=-12.021,[67094401]=-44.9379,[67097856]=-6.97261,[67116360]=-194.689,[67117441]=-429.931,[67117442]=-102.295,[67117443]=-90.0711,[67117444]=-34.7501,[67117445]=-106.082,[67117513]=-7.43652,[67117515]=-2.57371,[67122048]=-113.691,[67122052]=-32.1037,[67122076]=-23.5754,[67129728]=-6.74259,[67130112]=6.24768,[67130113]=8.03021,[67135489]=-0.598544,[67143936]=-42.781,[67144704]=-115.22,[67145088]=-577.249,[67145091]=-53.8999,[67145092]=-9.51068,[67171584]=5.55953,[67171656]=4.43515,[67172736]=-191.56,[67172738]=-25.7435,[67172739]=-294.845,[67172741]=-419.006,[67172760]=-296.663,[67172762]=-11.8917,[67175810]=-7.31292,[67176960]=-4.75762,[67186561]=-72.1119,[67191168]=-0.906644,[67191169]=-0.729886,[67191171]=-1.1301,[67191172]=0.0157135,[67199232]=-12.0191,[67199233]=-66.778,[67199235]=-113.095,[67199236]=-10.0563,[67200384]=-105.909,[67200386]=-226.643,[67200388]=-102.5,[67200389]=-409.74,[67200459]=-32.2263,[67203840]=-22.5753,[67203841]=2.77798,[67203844]=-4.86704,[67204994]=-6.94708,[67204995]=-31.3305,[67208448]=-3.98311,[67226880]=9.28992,[67226882]=-97.3796,[67228032]=-95.3751,[67228033]=-347.802,[67228034]=-147.834,[67228035]=-264.643,[67228036]=-252.931,[67228037]=-101.031,[67228056]=-55.5442,[67228080]=-110.983,[67228104]=-65.5834,[67228105]=-21.9787,[67228108]=-40.8249,[67231490]=-10.827,[67232641]=-6.20145,[67232664]=-96.5359,[67246085]=0.242563,[67246464]=-1.42839,[67254528]=-34.9091,[67255296]=-91.4831,[67255371]=-1.16116,[67255680]=-33.9009,[67255681]=-139.363,[67255683]=-195.278,[67255684]=-35.9225,[67282946]=-65.918,[67283331]=-285.551,[67283381]=-137.232,[67283400]=-27.3456,[67287552]=-51.5063,[67287553]=-30.0166,[67287554]=-40.2102,[67287557]=-2.82635,[67287600]=-3.66031,[67287939]=-22.8571,[67287987]=-17.4159,[67350912]=-1.25205,[67351299]=-0.996076,[67351300]=1.08218,[67352064]=-6.28417,[67364737]=-41.3468,[67364738]=-18.0551,[67365120]=-56.6603,[67365121]=-74.3513,[67365122]=-112.499,[67365123]=-34.17,[67365124]=-116.203,[67365125]=-92.9552,[67365169]=-175.525,[67365171]=-68.9842,[67365195]=-225.077,[67365506]=-23.0914,[67365530]=-387.433,[67365532]=-71.0666,[67365555]=-389.541,[67365888]=-704.135,[67365890]=-191.391,[67365891]=-149.639,[67365892]=-150.972,[67365893]=-116.578,[67365939]=-18.2044,[67366272]=-365.646,[67366273]=-180.99,[67366274]=-557.969,[67366275]=-273.839,[67366276]=-486.125,[67366277]=-267.492,[67366296]=-22.0929,[67366297]=-85.9752,[67366299]=-32.0895,[67366321]=-580.213,[67366323]=-55.9731,[67366347]=-17.7169,[67369344]=-32.2098,[67369728]=-21.6606,[67369729]=-49.1521,[67370497]=-93.4942,[67370880]=-67.9732,[67370881]=-145.402,[67370882]=-130.262,[67370883]=-85.0242,[67370885]=-51.9045,[67370930]=-92.8542,[67374337]=-12.2793,[67374339]=-20.5666,[67374340]=0.60172,[67374387]=-0.804705,[67374411]=-18.3643,[67375104]=-31.3989,[67375489]=-15.1229,[67375539]=-23.9077,[67375562]=-9.53914,[67392768]=-74.3989,[67392771]=-58.4618,[67392773]=-3.13842,[67393153]=-142.026,[67393536]=-105.051,[67393537]=-335.435,[67393538]=-78.0639,[67393920]=-350.796,[67393921]=-89.678,[67393922]=-497.213,[67393923]=-283.913,[67393924]=-285.017,[67393925]=-400.751,[67393944]=-69.3412,[67393945]=-47.122,[67393946]=-546.859,[67393947]=-43.9435,[67397424]=-6.26322,[67398529]=-60.8366,[67398532]=-9.02118,[67406592]=3.32974,[67406667]=12.4545,[67406668]=5.30066,[67411200]=-12.1108,[67420416]=-121.525,[67420417]=-88.5145,[67420418]=-116.994,[67420419]=-147.116,[67420420]=-177.296,[67420421]=-116.683,[67420441]=-90.3269,[67420442]=-51.4511,[67420443]=0.86462,[67420467]=-225.822,[67420491]=-22.8364,[67420800]=-22.6992,[67421189]=-21.9381,[67421568]=-325.473,[67421569]=-294.143,[67421570]=-910.198,[67421571]=-346.099,[67421572]=-313.41,[67421573]=-356.208,[67421592]=-292.828,[67421593]=-871.842,[67421594]=-191.118,[67421595]=-41.4003,[67421596]=-244.605,[67421616]=-189.183,[67421617]=-158.292,[67421618]=-214.407,[67421642]=-164.638,[67421643]=-138.642,[67425024]=-85.7788,[67425025]=-116.628,[67425026]=-83.3976,[67425027]=-42.5478,[67425028]=-44.9963,[67425029]=-32.5111,[67425048]=-31.5201,[67426176]=-122.686,[67426177]=-103.539,[67426178]=-145.099,[67426179]=-96.3807,[67426180]=-109.387,[67426181]=-104.234,[67426200]=-48.3753,[67426201]=-80.4382,[67426224]=-40.1184,[67426228]=-25.4053,[67426250]=-158.925,[67426251]=-36.1783,[67426252]=-39.5586,[67429248]=-3.5206,[67429632]=-29.4207,[67429633]=-79.8996,[67429634]=-54.2941,[67429635]=-46.8451,[67429636]=-53.8132,[67429637]=-90.5063,[67429656]=-14.1704,[67429661]=-55.4628,[67429683]=-14.7451,[67430784]=-50.0645,[67430785]=-78.7272,[67430786]=-85.5796,[67430787]=-50.5622,[67430788]=-43.9803,[67430789]=-69.1277,[67430808]=-4.64514,[67430859]=-14.2,[67448064]=-116.719,[67448065]=-50.7972,[67448066]=-60.9237,[67448067]=-80.8335,[67448068]=-42.748,[67448069]=-33.8428,[67448088]=-106.05,[67448089]=-13.5742,[67448091]=-38.0929,[67448112]=-758.792,[67449216]=-502.801,[67449217]=-470.637,[67449218]=-282.099,[67449219]=-332.681,[67449220]=-245.2,[67449221]=-416.309,[67449240]=-385.809,[67449243]=-391.421,[67449244]=-118.278,[67449266]=-81.5487,[67449289]=-28.38,[67452672]=-39.2778,[67452673]=-76.0764,[67452720]=-4.80457,[67453824]=-95.6935,[67453825]=-119.427,[67453826]=-151.266,[67453827]=-82.9253,[67453828]=-102.813,[67453829]=-94.7274,[67453850]=-79.9895,[67457280]=-29.24,[67457281]=-56.2478,[67457282]=-61.3568,[67457283]=-94.2339,[67457284]=-79.3072,[67457285]=-67.2227,[67457304]=-30.4154,[67461505]=-23.8825,[67461508]=-9.03648,[67461889]=5.15219,[67461891]=0.687112,[67461893]=23.0083,[67466496]=-2.11776,[67466499]=-1.65401,[67474944]=-64.245,[67474945]=-19.7102,[67475328]=-296.095,[67475330]=-86.0186,[67475354]=-23.0205,[67475712]=-227.447,[67475713]=-212.953,[67475714]=-85.2598,[67475715]=-82.2889,[67475716]=-131.36,[67475717]=-98.1736,[67475736]=4.69945,[67475787]=-25.1704,[67476096]=-150.263,[67476097]=-85.7161,[67476098]=-169.535,[67476099]=-77.5086,[67476100]=-50.643,[67476101]=-163.858,[67476480]=-921.603,[67476481]=-182.082,[67476482]=-487.621,[67476483]=-210.178,[67476484]=-291.271,[67476485]=-116.714,[67476507]=-42.3128,[67476508]=-294.494,[67476531]=-32.6014,[67476555]=-225.077,[67476864]=-525.016,[67476865]=-366.344,[67476866]=-725.221,[67476867]=-314.724,[67476868]=-288.794,[67476869]=-433.871,[67476889]=-284.43,[67476890]=-84.7843,[67476892]=-118.589,[67476912]=-113.14,[67476913]=-28.1336,[67476914]=-23.5834,[67476915]=-69.009,[67476939]=-144.718,[67480320]=-36.9812,[67480323]=-0.974421,[67480324]=-9.86714,[67480371]=-10.3615,[67480706]=-124.038,[67481088]=-52.098,[67481089]=-136.355,[67481139]=-12.9515,[67481472]=-66.6228,[67481473]=-119.351,[67481474]=-115.628,[67481475]=-106.652,[67481476]=-79.117,[67481477]=-224.453,[67481496]=-50.6562,[67481498]=-18.3634,[67481520]=-5.39934,[67481521]=-25.7009,[67481547]=-17.9807,[67484544]=-37.7468,[67484570]=-31.6585,[67484928]=-75.7043,[67484929]=-71.2747,[67484930]=-68.8739,[67484931]=-21.8422,[67484952]=-51.3606,[67486080]=-37.5775,[67486083]=-47.3026,[67486085]=-15.4053,[67486108]=-25.479,[67502976]=-622.7,[67502977]=-153.381,[67503000]=-389.541,[67503360]=-48.0327,[67503361]=-125.488,[67503362]=-71.6757,[67503363]=-286.674,[67503364]=-55.9119,[67503365]=-186.011,[67503408]=-101.216,[67503412]=-6.77711,[67503745]=-453.813,[67503748]=-141.833,[67504128]=-174.777,[67504129]=-212.727,[67504130]=-294.276,[67504131]=-178.784,[67504132]=-186.204,[67504133]=-163.815,[67504152]=-135.708,[67504153]=-407.02,[67504154]=-500.576,[67504176]=-296.094,[67504512]=-255.018,[67504513]=-275.627,[67504514]=-319.847,[67504515]=-355.393,[67504516]=-605.255,[67504517]=-373.214,[67504536]=-162.2,[67504538]=-134.854,[67504539]=-22.1605,[67504560]=-23.624,[67507608]=-5.46807,[67507972]=-10.5615,[67508736]=-61.5759,[67508737]=-48.0353,[67508738]=-36.3632,[67509120]=-93.9296,[67509121]=-100.237,[67509124]=-71.4198,[67509125]=-80.1133,[67509147]=-38.8959,[67509168]=-99.6067,[67512577]=-112.07,[67512579]=-77.6643,[67512602]=-117.141,[67512604]=-66.4147,[67512624]=-7.61557,[67512627]=-5.06442,[67512629]=-12.7409,[67513728]=-52.5556,[67513733]=-24.9335,[67517184]=-16.9046,[67517185]=-23.3015,[67517187]=-13.7986,[67517188]=-21.9756,[67518336]=-54.7027,[67518337]=-14.51,[67518338]=-91.0313,[67518339]=-34.1054,[67521792]=-2.72795,[67521793]=-5.97728,[67521796]=-7.80626,[67531008]=-90.6143,[67531009]=-104.145,[67531010]=-146.608,[67531011]=-68.3757,[67531012]=-144.017,[67531013]=-124.554,[67531032]=-126.971,[67531033]=-27.5566,[67531059]=-7.95026,[67531776]=-522.462,[67532160]=-344.46,[67532161]=-273.994,[67532162]=-663.494,[67532163]=-348.503,[67532164]=-320.054,[67532165]=-334.565,[67532184]=-583.011,[67532185]=-243.205,[67532186]=-550.46,[67532187]=-133.047,[67532188]=-125.884,[67532189]=-251.21,[67532210]=-746.369,[67532212]=-84.8659,[67532234]=-10.7811,[67532235]=-16.8351,[67532236]=-169.718,[67535306]=-9.8744,[67535616]=-41.4646,[67535617]=-108.505,[67535618]=-155.445,[67535619]=-46.526,[67535620]=-34.3082,[67535621]=-69.1918,[67535667]=-12.9245,[67536768]=-145.519,[67536769]=-131.291,[67536770]=-109.218,[67536771]=-112.326,[67536772]=-65.6895,[67536773]=-105.719,[67536792]=-34.5833,[67536793]=-39.9492,[67536795]=-59.0647,[67536797]=-5.58199,[67536819]=-16.7333,[67536843]=-35.9363,[67540224]=-36.6686,[67540226]=-67.6719,[67540228]=-28.7658,[67540229]=-63.0632,[67540272]=-4.57379,[67541376]=-45.6998,[67541377]=-40.0138,[67541380]=-18.5166,[67541381]=-37.9898,[67558656]=-34.9933,[67558657]=-79.3384,[67558658]=-341.882,[67558659]=-152.837,[67558660]=-143.315,[67558661]=-53.8583,[67558680]=-58.9393,[67558683]=-21.6272,[67559425]=-21.9483,[67559808]=-241.178,[67559809]=-459.421,[67559810]=-297.594,[67559811]=-307.528,[67559812]=-312.938,[67559813]=-251.332,[67559832]=-495.23,[67559834]=-211.215,[67559836]=-27.2303,[67559837]=-138.843,[67559856]=-46.5302,[67559857]=-916.582,[67559860]=-209.654,[67559881]=-39.4372,[67559882]=-274.532,[67559883]=-68.0156,[67563264]=-42.6281,[67563266]=-73.9389,[67563267]=-10.9108,[67563268]=-33.5817,[67563269]=-3.75952,[67563315]=-24.1362,[67564416]=-127.478,[67564417]=-120.186,[67564418]=-272.447,[67564419]=-106.794,[67564420]=-115.827,[67564421]=-138.176,[67564441]=-8.27203,[67564442]=-189.215,[67564443]=-84.739,[67564445]=-8.10096,[67564466]=-10.8779,[67564489]=-62.5568,[67567873]=-47.7029,[67567876]=-73.4428,[67567877]=-61.0787,[67567899]=-15.6885,[67569024]=-64.0661,[67569025]=-116.109,[67569026]=-143.276,[67569028]=-60.4208,[67572096]=-5.88043,[67572481]=0.933778,[67573248]=-6.9623,[67573253]=-5.33587,[67577088]=-13.3522,[67577090]=-13.3793,[67585536]=-48.8707,[67585587]=-15.0243,[67585924]=-3.98658,[67586305]=-26.8017,[67586306]=-128.734,[67586307]=-210.372,[67586328]=-110.412,[67586329]=-101.461,[67586355]=-28.3983,[67586688]=-119.935,[67586690]=-89.5882,[67586693]=-87.6053,[67587072]=-372.523,[67587073]=-200.13,[67587074]=-263.024,[67587075]=-396.186,[67587076]=-280.574,[67587077]=-237.682,[67587096]=-192.945,[67587097]=-76.1089,[67587099]=-538.111,[67587100]=-593.701,[67587121]=-834.115,[67587123]=-324.151,[67587456]=-259.424,[67587457]=-247.952,[67587458]=-571.795,[67587459]=-279.681,[67587460]=-253.487,[67587461]=-275.018,[67587480]=-206.352,[67587481]=-414.57,[67587482]=-48.9832,[67587483]=-174.489,[67587507]=-332.693,[67587508]=-65.0667,[67587531]=-99.1135,[67590529]=-81.2238,[67590912]=-13.0877,[67590913]=-41.8028,[67591682]=-17.9091,[67591683]=-33.269,[67592064]=-57.2061,[67592065]=-94.3476,[67592066]=-106.865,[67592067]=-168.005,[67592069]=-75.676,[67592088]=-54.9133,[67592113]=-52.7887,[67592115]=-23.7592,[67595137]=-41.4733,[67595520]=-40.9782,[67595524]=-60.6146,[67596673]=-39.1091,[67596676]=-26.5164,[67613568]=-99.2129,[67613953]=-141.887,[67614337]=-592.099,[67614341]=-76.723,[67614720]=-475.919,[67614721]=-281.363,[67614722]=-238.726,[67614723]=-402.86,[67614724]=-249.213,[67614725]=-116.751,[67615104]=-394.66,[67615105]=-259.587,[67615106]=-1228.03,[67615108]=-359.859,[67615109]=-412.275,[67615128]=-1083,[67615129]=-295.882,[67615131]=-48.0502,[67615133]=-78.3223,[67615152]=-182.617,[67615154]=-64.0485,[67618176]=-53.1473,[67618177]=-12.4235,[67618180]=-41.3038,[67618560]=-31.4667,[67619328]=-28.0018,[67619329]=-30.9345,[67619332]=-138.147,[67619333]=-88.7258,[67619712]=-136.364,[67619713]=-93.6972,[67619714]=-135.515,[67619715]=-86.4877,[67619716]=-104.746,[67619717]=-109.482,[67619736]=-15.3322,[67619737]=-19.8475,[67619738]=-168.458,[67619761]=-43.6252,[67623168]=-48.583,[67623169]=-79.0041,[67623197]=-63.7798,[67642753]=-91.2574,[67642755]=-69.4659,[67647360]=-29.6228,[67647361]=-106.323,[67651972]=-49.7159,[67670402]=-46.2622,[67670405]=-84.9905,[67673856]=-34.5711,[67673857]=-33.1949,[67673858]=-45.9171,[67675008]=-208.577,[67675009]=-78.5434,[67675010]=-123.827,[67675011]=-45.4094,[67675056]=-15.9251,[67675080]=-100.212,[67678464]=-83.7756};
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
