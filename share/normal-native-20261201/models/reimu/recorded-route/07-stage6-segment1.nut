local practice_code=0;
local practice_stage=6,practice_slot=1,practice_native=true;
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
local wait_for=1460;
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
local AE_TARGET=6;
local AE_PRACTICE=false;
local AE_LAST_STAGE=6;
local AE_WIN="reimu_stage6_win";
local AE_NEXT="reimu_stage7";
local AE_ENDING="ending/reimu";
local AE_SEED=1977319;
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
local AE_CHECKPOINT={["stage"]=6.0,["phase"]=4.0,["ehp"]=300.0,["emax"]=300.0,["hp"]=80.0,["shield"]=3.0,["water"]=0.0,["water_max"]=1000.0,["stock"]=0.0,["energy"]=0.0,["enabled"]=1.0,["event"]="reimu_stage6",["continues"]=0.0,["px"]=900.0,["py"]=319.0,["ex"]=854.0,["ey"]=319.0,["com"]=0.0,["attack"]=99.0,["frame"]=63480};
local AE_EVALUATION=false;
local AE_Q={[191112576]=2.88503,[191113008]=-9.31259,[191113011]=-10.8253,[191113728]=0.992571,[191113779]=1.31348,[191114112]=15.0705,[191114136]=9.7253,[191114163]=3.00665,[191168256]=3.3154,[191168260]=2.75735,[191168307]=2.91858,[191169408]=1.70304,[191169409]=3.43847,[191169458]=-13.9782,[191219712]=3.87108,[191220147]=0.291481,[191223168]=1.59604,[191223219]=8.34549,[191223552]=27.7016,[191223553]=2.64288,[191223555]=16.2804,[191223576]=-14.1673,[191223603]=9.69612,[191223604]=3.14392,[191223627]=-3.33425,[191224320]=1.31243,[191224321]=15.0407,[191224324]=-5.95939,[191224325]=3.83242,[191224369]=1.9155,[191224394]=16.8527,[191224395]=1.41026,[191224704]=55.3232,[191224705]=0.87001,[191224706]=0.0391368,[191224707]=10.7945,[191224708]=8.47203,[191224709]=5.0436,[191224728]=32.42,[191224731]=3.56946,[191224753]=2.11295,[191224754]=18.5983,[191224755]=13.9039,[191224778]=4.34042,[191224779]=13.5328,[191224780]=2.57307,[191252352]=4.08479,[191278464]=23.594,[191278848]=46.4572,[191278872]=4.58174,[191278877]=3.84628,[191278897]=4.73003,[191278898]=4.49428,[191278899]=21.8913,[191278900]=2.81424,[191278901]=4.30769,[191278922]=-6.65625,[191278923]=32.8438,[191278924]=1.46667,[191280000]=32.2988,[191280003]=4.6091,[191280004]=1.75774,[191280024]=1.38436,[191280028]=2.15274,[191280049]=4.06044,[191280050]=3.32176,[191280051]=14.3964,[191280052]=2.38193,[191280074]=5.05594,[191280075]=47.2358,[191280076]=10.19,[191306520]=1.01224,[191307648]=3.87792,[191333376]=8.53424,[191333427]=11.0568,[191333760]=10.8466,[191333784]=4.62696,[191333786]=-2.18108,[191333788]=5.49449,[191333810]=5.20876,[191333811]=22.9681,[191333812]=4.96136,[191333835]=4.13629,[191334144]=67.8627,[191334145]=3.40568,[191334148]=3.25481,[191334192]=3.50809,[191334195]=13.8654,[191334528]=2.25208,[191334533]=2.94237,[191334912]=2.92081,[191334915]=-9.68651,[191334963]=3.85285,[191335296]=73.6046,[191335297]=3.3869,[191335298]=11.1444,[191335299]=7.23588,[191335300]=-1.08064,[191335301]=2.63397,[191335320]=20.7706,[191335347]=-0.437827,[191335349]=2.85027,[191335370]=2.08429,[191335371]=12.3903,[191335372]=4.27382,[191361074]=5.72421,[191361408]=0.759053,[191361432]=21.0122,[191361456]=19.2164,[191362176]=29.9834,[191362228]=2.74753,[191362588]=5.08375,[191439744]=4.02504,[191444403]=-14.213,[191444736]=4.12134,[191444737]=-8.25063,[191444787]=-7.57615,[191445504]=2.00121,[191445553]=-12.8218,[191445888]=-4.51373,[191445936]=-9.768,[191445939]=-2.21527,[191445963]=2.00763,[191500032]=4.76282,[191500035]=0.374255,[191500056]=2.02364,[191501184]=2.57723,[191501187]=1.79942,[191501188]=2.18173,[191501189]=0.906531,[191501208]=2.76926,[191501236]=-11.9544,[191501259]=0.695295,[191550720]=26.2369,[191554944]=5.27586,[191554945]=4.66601,[191554968]=4.41831,[191554995]=0.563302,[191555328]=22.9547,[191555329]=4.01557,[191555330]=0.906521,[191555331]=4.14846,[191555333]=2.10175,[191555352]=0.0627998,[191555355]=2.84772,[191555357]=1.88382,[191555379]=20.5722,[191555402]=3.88469,[191555403]=18.983,[191555404]=3.47045,[191555763]=-0.539926,[191556096]=2.62544,[191556099]=-0.433744,[191556120]=2.36134,[191556147]=5.69889,[191556480]=29.4081,[191556482]=0.236293,[191556485]=2.00171,[191556504]=4.8918,[191556509]=4.04315,[191556528]=1.97289,[191556531]=6.47615,[191556533]=3.15632,[191556555]=18.0937,[191556556]=-0.161113,[191582592]=2.56516,[191584176]=0.797707,[191606016]=21.3462,[191606067]=4.88596,[191606091]=8.47924,[191610624]=17.1564,[191610627]=1.90745,[191610628]=2.58761,[191610629]=3.03697,[191610648]=13.522,[191610650]=4.61356,[191610675]=16.8234,[191610698]=14.8949,[191610699]=8.4331,[191610700]=4.15441,[191611083]=25.9311,[191611776]=11.8082,[191611777]=4.61696,[191611778]=6.28572,[191611779]=-4.67727,[191611780]=0.334813,[191611800]=8.52485,[191611805]=4.81969,[191611824]=2.87755,[191611825]=-2.66529,[191611827]=19.1843,[191611828]=5.62383,[191611850]=-11.969,[191611851]=17.6049,[191611852]=11.9777,[191638344]=6.16957,[191639448]=1.09411,[191639472]=4.025,[191639501]=2.94009,[191661312]=3.94179,[191661316]=5.12311,[191665176]=14.3156,[191665536]=22.6199,[191665537]=7.11747,[191665540]=1.73137,[191665541]=2.77698,[191665560]=20.7014,[191665920]=23.4571,[191665921]=1.50956,[191665922]=7.4834,[191665923]=6.37879,[191665924]=6.82173,[191665944]=6.01937,[191665995]=5.75287,[191665996]=3.2455,[191666304]=13.0076,[191666352]=16.8343,[191666379]=21.0256,[191666688]=12.7724,[191666690]=6.02371,[191666691]=-0.34173,[191666693]=7.46602,[191666712]=3.35706,[191666738]=0.721123,[191666739]=4.37057,[191667072]=-3.85709,[191667073]=3.62964,[191667074]=-0.78897,[191667077]=6.82598,[191667146]=-10.66,[191667147]=4.41175,[191693184]=23.6123,[191693208]=1.0328,[191693256]=26.9994,[191693568]=22.7916,[191694336]=1.54595,[191694338]=6.5998,[191694387]=2.25144,[191694720]=18.0102,[191694725]=1.71856,[191776177]=2.59627,[191776179]=3.38574,[191777331]=1.32093,[191777688]=2.33499,[191831808]=15.4107,[191831859]=2.23443,[191832960]=4.23864,[191832961]=6.15808,[191833011]=-11.4105,[191833012]=2.30299,[191883648]=0.407062,[191886720]=-15.6265,[191886723]=1.30081,[191886771]=7.74425,[191887104]=2.01949,[191887872]=-4.73378,[191888256]=8.00792,[191888331]=2.19575,[191914824]=8.87911,[191942400]=25.2549,[191942405]=17.0528,[191943552]=17.4104,[191943554]=0.713024,[191966596]=2.27644,[191971200]=2.84795,[191971202]=2.27761,[191994240]=2.97215,[191997312]=6.49771,[191997316]=6.58162,[191997336]=4.1958,[191997363]=9.91749,[191998131]=1.60175,[191998464]=-0.1413,[191998467]=1.72747,[191998488]=2.95673,[191998848]=5.232,[191998852]=0.332081,[192021888]=1.73805,[192021912]=1.3214,[192024576]=4.40593,[192024960]=11.5014,[192025728]=2.10146,[192026116]=10.8962,[192026184]=8.40979,[192107904]=11.1458,[192108288]=9.4142,[192109440]=12.181,[192109465]=2.79359,[192109491]=1.2024,[192158976]=6.343,[192163584]=20.6929,[192163586]=5.59823,[192163588]=1.57587,[192163589]=5.66301,[192164736]=9.12424,[192218496]=4.09273,[192218497]=2.34054,[192218500]=1.28457,[192218501]=1.40717,[192218571]=3.67384,[192218880]=3.62006,[192218885]=2.72176,[192218909]=1.80061,[192219264]=-0.67964,[192219648]=-1.18926,[192219649]=2.61764,[192219650]=2.91418,[192220032]=20.7226,[192220035]=-2.07465,[192220085]=-4.8321,[192246216]=14.4293,[192246912]=0.284184,[192246915]=-14.4274,[192246916]=0.398057,[192247296]=3.08282,[192247300]=-10.9831,[192247680]=0.545358,[192269568]=13.7974,[192274176]=-0.975029,[192274177]=2.60426,[192274178]=0.879827,[192274181]=7.74838,[192274200]=5.41682,[192274944]=0.787239,[192275328]=3.61756,[192275329]=-4.52658,[192275332]=1.31275,[192275333]=3.86208,[192275402]=24.9083,[192301824]=8.12431,[192302976]=7.50116,[192329088]=6.39499,[192329472]=21.9818,[192329474]=17.5331,[192329477]=0.252743,[192330240]=4.95939,[192330244]=10.0451,[192330624]=-4.80229,[192330626]=-4.20342,[192330628]=-2.71534,[192357888]=5.78014,[192357891]=1.96104,[192436659]=0.998986,[192439300]=3.90219,[192440139]=6.84911,[192440907]=6.48516,[192441216]=-4.17013,[192441219]=1.10535,[192468504]=0.819672,[192491904]=0.749495,[192495360]=5.30235,[192496512]=6.54137,[192496514]=2.65441,[192496515]=0.428284,[192524165]=0.584458,[192550272]=5.53418,[192550656]=5.4312,[192550680]=4.28317,[192551424]=-0.25933,[192578741]=2.99635,[192579072]=3.25324,[192579528]=1.09021,[192602496]=0.556441,[192607104]=2.03248,[192607106]=-1.09698,[192607108]=1.54755,[192607109]=3.8632,[192607131]=2.87875,[192634752]=0.786475,[192634800]=1.37838,[192634805]=1.04207,[192662016]=1.01005,[192662017]=-3.18797,[192662400]=0.60866,[192689328]=-9.39398,[192689352]=-12.3297,[192689664]=1.73819,[192689712]=2.4936,[192689716]=-7.16283,[192689738]=1.43998,[192690096]=1.90581,[192690100]=1.451,[192773020]=2.62087,[192827140]=0.455949,[192828289]=-6.93024,[192854784]=0.619697,[192877440]=10.6567,[192877848]=8.22523,[192882052]=2.49202,[192882123]=1.90466,[192883200]=-5.53487,[192883202]=2.61713,[192910081]=1.45843,[192910465]=5.76156,[192937728]=23.1904,[192937729]=2.28648,[192937730]=8.83455,[192937731]=2.39444,[192937733]=3.47921,[192938116]=7.47437,[192938880]=5.61219,[192938881]=2.95376,[192938883]=-0.0110975,[192938884]=-1.57919,[192938885]=2.29788,[192965381]=0.831344,[192965427]=1.10489,[192992645]=3.25108,[192993024]=0.426793,[192994176]=-5.29038,[193021443]=4.43574,[193021464]=4.44847,[193021488]=-12.0098,[193021493]=3.4095,[193021848]=3.41809,[193098240]=11.4426,[193098624]=43.5382,[193098628]=4.12869,[193098629]=5.89647,[193098699]=5.67582,[193099008]=15.8089,[193099011]=8.88012,[193099012]=3.08969,[193099776]=10.639,[193099851]=4.36819,[193100160]=2.74546,[193100164]=3.41345,[193100235]=15.5648,[193102848]=3.06835,[193103232]=14.3647,[193103234]=4.61356,[193103237]=4.84299,[193103616]=12.3179,[193103621]=3.95002,[193104384]=17.0146,[193104386]=6.75961,[193104388]=5.75039,[193104768]=8.67981,[193104769]=5.04529,[193104773]=4.17039,[193112523]=-9.88913,[193112908]=-1.29965,[193113984]=2.76861,[193113986]=-8.08022,[193114035]=-0.273071,[193117440]=1.25953,[193117491]=-5.1173,[193117515]=-1.83574,[193118259]=-1.69429,[193118283]=1.12757,[193118643]=0.220707,[193154304]=4.00133,[193154306]=3.49756,[193155456]=26.1737,[193155458]=6.42877,[193155531]=8.80849,[193159682]=2.82655,[193168131]=1.86164,[193169355]=-13.3623,[193172736]=1.16854,[193172737]=2.04014,[193172787]=0.76977,[193172811]=-1.4743,[193173888]=0.152659,[193173938]=2.16256,[193173939]=0.472659,[193209216]=2.63902,[193209267]=6.39806,[193209600]=27.3818,[193209624]=40.7129,[193209651]=1.30986,[193210368]=21.0493,[193210752]=17.1569,[193210753]=5.14606,[193210755]=12.6113,[193210757]=9.80535,[193210776]=33.5967,[193210801]=14.3649,[193210803]=24.3664,[193210827]=14.2382,[193213899]=4.83633,[193214208]=10.7544,[193214283]=6.23074,[193214976]=2.55397,[193215435]=3.51307,[193222661]=-12.9812,[193223040]=1.65657,[193223424]=31.1024,[193223427]=1.91616,[193223448]=9.13516,[193223475]=16.2813,[193223498]=2.18413,[193223499]=4.11462,[193224192]=2.81019,[193224216]=2.4805,[193224243]=2.66309,[193224268]=0.846693,[193224576]=12.0868,[193224578]=-12.0258,[193224579]=11.5552,[193224600]=1.21029,[193224603]=1.70857,[193224627]=7.86107,[193224650]=11.6165,[193224651]=5.69397,[193224652]=0.804724,[193227648]=2.04791,[193227699]=0.75002,[193227700]=-10.3311,[193227723]=1.96151,[193228032]=24.4375,[193228033]=3.38611,[193228056]=0.981753,[193228061]=1.26076,[193228083]=4.78282,[193228084]=2.27069,[193228106]=-13.8258,[193228107]=4.66933,[193228416]=12.5185,[193228800]=-2.19854,[193228851]=0.175938,[193228875]=2.42641,[193229184]=18.8948,[193229188]=1.85451,[193229189]=1.37758,[193229213]=4.28254,[193229232]=2.17985,[193229234]=2.04347,[193229235]=-13.9935,[193229236]=3.63369,[193229237]=2.3918,[193229259]=4.84301,[193229260]=-3.37374,[193252224]=4.74577,[193252249]=2.18124,[193252272]=4.90493,[193255752]=1.78587,[193256882]=-9.0535,[193264896]=35.015,[193264901]=5.63788,[193264947]=3.57675,[193266048]=10.2803,[193266049]=23.7773,[193266074]=25.0975,[193266096]=4.20359,[193266097]=19.4053,[193266099]=23.8661,[193266101]=15.0032,[193266123]=40.9973,[193266124]=9.47645,[193269504]=4.61555,[193269528]=28.2778,[193269555]=29.5937,[193270731]=7.26067,[193270732]=9.1816,[193278360]=2.08297,[193278720]=8.85306,[193278725]=3.13045,[193278744]=19.693,[193278771]=23.6231,[193278795]=5.86088,[193278796]=4.38262,[193279872]=21.6001,[193279873]=0.793918,[193279896]=-0.477105,[193279897]=8.07215,[193279921]=6.76768,[193279923]=-9.98765,[193279924]=3.1232,[193279925]=3.50457,[193279947]=6.78664,[193279948]=0.990074,[193283328]=13.829,[193283352]=9.33203,[193283377]=2.26839,[193283379]=16.6542,[193283380]=2.17316,[193283402]=5.81357,[193283403]=-0.47892,[193283404]=1.85114,[193284480]=19.1892,[193284481]=-0.40336,[193284483]=-3.00344,[193284485]=4.26169,[193284505]=2.89645,[193284507]=3.18556,[193284528]=1.55117,[193284529]=5.47446,[193284531]=4.69697,[193284532]=1.52106,[193284533]=12.1691,[193284554]=-5.9261,[193284555]=17.8456,[193284556]=4.491,[193307520]=3.90127,[193307544]=5.12118,[193307568]=8.05596,[193307592]=3.92675,[193310976]=12.3156,[193311048]=3.32274,[193312178]=-15.9582,[193312202]=-1.88697,[193319808]=24.2147,[193320192]=11.059,[193320960]=6.44646,[193321035]=21.316,[193321036]=4.62106,[193321344]=17.6594,[193324416]=3.77361,[193324800]=11.3439,[193325952]=6.17488,[193333632]=2.17135,[193333656]=2.36678,[193334016]=33.0011,[193334017]=5.18953,[193334019]=6.87034,[193334021]=26.0846,[193334067]=13.4618,[193334091]=-14.3894,[193334784]=0.824839,[193334835]=5.51375,[193334859]=1.03224,[193335168]=27.5484,[193335169]=-4.5792,[193335170]=1.79958,[193335197]=6.35588,[193335243]=3.95536,[193338240]=9.37146,[193338265]=1.54267,[193338291]=-18.8147,[193338315]=3.04359,[193338624]=31.1324,[193338625]=1.94118,[193338626]=-7.79116,[193338648]=6.56578,[193338650]=-15.0452,[193338675]=5.51773,[193338699]=-3.98511,[193338700]=-2.76725,[193339008]=9.66697,[193339392]=7.52784,[193339396]=3.12314,[193339397]=2.13262,[193339416]=3.59338,[193339443]=-2.83621,[193339776]=22.1882,[193339777]=4.37123,[193339778]=0.631643,[193339779]=4.07247,[193339780]=1.38735,[193339781]=9.3052,[193339800]=5.96856,[193339827]=3.24541,[193339829]=0.112162,[193339850]=6.16373,[193339851]=2.05399,[193361738]=6.3086,[193362456]=5.5595,[193362816]=17.8342,[193362817]=10.8475,[193362888]=5.86423,[193366272]=5.3956,[193366320]=4.15262,[193366344]=4.01312,[193367040]=-0.423916,[193367424]=2.06992,[193430784]=7.94578,[193431552]=1.96582,[193431936]=17.8336,[193434624]=6.24006,[193435008]=8.04198,[193435012]=3.22027,[193435032]=3.18344,[193435059]=2.44009,[193435392]=10.1975,[193436160]=8.80724,[193436162]=3.1372,[193436544]=11.1195,[193444224]=-7.20465,[193444275]=-2.17878,[193445760]=3.06022,[193448883]=0.619035,[193449220]=0.32698,[193449267]=-1.08242,[193450368]=3.24806,[193450419]=-10.6085,[193486155]=1.82417,[193487232]=27.2284,[193490688]=27.7532,[193491840]=4.73107,[193491843]=0.0297177,[193491845]=7.13488,[193504512]=3.79257,[193504536]=2.22987,[193504563]=1.0253,[193505664]=-12.0974,[193505689]=-10.4536,[193505714]=-13.5997,[193505715]=-1.47072,[193540613]=8.29687,[193541016]=6.05974,[193541067]=6.97296,[193541376]=24.7013,[193541377]=4.80118,[193542144]=3.47682,[193542528]=6.18073,[193542578]=26.8522,[193542602]=18.8653,[193542603]=0.9578,[193545989]=2.11187,[193546008]=26.3123,[193546009]=2.94272,[193547136]=20.1003,[193547141]=8.31825,[193547210]=6.03134,[193547211]=11.8176,[193547212]=9.80489,[193554816]=-9.39207,[193554840]=-6.94268,[193555200]=0.650298,[193555224]=-4.14511,[193555251]=3.61387,[193555275]=0.46639,[193555276]=1.11926,[193555968]=2.89339,[193555969]=-1.67545,[193555993]=3.31229,[193556017]=-0.89398,[193556019]=-12.3231,[193556352]=11.6839,[193556355]=-2.42215,[193556356]=1.00365,[193556376]=5.45151,[193556403]=4.48333,[193556427]=7.25482,[193556428]=2.91563,[193559424]=1.03423,[193559453]=2.46011,[193559473]=2.5646,[193559475]=3.90221,[193559499]=4.88946,[193559808]=11.9705,[193559809]=-2.50663,[193559810]=-13.0172,[193559811]=0.848945,[193559812]=5.07912,[193559813]=1.52311,[193559832]=7.14604,[193559857]=2.7453,[193559859]=-3.03517,[193559860]=-8.10595,[193559883]=8.14266,[193560194]=5.25759,[193560627]=1.967,[193560651]=4.38023,[193560960]=12.762,[193560961]=-0.1791,[193560963]=4.59553,[193560964]=0.042458,[193560965]=-4.23839,[193560984]=5.3023,[193560986]=4.01973,[193561009]=-3.27394,[193561011]=9.79834,[193561034]=8.49347,[193561035]=0.454506,[193561036]=2.82782,[193587456]=-2.44294,[193587504]=-4.51116,[193587509]=2.44561,[193588608]=4.74522,[193588680]=4.96441,[193596675]=9.74233,[193596677]=6.13814,[193596696]=23.1904,[193596747]=12.6829,[193597824]=21.3122,[193597848]=5.95777,[193597849]=16.9849,[193597872]=7.19432,[193597875]=33.7937,[193597876]=10.7155,[193597899]=10.9265,[193597900]=0.970676,[193601281]=5.20677,[193601331]=20.9553,[193601332]=11.4979,[193601333]=19.1548,[193601355]=10.1232,[193602432]=5.94702,[193602433]=2.85748,[193602435]=0.490743,[193602436]=0.590674,[193602437]=8.54399,[193602507]=12.0502,[193610114]=-14.893,[193610496]=3.16265,[193610520]=0.0494601,[193610545]=-10.1414,[193610546]=-12.3301,[193610547]=3.24326,[193610570]=-9.78936,[193610571]=5.51629,[193611648]=0.904314,[193611652]=-5.22897,[193611672]=8.54095,[193611696]=2.32204,[193611697]=6.23848,[193611699]=-3.45439,[193611700]=1.53347,[193611722]=14.6246,[193611723]=19.1117,[193611724]=1.91224,[193614744]=-13.0309,[193615104]=4.39653,[193615106]=-0.376577,[193615107]=4.45451,[193615128]=-1.71603,[193615129]=-1.14387,[193615130]=3.4308,[193615133]=2.43988,[193615155]=1.04881,[193615157]=1.20575,[193615178]=-17.0661,[193615179]=-12.6425,[193615180]=3.076,[193616256]=12.1102,[193616257]=4.44813,[193616258]=1.88262,[193616259]=2.38323,[193616260]=1.84641,[193616280]=2.56186,[193616304]=9.31363,[193616305]=7.18271,[193616306]=-12.7698,[193616307]=6.39795,[193616308]=-0.28074,[193616330]=-2.13315,[193616331]=1.6011,[193616332]=-2.91116,[193638144]=-1.5462,[193638168]=-2.00368,[193639296]=8.8351,[193639320]=-0.895724,[193639344]=8.41938,[193642752]=3.1201,[193642753]=2.37472,[193642824]=2.04633,[193643904]=4.73711,[193651589]=5.80247,[193651608]=7.52692,[193651968]=18.3927,[193652736]=13.5176,[193652741]=2.19054,[193653120]=32.5461,[193653124]=1.02653,[193653171]=18.44,[193656192]=4.14389,[193657344]=5.41622,[193657728]=6.62422,[193657730]=3.86444,[193657731]=6.89087,[193665408]=14.2656,[193665792]=6.98077,[193665793]=4.18187,[193665796]=1.36024,[193665842]=4.54013,[193665843]=2.85357,[193665844]=1.51045,[193665867]=6.91718,[193665868]=3.07835,[193666176]=1.36408,[193666229]=1.79283,[193666251]=2.27259,[193666560]=18.2572,[193666561]=-4.52393,[193666584]=-7.35199,[193666611]=0.722066,[193666944]=25.3723,[193666945]=8.08952,[193666946]=-7.75984,[193666947]=0.952925,[193666949]=9.48019,[193666968]=6.17147,[193666973]=1.23873,[193666995]=1.56679,[193666997]=0.662984,[193667018]=3.73713,[193667019]=6.15681,[193669632]=5.0289,[193669683]=3.90035,[193670016]=13.7887,[193670017]=2.87797,[193670021]=0.948682,[193670064]=2.82585,[193670091]=0.220403,[193670400]=28.9927,[193670401]=3.53779,[193670402]=4.40825,[193670403]=4.10364,[193670404]=-6.41984,[193670424]=4.76735,[193670450]=0.401457,[193670451]=18.9583,[193670475]=13.5056,[193670784]=0.256929,[193670785]=0.363496,[193670836]=1.50093,[193671168]=-10.912,[193671171]=3.98757,[193671172]=4.04631,[193671220]=1.82422,[193671243]=-4.72372,[193671552]=12.2125,[193671553]=-3.66724,[193671554]=15.0149,[193671555]=12.4087,[193671556]=13.3733,[193671557]=7.60367,[193671600]=17.4266,[193671601]=2.06564,[193671603]=16.1798,[193671604]=1.07633,[193671626]=-14.013,[193671627]=1.55979,[193693442]=7.10044,[193694208]=1.18276,[193694592]=8.80825,[193694596]=0.891379,[193697712]=3.96288,[193698048]=3.77313,[193698072]=3.62019,[193698816]=4.69751,[193698818]=-0.976966,[193698819]=1.91155,[193699200]=0.495603,[193762176]=10.4307,[193762560]=7.89943,[193766784]=5.34389,[193767168]=3.90878,[193776435]=-1.67927,[193822464]=2.38226,[193836288]=-1.90908,[193837491]=1.65005,[193837515]=-2.72603,[193873920]=2.80434,[193874304]=4.48201,[193886976]=2.74691,[193888179]=-2.44364,[193891200]=2.70975,[193891204]=1.38613,[193891251]=-10.7358,[193891637]=-10.1821,[193928448]=13.0613,[193929216]=6.15138,[193929605]=20.6505,[193942272]=7.58723,[193942275]=2.82631,[193943424]=3.52497,[193946880]=4.02479,[193946884]=4.04775,[193946931]=-5.92239,[193946955]=-7.76182,[193948032]=-3.78691,[193948037]=24.5604,[193984512]=1.42572,[193988736]=7.45939,[193997184]=2.00277,[193998720]=4.86459,[194002176]=1.97024,[194002177]=2.96525,[194108928]=1.61414,[194112435]=0.830562,[194113587]=2.11645,[194113611]=-1.14115,[194150400]=4.02086,[194169240]=0.140391,[194169267]=-1.27712,[194169268]=0.854196,[194210304]=0.202844,[194210306]=0.292797,[194210688]=3.21183,[194218368]=-0.455719,[194218752]=0.479433,[194219520]=3.41548,[194219549]=-9.64288,[194219569]=1.90064,[194219571]=2.69065,[194219904]=-8.5858,[194222976]=3.4294,[194223027]=0.476944,[194223360]=0.523047,[194223744]=3.48648,[194224128]=4.42097,[194224131]=0.682675,[194224132]=1.1377,[194224133]=-0.901501,[194224177]=2.05681,[194224204]=1.14842,[194224512]=1.83151,[194224514]=-13.7639,[194224517]=2.19729,[194260224]=26.8135,[194261376]=18.9029,[194261380]=23.7123,[194261381]=8.22686,[194265985]=1.19886,[194265987]=0.0484071,[194274048]=0.347284,[194275200]=12.6282,[194275202]=-13.5943,[194275203]=2.39046,[194275251]=-7.92552,[194275252]=-10.3975,[194278656]=7.8331,[194278657]=-7.99211,[194278658]=-0.0189407,[194278659]=0.177175,[194278660]=3.77935,[194278661]=2.74591,[194278731]=13.8628,[194279424]=4.68013,[194279808]=17.1018,[194279809]=3.47677,[194279811]=1.95187,[194279859]=1.95205,[194279883]=4.79824,[194302848]=2.73272,[194307456]=10.545,[194316288]=1.35829,[194320896]=2.8145,[194321280]=4.18006,[194328960]=5.72923,[194328962]=1.18846,[194329344]=1.78843,[194330116]=0.0664827,[194330187]=-11.1304,[194330496]=-2.46312,[194330521]=1.2618,[194330571]=1.59486,[194333568]=7.28019,[194333570]=1.50286,[194333571]=-6.4815,[194333572]=1.79925,[194333952]=0.428176,[194333957]=1.16589,[194334384]=1.9704,[194334720]=-8.19007,[194334748]=-11.6395,[194334771]=-0.0846391,[194335104]=0.530932,[194335155]=-0.861514,[194357760]=2.09128,[194362368]=2.61856,[194362369]=2.50063,[194362753]=2.00309,[194362800]=-0.523726,[194426880]=3.64269,[194537472]=4.73723,[194606976]=8.4174,[194831616]=0.259854,[194832768]=1.04956,[194832770]=0.541644,[194832819]=-2.49508,[194874245]=0.134479,[194883072]=2.10328,[194886528]=3.29069,[194886529]=2.25089,[194886912]=0.366877,[194887680]=-1.80514,[194887683]=2.76508,[194924930]=24.3116,[194924931]=18.7969,[194929538]=0.793956,[194929540]=0.0804476,[194938752]=5.10626,[194938754]=-13.7299,[194938827]=1.46322,[194942208]=-2.13793,[194943360]=2.77604,[194943361]=5.10658,[194943365]=4.47852,[194943435]=0.936991,[194966400]=0.621746,[194966404]=1.71266,[194971008]=2.34077,[194971010]=-13.8331,[194994048]=2.24365,[194997120]=1.14736,[194998272]=1.5511,[194998275]=-3.05411,[194998276]=1.17641,[195089664]=14.8367,[195089713]=2.78273,[195089715]=0.313,[195090099]=0.591599,[195090432]=0.311991,[195090816]=5.27854,[195090819]=1.68259,[195090840]=0.976295,[195090867]=-8.63739,[195090891]=-6.53025,[195094272]=3.75,[195095473]=2.06577,[195095474]=1.18782,[195141508]=11.5607,[195144984]=0.50927,[195145011]=2.64889,[195146112]=11.5758,[195146114]=4.02694,[195146136]=-2.56486,[195150724]=-2.72247,[195173760]=2.90692,[195196800]=23.9916,[195196851]=17.4274,[195196874]=0.452642,[195196875]=1.12737,[195199488]=2.66173,[195199872]=0.785957,[195199898]=1.60313,[195199925]=4.70984,[195200256]=25.2922,[195200257]=3.05055,[195200259]=0.0655414,[195200261]=3.75581,[195200280]=27.1311,[195200285]=3.58402,[195200307]=15.0444,[195200331]=5.81851,[195200640]=3.27626,[195201024]=9.0318,[195201048]=1.16205,[195201075]=5.25632,[195201099]=1.44341,[195201408]=35.4,[195201409]=-19.8319,[195201411]=12.3844,[195201432]=7.95393,[195201436]=-8.87386,[195201459]=8.20468,[195201460]=1.70512,[195201483]=15.6536,[195201484]=2.4564,[195204480]=2.18187,[195204864]=7.05035,[195204868]=0.414568,[195204888]=-10.4007,[195204915]=0.00880967,[195204939]=1.79822,[195206016]=10.1608,[195206018]=2.07181,[195206019]=0.62445,[195206040]=2.4827,[195227904]=2.18534,[195228672]=5.04251,[195228720]=1.16178,[195250968]=0.767247,[195250995]=1.88115,[195252096]=4.15848,[195252147]=0.335947,[195252170]=-18.9565,[195252171]=4.68833,[195255552]=23.6004,[195255553]=2.54372,[195255555]=2.41623,[195255556]=1.28003,[195255557]=19.8258,[195255576]=6.86043,[195255602]=-3.32083,[195255603]=6.71375,[195255626]=-7.87141,[195255627]=12.816,[195255628]=2.19334,[195256371]=0.548243,[195256704]=27.394,[195256705]=1.63926,[195256706]=0.755847,[195256708]=8.89694,[195256709]=3.92577,[195256728]=-4.40806,[195256731]=1.90829,[195256752]=1.98881,[195256754]=1.52767,[195256755]=32.7416,[195256756]=-3.36341,[195256757]=3.41541,[195256778]=1.29869,[195256779]=10.9467,[195256780]=5.19732,[195260161]=2.0178,[195260210]=1.8994,[195260211]=-3.75823,[195260212]=1.26706,[195260235]=4.16686,[195261312]=1.4261,[195261340]=1.11178,[195261361]=2.92328,[195261365]=6.11445,[195261386]=6.66968,[195261387]=3.61742,[195284352]=2.00114,[195288962]=-13.7196,[195289032]=3.02068,[195307392]=26.7658,[195307467]=2.34117,[195310464]=30.8827,[195310465]=-1.85975,[195310466]=0.80332,[195310512]=3.75935,[195310515]=-14.2992,[195310539]=4.1679,[195310540]=-3.36745,[195310848]=21.9927,[195310850]=2.99929,[195310853]=2.60449,[195310875]=3.65522,[195310876]=1.21697,[195310899]=1.00756,[195310923]=-6.43796,[195311616]=11.0126,[195311617]=3.60796,[195311621]=-1.16358,[195311691]=20.4413,[195312000]=57.3888,[195312001]=24.8367,[195312002]=1.35999,[195312003]=10.8527,[195312004]=22.7994,[195312005]=-1.0484,[195312024]=13.3293,[195312051]=2.87584,[195312074]=0.699218,[195312075]=3.12111,[195315072]=1.32472,[195315456]=11.2203,[195315461]=2.61787,[195315480]=2.40722,[195316224]=3.47718,[195316608]=2.09033,[195316610]=4.18193,[195316612]=2.73073,[195338160]=4.5961,[195338883]=0.795523,[195339265]=3.62385,[195339268]=-10.474,[195339288]=6.28855,[195339699]=6.60797,[195417600]=1.85357,[195421107]=2.76044,[195421440]=5.19774,[195421443]=2.02615,[195421444]=2.34656,[195421491]=2.39756,[195422259]=3.19647,[195422592]=8.53574,[195422594]=11.0294,[195422595]=0.217717,[195422596]=2.93228,[195422640]=0.836517,[195422667]=1.71286,[195426048]=-7.46165,[195473280]=1.5245,[195473304]=8.97742,[195476736]=0.281749,[195476741]=-3.14938,[195476810]=-28.0989,[195477888]=7.6083,[195477890]=2.514,[195477893]=-2.75258,[195477914]=-1.83811,[195481344]=2.63711,[195482496]=1.57547,[195482501]=1.79473,[195505537]=3.91487,[195527040]=0.870648,[195527424]=8.98728,[195527499]=2.21037,[195527500]=2.71434,[195528243]=0.913472,[195528576]=1.64584,[195528581]=1.38579,[195531339]=2.87238,[195531648]=3.70771,[195531649]=0.377303,[195531696]=3.88077,[195531697]=4.14992,[195531699]=3.60374,[195531723]=5.92437,[195532032]=7.10228,[195532035]=23.2979,[195532036]=1.21434,[195532057]=0.672755,[195532059]=3.25819,[195532082]=-12.8855,[195532083]=5.51498,[195532107]=0.0397368,[195532416]=4.56889,[195532800]=8.58476,[195532851]=3.92387,[195532874]=20.2741,[195532875]=3.73882,[195533184]=21.6929,[195533185]=-12.9343,[195533186]=-12.9022,[195533189]=-1.42863,[195533208]=16.8763,[195533232]=1.814,[195533233]=3.67028,[195533234]=6.02187,[195533235]=13.6707,[195533237]=2.28052,[195533259]=5.20607,[195533260]=0.279086,[195536256]=2.12995,[195536640]=-5.46711,[195536664]=-14.6807,[195537792]=1.50556,[195537794]=0.825835,[195537796]=0.0231657,[195537816]=-2.20585,[195537867]=-2.79494,[195555072]=7.71315,[195560832]=14.6762,[195582744]=2.5496,[195583872]=8.47796,[195583923]=5.58091,[195583946]=-28.7071,[195583947]=6.48855,[195587328]=15.4202,[195587332]=9.8768,[195587352]=29.7643,[195587379]=2.99875,[195587402]=7.08102,[195587403]=9.48823,[195588096]=2.63317,[195588101]=5.73722,[195588480]=19.7962,[195588482]=1.91694,[195588483]=3.36778,[195588485]=10.477,[195588504]=21.177,[195588508]=2.68502,[195588509]=2.77594,[195588528]=11.797,[195588530]=11.0425,[195588531]=3.91314,[195588554]=2.08286,[195588555]=22.8592,[195588556]=-43.5286,[195591936]=5.13539,[195591987]=-7.92795,[195592011]=2.20998,[195593088]=-4.93898,[195593093]=1.35935,[195593138]=-11.7812,[195593139]=-6.24693,[195593162]=0.751641,[195593163]=3.21316,[195610416]=2.73011,[195615000]=2.37429,[195615049]=6.05631,[195616128]=0.474816,[195637632]=15.0608,[195637656]=19.4854,[195638016]=5.25622,[195639170]=10.1165,[195639172]=1.05111,[195639192]=9.26554,[195639243]=4.46205,[195642240]=2.06368,[195642242]=2.69675,[195642291]=-10.8738,[195642315]=-4.40773,[195642316]=0.451746,[195642624]=33.3826,[195642625]=3.53967,[195642627]=2.15672,[195642648]=10.2126,[195642675]=-2.56979,[195642699]=-7.80118,[195643392]=5.40562,[195643393]=11.2525,[195643396]=5.45411,[195643416]=-9.9462,[195643443]=-8.06249,[195643776]=27.5187,[195643777]=-15.8253,[195643778]=6.23419,[195643779]=-0.327293,[195643780]=2.59068,[195643781]=3.93867,[195643800]=2.20405,[195643802]=-17.171,[195643850]=1.39782,[195643851]=1.5381,[195643852]=23.1972,[195646848]=2.82064,[195646872]=0.422825,[195646923]=0.547275,[195647232]=-3.70864,[195648000]=40.307,[195648384]=12.0833,[195669504]=3.26705,[195669508]=1.91488,[195669552]=2.50481,[195669888]=2.73485,[195669889]=3.53331,[195671043]=0.554904,[195671088]=6.25004,[195671091]=0.342991,[195671116]=-13.7508,[195671451]=5.08977,[195749784]=1.76927,[195753216]=1.71905,[195754368]=11.1394,[195754373]=0.813475,[195754419]=1.51098,[195758976]=-3.55141,[195808512]=3.02006,[195808514]=1.89299,[195808517]=2.03204,[195808563]=3.45361,[195809664]=1.78169,[195809665]=10.242,[195809668]=4.27279,[195858816]=2.20047,[195859968]=4.95896,[195863424]=6.27423,[195863428]=0.144211,[195863452]=0.115521,[195863808]=16.2342,[195863812]=-0.893604,[195863859]=-0.838592,[195864192]=0.674592,[195864576]=2.16608,[195864627]=0.433916,[195864960]=3.03117,[195864962]=5.55211,[195864984]=1.29242,[195868032]=0.726004,[195868849]=-6.07726,[195869184]=0.837083,[195869235]=-4.64212,[195891456]=2.25212,[195892224]=2.97694,[195896449]=-10.4503,[195914496]=3.70925,[195915648]=22.9459,[195915650]=3.4851,[195919104]=25.2716,[195919155]=0.217293,[195920256]=18.0058,[195920257]=-1.69766,[195920259]=1.07016,[195920261]=2.05422,[195920280]=1.47925,[195923712]=1.27274,[195924864]=-4.15992,[195943296]=3.98546,[195943320]=1.01646,[195946752]=13.1846,[195947904]=4.53161,[195947907]=0.997187,[195952517]=2.31467,[195974016]=5.25484,[195974400]=1.68463,[195974784]=0.497742,[195975168]=7.29515,[195975170]=2.54283,[195975552]=19.1404,[195975553]=2.1414,[195975576]=-5.62696,[195975627]=-4.29989,[195979008]=2.07203,[196002819]=3.87802,[196007040]=-7.96561,[196084608]=1.07053,[196084659]=0.828991,[196084995]=1.21763,[196085764]=3.18841,[196089600]=-9.78717,[196136832]=1.82134,[196140288]=8.0725,[196141444]=0.938396,[196141445]=5.28182,[196141516]=-3.51373,[196144896]=1.23406,[196146048]=1.90814,[196169089]=8.75203,[196190208]=1.59418,[196190259]=1.21049,[196190592]=1.15524,[196190976]=12.3277,[196191744]=3.1115,[196192128]=2.38418,[196192203]=1.15606,[196194820]=1.59886,[196195200]=0.895166,[196195204]=1.18781,[196195205]=0.918505,[196195250]=2.32887,[196195251]=1.39807,[196195584]=6.58248,[196196352]=11.6977,[196196355]=9.74359,[196196736]=-4.76231,[196196739]=1.20332,[196196740]=-5.8778,[196196811]=1.62838,[196199808]=-12.8471,[196200197]=1.62493,[196201419]=2.58173,[196223232]=1.60425,[196247424]=3.65734,[196250880]=7.20094,[196252032]=11.654,[196252033]=2.56853,[196252034]=-8.12565,[196252035]=0.935637,[196252036]=2.50739,[196252037]=4.2518,[196252056]=1.91366,[196252107]=-2.69383,[196255488]=4.79707,[196256640]=1.45355,[196256643]=-0.327921,[196256644]=1.52485,[196256645]=-1.08311,[196273924]=2.08984,[196273944]=5.94679,[196278528]=6.97814,[196279680]=1.99928,[196279683]=0.746052,[196279709]=2.15795,[196305411]=1.56617,[196305792]=1.37027,[196305794]=0.503223,[196305866]=4.75353,[196306176]=16.3361,[196306250]=1.36155,[196306562]=2.25127,[196306944]=8.82597,[196306947]=0.361076,[196306948]=8.68614,[196307019]=1.70577,[196307328]=5.24688,[196307330]=-13.7942,[196307403]=-4.47461,[196310400]=2.54961,[196333440]=1.08745,[196333465]=2.10394,[196334592]=0.912456,[196335024]=11.3371,[196422528]=-7.37726,[196472064]=2.25726,[196472115]=4.49345,[196523520]=0.567353,[196523594]=1.48747,[196526976]=11.0325,[196532810]=-9.52219,[196551168]=3.06032,[196551580]=2.34442,[196554672]=0.730212,[196582656]=3.2431,[196582657]=2.48544,[196582659]=2.14833,[196583808]=1.07322,[196588416]=10.325,[196588420]=-5.63012,[196616064]=8.88299,[196661760]=0.76331,[196665217]=0.9758,[196743936]=2.70163,[196748544]=-0.0304755,[196771224]=3.52095,[196804992]=2.13211,[196809600]=-0.400686,[196832640]=4.59356,[196832664]=1.3676,[196854144]=2.06744,[196859952]=-7.70316,[196859979]=-9.78508,[196860288]=2.7861,[196864517]=-0.622406,[196864901]=-0.496428,[196886016]=1.10151,[196887216]=-12.8443,[196887552]=12.7062,[196887936]=1.20822,[196887937]=1.79843,[196910976]=2.3022,[196911027]=0.804236,[196914432]=-0.0234025,[196914433]=0.820208,[196914456]=1.0912,[196915584]=-0.205813,[196915588]=-8.79187,[196915659]=2.40541,[196915660]=0.975808,[196920192]=1.99469,[196942080]=1.45363,[196943232]=10.2878,[196943235]=1.52334,[196969346]=1.60137,[196970496]=3.27178,[196992384]=4.57942,[196997064]=3.59729,[196997761]=3.0438,[196997784]=2.33172,[197075328]=42.4204,[197075712]=19.2992,[197075717]=5.319,[197076480]=4.80726,[197076482]=0.992283,[197076484]=2.04584,[197076554]=3.27322,[197076555]=1.75835,[197076864]=3.76669,[197076868]=2.85849,[197076938]=3.61859,[197076939]=2.77712,[197079552]=4.19008,[197079936]=38.5681,[197079938]=9.57599,[197079941]=7.51277,[197080011]=3.21868,[197080320]=21.0464,[197080322]=2.48259,[197080395]=3.91193,[197080704]=4.08178,[197081088]=36.3896,[197081091]=0.882848,[197081092]=3.63835,[197081093]=4.39804,[197081116]=3.06033,[197081164]=9.62407,[197081472]=22.857,[197081473]=2.34322,[197081475]=1.5801,[197081477]=0.979421,[197081547]=2.75057,[197084544]=51.4086,[197085696]=6.89577,[197086080]=2.8429,[197089152]=9.72631,[197089154]=5.26356,[197089536]=12.9746,[197089540]=4.13307,[197090304]=9.04545,[197090328]=-1.02838,[197090330]=4.18655,[197090688]=14.2575,[197090691]=1.43095,[197090693]=6.08774,[197090739]=2.25885,[197093760]=23.0563,[197093762]=1.57989,[197094144]=4.98977,[197094529]=3.44528,[197094912]=21.5215,[197094913]=1.08761,[197094914]=3.15278,[197094915]=2.4449,[197094916]=2.64174,[197094941]=1.74302,[197094988]=1.38567,[197095296]=28.2809,[197095345]=2.25004,[197095347]=2.54731,[197095371]=0.276258,[197098369]=8.75293,[197099544]=0.537143,[197099904]=1.70614,[197099905]=0.392181,[197099928]=3.12627,[197116416]=2.46703,[197116800]=8.40694,[197116803]=3.12378,[197117185]=6.48223,[197117952]=15.1674,[197118336]=7.94117,[197118339]=1.62186,[197121410]=1.55099,[197121864]=1.17636,[197122560]=13.2581,[197122944]=4.83122,[197126016]=1.70455,[197126400]=1.29583,[197127552]=2.2344,[197135232]=3.39496,[197135616]=6.37948,[197136388]=6.64102,[197136768]=9.60487,[197136769]=2.66831,[197136772]=16.8936,[197145984]=23.2522,[197145988]=2.173,[197145989]=1.87634,[197146059]=1.1505,[197149440]=2.74623,[197149514]=-27.1384,[197150592]=19.2825,[197150595]=2.09241,[197150597]=2.41728,[197173632]=1.42975,[197173704]=1.55059,[197178240]=5.23254,[197178244]=2.85712,[197178317]=5.25364,[197185920]=3.29462,[197186304]=3.94966,[197186328]=4.13632,[197186355]=3.88059,[197186379]=3.02451,[197186762]=1.26704,[197187072]=13.7536,[197187456]=25.2183,[197187480]=8.02468,[197187507]=11.7447,[197187531]=1.67766,[197190552]=3.56747,[197190912]=9.97334,[197190936]=3.82001,[197190987]=2.20444,[197191680]=11.6888,[197191704]=13.9469,[197191731]=10.4623,[197192064]=23.9056,[197192088]=8.8827,[197192112]=15.926,[197192138]=2.29908,[197192139]=4.0309,[197192140]=21.1092,[197196672]=1.68795,[197196747]=2.85827,[197199770]=4.36685,[197199819]=3.35582,[197200128]=14.0355,[197200132]=3.90605,[197200133]=3.75029,[197200179]=2.45558,[197200512]=1.43592,[197200896]=11.9412,[197200899]=1.53336,[197200920]=3.66867,[197200947]=4.92196,[197200971]=4.32,[197201280]=23.0154,[197201284]=1.42291,[197201304]=-15.4184,[197201331]=5.59497,[197201333]=1.14938,[197201355]=6.66284,[197204352]=20.0665,[197204376]=14.571,[197204403]=1.90121,[197204736]=6.43082,[197204739]=0.987018,[197204740]=2.60734,[197204741]=1.2863,[197204786]=3.63421,[197204787]=1.61921,[197204811]=18.9074,[197205120]=1.92398,[197205504]=25.4471,[197205506]=1.47879,[197205507]=0.4218,[197205508]=3.44223,[197205509]=1.84514,[197205531]=2.01131,[197205555]=6.02174,[197205579]=3.97037,[197205888]=13.8276,[197205890]=1.06675,[197205892]=1.63083,[197205893]=7.71953,[197205912]=-3.92446,[197205915]=-8.33625,[197205917]=2.19707,[197205936]=1.2139,[197205939]=5.3861,[197205941]=3.9189,[197205962]=0.77253,[197205963]=11.2336,[197205964]=4.08688,[197208960]=2.97353,[197209395]=3.03988,[197210496]=2.55829,[197227396]=3.10464,[197228544]=2.42637,[197228545]=2.89929,[197229000]=2.08889,[197233584]=2.62823,[197233608]=1.29752,[197241604]=5.80656,[197241624]=5.51728,[197242752]=21.8322,[197242756]=6.76643,[197242776]=16.8342,[197246208]=6.47257,[197247360]=5.59255,[197247365]=12.7413,[197247384]=20.669,[197247385]=12.6248,[197247411]=6.42153,[197247412]=2.12124,[197247434]=17.9636,[197251968]=2.21127,[197256195]=3.5436,[197256576]=-10.4482,[197256627]=2.77212,[197256629]=3.35062,[197256650]=4.18465,[197256651]=5.95953,[197260032]=2.41896,[197260056]=2.64353,[197260083]=5.26788,[197260084]=-20.6486,[197260107]=0.694056,[197261187]=2.72551,[197261235]=3.11775,[197261258]=2.88783,[197261259]=6.78819,[197261260]=3.85237,[197297664]=2.77257,[197297688]=4.39032,[197301120]=6.0092,[197301504]=3.18117,[197301888]=20.2563,[197302272]=17.6437,[197302274]=8.16856,[197302323]=1.46478,[197302348]=3.2237,[197302656]=18.8137,[197302657]=7.5679,[197302658]=1.97739,[197302660]=8.77953,[197305728]=24.7416,[197306880]=4.59496,[197310336]=1.57268,[197310720]=4.63886,[197311488]=8.09352,[197311490]=6.39214,[197311493]=4.42661,[197311512]=4.58505,[197311516]=2.49624,[197311872]=6.94211,[197311896]=-28.4351,[197311923]=2.65605,[197311947]=1.8382,[197314944]=21.348,[197314968]=4.69445,[197314993]=-4.93222,[197315019]=-2.79758,[197315328]=2.18138,[197315379]=1.93407,[197315403]=3.59019,[197315713]=1.52045,[197316096]=15.1136,[197316120]=0.420672,[197316147]=3.44578,[197316171]=6.15292,[197316480]=8.59255,[197316484]=2.29042,[197316555]=3.57743,[197319552]=2.44618,[197320320]=2.08275,[197320755]=0.724469,[197366784]=-1.32234,[197407872]=26.1236,[197407877]=2.36884,[197408256]=48.3745,[197408259]=6.13426,[197408330]=2.11202,[197408640]=41.4881,[197408644]=2.84461,[197408645]=7.42085,[197408664]=1.35942,[197408715]=9.55131,[197411712]=8.20107,[197411787]=5.27578,[197412096]=3.66926,[197412097]=4.77328,[197412480]=11.4223,[197412483]=4.67702,[197412864]=24.9872,[197412866]=3.06858,[197412867]=6.41683,[197412868]=12.7037,[197412869]=5.75099,[197413248]=16.7344,[197413250]=6.29914,[197413251]=2.85944,[197413296]=1.60858,[197413299]=3.16363,[197413323]=7.42545,[197413324]=9.64034,[197417472]=2.13469,[197417856]=2.78851,[197420928]=7.89695,[197421312]=6.28394,[197421315]=3.36048,[197421340]=1.53364,[197422080]=6.44205,[197422085]=1.85592,[197422156]=2.12732,[197422464]=11.5132,[197422468]=4.21804,[197422514]=1.82171,[197422539]=4.08896,[197425154]=3.24679,[197425536]=23.4055,[197425560]=3.34271,[197425586]=3.3227,[197425611]=1.58515,[197425920]=15.7051,[197425921]=2.40166,[197425944]=2.33742,[197425995]=10.8164,[197426304]=3.19037,[197426688]=-16.8106,[197426689]=5.09391,[197426690]=2.79484,[197426691]=2.08067,[197426692]=1.59332,[197427072]=22.1421,[197427073]=15.6174,[197427074]=-25.4803,[197427075]=5.23299,[197427077]=3.68937,[197427096]=6.57595,[197427123]=1.07618,[197427125]=1.47735,[197427146]=3.96539,[197427147]=6.48104,[197429760]=2.19903,[197429762]=1.07985,[197430144]=2.40781,[197430147]=1.15219,[197430148]=0.812325,[197430219]=2.80919,[197430528]=8.4957,[197430531]=6.749,[197430603]=1.54614,[197431296]=1.05768,[197431680]=5.19531,[197431704]=1.29719,[197448576]=4.06623,[197449728]=1.98542,[197449733]=0.439051,[197450112]=-3.16604,[197450113]=3.25593,[197453184]=0.930689,[197453186]=-12.5837,[197453208]=3.14994,[197453568]=22.4162,[197453572]=-2.09987,[197453640]=4.57727,[197453952]=4.1042,[197453957]=3.35999,[197454336]=10.4739,[197454338]=0.655569,[197454340]=2.1843,[197454360]=3.35012,[197454720]=19.033,[197454721]=2.1148,[197454722]=6.40012,[197454723]=4.91353,[197454744]=2.75901,[197454749]=6.81936,[197454769]=3.72292,[197454792]=4.38676,[197457408]=0.979465,[197457792]=1.74973,[197457819]=2.29091,[197457864]=2.99003,[197464011]=5.42809,[197468544]=8.70666,[197468548]=2.63849,[197476684]=-21.0299,[197477760]=3.24532,[197477835]=-6.3393,[197481216]=7.18064,[197482368]=28.4947,[197482369]=-1.36018,[197482370]=13.3369,[197482371]=-9.33069,[197482372]=3.07123,[197482373]=5.93794,[197482392]=2.7285,[197482443]=2.46048,[197485440]=0.141622,[197485824]=8.67615,[197486976]=3.32243,[197505408]=6.35887,[197508864]=2.8471,[197508866]=0.283018,[197510016]=6.18836,[197510021]=2.90568,[197510088]=5.43865,[197518464]=2.30453,[197518848]=12.3,[197518850]=9.67322,[197518852]=2.1201,[197518899]=7.25526,[197519232]=1.73946,[197519234]=7.70124,[197519258]=4.84883,[197519280]=2.33629,[197519283]=13.6108,[197519307]=14.3489,[197522739]=3.56816,[197522763]=6.43126,[197523072]=6.10332,[197523147]=6.16505,[197523456]=8.35677,[197523457]=3.68688,[197523459]=3.0393,[197523483]=6.77605,[197523507]=6.86648,[197523508]=22.2183,[197523531]=2.78361,[197523840]=7.79798,[197523841]=1.62723,[197523842]=0.871457,[197523844]=3.63014,[197523891]=4.55728,[197523892]=5.63122,[197523915]=3.18289,[197528066]=1.34693,[197531211]=-14.0561,[197531520]=2.01276,[197531904]=7.87103,[197531906]=-27.6898,[197532672]=5.86976,[197532674]=0.685238,[197532723]=2.84265,[197533056]=18.2386,[197533058]=0.346177,[197533059]=1.41352,[197533061]=-5.5242,[197533082]=1.31322,[197533084]=2.53091,[197533107]=7.15644,[197533130]=2.55993,[197533131]=1.95174,[197536128]=7.49892,[197536131]=1.40407,[197536133]=2.32696,[197536152]=2.83803,[197536179]=4.38764,[197536203]=2.55559,[197536204]=1.6304,[197536512]=12.2584,[197536514]=-6.141,[197536515]=1.11873,[197536536]=10.1006,[197536563]=8.04242,[197536565]=2.25955,[197536586]=2.81765,[197536587]=7.85739,[197536588]=1.73634,[197536896]=12.9474,[197537280]=22.8865,[197537281]=0.312658,[197537283]=6.31137,[197537284]=1.38282,[197537285]=4.57328,[197537304]=6.29736,[197537330]=2.75562,[197537331]=5.3014,[197537355]=5.32128,[197537664]=24.2992,[197537666]=5.26898,[197537667]=4.16793,[197537668]=6.92439,[197537669]=9.62554,[197537688]=-4.47926,[197537689]=-1.8911,[197537691]=5.4155,[197537693]=5.06046,[197537712]=2.27212,[197537714]=1.46668,[197537715]=11.5547,[197537716]=2.4825,[197537738]=27.5826,[197537739]=9.55531,[197537740]=12.9016,[197540736]=0.343156,[197540739]=0.287271,[197540787]=3.06075,[197541120]=1.93545,[197541122]=1.75284,[197541144]=1.92083,[197541195]=6.66267,[197541888]=4.05537,[197541916]=1.7726,[197542272]=7.03676,[197542296]=5.73691,[197542323]=2.07671,[197542347]=2.51857,[197560320]=5.65313,[197560704]=3.82113,[197560728]=1.83534,[197560752]=4.89835,[197563776]=2.66075,[197564160]=0.370813,[197564232]=3.03784,[197564544]=1.33024,[197564976]=4.14967,[197565312]=4.60116,[197574528]=10.615,[197574576]=7.94224,[197574578]=18.718,[197574579]=1.90884,[197578368]=7.76517,[197579136]=11.3279,[197579160]=4.19663,[197579184]=3.68363,[197579187]=3.87552,[197579211]=5.78869,[197579212]=16.2722,[197583744]=5.69878,[197583819]=2.79952,[197587274]=5.20367,[197588352]=6.05744,[197588354]=1.99472,[197588376]=4.43338,[197588402]=3.52747,[197588403]=5.74031,[197588427]=1.69755,[197588428]=1.9402,[197591808]=10.1996,[197591832]=5.80804,[197591857]=2.10186,[197591858]=-12.5845,[197591859]=5.71879,[197591860]=2.17766,[197591882]=3.24599,[197591883]=-13.6945,[197592576]=0.767557,[197592960]=18.0082,[197592963]=4.80681,[197592964]=2.412,[197592984]=-3.88968,[197593009]=8.02122,[197593011]=11.2965,[197593012]=2.21261,[197593013]=5.40103,[197593034]=10.8265,[197593035]=17.8181,[197593036]=5.75083,[197597592]=4.63076,[197597643]=1.2566,[197629440]=28.3385,[197629443]=6.91014,[197629445]=5.45421,[197629464]=17.1403,[197629875]=3.70751,[197632896]=16.5915,[197633664]=17.2989,[197633668]=6.69844,[197634048]=42.0353,[197634051]=6.72892,[197634053]=3.49727,[197634123]=2.47082,[197634432]=1.91876,[197634436]=2.77271,[197634506]=23.6568,[197638656]=8.96478,[197639040]=3.64729,[197641728]=-1.88007,[197641733]=-7.59942,[197641752]=4.65194,[197641803]=-9.73104,[197642112]=-3.38112,[197642115]=2.0624,[197642116]=-4.43061,[197642496]=5.94561,[197642547]=3.96752,[197642571]=4.02192,[197642572]=-2.58351,[197643264]=16.6122,[197643288]=0.371766,[197643339]=6.99862,[197643340]=4.75163,[197643648]=11.4114,[197643650]=3.97264,[197643722]=3.79604,[197643723]=8.18861,[197646336]=3.12294,[197646720]=10.0737,[197646795]=3.86155,[197647104]=10.8087,[197647106]=4.12774,[197647108]=-0.187542,[197647109]=-0.409715,[197647179]=4.86568,[197647488]=6.39948,[197647493]=6.57415,[197647564]=8.5244,[197647872]=14.2784,[197647873]=1.33138,[197647876]=6.13651,[197647896]=1.79794,[197647923]=6.91358,[197647947]=16.4108,[197647948]=4.7161,[197648256]=23.5208,[197648257]=6.25994,[197648258]=9.21413,[197648259]=-0.93436,[197648261]=3.46846,[197648280]=5.78183,[197648307]=4.43634,[197648330]=3.44272,[197648331]=12.4642,[197648332]=1.48206,[197651328]=10.9585,[197651331]=3.14448,[197651403]=3.47067,[197652096]=1.6425,[197671296]=4.9675,[197674752]=0.689378,[197675136]=1.74993,[197675524]=1.00555,[197702092]=-0.509433,[197702400]=3.74258,[197702405]=-0.116084,[197703552]=4.18427,[197703627]=3.23276,[197738880]=6.21661,[197739266]=8.06198,[197740032]=10.9444,[197744256]=5.30505,[197745024]=2.32072,[197752704]=2.38719,[197753088]=3.11536,[197753472]=1.88578,[197753880]=1.0632,[197753907]=1.88034,[197754240]=2.96419,[197757696]=8.86351,[197758464]=3.15926,[197758852]=0.583473,[197758853]=2.50568,[197781504]=0.309795,[197781507]=0.215838,[197781888]=0.431381,[197809536]=16.9396,[197809537]=0.594705,[197809584]=1.60806,[197809611]=0.6463,[197814144]=3.60512,[197814168]=1.71788,[197849472]=6.94939,[197850626]=7.42722,[197851008]=11.2882,[197863296]=1.82368,[197863704]=3.46002,[197864448]=-1.56911,[197864832]=4.27012,[197868288]=6.83674,[197869440]=6.97115,[197869441]=1.91517,[197869491]=0.722522,[197897088]=4.10061,[197905152]=8.44997,[197910912]=27.1594,[197910913]=2.55857,[197910987]=3.55183,[197920128]=9.00596,[197923584]=2.71357,[197924736]=6.17668,[197966208]=8.61027,[197975044]=1.75516,[197979648]=2.08559,[197979699]=2.51163,[197980032]=1.28067,[198071424]=10.5044,[198071811]=0.758929,[198076032]=23.5803,[198076036]=16.3037,[198076800]=4.06099,[198076805]=4.50924,[198085248]=0.714258,[198085632]=-21.3245,[198085635]=-16.2301,[198086067]=1.97484,[198089088]=1.83749,[198089857]=1.63531,[198090240]=4.39242,[198090245]=3.30326,[198090624]=4.48549,[198090626]=1.19952,[198090629]=2.69253,[198093696]=0.609351,[198112898]=0.9538,[198113280]=1.65845,[198117504]=5.04726,[198117507]=2.58596,[198117888]=1.07269,[198117891]=0.666014,[198117892]=1.9163,[198117912]=3.5093,[198118272]=3.68295,[198118276]=2.11677,[198122496]=2.96892,[198141312]=3.72306,[198144768]=2.38393,[198145920]=12.7497,[198145922]=2.66558,[198149427]=3.7983,[198168960]=8.75874,[198172416]=0.205229,[198173568]=6.50594,[198173571]=0.135133,[198182400]=1.44872,[198182784]=2.25114,[198187008]=1.48606,[198196224]=3.30186,[198196225]=1.15876,[198196229]=1.10455,[198196277]=-28.0278,[198196608]=5.53966,[198199680]=10.9133,[198199683]=2.48908,[198200064]=4.38748,[198200448]=2.39492,[198200450]=1.6561,[198200832]=21.8876,[198200833]=1.51257,[198200856]=1.40164,[198200881]=1.61627,[198200883]=2.81627,[198201216]=9.64139,[198201218]=0.89249,[198201219]=1.87861,[198201220]=3.1531,[198201267]=1.60233,[198204289]=0.448133,[198205824]=2.7917,[198223872]=1.25983,[198228480]=4.66153,[198228481]=4.56329,[198228867]=2.44909,[198231552]=0.734595,[198231936]=1.33081,[198231940]=0.398383,[198238080]=22.6502,[198242688]=4.44374,[198242690]=1.77312,[198242692]=1.73153,[198250752]=2.08779,[198251904]=10.6249,[198251905]=4.38554,[198251909]=3.10508,[198254976]=1.13612,[198255360]=10.4662,[198255364]=3.10678,[198256512]=16.7366,[198256517]=2.40031,[198259968]=3.23662,[198261120]=4.65133,[198261121]=3.56103,[198261123]=0.926757,[198297984]=3.57014,[198297988]=5.97197,[198297989]=5.04482,[198305280]=2.6951,[198306816]=3.96226,[198307251]=1.60977,[198309888]=2.39354,[198310272]=4.92905,[198310656]=2.41927,[198310680]=2.76571,[198311040]=5.06455,[198311424]=8.54083,[198311474]=0.0976135,[198311475]=2.64254,[198311808]=9.51348,[198311809]=0.062515,[198311813]=3.55377,[198314499]=2.87156,[198338352]=0.509757,[198339074]=1.94578,[198361344]=2.43881,[198365952]=0.855603,[198367104]=3.15841,[198417792]=0.799063,[198450076]=1.46115,[198477771]=2.43925,[198505392]=1.1067,[198574464]=13.653,[198643585]=1.91934,[198754176]=1.0604,[198781056]=0.891571,[198784900]=0.545068,[198786480]=2.27461,[198809472]=18.0495,[198809474]=2.68625,[198809475]=1.30295,[198814080]=1.22777,[198841752]=1.73713,[198845952]=2.77061,[198863232]=1.392,[198863236]=1.82898,[198868993]=2.11908,[198869376]=1.61666,[198915456]=2.1106,[198920064]=2.21709,[198920069]=2.896,[198974976]=3.04782,[198975360]=4.27854,[199067141]=-0.789971,[199070592]=0.200215,[199080216]=-1.19023,[199080962]=-204.837,[199081349]=-5.17952,[199081395]=-3.21351,[199122891]=6.19406,[199136640]=-168.615,[199136691]=-0.587835,[199140096]=-2.54809,[199178187]=7.20438,[199181619]=4.7124,[199190067]=1.60365,[199190424]=0.437151,[199190451]=1.58864,[199190475]=0.560319,[199190784]=-33.6738,[199190787]=3.29132,[199190789]=2.7973,[199190808]=5.88333,[199190835]=-10.2092,[199190859]=4.41124,[199190860]=3.26414,[199191168]=-1.5449,[199191602]=-56.0933,[199191605]=-204.753,[199191936]=-10.5906,[199191962]=-0.243649,[199191986]=2.5403,[199191987]=-24.2833,[199191989]=-11.7838,[199192011]=-23.7276,[199195008]=1.54349,[199195032]=0.943938,[199195083]=0.291846,[199195392]=-4.24795,[199195443]=-6.50732,[199196160]=-0.664724,[199196544]=-22.0955,[199196545]=-18.7204,[199196568]=-30.3522,[199196595]=-1.0794,[199196619]=-27.4523,[199218480]=3.312,[199219248]=1.62881,[199236864]=11.0121,[199236915]=3.62398,[199246080]=-16.3592,[199246130]=-232.767,[199246131]=-210.352,[199246154]=3.61928,[199246155]=-82.1487,[199247232]=-78.1278,[199247256]=-5.79058,[199247280]=-220.235,[199247283]=-96.5203,[199247284]=-15.1045,[199247285]=-2.64143,[199247306]=-42.2152,[199247307]=-166.462,[199247308]=-82.305,[199250688]=-24.4144,[199250712]=-6.58786,[199250737]=1.3584,[199250739]=-7.82507,[199250763]=-51.1811,[199251840]=-16.4349,[199251891]=-24.0019,[199251914]=-1.05984,[199251915]=-77.3881,[199251916]=-1.82372,[199255371]=0.566068,[199256496]=-4.05537,[199256524]=-6.13852,[199273776]=3.76641,[199274880]=1.37808,[199279560]=1.33855,[199288320]=-1.00865,[199292160]=15.3566,[199300608]=0.51967,[199300659]=-37.2102,[199300683]=-29.1894,[199301040]=1.20584,[199301043]=-151.723,[199301067]=-204.756,[199301376]=-222.77,[199301426]=-0.737717,[199301427]=-217.073,[199301451]=-30.0015,[199301808]=-23.1635,[199301810]=-69.8641,[199301811]=-56.6091,[199302144]=-2.87519,[199302194]=-204.787,[199302195]=-39.5705,[199302197]=-160.28,[199302219]=-3.67235,[199302220]=-53.1201,[199302528]=-63.761,[199302530]=-33.0531,[199302531]=-4.67545,[199302533]=-37.6973,[199302576]=-37.8667,[199302579]=-86.6812,[199302580]=-0.594205,[199302581]=-122.089,[199302603]=-10.8714,[199305984]=-10.5978,[199306752]=-0.843848,[199306757]=-1.79747,[199306826]=-0.585821,[199306827]=0.290744,[199307136]=-32.7187,[199307137]=-1.56502,[199307139]=-4.02366,[199307141]=-17.5189,[199307184]=-6.59311,[199307186]=-0.716931,[199307187]=1.01127,[199307211]=-13.7553,[199310592]=1.53939,[199310594]=1.33066,[199329024]=3.28508,[199329025]=-0.83027,[199329027]=4.27406,[199329408]=-17.1932,[199329792]=2.71428,[199330229]=-3.9312,[199330250]=4.21387,[199332864]=3.39331,[199398912]=3.2724,[199398917]=-0.497471,[199399296]=-0.623778,[199402368]=-2.45258,[199402373]=-4.74988,[199411584]=-2.69271,[199411586]=-29.1726,[199411968]=-18.0324,[199411973]=-25.2355,[199412019]=-5.94353,[199412043]=-43.756,[199412736]=-116.247,[199413120]=-117.115,[199413124]=-67.1856,[199413195]=-40.4461,[199416192]=2.95209,[199416267]=-0.0744038,[199416576]=-0.0799469,[199458048]=-3.63331,[199467264]=-19.6407,[199468416]=-17.4249,[199468419]=0.244812,[199471877]=2.26159,[199471947]=-10.9783,[199509963]=3.49989,[199513035]=-6.07659,[199513395]=2.41661,[199521792]=-1.65152,[199521843]=1.70651,[199522227]=-6.29998,[199522251]=-6.00339,[199522252]=-1.27856,[199522560]=-152.979,[199522584]=0.627327,[199522587]=-3.74891,[199522608]=3.72973,[199522611]=-43.1633,[199522635]=-25.2198,[199523328]=-25.4149,[199523352]=-154.466,[199523403]=-13.053,[199523712]=-33.7041,[199523714]=-5.45465,[199523715]=-17.4533,[199523716]=-14.7014,[199523717]=-18.2653,[199523736]=-16.0384,[199523760]=-6.87422,[199523762]=-46.9645,[199523763]=-91.3835,[199523765]=-17.6573,[199523786]=-25.2802,[199523787]=-218.448,[199526400]=-7.96473,[199527168]=-30.4611,[199527219]=-6.3224,[199527936]=-17.112,[199527937]=-5.82012,[199527939]=-9.47789,[199527987]=2.28283,[199528320]=-17.6739,[199528323]=-2.0171,[199528324]=-6.8366,[199528369]=-0.506518,[199528370]=-0.275905,[199528371]=-0.0111799,[199528372]=-14.6784,[199528395]=-10.1088,[199528396]=1.3811,[199551389]=2.62658,[199555968]=2.97916,[199565184]=4.25934,[199565235]=4.20986,[199565259]=5.38595,[199577856]=-23.6474,[199577861]=-6.95461,[199577880]=-17.491,[199577882]=-12.7121,[199577904]=-40.0153,[199577907]=-98.3263,[199577908]=-33.3889,[199577909]=-40.0602,[199577930]=3.84243,[199577931]=-306.864,[199577932]=-8.02864,[199578698]=-6.08414,[199579008]=-91.9691,[199579010]=-3.11789,[199579011]=-1.74917,[199579013]=-88.2072,[199579032]=-2.19286,[199579056]=-25.3988,[199579059]=-234.807,[199579060]=-19.4815,[199579082]=-62.6746,[199579083]=-163.584,[199579084]=-32.9339,[199582464]=-2.1277,[199582467]=-0.0282714,[199582488]=0.30085,[199582515]=-1.23241,[199582539]=-31.3145,[199583616]=-39.887,[199583621]=-1.1207,[199583640]=-9.53339,[199583664]=-21.9585,[199583666]=-50.2921,[199583667]=-23.9439,[199583668]=-14.4144,[199583690]=-39.8149,[199583691]=-43.8991,[199587148]=0.935353,[199606704]=2.82446,[199611264]=2.61908,[199632411]=-154.157,[199632432]=-111.333,[199632435]=-209,[199632459]=1.43085,[199632768]=-67.4135,[199632819]=-253.063,[199632820]=-118.318,[199632843]=-41.165,[199632844]=-4.58598,[199633152]=-412.163,[199633154]=-2.31949,[199633202]=-2.83874,[199633203]=-78.1932,[199633227]=-7.2569,[199633228]=0.766753,[199633584]=-2.00198,[199633588]=-28.3453,[199633920]=-3.89672,[199633944]=2.33172,[199633971]=-106.063,[199633994]=-224.261,[199633995]=-40.3947,[199634304]=-36.9193,[199634306]=-2.98511,[199634308]=-7.54842,[199634309]=-8.16233,[199634328]=-0.122539,[199634352]=-4.67313,[199634354]=-87.9493,[199634355]=-466.581,[199634356]=-40.2597,[199634357]=-225.638,[199634379]=-169.323,[199637376]=2.40316,[199637400]=1.87507,[199637760]=-34.0614,[199637762]=-3.88433,[199637835]=-24.7543,[199638528]=-16.3378,[199638533]=-21.7637,[199638556]=-28.6057,[199638581]=0.225097,[199638603]=-12.5048,[199638912]=-12.5609,[199638961]=-10.7095,[199638963]=-13.9978,[199638986]=-1.8312,[199638987]=-11.3981,[199643520]=-10.5563,[199643571]=-13.8591,[199643595]=-8.04621,[199660800]=2.48652,[199661568]=3.53659,[199661952]=-5.14184,[199662000]=2.07765,[199743360]=-2.06753,[199743411]=-2.68964,[199800197]=-16.7408,[199800243]=-0.742678,[199845120]=3.08674,[199853568]=-4.58528,[199853952]=2.27891,[199854336]=-5.38177,[199855104]=-19.5326,[199855488]=-25.5379,[199855512]=-6.80985,[199859712]=-7.5967,[199859713]=-9.96487,[199900416]=4.53958,[199909248]=2.97378,[199909632]=-143.953,[199909636]=-2.66377,[199909657]=-27.0149,[199909680]=0.203491,[199909683]=-40.4776,[199910784]=-19.7786,[199910787]=-6.60998,[199910835]=-237.602,[199910837]=0.899814,[199910858]=-39.6155,[199914291]=-28.9045,[199915032]=-15.1425,[199915392]=-0.423865,[199915395]=-6.89487,[199915397]=-1.75983,[199915443]=0.182205,[199915467]=-19.2446,[199937280]=11.5435,[199943088]=-0.557804,[199943091]=1.01285,[199955712]=4.01859,[199964160]=-3.50822,[199964211]=-22.2074,[199964595]=-68.8501,[199964620]=-16.901,[199964928]=-38.6504,[199965696]=-39.183,[199965698]=-34.8341,[199965747]=-41.4353,[199966080]=-0.803496,[199968792]=2.60266,[199969536]=-6.36583,[199970304]=-5.2635,[199970328]=-1.38947,[199993013]=-13.0902,[200079411]=-0.0671103,[200081282]=-34.9808,[200130816]=-1.09656,[200135424]=-10.9623,[200136651]=-3.24552,[200185395]=-51.9868,[200185728]=-85.3881,[200185779]=-13.4149,[200186112]=-1.71776,[200186163]=-68.3729,[200186880]=-42.4332,[200187314]=-204.797,[200189956]=-0.0575135,[200190336]=-18.9077,[200190720]=-0.0448862,[200191157]=-11.8492,[200191488]=-7.62726,[200191540]=-9.02881,[200191872]=-9.78583,[200191947]=-2.52732,[200214168]=-6.22605,[200228739]=5.46896,[200241408]=-17.4785,[200241410]=-204.809,[200241411]=-3.10258,[200241413]=1.63228,[200241459]=-92.0194,[200242560]=-42.7758,[200242586]=-40.387,[200242611]=-163.754,[200242612]=-18.4836,[200242613]=2.05841,[200246016]=-0.171112,[200246021]=-24.8478,[200246067]=-5.86182,[200247168]=-28.0269,[200247170]=-34.341,[200247171]=-0.945138,[200247219]=-24.1281,[200247221]=1.33333,[200247243]=-5.75227,[200270208]=-3.12586,[200270210]=0.345296,[200270213]=-4.08566,[200270256]=0.642351,[200270259]=-2.39641,[200270280]=-8.16138,[200274819]=-6.79652,[200295987]=-204.768,[200296320]=-7.78965,[200296371]=-355.236,[200296704]=-40.4928,[200296755]=-89.9427,[200297139]=-4.7552,[200297472]=-41.8636,[200297473]=-9.90134,[200297520]=-16.4134,[200297523]=-56.3592,[200297856]=-21.7699,[200297905]=-13.9844,[200297906]=-42.4029,[200297907]=-1.65141,[200302080]=-12.4401,[200302131]=-5.25622,[200462592]=-7.05049,[200462666]=-59.2043,[200463746]=-5.47736,[200463819]=-13.4496,[200517504]=-20.271,[200518707]=-8.92954,[200519040]=-6.79565,[200573184]=-7.59776,[200573186]=-15.9366,[200573235]=-33.4038,[200574336]=-142.407,[200574387]=-66.1786,[200574411]=-8.1659,[200577843]=-14.7426,[200578944]=-11.3797,[200578946]=-14.9425,[200578995]=0.282665,[200579019]=-8.67197,[200600832]=2.94021,[200600880]=1.08326,[200628096]=-15.645,[200629248]=-21.9966,[200629299]=-11.7186,[200794368]=-1.41205,[200800128]=-4.23963,[200848896]=-17.6204,[200849280]=-110.096,[200849739]=-5.51731,[200850816]=-13.2215,[200850819]=-18.4318,[200850867]=-8.54984,[200853892]=-14.3933,[200892290]=7.09535,[200904960]=-23.9368,[200904984]=-155.656,[200905011]=-94.7824,[200906112]=-32.3717,[200906161]=-32.804,[200906163]=-14.7033,[200906187]=-182.146,[200910337]=-12.9792,[200910720]=-13.1435,[200910721]=-6.36238,[200910771]=-3.80535,[200937266]=-4.57355,[200959872]=-10.2187,[200959947]=-155.647,[200960307]=-89.9335,[200960692]=-3.63735,[200961024]=-17.3659,[200961075]=-2.78779,[200961408]=-24.2216,[200961411]=-31.8397,[200961461]=-25.4534,[200965632]=-9.88762,[200965681]=-6.88529,[200965706]=-3.29464};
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
