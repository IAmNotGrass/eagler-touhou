local practice_code=0;
local practice_stage=5,practice_slot=1,practice_native=true;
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
local wait_for=1468;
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
local AE_TARGET=5;
local AE_PRACTICE=false;
local AE_LAST_STAGE=6;
local AE_WIN="reimu_stage5_win";
local AE_NEXT="reimu_stage6";
local AE_ENDING="ending/reimu";
local AE_SEED=1957490;
local AE_EPSILON=0.25;
local AE_ALLOWED=0;
local AE_NEAR=110;
local AE_FAR=230;
local AE_DURATION=24;
local AE_CHARGE=90;
local AE_CAUTION=70;
local AE_CRITICAL=40;
local AE_GUARD=true;
local AE_PALETTE=[0,1,2,3,4,5];
local AE_CHECKPOINT={["stage"]=4.0,["phase"]=3.0,["ehp"]=-2.0,["emax"]=300.0,["hp"]=20.0,["shield"]=1.0,["water"]=680.0,["water_max"]=1000.0,["stock"]=0.0,["energy"]=0.0,["enabled"]=0.0,["event"]="reimu_stage4_win",["continues"]=0.0,["px"]=1204.0,["py"]=287.0,["ex"]=1355.35,["ey"]=287.6,["com"]=0.0,["attack"]=1301.0,["frame"]=41220};
local AE_EVALUATION=false;
local AE_Q={[159261696]=-13.2611,[159261747]=-13.4221,[159262080]=43.8711,[159262082]=12.9307,[159262084]=8.07532,[159262085]=36.7246,[159262106]=10.3246,[159262108]=11.2161,[159262131]=0.336555,[159262464]=1.1625,[159262465]=20.4904,[159262466]=-1.64588,[159262467]=-0.858607,[159262488]=3.99613,[159262513]=6.76901,[159262515]=-1.45143,[159262848]=23.5901,[159263232]=54.786,[159263235]=1.27694,[159263237]=4.99116,[159263283]=18.9932,[159263619]=11.4786,[159263620]=0.907707,[159263667]=11.3659,[159263691]=5.22693,[159289752]=9.14315,[159289776]=21.4728,[159290112]=23.7822,[159290885]=5.2678,[159291264]=3.11075,[159317760]=22.9339,[159317761]=2.45733,[159317763]=-3.08279,[159317764]=0.752304,[159317765]=3.60087,[159318915]=2.17487,[159318916]=8.77412,[159345432]=18.3871,[159372291]=0.420507,[159372672]=14.7756,[159372674]=-1.76148,[159372675]=1.81162,[159372676]=0.301718,[159372677]=2.63281,[159372696]=7.06431,[159372698]=1.95004,[159372720]=-5.07637,[159372722]=-8.2081,[159372723]=2.75127,[159372725]=0.997084,[159372747]=7.60086,[159373056]=1.0188,[159373081]=0.623654,[159373107]=8.09888,[159373130]=-8.2646,[159373131]=10.3012,[159373132]=2.92073,[159373875]=3.1342,[159374261]=1.20313,[159401520]=5.9671,[159483652]=0.574096,[159484800]=13.3113,[159484825]=0.756228,[159484875]=1.4338,[159510912]=1.43552,[159593472]=-15.5492,[159593475]=0.47492,[159593856]=98.7475,[159593857]=-5.70106,[159593858]=24.3175,[159593860]=-1.86887,[159593861]=29.0126,[159593907]=12.2247,[159594240]=22.7793,[159594242]=7.41965,[159594243]=13.5337,[159594245]=11.3279,[159594290]=24.374,[159594291]=-0.687984,[159594673]=4.08001,[159595008]=17.6247,[159595392]=2.74556,[159595395]=7.9979,[159621168]=5.19324,[159621528]=11.0112,[159621552]=18.4247,[159621936]=6.74035,[159622704]=24.5651,[159649586]=-14.8163,[159650738]=26.2509,[159704064]=-2.38937,[159704448]=-14.2527,[159704472]=8.34167,[159704473]=-11.2838,[159704498]=-0.812715,[159704499]=-14.6791,[159704523]=-1.80767,[159704832]=-5.04844,[159704836]=-4.94181,[159704837]=24.3526,[159704880]=24.3604,[159704881]=-2.41716,[159704883]=-5.54695,[159704884]=18.8347,[159705600]=22.7975,[159705651]=4.48742,[159705986]=24.3389,[159706035]=23.7274,[159706059]=20.2982,[159732480]=0.321775,[159732528]=0.224206,[159815040]=-11.0979,[159815091]=-14.5718,[159816576]=17.2266,[159842688]=1.08687,[159925299]=1.5859,[159925632]=3.38993,[159926400]=1.68054,[159926784]=6.75221,[159926787]=18.2384,[159926835]=8.7538,[159927218]=2.20982,[159954432]=7.74018,[159954816]=10.0308,[159981696]=14.6792,[160036224]=18.9184,[160037376]=14.9106,[160065024]=4.05164,[160257024]=10.8728,[160257028]=-0.510608,[160257029]=-2.63038,[160257075]=0.188592,[160257408]=7.04724,[160257459]=1.90194,[160257792]=9.19743,[160258560]=18.818,[160284720]=3.99573,[160284721]=4.22455,[160285056]=-0.723942,[160285058]=2.00193,[160285488]=5.48923,[160313092]=1.04197,[160313139]=0.870773,[160367616]=-4.9757,[160367619]=0.343856,[160367667]=-10.788,[160368000]=0.191821,[160368384]=-0.641064,[160395696]=0.149127,[160395700]=0.81717,[160397232]=4.59467,[160478597]=-14.1691,[160589184]=13.6291,[160589568]=17.6365,[160589952]=11.3394,[160590384]=1.68585,[160699392]=2.08115,[160700928]=1.28053,[160755456]=2.72151,[160921011]=2.4882,[160948225]=-0.546616,[160948272]=3.24573,[160948608]=1.52505,[160949425]=3.5324,[160976642]=-14.1639,[161004341]=1.15614,[161032756]=1.58139,[161059968]=2.07388,[161060017]=2.71021,[161249280]=15.5242,[161261568]=-8.63831,[161261619]=-2.73109,[161261621]=4.42847,[161261952]=-3.55132,[161261954]=7.52354,[161261976]=0.371599,[161262003]=8.14794,[161262336]=15.3838,[161262339]=13.3182,[161262340]=-11.6365,[161262360]=4.80299,[161262387]=2.56966,[161262720]=25.9672,[161262722]=4.33894,[161263104]=25.1748,[161263105]=-2.15021,[161263128]=1.13329,[161263155]=7.01599,[161263179]=-6.71388,[161263180]=1.42593,[161263488]=2.62671,[161266176]=-6.93698,[161266227]=-6.23557,[161266560]=-6.46532,[161266562]=0.785328,[161266563]=-0.0893027,[161266565]=-8.0301,[161266584]=-21.9563,[161266585]=0.0295582,[161266587]=-0.117965,[161266611]=-5.55246,[161266612]=-12.5576,[161266636]=0.380622,[161266944]=-25.9142,[161266945]=-3.72474,[161266946]=4.24568,[161266948]=-14.6657,[161266949]=-8.85393,[161266968]=-10.4277,[161267328]=9.82572,[161267329]=5.39804,[161267352]=8.46174,[161267403]=-2.481,[161267712]=18.8081,[161267713]=3.42817,[161267715]=0.690863,[161267716]=0.901271,[161267717]=-3.21411,[161267736]=3.30472,[161267741]=7.68567,[161267763]=12.3504,[161267787]=2.43315,[161268096]=12.1859,[161268098]=-14.1399,[161268099]=11.6343,[161268100]=-0.0817172,[161268101]=5.72509,[161268144]=14.6205,[161268147]=-0.452851,[161289648]=6.90061,[161289985]=4.76156,[161293824]=-8.17391,[161294640]=-10.7244,[161295024]=-14.0734,[161295048]=0.932203,[161295049]=0.740204,[161295384]=1.71834,[161295432]=-6.11342,[161317632]=-0.545203,[161317634]=-12.5434,[161318835]=5.85926,[161322240]=1.0869,[161322242]=1.84115,[161322243]=-5.75648,[161322268]=-15.6535,[161322315]=-6.6373,[161323392]=4.30044,[161323395]=0.510216,[161323467]=1.17827,[161345328]=1.44525,[161359106]=23.1602,[161372160]=0.0430797,[161372211]=8.27358,[161372544]=-0.964793,[161372595]=1.90575,[161372619]=12.3304,[161372979]=-0.755309,[161372980]=19.1354,[161373336]=4.53909,[161373747]=20.5299,[161374104]=-5.18011,[161374131]=-3.96028,[161377152]=-4.28908,[161377154]=-2.13114,[161377156]=0.683492,[161377202]=-1.67754,[161377203]=-3.97977,[161377227]=-3.74342,[161377536]=-9.4196,[161377537]=-9.08264,[161377538]=2.22427,[161377539]=2.8679,[161377587]=-9.48622,[161377611]=-13.7558,[161377969]=0.923202,[161378304]=7.64173,[161378328]=17.1584,[161378354]=-0.180126,[161378355]=-12.3575,[161378379]=-0.605046,[161378688]=-2.5077,[161378736]=3.32602,[161378739]=2.35454,[161378763]=12.676,[161401781]=-0.464443,[161405616]=-10.5242,[161406000]=8.80857,[161432832]=-2.15967,[161432856]=-4.35035,[161455921]=15.9593,[161457072]=-1.86321,[161483520]=-4.92144,[161483525]=-3.289,[161483571]=40.5562,[161483595]=-17.5388,[161487744]=-5.60092,[161487749]=-2.6061,[161487795]=-0.101685,[161488896]=25.5217,[161488947]=30.9407,[161489331]=-2.10454,[161511216]=15.8701,[161515056]=-0.104746,[161515824]=1.66811,[161516208]=0.905711,[161516544]=-4.6696,[161516592]=8.38895,[161516593]=6.46991,[161516596]=5.01144,[161581057]=20.084,[161581440]=20.1985,[161581491]=7.33077,[161593344]=29.7975,[161593371]=10.4336,[161593395]=-2.0374,[161593728]=22.6294,[161593777]=0.263586,[161593779]=-1.09234,[161594112]=25.7615,[161594136]=-8.47485,[161594163]=9.1295,[161595264]=-0.309446,[161595315]=-0.376376,[161595339]=-0.258579,[161597952]=5.25952,[161598336]=-8.74476,[161598338]=-13.7415,[161598339]=1.96856,[161598340]=-0.0758519,[161598341]=0.522007,[161598360]=0.704651,[161598387]=-58.2155,[161598720]=-12.2764,[161598721]=-6.48313,[161598724]=-12.7412,[161598744]=-10.8397,[161598771]=-3.49317,[161599104]=10.778,[161599130]=-5.43451,[161599153]=-1.90896,[161599488]=10.1559,[161599489]=-13.4487,[161599490]=-8.93501,[161599491]=-1.57978,[161599492]=1.86634,[161599493]=2.39617,[161599541]=2.62502,[161599872]=31.7539,[161599873]=-3.29691,[161599874]=11.969,[161599875]=-3.23918,[161599876]=1.85851,[161599877]=21.6464,[161599896]=-1.80196,[161599897]=1.55365,[161599923]=5.72595,[161621376]=0.734691,[161621424]=10.5486,[161621788]=10.3027,[161622580]=0.852995,[161626032]=-14.0802,[161626392]=23.3805,[161626800]=-11.2475,[161626824]=0.697554,[161627520]=7.46164,[161627524]=0.489534,[161627568]=10.4221,[161649408]=10.9683,[161649432]=7.28265,[161649461]=21.0405,[161654016]=-17.5622,[161654019]=-11.3918,[161654784]=2.39013,[161655168]=4.46334,[161678256]=7.60041,[161682816]=0.483306,[161690880]=23.3064,[161690904]=17.9055,[161703985]=8.052,[161704320]=5.54355,[161704344]=4.1724,[161704371]=-11.5685,[161704372]=0.227356,[161704395]=9.78718,[161704704]=-3.35438,[161704753]=-7.91906,[161704755]=4.98249,[161704779]=10.5976,[161705907]=9.58231,[161708928]=-1.75651,[161708933]=-1.20347,[161708979]=-2.72723,[161709312]=-8.7259,[161709336]=2.88877,[161709362]=-5.29208,[161709363]=-23.8273,[161709387]=-13.8866,[161709747]=-11.5716,[161710080]=-3.26923,[161710081]=11.9228,[161710082]=2.00225,[161710083]=2.94665,[161710084]=-1.68333,[161710085]=26.6975,[161710106]=1.80124,[161710132]=2.51233,[161710133]=-4.61536,[161710155]=1.65384,[161710464]=6.7678,[161710466]=0.963364,[161710467]=1.99277,[161710488]=2.43655,[161710515]=-5.02693,[161731632]=8.15847,[161731968]=1.92173,[161732016]=-2.59875,[161732400]=5.04508,[161733509]=20.6661,[161737008]=18.6611,[161738160]=5.2521,[161738163]=3.07713,[161764608]=1.10608,[161764612]=0.832815,[161764683]=-0.0669685,[161765760]=22.271,[161814936]=1.35241,[161814961]=1.50695,[161814963]=2.02063,[161814987]=0.157174,[161815346]=23.7413,[161815347]=1.88967,[161819520]=-14.1442,[161819904]=7.98069,[161819952]=1.26784,[161820312]=23.7744,[161820339]=1.55448,[161820340]=0.398196,[161820672]=1.36218,[161820721]=20.6438,[161820723]=17.5171,[161820725]=13.6871,[161820747]=-5.90407,[161821059]=1.88632,[161821107]=5.19079,[161842608]=18.1724,[161842944]=12.2605,[161847605]=2.18513,[161847984]=29.8747,[161847985]=20.136,[161848368]=17.712,[161848706]=5.15579,[161848707]=4.04146,[161925120]=3.2109,[161925888]=17.6264,[161926272]=1.87403,[161929728]=-9.27685,[161929729]=-0.0833081,[161930112]=-2.02894,[161930496]=-0.0573269,[161930880]=20.128,[161931264]=3.69696,[161931268]=2.0575,[161931648]=-1.06729,[161958528]=0.987047,[161959296]=1.30606,[161981184]=-3.56274,[161985794]=0.769639,[161986944]=3.39235,[162035712]=13.7099,[162035763]=7.86495,[162036531]=20.8484,[162040704]=7.93959,[162040707]=-0.0883061,[162040709]=-1.63981,[162040779]=3.73352,[162041088]=0.437189,[162041859]=2.17819,[162041885]=2.96107,[162041907]=-1.38835,[162041931]=3.85736,[162119472]=7.41147,[162152115]=0.677005,[162152116]=-14.1249,[162178608]=-0.103007,[162180096]=-2.73834,[162180144]=-3.57229,[162256896]=4.12269,[162256899]=14.0603,[162257664]=5.36867,[162261888]=-0.937919,[162261892]=-8.8835,[162261893]=-0.736218,[162262656]=12.8834,[162262707]=5.43487,[162263040]=2.91635,[162263042]=-8.36024,[162263043]=1.35964,[162263045]=2.60096,[162284976]=2.51586,[162290352]=-10.7462,[162290690]=9.69573,[162317568]=-12.3264,[162318720]=14.0279,[162318725]=0.943702,[162367872]=-0.0178963,[162372480]=10.394,[162372483]=-0.582926,[162372484]=0.546765,[162372867]=0.982782,[162373273]=-2.88376,[162373299]=-8.19051,[162373632]=9.93543,[162373656]=3.21961,[162373658]=-15.3126,[162373683]=5.11694,[162373684]=-2.21506,[162395568]=2.61957,[162396720]=15.9748,[162396721]=12.3427,[162400944]=4.43945,[162400948]=5.76645,[162483456]=0.736973,[162484224]=2.468,[162506112]=-1.60845,[162506113]=13.7839,[162506160]=2.00163,[162506544]=-0.940594,[162511536]=2.60536,[162511537]=0.545933,[162593664]=0.880983,[162649344]=2.76369,[162649349]=-0.0512036,[162705028]=14.0768,[162759936]=0.314759,[162926592]=1.21647,[162982272]=2.41764,[162982276]=0.940629,[163036033]=1.30043,[163037568]=1.24651,[163233792]=-48.0213,[163233816]=-24.8668,[163234176]=43.0018,[163234178]=-7.54473,[163234227]=-1.12818,[163234560]=18.6848,[163234563]=-12.1083,[163234584]=-2.46773,[163234611]=11.7184,[163234635]=-2.18627,[163234944]=10.1698,[163234968]=-21.3212,[163235331]=-12.3563,[163235332]=15.0496,[163235333]=5.80068,[163235712]=16.9611,[163235714]=3.3361,[163235736]=4.48611,[163235764]=1.60434,[163238400]=8.15264,[163238784]=-65.1731,[163238786]=-4.13299,[163238808]=-7.2794,[163238835]=-46.1019,[163239168]=-61.5415,[163239170]=26.6399,[163239219]=-19.1138,[163239244]=-23.6621,[163239552]=23.7793,[163239554]=-22.0582,[163239936]=-8.80325,[163239937]=-10.8209,[163239939]=-15.4815,[163239940]=18.3848,[163239941]=-1.14533,[163239988]=-8.20693,[163240320]=-11.5864,[163240371]=-6.12901,[163243008]=-11.2963,[163243827]=-23.9938,[163244160]=28.0072,[163244184]=-13.8359,[163244211]=-1.31853,[163244544]=-18.0058,[163244548]=-10.5387,[163244595]=-4.94927,[163244928]=5.24397,[163244930]=-2.87688,[163244979]=-12.6257,[163244980]=-2.90511,[163244981]=-7.77124,[163262592]=18.3261,[163263384]=3.92167,[163266432]=-15.7843,[163266480]=-15.5024,[163266504]=-9.75175,[163266816]=-12.8005,[163266888]=-0.288404,[163271040]=0.134648,[163272192]=-4.95833,[163272629]=-3.79173,[163289472]=0.307837,[163289856]=-26.0878,[163289907]=0.997006,[163291008]=-7.09932,[163291032]=1.46817,[163294464]=-14.2651,[163294515]=-25.1682,[163294516]=-2.41566,[163300224]=6.16887,[163300229]=23.1933,[163300275]=2.43963,[163344768]=13.3426,[163344792]=-41.8804,[163344819]=4.45729,[163344843]=-5.28216,[163345152]=11.7078,[163345203]=-0.562751,[163345536]=8.35924,[163345920]=2.31552,[163345922]=1.51383,[163345923]=6.01271,[163346304]=3.01168,[163346332]=2.90015,[163346356]=2.52684,[163349376]=7.08615,[163349378]=-38.4178,[163349400]=0.739197,[163349401]=-4.11478,[163349427]=-5.95451,[163349451]=8.92966,[163349760]=16.5089,[163349762]=20.8182,[163349784]=-28.7097,[163349810]=19.7718,[163349811]=-3.49452,[163349835]=-2.05818,[163350192]=8.66484,[163350528]=-12.8399,[163350579]=6.68337,[163350603]=-33.2878,[163350916]=-9.11606,[163350963]=14.0836,[163353984]=-2.66366,[163354392]=1.17813,[163354443]=0.888624,[163355136]=-8.10478,[163355139]=-0.633503,[163355520]=4.6677,[163355525]=6.73959,[163355548]=3.99172,[163372848]=-4.85695,[163377024]=-22.0902,[163401624]=20.8494,[163410818]=-10.6861,[163432705]=0.724152,[163433856]=6.22756,[163433861]=21.6304,[163455362]=2.47555,[163456152]=2.60955,[163456203]=1.99582,[163456896]=22.5064,[163456901]=3.06277,[163460352]=-8.86205,[163460355]=-1.08327,[163460376]=-2.15789,[163460787]=-27.7291,[163461120]=17.9903,[163461504]=19.1602,[163461507]=14.2479,[163488000]=-4.33986,[163489154]=5.5746,[163565618]=-18.8564,[163565619]=1.65396,[163565952]=17.0733,[163565957]=11.4071,[163565976]=-22.1173,[163566003]=1.63889,[163566336]=-2.0127,[163566341]=1.55646,[163566360]=14.7662,[163566387]=-49.758,[163566720]=0.472552,[163566770]=0.853755,[163566771]=-30.0248,[163567104]=-18.0347,[163567106]=10.7439,[163567107]=2.67412,[163567155]=0.973808,[163567156]=-10.8602,[163567488]=-9.31042,[163567512]=8.47316,[163567539]=-32.4571,[163567541]=2.10402,[163567563]=-5.41888,[163570176]=7.59624,[163570179]=-13.0221,[163570225]=-17.1036,[163570227]=-9.77367,[163570560]=-59.0613,[163570561]=-18.6747,[163570564]=-5.03027,[163570565]=-9.26731,[163570584]=-1.64789,[163570610]=-8.63761,[163570611]=-27.8212,[163570613]=-7.36672,[163570944]=-53.7009,[163570945]=20.2781,[163570968]=-12.163,[163570972]=-2.05643,[163570992]=-11.8052,[163570994]=-4.21988,[163570995]=-66.7273,[163571019]=-1.58686,[163571333]=3.02746,[163571352]=1.35976,[163571403]=1.029,[163571712]=-16.0672,[163571714]=-14.0521,[163571716]=-1.93839,[163572096]=-19.5378,[163572101]=3.44772,[163572120]=-6.07394,[163574784]=-9.99186,[163574835]=-7.83078,[163575168]=-5.01351,[163575169]=-6.56593,[163575219]=-8.60859,[163575936]=-8.49738,[163575985]=-6.48141,[163576320]=-4.11495,[163576321]=10.4647,[163576704]=15.8932,[163576705]=1.10493,[163576757]=-7.88685,[163598208]=-5.88248,[163598256]=0.0105595,[163598280]=-8.30002,[163598285]=0.0438684,[163598616]=-1.74726,[163598664]=-5.397,[163602434]=0.409785,[163602820]=0.293882,[163604016]=-16.0499,[163604040]=-3.31592,[163621683]=-29.629,[163622400]=5.08064,[163622784]=-1.00446,[163622835]=-24.6621,[163626241]=-2.94667,[163627394]=4.7832,[163627395]=-4.18353,[163627445]=-6.26067,[163650480]=6.19371,[163676544]=7.91767,[163676595]=10.9329,[163676619]=1.56775,[163676928]=-9.00653,[163676931]=6.51988,[163676955]=8.67553,[163677696]=7.02332,[163677699]=1.92178,[163678080]=18.7674,[163678104]=6.59455,[163678131]=5.61028,[163681152]=-3.48018,[163681226]=-29.1314,[163681227]=-15.2487,[163681536]=-2.12651,[163681538]=-2.67734,[163681539]=-6.58798,[163681587]=-11.734,[163681588]=-15.9732,[163682304]=6.77246,[163682305]=-10.8933,[163682354]=22.1481,[163682379]=2.95771,[163682688]=14.4174,[163682692]=7.44467,[163682737]=15.8319,[163682739]=-27.3177,[163682764]=-16.2126,[163686528]=-12.0907,[163686960]=-10.1945,[163686963]=-9.21235,[163686987]=-18.3294,[163686988]=13.5501,[163687300]=2.29757,[163704576]=18.7161,[163709256]=-0.602047,[163713408]=0.204137,[163714608]=-4.33226,[163733376]=9.52514,[163733400]=15.9664,[163737984]=23.2089,[163738009]=4.87633,[163738035]=5.42742,[163786752]=18.3134,[163787136]=53.149,[163787187]=14.414,[163787520]=8.98731,[163787904]=5.36289,[163787908]=4.15222,[163788676]=7.34926,[163792128]=-48.9227,[163792152]=-5.99841,[163792179]=-14.8208,[163793280]=11.3958,[163793304]=5.50584,[163797888]=1.48753,[163819776]=-3.32169,[163843970]=5.39479,[163897728]=16.9772,[163898112]=6.60534,[163898117]=-16.0217,[163898496]=-4.59742,[163898880]=8.21,[163899265]=2.74733,[163899267]=6.53532,[163902720]=-10.0752,[163902768]=-6.98753,[163903488]=-10.5399,[163903489]=-0.293545,[163903512]=-8.0337,[163906944]=-18.4181,[163907328]=0.113293,[163907379]=-13.4861,[163907765]=-1.02548,[163908096]=4.33289,[163930368]=11.3851,[163954560]=5.40184,[163958016]=-6.31986,[163958018]=-8.98209,[163959168]=-6.9516,[163963776]=-2.1467,[163963779]=2.52709,[164008320]=5.71082,[164012544]=-11.1722,[164012928]=-32.5508,[164012930]=-15.2716,[164012952]=-13.2261,[164013312]=-3.85516,[164014080]=14.2083,[164014082]=-0.618552,[164014084]=-12.2271,[164014128]=10.9749,[164018304]=-0.802768,[164018688]=-13.3967,[164040960]=0.536698,[164123520]=-13.8269,[164124672]=-16.0575,[164124723]=-21.0975,[164229120]=14.4653,[164229504]=-38.2476,[164229888]=10.589,[164229939]=-7.03638,[164230277]=0.342176,[164230656]=9.43477,[164231040]=19.6892,[164231045]=2.43322,[164233728]=-39.0637,[164233779]=-33.8297,[164234112]=-34.9136,[164234136]=-29.2322,[164234496]=-21.9142,[164234520]=-28.8995,[164234523]=-1.66996,[164234571]=-16.6782,[164234880]=-4.45105,[164234904]=-29.0087,[164234931]=-2.82504,[164235264]=-12.2184,[164235648]=-14.2518,[164235699]=-10.8548,[164239488]=-15.8781,[164261784]=6.66676,[164262144]=5.17439,[164286336]=1.61507,[164289792]=-19.1046,[164290995]=-15.4604,[164339712]=11.1742,[164340096]=-13.5509,[164340097]=18.8409,[164340480]=6.93424,[164341248]=-1.19456,[164341252]=9.1039,[164341632]=22.2023,[164344704]=-6.54637,[164345472]=3.85236,[164345856]=2.7891,[164345859]=-16.4066,[164345861]=-11.3138,[164350464]=1.80285,[164450304]=14.1535,[164451456]=11.7915,[164451840]=-0.766389,[164451864]=12.3358,[164561664]=1.73597,[164561715]=1.31932,[164562048]=2.1079,[164621568]=-3.17259,[164626176]=-1.57972,[164627328]=-8.21562,[164627333]=-0.346571,[164676480]=-4.14368,[164682240]=-6.0653,[164732160]=-4.42532,[164897280]=-13.0164,[164898434]=1.78706,[164898816]=-7.17165,[164898864]=-8.27305,[164899200]=-6.31092,[164899204]=-5.47385,[164899252]=-4.8197,[164953344]=-3.17861,[164954496]=-8.60861,[164959104]=1.37148,[165008256]=-4.12381,[165009024]=-22.07,[165063936]=0.00832068,[165238272]=3.28037,[165238323]=-173.217,[165238656]=-105.057,[165238658]=-49.8777,[165238661]=-36.7604,[165238709]=-26.3134,[165238731]=-58.753,[165239040]=-118.799,[165239044]=-13.1335,[165239091]=-471.217,[165239428]=-6.47199,[165239475]=-34.1921,[165239808]=-149.934,[165239810]=1.17137,[165239811]=-10.8475,[165239812]=-155.653,[165239813]=14.8684,[165239832]=-66.2562,[165239859]=-12.2926,[165239883]=3.96682,[165240192]=-14.0004,[165240196]=-72.4933,[165240218]=-14.6188,[165240243]=0.156997,[165243316]=-3.2727,[165243652]=-11.1543,[165243672]=-14.2974,[165244032]=-0.908641,[165244080]=0.142447,[165244083]=0.214649,[165244416]=-11.8505,[165244467]=-14.1767,[165244469]=-2.71647,[165244800]=23.158,[165244803]=-0.790332,[165244848]=-15.3004,[165244851]=-54.7886,[165267456]=-1.64349,[165272064]=2.31786,[165272448]=9.9418,[165272472]=6.45909,[165294336]=-10.2972,[165294387]=-406.373,[165294412]=-12.156,[165295104]=-1.62187,[165295488]=0.24333,[165295492]=0.707011,[165295540]=-22.0162,[165295564]=-1.55869,[165298944]=-18.9221,[165298995]=-5.59474,[165300096]=7.5576,[165300147]=-16.7789,[165300148]=-1.41689,[165327744]=22.834,[165327792]=4.97544,[165348915]=-7.68473,[165349248]=-148.119,[165349252]=-0.253244,[165349272]=-78.7264,[165349299]=-248.148,[165349323]=-42.4865,[165349632]=-60.5201,[165349636]=-8.21804,[165349637]=-0.0802461,[165349656]=-65.7414,[165349683]=-73.1008,[165349707]=-10.4102,[165350016]=-15.0748,[165350044]=-14.2423,[165350066]=-204.775,[165350400]=-93.0045,[165350451]=-28.8596,[165350784]=12.8231,[165350786]=17.938,[165350788]=-0.766662,[165350834]=-31.6378,[165350835]=-11.0736,[165354240]=-10.8895,[165354242]=-33.9849,[165354243]=-11.1628,[165354291]=-1.9315,[165354292]=-1.41109,[165355008]=-12.1358,[165355032]=-8.46078,[165355083]=-6.64409,[165355392]=-3.13176,[165355393]=22.0301,[165355394]=18.2328,[165355395]=0.975584,[165355443]=-16.0721,[165360051]=-5.20766,[165376512]=-7.62709,[165383040]=12.4679,[165404596]=-19.8583,[165406131]=-28.3361,[165409536]=-7.4961,[165409541]=0.556893,[165409971]=-11.1311,[165410688]=1.71973,[165459461]=-0.36714,[165459840]=12.632,[165459845]=-9.80924,[165459891]=-37.537,[165460224]=-44.7971,[165460227]=-16.952,[165460228]=-3.36381,[165460274]=-29.4803,[165460275]=10.7586,[165460992]=-2.39799,[165461376]=13.9023,[165461378]=-134.194,[165461381]=0.0524648,[165461427]=0.0980698,[165464498]=-1.82591,[165464832]=-14.0595,[165464834]=1.72641,[165465600]=-15.2186,[165465988]=-4.63173,[165466035]=-7.83347,[165487493]=-1.94044,[165487872]=6.08632,[165515571]=5.01223,[165570048]=3.92159,[165570099]=-18.1324,[165570432]=-177.952,[165570435]=-1.11368,[165570483]=-66.7551,[165570507]=-15.1307,[165570816]=-28.6235,[165570867]=-99.4618,[165570891]=-200.454,[165571200]=1.57632,[165571204]=-25.385,[165571224]=-58.8496,[165571251]=-20.6959,[165571252]=-28.0534,[165571584]=-35.4666,[165571586]=8.75021,[165571587]=-2.1997,[165571588]=-0.238054,[165571608]=0.0381661,[165571635]=-232.828,[165571636]=5.15484,[165571968]=-39.965,[165571970]=-7.18006,[165571973]=-1.09081,[165572016]=-4.31955,[165572019]=-26.602,[165572020]=-5.65283,[165575448]=-7.3307,[165575475]=-29.6244,[165575808]=-4.88131,[165575859]=-8.58122,[165576192]=-6.87549,[165576195]=-1.31504,[165576243]=1.04631,[165576576]=-0.104135,[165576577]=-8.84184,[165576579]=-1.83353,[165576626]=-27.5328,[165576627]=-34.7302,[165580802]=-3.52488,[165581235]=-0.727347,[165597696]=-1.93886,[165597700]=-1.49694,[165598080]=-39.106,[165598084]=-1.16107,[165598464]=-12.3916,[165598488]=-29.6129,[165598852]=10.3492,[165599232]=-2.14389,[165599233]=1.95597,[165599235]=-4.78746,[165599237]=-3.6526,[165599617]=-3.82555,[165599664]=1.49052,[165603840]=0.352163,[165626112]=-105.107,[165626136]=-10.1379,[165626163]=-20.9744,[165627264]=-1.77682,[165627267]=8.78005,[165627312]=-47.7331,[165627315]=6.06081,[165631872]=-4.08483,[165631875]=0.427021,[165631923]=2.22244,[165636481]=1.61277,[165636531]=-0.926246,[165653760]=-2.55012,[165653765]=-0.55693,[165680640]=-0.719367,[165680642]=-62.4833,[165680691]=-23.6785,[165680714]=-10.0807,[165681024]=-48.0308,[165681048]=-20.9682,[165681075]=-105.65,[165681099]=-42.2187,[165681408]=-5.02842,[165681436]=-0.0897935,[165681458]=-41.8369,[165681459]=-236.02,[165681797]=-0.35734,[165681816]=-18.7091,[165681840]=-21.344,[165682176]=-0.20282,[165682180]=5.34613,[165682224]=-2.73665,[165682227]=-37.153,[165682252]=-3.96579,[165682560]=-24.0647,[165682588]=-0.00486048,[165682611]=-31.1772,[165686016]=-18.7816,[165686040]=-4.35282,[165686067]=-2.51065,[165686400]=-0.157172,[165686835]=-0.131966,[165686859]=-2.93245,[165687168]=-0.255262,[165687170]=20.6684,[165687216]=0.765461,[165687219]=9.62728,[165687220]=3.08186,[165687244]=0.478447,[165691778]=0.60219,[165709056]=3.82043,[165709829]=17.3394,[165710208]=5.67837,[165736704]=-11.2084,[165736755]=-10.6172,[165737907]=0.393446,[165741312]=0.998831,[165741336]=-30.9731,[165791616]=-55.729,[165791668]=-89.9355,[165791669]=27.6325,[165792000]=2.57737,[165792003]=10.0437,[165792004]=-16.5325,[165792051]=7.75046,[165793152]=28.0975,[165793157]=2.62125,[165793203]=0.978746,[165796608]=0.749729,[165796659]=-1.38761,[165797376]=-6.06359,[165797760]=4.46688,[165801650]=-15.4147,[165801984]=-8.94473,[165802035]=-11.7386,[165802372]=-6.8214,[165819264]=-1.49814,[165819648]=-0.906509,[165846986]=19.4425,[165847296]=4.91675,[165847346]=-0.686059,[165874944]=-3.47052,[165901824]=-12.1903,[165901826]=-101.648,[165901875]=-131.698,[165902208]=-27.174,[165902210]=-131.65,[165902592]=-101.492,[165902596]=-68.3789,[165902643]=-1.36464,[165902976]=-11.1337,[165903028]=-8.48498,[165903360]=-2.36028,[165903411]=-25.8782,[165903744]=0.94411,[165906434]=-17.3003,[165906816]=0.00306018,[165907584]=-0.713968,[165908020]=-1.00912,[165935256]=0.308035,[165936000]=3.82708,[165957888]=7.27834,[165957912]=3.07326,[165957939]=-55.8195,[165959040]=-0.550614,[165962547]=-4.2754,[165963648]=1.7774,[165963699]=-26.4184,[166012416]=-72.1702,[166012467]=-173.336,[166012800]=-12.1532,[166012851]=-53.1544,[166013184]=-46.9703,[166013235]=-64.5254,[166013569]=-22.6266,[166013952]=-14.8692,[166013956]=17.7255,[166014001]=-19.7905,[166014339]=-101.815,[166014384]=-2.02012,[166017408]=0.0341,[166017459]=-25.3048,[166018176]=-0.176015,[166018610]=-10.417,[166018995]=-1.297,[166068480]=-0.0843871,[166073141]=0.0741691,[166074240]=-3.4961,[166123008]=-0.302427,[166123445]=-22.2744,[166124544]=-1.86699,[166129152]=-18.9775,[166129203]=-9.48071,[166151040]=-4.44659,[166151044]=-5.81999,[166233600]=-47.1452,[166233651]=-65.6553,[166233984]=-210.265,[166234008]=-32.8477,[166234035]=-5.10391,[166234059]=0.9462,[166234368]=-19.0805,[166234419]=-7.05795,[166234443]=2.86867,[166234752]=-55.3495,[166234800]=-3.73704,[166234803]=-9.27823,[166235136]=-20.7649,[166235187]=-38.107,[166235520]=-7.78799,[166235521]=-50.3781,[166235522]=-10.7814,[166235571]=-38.3108,[166239360]=-8.3563,[166239385]=-1.06358,[166239411]=-3.7022,[166240128]=-1.42246,[166240132]=-3.12618,[166240177]=5.72596,[166240180]=7.42824,[166244352]=-1.53231,[166244736]=-1.18796,[166261632]=-11.8043,[166262016]=-1.96149,[166262784]=6.06472,[166263169]=13.3995,[166289664]=-9.62664,[166289715]=-28.8599,[166289739]=-27.5671,[166290816]=5.72134,[166290867]=-16.34,[166295424]=1.47347,[166295475]=-6.87039,[166318464]=4.37247,[166344576]=-196.447,[166344627]=-1.16075,[166345011]=-13.9392,[166345346]=-0.28244,[166345728]=-21.6901,[166345732]=-8.55342,[166345733]=1.5102,[166345779]=-15.6653,[166346112]=0.538324,[166346163]=-29.1396,[166350336]=0.694988,[166350341]=0.593418,[166354949]=1.22508,[166373379]=3.36139,[166373380]=7.98762,[166400256]=-0.150571,[166400307]=-15.2398,[166404864]=-6.33094,[166455168]=-155.634,[166455219]=-118.305,[166565376]=-51.9914,[166565811]=-118.306,[166566195]=-77.4721,[166570059]=-10.0338,[166621440]=-7.84289,[166622594]=0.836551,[166676019]=-27.9143,[166676352]=-6.56213,[166676376]=-89.9363,[166676403]=-45.1077,[166680629]=-22.2741,[166680651]=-13.1716,[166791603]=-12.9067,[166792704]=-6.18359,[166897536]=-6.15747,[166897920]=-20.1432,[166897924]=-155.645,[166897971]=-32.1439,[166897995]=-2.30621,[166898304]=-6.93139,[166899072]=-27.3585,[166899074]=-27.0726,[166899075]=3.64847,[166903731]=0.582451,[166926336]=6.15938,[166953216]=-1.18721,[166954368]=-0.547362,[166963584]=0.924921,[166963587]=0.692546,[166982016]=4.74408,[167008128]=-1.49651,[167008512]=-118.215,[167008514]=-3.92145,[167008896]=-0.439395,[167009285]=-11.929,[167009664]=-9.08946,[167228928]=-10.8661,[167229312]=-46.221,[167229314]=-20.7588,[167229315]=-4.8603,[167229316]=-33.0918,[167229363]=-6.36754,[167229696]=-72.6489,[167229747]=-232.708,[167230080]=-13.1035,[167230464]=-161.94,[167230466]=-20.0675,[167230467]=-7.60977,[167230469]=0.807706,[167230515]=-62.9321,[167230516]=-44.956,[167230848]=-33.1793,[167230850]=-88.3469,[167230852]=-2.51022,[167230853]=-7.4385,[167230872]=-12.9649,[167230898]=-36.7249,[167230899]=-10.6569,[167234689]=-9.77054,[167234739]=-24.0342,[167235072]=-5.7838,[167235073]=-1.92705,[167235076]=-11.0483,[167235077]=-10.9,[167235120]=-10.9212,[167235123]=-14.3392,[167235456]=-2.5048,[167235458]=-15.6948,[167235459]=-0.163578,[167235461]=-0.147719,[167235507]=-37.3727,[167284224]=-8.34334,[167284992]=-0.156534,[167286144]=-98.6847,[167286195]=-51.0859,[167340674]=-56.1498,[167340677]=-32.4733,[167341056]=5.38784,[167341107]=-213.884,[167341440]=-102.752,[167341464]=-88.5985,[167341491]=-72.3762,[167341492]=-30.9493,[167341514]=1.28324,[167345283]=-13.3383,[167346048]=-0.135667,[167395584]=-34.1275,[167396736]=-3.05234,[167396787]=-89.4057,[167450547]=-23.0353,[167450880]=-62.9915,[167450931]=-39.4871,[167452032]=-0.592991,[167452034]=-2.02838,[167452036]=-32.026,[167560709]=-6.58006,[167561088]=-20.9922,[167561093]=-2.84849,[167561472]=-279.932,[167561523]=-259.687,[167561856]=-42.7718,[167561858]=-46.171,[167561907]=-91.1142,[167562240]=-63.7373,[167562242]=22.2993,[167562243]=-11.1296,[167562244]=-118.312,[167562245]=-29.2944,[167562291]=-91.6987,[167562293]=4.2518,[167562624]=-272.434,[167562629]=-37.4415,[167562675]=-161.146,[167566464]=-2.64407,[167566516]=-18.8366,[167566848]=-5.41601,[167566850]=-2.32025,[167566851]=-0.614327,[167566852]=-5.30111,[167566853]=-3.11306,[167566899]=-0.777536,[167567232]=-0.490289,[167567233]=-1.64664,[167567237]=-2.03652,[167616768]=-1.30512,[167616819]=-155.639,[167617152]=-155.643,[167617536]=-11.9566,[167617920]=-234.208,[167617968]=-18.7968,[167617970]=-18.3977,[167617971]=-261.513,[167622529]=-11.9515,[167671296]=-119.191,[167671728]=-14.6301,[167671755]=-2.2863,[167672064]=-0.099166,[167672068]=-10.1667,[167672448]=-39.5308,[167672453]=-59.1218,[167672832]=6.14381,[167673216]=-97.3637,[167673218]=-56.058,[167673219]=-0.959479,[167673267]=-363.245,[167677440]=-0.7444,[167726592]=-118.312,[167728563]=-203.407,[167781888]=-6.50764,[167782272]=-13.3464,[167782320]=-17.5303,[167782323]=-51.926,[167782656]=-2.18825,[167783424]=7.96744,[167783429]=2.52205,[167783808]=-114.853,[167783811]=13.0168,[167783859]=-153.638,[167892864]=-10.717,[167893632]=-9.98207,[167894065]=-15.0244,[167894067]=-40.692,[167894401]=-4.41753,[167894451]=-154.717,[167898242]=-5.41507,[167898288]=-18.2894,[167898624]=-3.45453,[167898629]=-2.75529,[167949699]=-50.3265,[167949747]=-58.3597,[167954304]=-30.9409,[168004224]=-42.6973,[168004608]=-4.2934,[168004609]=-15.4314,[168004658]=-54.1985,[168004659]=-44.3768,[168005043]=-8.95437,[168060291]=-5.21323,[168060339]=-117.608,[168114433]=-29.6436,[168224256]=-10.9528,[168224307]=-8.34755,[168225024]=-257.724,[168225075]=-204.763,[168225408]=-25.5429,[168225457]=1.87584,[168225459]=-98.3592,[168225461]=-3.29283,[168225792]=-176.812,[168225793]=-19.1975,[168225796]=-4.50516,[168226176]=-29.9656,[168226227]=-230.482,[168226228]=-204.766,[168230067]=-15.2156,[168280320]=-0.795021,[168281472]=-175.905,[168281523]=-260.58,[168286130]=-24.7543,[168334849]=-89.8283,[168335232]=-1.72825,[168335616]=-0.0987662,[168335617]=-1.01529,[168336051]=-51.9835,[168336384]=-14.6135,[168336435]=-34.305,[168336768]=-47.0959,[168340992]=-0.589144,[168613250]=-0.475769,[168613251]=-1.93117,[168668545]=-11.7513,[168668595]=-6.82872,[168723842]=-19.3808,[168888192]=-0.0982313,[168888627]=-204.758,[168889777]=-22.7972,[168943872]=-0.0980558,[168999936]=-155.642,[169054464]=-1.36175,[169055616]=-0.805226,[169060224]=-0.47115,[169109427]=-68.2929};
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
