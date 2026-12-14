local practice_code=0;
local practice_stage=2,practice_slot=1,practice_native=true;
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
local AE_TARGET=2;
local AE_PRACTICE=false;
local AE_LAST_STAGE=6;
local AE_WIN="marisa_stage2_win";
local AE_NEXT="marisa_stage3";
local AE_ENDING="ending/marisa";
local AE_SEED=1884450;
local AE_EPSILON=0.25;
local AE_ALLOWED=0;
local AE_NEAR=130;
local AE_FAR=290;
local AE_DURATION=30;
local AE_CHARGE=96;
local AE_CAUTION=70;
local AE_CRITICAL=40;
local AE_GUARD=true;
local AE_PALETTE=[0,1,2,3,4,5];
local AE_CHECKPOINT={["stage"]=1.0,["phase"]=1.0,["ehp"]=-2.0,["emax"]=120.0,["hp"]=100.0,["shield"]=1.0,["water"]=340.0,["water_max"]=1000.0,["stock"]=0.0,["energy"]=0.0,["enabled"]=0.0,["event"]="marisa_stage1_win",["continues"]=0.0,["px"]=770.0,["py"]=319.0,["ex"]=389.0,["ey"]=222.45,["com"]=1.0,["attack"]=0.0,["frame"]=7800};
local AE_EVALUATION=false;
local AE_Q={[63702624]=1.58238,[63703013]=54.6192,[63703109]=-38.7595,[63703179]=-36.1189,[63703205]=-28.1952,[63706368]=201.125,[63706944]=19.091,[63707042]=-15.8903,[63707136]=-18.9647,[63707137]=-58.2264,[63707138]=5.14423,[63707187]=-1.54942,[63707211]=0.580252,[63707232]=4.87679,[63707233]=5.29217,[63707236]=-21.7795,[63707380]=-8.03848,[63707424]=-27.2745,[63707427]=11.6316,[63707429]=7.1925,[63707475]=2.62488,[63707521]=130.024,[63707544]=76.3348,[63707572]=-12.6633,[63707616]=-4.77383,[63707617]=-9.66762,[63707618]=-7.53951,[63707712]=0.89883,[63707714]=-28.7493,[63707715]=-5.04222,[63707812]=28.2387,[63707883]=154.764,[63710208]=193.12,[63710283]=190.068,[63710592]=68.2475,[63710616]=201.919,[63710667]=166.47,[63710692]=3.60958,[63710712]=-4.33507,[63710713]=0.227358,[63710763]=35.65,[63710784]=121.969,[63710835]=-5.84773,[63710859]=35.8109,[63710880]=52.0803,[63710885]=7.95257,[63710955]=-57.2391,[63710976]=-67.5598,[63710977]=-11.9079,[63710978]=2.58757,[63710979]=-11.2619,[63711000]=83.2539,[63711051]=76.6728,[63711072]=56.3744,[63711073]=4.71656,[63711074]=0.964587,[63711077]=59.4773,[63711123]=-0.274195,[63711168]=70.0243,[63711173]=80.3615,[63711192]=4.43469,[63711243]=3.28858,[63711264]=50.6145,[63711266]=-5.12243,[63711268]=17.4641,[63711315]=14.6332,[63711339]=48.6317,[63711340]=4.4549,[63711649]=1.24061,[63711746]=9.33547,[63711747]=19.9698,[63711864]=-21.0732,[63711961]=236.141,[63711962]=24.5632,[63711965]=24.5632,[63711987]=-41.7906,[63712032]=-7.40479,[63712033]=-7.37572,[63712083]=3.64885,[63712128]=5.97281,[63712129]=-48.8634,[63712153]=66.9201,[63712224]=-24.9365,[63712225]=-5.1108,[63712226]=-8.41356,[63712299]=7.02462,[63712320]=-23.8178,[63712322]=20.3075,[63712323]=6.59043,[63712325]=57.3676,[63712344]=18.3324,[63712371]=6.74809,[63712395]=7.46817,[63712416]=-14.7017,[63712491]=-4.33909,[63730344]=2.98308,[63730368]=3.39728,[63734832]=3.55533,[63734880]=4.80131,[63735168]=0.680142,[63735216]=-29.5436,[63735456]=6.42302,[63735460]=4.94693,[63738312]=113.237,[63738336]=78.8104,[63738337]=14.7629,[63738339]=-1.27519,[63738408]=4.30285,[63738435]=153.049,[63738504]=24.2806,[63738696]=10.4132,[63738936]=-91.4566,[63738984]=8.99924,[63739707]=-24.9483,[63739728]=-11.2909,[63739920]=87.0546,[63758308]=71.109,[63758355]=9.67532,[63761664]=228.672,[63762648]=47.8861,[63762816]=117.459,[63762817]=2.92259,[63762819]=5.33969,[63762890]=-15.1536,[63762891]=129.009,[63762913]=-27.4033,[63762916]=45.3211,[63762963]=-0.510226,[63763008]=119.844,[63763012]=32.3089,[63763105]=57.9203,[63763107]=5.28662,[63763129]=183.594,[63763179]=56.0969,[63766155]=184.387,[63766273]=-28.7311,[63766275]=64.7481,[63766277]=8.654,[63766296]=-61.3222,[63766323]=-5.48143,[63766368]=-19.7404,[63766369]=-1.29733,[63766371]=-1.60511,[63766442]=-121.688,[63766443]=-18.9806,[63766464]=112.708,[63766490]=-95.0456,[63766539]=35.4236,[63766561]=26.4043,[63767425]=36.0771,[63767499]=16.7796,[63767520]=41.8314,[63767571]=-37.1958,[63767617]=40.829,[63767620]=-10.2063,[63767690]=12.457,[63767713]=0.806815,[63767714]=-16.6897,[63785857]=23.5083,[63786000]=184.616,[63786146]=0.536337,[63790560]=105.175,[63790660]=58.2881,[63790828]=3.8394,[63793920]=14.517,[63793922]=5.59454,[63793992]=4.41365,[63794016]=140.952,[63794066]=3.79818,[63794112]=151.32,[63794209]=21.538,[63794210]=-38.0352,[63794212]=34.5245,[63794256]=4.42065,[63794280]=89.9786,[63795072]=0.955333,[63795264]=62.0813,[63795265]=13.2467,[63795267]=2.45583,[63795360]=45.6417,[63795384]=37.0617,[63795408]=207.823,[63813123]=23.4318,[63813580]=18.1956,[63813602]=-0.15274,[63813603]=-99.5321,[63813651]=-4.66995,[63813696]=128.408,[63816960]=208.062,[63817466]=4.08647,[63817728]=12.937,[63817824]=3.21836,[63817899]=16.867,[63817920]=3.13022,[63817996]=43.0876,[63818016]=-2.23417,[63818112]=30.6318,[63818233]=-1.46169,[63818283]=154.566,[63818304]=149.071,[63818355]=57.6136,[63818403]=57.2122,[63818405]=42.02,[63818424]=140.631,[63820875]=11.187,[63821139]=11.915,[63821184]=110.597,[63821185]=5.48335,[63821208]=18.5268,[63821232]=46.8444,[63821235]=-53.6492,[63821259]=0.278065,[63821280]=17.7171,[63821331]=28.0491,[63821355]=38.4039,[63821376]=207.975,[63821451]=3.06564,[63821472]=108.987,[63821496]=0.610084,[63821569]=-104.649,[63821570]=-28.3095,[63821571]=112.483,[63821617]=2.50084,[63821643]=83.2644,[63821715]=127.979,[63821739]=33.4496,[63821761]=75.4802,[63821808]=57.6421,[63821811]=-0.585169,[63821835]=173.063,[63821857]=21.5646,[63821860]=7.97819,[63821861]=-45.3294,[63821880]=-3.77756,[63821881]=6.61683,[63821907]=21.8748,[63821932]=55.5751,[63822000]=24.5495,[63822360]=-8.15715,[63822411]=18.4443,[63822433]=154.063,[63822507]=20.5079,[63822528]=25.7059,[63822531]=-7.64529,[63822552]=5.66971,[63822624]=61.0609,[63822699]=104.538,[63822720]=4.47099,[63822721]=-5.14495,[63822795]=18.7006,[63822796]=-0.897491,[63822820]=28.4162,[63822840]=5.74673,[63822867]=11.8291,[63822869]=-4.92567,[63822891]=146.728,[63822915]=142.178,[63822963]=38.2251,[63822987]=78.7352,[63823009]=103.145,[63823083]=77.4994,[63823584]=61.4269,[63841179]=-6.98187,[63844298]=-9.88577,[63845424]=10.618,[63845640]=36.6664,[63845808]=-39.2689,[63845833]=-96.519,[63845861]=-15.3215,[63845904]=-0.641031,[63845928]=208.83,[63845954]=34.8021,[63846000]=-30.496,[63846024]=49.3961,[63846072]=-9.69956,[63846100]=-3.14287,[63848929]=16.404,[63849024]=57.0299,[63849120]=27.7821,[63849265]=-30.0375,[63849289]=-29.6533,[63849336]=-0.326455,[63849480]=17.3987,[63849483]=-4.48912,[63849504]=64.5968,[63849552]=-115.783,[63850273]=65.0986,[63850344]=50.9825,[63850441]=67.8795,[63850464]=206.828,[63850466]=24.5642,[63850492]=62.6587,[63850536]=-2.84981,[63850608]=214.408,[63850610]=3.88122,[63850611]=8.22295,[63850632]=51.9859,[63850656]=50.1845,[63850705]=18.1799,[63850728]=3.03584,[63873408]=20.2732,[63873505]=28.3683,[63873506]=30.9892,[63873579]=-1.75523,[63873771]=-12.7318,[63876864]=-39.4467,[63876960]=103.422,[63876961]=46.8254,[63877035]=21.9563,[63877056]=44.5186,[63877154]=-10.2078,[63878112]=88.5216,[63878187]=-2.02629,[63878208]=-1.13081,[63878209]=-4.22569,[63901201]=23.2229,[63901224]=-1.35737,[63901229]=-1.04771,[63904704]=86.8033,[63904800]=2.26457,[63905786]=3.383,[63928800]=9.06061,[63932162]=-56.2213,[63932448]=18.4422,[63933024]=59.9756,[63933048]=63.2231,[63933125]=10.2279,[63933216]=12.1458,[63933312]=33.5033,[63933408]=-3.70766,[63933504]=-0.962822,[63933600]=0.587261,[63955968]=9.23213,[63956496]=18.0536,[63959712]=1.6975,[63959808]=-5.97925,[63960672]=26.1411,[63961200]=1.21822,[64034784]=25.9281,[64034954]=15.9519,[64034976]=3.63991,[64034981]=-5.0263,[64038240]=171.946,[64038720]=16.5112,[64038913]=-1.10575,[64038963]=-28.7298,[64039008]=13.9568,[64039104]=-24.48,[64039200]=-84.3375,[64039201]=-4.29588,[64039275]=-58.618,[64039276]=-13.9952,[64039297]=-15.9594,[64039298]=3.90766,[64039299]=-17.8589,[64039300]=-20.8066,[64039370]=4.65545,[64039395]=1.93129,[64039397]=39.3344,[64039467]=14.4447,[64039563]=-6.99611,[64039584]=18.7094,[64039586]=-14.408,[64042368]=73.5167,[64042464]=80.9211,[64042466]=-30.1412,[64042560]=-0.234983,[64042656]=86.9037,[64042753]=31.2909,[64042827]=130.214,[64042851]=40.6362,[64042852]=54.4417,[64042853]=12.8374,[64042872]=78.9812,[64042923]=32.787,[64042944]=25.8063,[64042945]=-71.8252,[64042946]=-37.4146,[64042949]=34.2913,[64042968]=24.2369,[64043019]=48.3156,[64043043]=57.5081,[64043044]=42.466,[64043091]=91.8915,[64043114]=-104.437,[64043116]=78.0203,[64043521]=-7.52598,[64043571]=20.8844,[64043616]=28.6983,[64043691]=8.81364,[64043712]=-4.58518,[64043715]=-4.12954,[64043760]=3.1574,[64043883]=9.7543,[64043906]=-61.6628,[64043908]=-5.43521,[64043909]=7.44563,[64044001]=71.9759,[64044003]=-1.69759,[64044048]=0.0358665,[64044075]=1.46197,[64044100]=42.6824,[64044147]=-2.34771,[64044170]=2.56819,[64044171]=3.96304,[64044192]=10.063,[64044193]=-5.85819,[64044196]=-31.1905,[64044217]=-3.28494,[64044245]=1.20367,[64044673]=52.7089,[64045152]=19.6151,[64062336]=9.5123,[64062528]=-0.3368,[64066299]=-18.5464,[64066560]=5.6872,[64066608]=2.68762,[64066729]=-0.917893,[64066824]=29.0994,[64066896]=-77.7759,[64067040]=-25.0567,[64067113]=44.9594,[64067308]=-7.16071,[64070208]=92.2026,[64070256]=-4.72027,[64070500]=4.01021,[64070520]=94.2151,[64070544]=3.26186,[64070592]=-6.01242,[64070664]=252.755,[64071576]=0.700697,[64071720]=3.44259,[64071724]=-1.15246,[64071844]=-13.0703,[64071888]=221.332,[64071912]=18.7075,[64089986]=-1.05192,[64090109]=23.1268,[64090131]=-6.36332,[64094592]=-3.93701,[64094594]=1.19748,[64094690]=-13.4134,[64094763]=140.816,[64094788]=41.482,[64094880]=84.9192,[64094883]=63.1185,[64094931]=-20.9872,[64094955]=2.21651,[64098048]=67.1475,[64098049]=4.35855,[64098072]=43.2329,[64098122]=21.5632,[64098144]=-49.6955,[64098145]=93.8051,[64098168]=-3.41155,[64098173]=-69.8458,[64098240]=113.918,[64098337]=5.17594,[64098341]=69.7778,[64098387]=142.983,[64098411]=61.1164,[64099200]=55.6277,[64099203]=-3.8361,[64099228]=-0.557424,[64099275]=35.2894,[64099296]=50.7593,[64099392]=59.5455,[64099466]=-38.6911,[64099467]=-3.46958,[64099488]=9.54691,[64099490]=-106.647,[64099492]=-38.8415,[64117632]=3.01601,[64117824]=-0.409894,[64117921]=-0.0338907,[64121112]=213.257,[64122240]=-9.78608,[64122288]=-33.7801,[64122341]=10.595,[64122408]=130.211,[64122433]=0.468115,[64122504]=64.3337,[64125504]=-19.3946,[64125648]=110.318,[64125696]=4.41769,[64125744]=82.5394,[64125768]=54.7521,[64125792]=57.1198,[64125816]=81.2176,[64125821]=-10.4683,[64125864]=86.2753,[64125865]=80.003,[64125867]=65.2919,[64125868]=6.88545,[64125989]=61.3844,[64126008]=78.8154,[64126037]=25.6478,[64126848]=-11.6974,[64126852]=34.0419,[64126872]=23.5726,[64126945]=7.37643,[64126992]=2.60138,[64127042]=1.63265,[64127088]=0.549224,[64127136]=70.9222,[64144755]=12.9283,[64144997]=-6.18499,[64145067]=-51.5629,[64145284]=-0.0819795,[64145450]=-27.3425,[64145474]=-4.14578,[64149506]=-37.3835,[64149601]=3.91089,[64149697]=-10.6999,[64149771]=13.3692,[64149985]=9.10953,[64150008]=17.5801,[64150036]=22.5444,[64150059]=22.1982,[64150083]=-4.24189,[64150155]=2.63566,[64150176]=38.9259,[64150177]=12.6155,[64150227]=12.2811,[64152960]=64.9474,[64152964]=68.334,[64153056]=46.7452,[64153107]=237.198,[64153130]=47.8068,[64153152]=178.918,[64153227]=135.252,[64153248]=12.6328,[64153249]=49.0813,[64153252]=13.1592,[64153296]=76.6377,[64153323]=9.21896,[64153347]=75.9637,[64153395]=85.6346,[64153419]=0.0675634,[64153420]=109.344,[64153440]=50.7214,[64153464]=31.0893,[64153465]=66.8117,[64153466]=-1.33715,[64153467]=40.0806,[64153468]=2.63538,[64153469]=11.8403,[64153491]=28.698,[64153516]=31.8271,[64153537]=144.919,[64153587]=86.1988,[64153611]=146.428,[64153632]=79.1783,[64153634]=28.034,[64153637]=66.7646,[64153656]=46.6649,[64153659]=-1.29379,[64153683]=22.0848,[64153706]=4.16412,[64153707]=70.09,[64154112]=-8.21522,[64154115]=18.7331,[64154232]=3.17414,[64154282]=34.2555,[64154304]=58.7712,[64154309]=-12.437,[64154400]=-3.83513,[64154496]=72.9501,[64154520]=-8.42914,[64154521]=21.4198,[64154525]=6.49611,[64154549]=26.9175,[64154571]=66.3871,[64154593]=56.5786,[64154640]=35.9935,[64154666]=6.52852,[64154689]=41.2041,[64154691]=-8.31795,[64154692]=-6.97491,[64154762]=25.9663,[64154763]=91.0342,[64154784]=-10.4514,[64154785]=-21.2705,[64154808]=-16.3219,[64154835]=75.3371,[64154858]=9.02375,[64172737]=-30.501,[64173144]=-8.44187,[64177416]=10.8781,[64177680]=27.0866,[64177728]=8.97284,[64177731]=-7.6147,[64177896]=-1.47299,[64177897]=11.8975,[64180608]=76.9427,[64180968]=-5.13036,[64180992]=101.669,[64180996]=3.32326,[64180997]=23.7936,[64181018]=6.14246,[64181021]=28.5726,[64181064]=89.229,[64181089]=59.0789,[64181093]=-9.02942,[64181112]=48.8134,[64181136]=88.8065,[64181184]=72.6097,[64181232]=3.5708,[64181256]=112.611,[64181280]=11.1585,[64181285]=16.5788,[64181304]=60.7506,[64181352]=-21.3264,[64181353]=207.043,[64182145]=23.574,[64182148]=-5.03858,[64182168]=58.4897,[64182172]=3.6629,[64182216]=30.594,[64182244]=38.3361,[64182312]=6.31913,[64182339]=3.29632,[64182341]=66.1687,[64182360]=3.00025,[64182412]=6.52252,[64182432]=17.347,[64182505]=86.7713,[64182506]=9.59157,[64200747]=-68.6156,[64205184]=5.3929,[64205185]=-1.72138,[64205188]=-3.39455,[64205235]=4.03332,[64208452]=191.092,[64208736]=86.2809,[64208811]=86.2812,[64208832]=13.5976,[64208835]=0.94587,[64208856]=135.226,[64208883]=17.7663,[64208907]=100.191,[64209003]=-13.7273,[64210081]=10.5342,[64233000]=-0.815364,[64236384]=58.1657,[64236480]=52.6058,[64236576]=60.109,[64237537]=34.9827,[64237608]=2.55582,[64260288]=3.48588,[64260480]=-4.48517,[64260672]=8.04258,[64260770]=-9.82129,[64263745]=170.071,[64263941]=73.9323,[64264128]=37.4418,[64264225]=-12.2641,[64264875]=-16.094,[64265091]=16.9923,[64265184]=-12.7013,[64265376]=-13.8791,[64265377]=-12.3612,[64283472]=-0.0546788,[64291104]=-4.69534,[64291392]=90.0346,[64291416]=127.101,[64291944]=3.47691,[64292544]=23.585,[64292832]=1.47296,[64292928]=3.62584,[64293096]=-2.68307,[64365604]=49.7524,[64366176]=15.3979,[64366370]=-51.6396,[64366752]=-0.281957,[64366803]=-0.240807,[64370090]=-1.54346,[64370136]=-1.22164,[64370739]=7.02588,[64370784]=41.4759,[64370788]=-12.2936,[64370789]=-7.29986,[64370834]=-8.24048,[64370880]=-8.83991,[64370976]=0.921617,[64371072]=43.3439,[64371074]=-10.4944,[64371096]=5.39747,[64371147]=0.871881,[64371169]=42.6672,[64371172]=-6.66198,[64371219]=2.51538,[64371243]=2.81483,[64371264]=-11.5846,[64371266]=-0.770504,[64371360]=-15.3955,[64371361]=21.7921,[64371365]=-63.5963,[64371409]=-29.4599,[64373760]=166.041,[64374048]=181.676,[64374148]=12.2467,[64374240]=8.59204,[64374336]=15.8062,[64374337]=25.507,[64374432]=23.5448,[64374507]=15.0105,[64374624]=69.0215,[64374648]=9.24814,[64374675]=-2.86556,[64374699]=-4.45045,[64374720]=52.3426,[64374817]=-15.4374,[64374819]=30.9591,[64374840]=28.3925,[64375202]=-104.006,[64375297]=-4.5639,[64375392]=-20.3053,[64375416]=-27.8027,[64375488]=45.2704,[64375489]=14.0355,[64375493]=-1.64442,[64375512]=-2.63254,[64375584]=-23.8628,[64375585]=6.4344,[64375635]=-47.0952,[64375636]=3.53938,[64375705]=-3.68501,[64375776]=2.83921,[64375777]=-7.27357,[64375781]=10.7046,[64375801]=-6.43511,[64375851]=-6.43877,[64375873]=13.6471,[64375972]=1.38386,[64375973]=9.61177,[64376019]=-5.74403,[64376043]=-1.91223,[64393824]=3.92987,[64394016]=-38.8255,[64394257]=-2.7716,[64398337]=0.0830725,[64398432]=50.7306,[64398528]=-44.7083,[64398720]=12.4327,[64398725]=24.4044,[64398744]=5.26585,[64398820]=6.24604,[64398913]=41.7028,[64399080]=2.89084,[64401792]=145.153,[64401795]=-11.3351,[64401865]=-22.4617,[64401867]=38.6516,[64401936]=5.60209,[64401984]=-75.5784,[64401985]=-26.3914,[64401986]=-10.5745,[64402080]=-29.747,[64402085]=26.5314,[64402224]=43.2498,[64402464]=19.4268,[64402945]=-57.7346,[64402971]=-12.6754,[64402993]=-16.7874,[64403232]=-21.6674,[64403616]=2.1957,[64403640]=9.85684,[64403664]=1.17122,[64403688]=-1.49177,[64421760]=96.663,[64421856]=-235.194,[64421860]=-316.753,[64421931]=-3.53319,[64421955]=-22.0575,[64422048]=9.10016,[64422051]=1.1715,[64425316]=-3.86139,[64426371]=-11.0165,[64426373]=35.2863,[64426443]=11.342,[64426467]=59.1242,[64426539]=-0.09425,[64426540]=-12.5029,[64426560]=95.5307,[64426561]=66.5889,[64426584]=33.3598,[64426635]=-13.3206,[64426657]=51.5632,[64426658]=1.0587,[64426659]=25.5694,[64426661]=-12.7628,[64426680]=18.7779,[64426683]=8.19815,[64429824]=28.3045,[64429872]=37.0283,[64429898]=31.9865,[64429920]=-20.8981,[64429922]=-36.392,[64429923]=76.6879,[64429944]=-1.65009,[64430016]=-67.5697,[64430017]=68.4654,[64430020]=-13.08,[64430067]=-25.6157,[64430112]=34.9498,[64430113]=56.1697,[64430114]=-56.0957,[64430116]=-24.6382,[64430117]=1.21383,[64430136]=11.1174,[64430164]=19.6594,[64430187]=-10.4325,[64430188]=-1.58511,[64430976]=-7.52599,[64430977]=14.0061,[64430978]=-37.3133,[64431000]=169.046,[64431001]=46.6302,[64431024]=-42.5806,[64431027]=49.3865,[64431072]=51.8242,[64431074]=-100.997,[64431096]=11.7897,[64431123]=28.4805,[64431147]=-4.86037,[64431168]=116.948,[64431169]=97.3726,[64431172]=-0.726366,[64431192]=5.83031,[64431242]=24.5495,[64431244]=163.463,[64431264]=42.5967,[64431265]=64.6151,[64432416]=-5.20609,[64448544]=30.2522,[64448616]=38.8141,[64449504]=6.19502,[64449699]=-29.2109,[64452960]=-4.88395,[64454017]=14.8186,[64454021]=30.7045,[64454040]=-27.4822,[64454064]=81.0999,[64454089]=113.225,[64454112]=147.68,[64454114]=1.23948,[64454117]=-13.213,[64454160]=-3.15905,[64454184]=9.1076,[64454208]=100.316,[64454209]=101.349,[64454232]=-9.69005,[64454256]=-23.1431,[64454280]=-50.0768,[64454285]=5.20614,[64454304]=72.9885,[64454328]=-6.03495,[64454352]=-3.81988,[64454376]=29.3396,[64457472]=-14.3332,[64457520]=8.05494,[64457568]=-97.0274,[64457569]=-1.38956,[64457570]=-24.7027,[64457571]=-0.396106,[64457664]=37.12,[64457665]=-2.6397,[64457668]=22.9521,[64457712]=23.5725,[64457760]=36.7855,[64457761]=19.2849,[64457833]=-34.6183,[64458576]=-11.6252,[64458626]=-62.8925,[64458627]=1.64511,[64458648]=-29.7223,[64458724]=-3.22208,[64458725]=34.6884,[64458792]=58.1253,[64458816]=119.382,[64458818]=-1.50244,[64458819]=-12.649,[64458820]=180.483,[64458821]=19.2843,[64458912]=6.2824,[64458913]=94.4811,[64458960]=-16.889,[64458984]=30.3134,[64458985]=-105.561,[64475136]=23.5532,[64475140]=18.3138,[64476672]=28.7812,[64476772]=-104.95,[64477132]=8.38499,[64477153]=6.69708,[64480224]=-6.66671,[64481280]=-10.5092,[64481427]=17.5039,[64481501]=8.41076,[64481547]=24.783,[64481568]=-4.69668,[64481664]=87.489,[64481761]=6.79018,[64481856]=-1.50747,[64481860]=8.77982,[64481955]=18.5514,[64484352]=-0.110201,[64484641]=11.8932,[64484645]=11.7042,[64484738]=-26.1724,[64484739]=142.21,[64484832]=27.1421,[64484883]=22.7835,[64484929]=46.9746,[64484930]=-10.359,[64485024]=26.875,[64485027]=9.22218,[64485072]=158.255,[64485120]=6.38635,[64485121]=-70.6846,[64485216]=-7.16876,[64485336]=2.99388,[64485408]=-6.37252,[64485792]=-62.4186,[64485867]=25.4858,[64485888]=-5.92658,[64485891]=0.865897,[64485984]=114.689,[64486080]=9.56967,[64486081]=69.7692,[64486084]=7.40335,[64486131]=7.7868,[64486176]=-1.05169,[64486177]=-71.3426,[64486178]=2.95213,[64486273]=-66.4365,[64486275]=29.8286,[64486277]=2.64558,[64486369]=-6.52581,[64486370]=-9.50656,[64486392]=-12.5346,[64486395]=0.141158,[64486465]=18.426,[64486468]=9.40302,[64486561]=-7.25272,[64486563]=4.35806,[64504704]=-9.19931,[64504728]=-556.357,[64504805]=1.17385,[64504848]=8.14482,[64504992]=6.45117,[64505040]=4.90044,[64509120]=91.8923,[64509317]=9.08838,[64509339]=12.1693,[64509387]=59.8136,[64509408]=-2.39954,[64509460]=64.9007,[64509504]=-28.2815,[64509505]=-72.7276,[64509552]=-5.67087,[64509576]=-10.3764,[64509600]=-4.14975,[64509672]=-2.89537,[64512484]=-10.5922,[64512745]=3.723,[64512768]=98.8603,[64512864]=-0.612655,[64512888]=-0.488935,[64512936]=26.4869,[64512961]=-56.9714,[64513440]=45.0277,[64513512]=-45.9285,[64513536]=0.223187,[64513656]=-57.88,[64513776]=7.48034,[64513824]=-8.75184,[64513920]=4.25303,[64513969]=3.22056,[64514016]=-56.5271,[64514017]=-2.27386,[64514040]=43.7628,[64514041]=-3.42583,[64514044]=-20.6745,[64514088]=10.2377,[64514112]=51.3536,[64514139]=2.18317,[64514184]=-10.1121,[64514208]=14.9565,[64514212]=3.60866,[64514213]=-9.03265,[64514258]=-11.4586,[64537152]=2.24552,[64537322]=-6.30778,[64540416]=-5.75382,[64540704]=-9.03015,[64541664]=76.663,[64541669]=3.5084,[64541715]=-34.4766,[64541761]=1.19132,[64568064]=-9.95477,[64568160]=132.257,[64568352]=-10.673,[64569312]=60.8183,[64569360]=-92.4789,[64569408]=1.91277,[64569504]=4.7604,[64569576]=2.93839,[64591968]=-16.3455,[64592064]=-59.5486,[64592449]=1.87175,[64592499]=-44.9329,[64592547]=-16.9296,[64595616]=19.2433,[64595620]=6.27974,[64596288]=17.6005,[64596576]=-10.1504,[64596651]=42.9727,[64596672]=12.149,[64596699]=13.4218,[64596768]=50.7219,[64596960]=-10.2106,[64596984]=10.2122,[64597056]=-1.24424,[64597152]=-7.6165,[64613376]=14.3826,[64614914]=9.49256,[64615349]=-417.524,[64619693]=1.52361,[64619712]=-22.5243,[64619904]=6.9165,[64620192]=-25.5347,[64623264]=-3.66252,[64623384]=-4.09337,[64624224]=33.2683,[64624296]=-13.4892,[64624321]=-30.3983,[64624368]=-55.3348,[64624512]=-12.1935,[64624560]=48.7502,[64624584]=32.6309,[64624608]=-13.4968,[64624704]=-12.9857,[64624800]=14.0491,[64698336]=-87.1845,[64698483]=-22.9649,[64698552]=-27.1134,[64702464]=-72.1505,[64702560]=-12.5934,[64702561]=-4.19301,[64702657]=7.35948,[64702752]=26.1906,[64702803]=-1.43473,[64702850]=22.7791,[64702851]=-43.7435,[64702872]=-31.3213,[64702875]=2.02447,[64703043]=62.7428,[64703045]=-0.199806,[64703091]=-0.185853,[64703115]=-2.15854,[64703136]=22.7191,[64705824]=14.2244,[64705920]=35.6618,[64705923]=58.9988,[64705944]=176.813,[64706018]=0.583282,[64706019]=70.924,[64706208]=40.8365,[64706209]=53.407,[64706232]=3.54206,[64706304]=44.8681,[64706328]=59.6678,[64706379]=120.089,[64706400]=21.0264,[64706475]=-2.95526,[64706496]=44.9827,[64706497]=1.21129,[64706498]=-34.2102,[64706499]=57.8914,[64706500]=-65.8105,[64706547]=17.8813,[64706571]=107.386,[64706592]=49.6478,[64706597]=-4.4451,[64706643]=1.68599,[64706931]=-35.005,[64706976]=-29.4688,[64706977]=1.66157,[64707072]=-46.71,[64707073]=37.5513,[64707096]=124.868,[64707168]=0.462101,[64707172]=0.357422,[64707243]=0.323372,[64707264]=11.3168,[64707268]=-6.33483,[64707288]=37.2179,[64707360]=2.38412,[64707361]=12.6989,[64707384]=-0.666634,[64707553]=4.8169,[64707554]=-87.3793,[64707555]=-12.3536,[64707576]=-13.1454,[64707648]=4.78293,[64707651]=-10.3505,[64707745]=-40.1236,[64707746]=-24.9439,[64707795]=-0.703935,[64707819]=1.53934,[64725984]=-11.9651,[64726080]=-10.684,[64726104]=126.422,[64729536]=110.548,[64729829]=-0.620502,[64729848]=-0.545046,[64730112]=-38.1556,[64730209]=-0.71796,[64730400]=-103.309,[64730424]=-81.0271,[64730496]=55.9106,[64730592]=-7.4339,[64730594]=0.65364,[64730712]=-63.0982,[64730740]=-13.056,[64730808]=28.1257,[64730832]=-27.827,[64730833]=3.95609,[64733571]=3.64352,[64733664]=88.8956,[64733666]=13.9637,[64733667]=6.80588,[64733688]=74.7178,[64733689]=5.8553,[64733690]=-13.7927,[64733693]=24.1343,[64733761]=-6.25205,[64733952]=66.4084,[64734048]=41.7775,[64734049]=10.0051,[64734052]=-1.29047,[64734053]=13.0671,[64734072]=14.6421,[64734240]=-0.712409,[64734241]=-55.6421,[64734264]=6.84788,[64734336]=-37.176,[64734720]=13.0795,[64734744]=17.9864,[64734768]=13.7167,[64734912]=-11.5912,[64735013]=-7.13797,[64735032]=-0.899201,[64735152]=0.506113,[64735157]=-3.52277,[64735200]=11.1641,[64735201]=-9.301,[64735297]=8.8736,[64735440]=-1.50629,[64753536]=19.443,[64753728]=11.2866,[64753729]=-76.1718,[64753825]=12.325,[64753828]=-11.4575,[64757088]=184.39,[64758048]=10.0056,[64758144]=28.315,[64758145]=39.3578,[64758240]=-4.02611,[64758243]=-14.9446,[64758244]=-10.7604,[64758288]=-18.7384,[64758315]=-7.10187,[64758336]=9.39596,[64758341]=6.15837,[64758360]=-14.5762,[64758410]=-14.2847,[64758432]=-56.0549,[64758433]=18.9139,[64758435]=-15.4016,[64758436]=-0.103286,[64758456]=-130.137,[64758507]=3.09569,[64761600]=58.797,[64761604]=1.9794,[64761605]=13.4504,[64761624]=131.89,[64761651]=57.4796,[64761675]=0.371123,[64761696]=70.8689,[64761697]=-6.80956,[64761698]=-91.1715,[64761700]=0.940265,[64761792]=42.6518,[64761793]=39.6945,[64761794]=-64.263,[64761795]=48.6284,[64761796]=9.87464,[64761797]=-10.0759,[64761843]=-22.5134,[64761867]=94.8755,[64761888]=66.568,[64761889]=21.6851,[64761890]=-34.5393,[64761892]=2.82647,[64761962]=-1.04319,[64761963]=9.86747,[64762368]=-4.48946,[64762753]=30.3665,[64762754]=-42.0833,[64762755]=10.4532,[64762756]=-22.9776,[64762803]=-11.4026,[64762826]=-26.2855,[64762849]=11.1672,[64762850]=-17.008,[64762851]=-4.74499,[64762853]=7.53278,[64762872]=-43.0296,[64762923]=0.158678,[64762945]=45.0799,[64762946]=1.86412,[64762949]=20.8595,[64763019]=5.4291,[64763040]=40.8582,[64763041]=1.05428,[64763044]=6.00957,[64763045]=-13.6156,[64763067]=-22.6167,[64764000]=21.0556,[64781184]=-0.818523,[64781187]=-0.0907606,[64781188]=-35.598,[64781285]=15.6082,[64781424]=20.6495,[64781448]=-8.09588,[64781474]=13.9025,[64781475]=-20.4231,[64784640]=198.448,[64784736]=128.407,[64784832]=103.383,[64785796]=-3.69678,[64785797]=30.0973,[64785819]=-0.252516,[64785867]=3.379,[64785888]=90.3307,[64785892]=-2.45316,[64785893]=-5.65397,[64785985]=17.4259,[64785989]=-14.4895,[64786032]=-156.666,[64786080]=-44.2365,[64786082]=-43.697,[64786085]=17.4501,[64786128]=-99.1326,[64786152]=-36.7112,[64786153]=-2.86857,[64789248]=78.8416,[64789250]=-10.949,[64789251]=-7.43365,[64789253]=36.9064,[64789272]=47.8821,[64789344]=59.2448,[64789345]=24.3721,[64789348]=-38.4039,[64789417]=20.7769,[64789440]=71.3589,[64789441]=25.1928,[64789537]=61.9406,[64789541]=-5.55734,[64789560]=-27.4268,[64789562]=-49.51,[64790400]=-3.41085,[64790401]=-10.7265,[64790405]=-4.55371,[64790472]=5.14993,[64790497]=27.6135,[64790498]=-9.03443,[64790500]=-13.9467,[64790520]=-46.7409,[64790544]=2.94941,[64790592]=43.6568,[64790596]=-0.103443,[64790688]=-17.5687,[64790690]=0.120405,[64791552]=32.0377,[64791556]=41.1118,[64791696]=14.0509,[64808065]=16.9543,[64808449]=-0.0702764,[64808691]=12.1064,[64808740]=-11.7403,[64808832]=-10.3678,[64808906]=-13.4313,[64809028]=16.3885,[64812384]=157.19,[64813056]=-75.862,[64813080]=0.699734,[64813157]=28.6039,[64813249]=-48.3713,[64813250]=-12.4643,[64813323]=-0.45539,[64813445]=4.03742,[64813632]=52.8714,[64813634]=-20.6036,[64813730]=-1.94398,[64813733]=-19.8223,[64816128]=-2.03132,[64816512]=59.077,[64816515]=-0.614005,[64816517]=29.9519,[64816608]=19.5324,[64816657]=154.95,[64816705]=162.671,[64816706]=-3.65246,[64816800]=15.2273,[64816801]=45.7611,[64816802]=-19.3714,[64816896]=-9.41677,[64816897]=12.2825,[64816947]=-1.28022,[64816992]=49.0289,[64816993]=31.1164,[64817088]=42.279,[64817089]=34.7882,[64817136]=-25.8666,[64817139]=-18.1125,[64817186]=14.3864,[64817235]=25.7478,[64817380]=-27.9732,[64817667]=-17.2061,[64817669]=35.954,[64817739]=-0.846361,[64817760]=67.0472,[64817859]=-14.6232,[64817860]=43.3175,[64817955]=-8.72631,[64818048]=0.994556,[64818049]=-5.56428,[64818123]=120.107,[64818144]=-5.27816,[64818195]=80.8069,[64818219]=94.5851,[64818240]=13.3468,[64818315]=18.7143,[64818336]=4.08262,[64818338]=-1.107,[64818339]=-8.92939,[64819296]=25.2292,[64836480]=8.1083,[64836504]=-86.9965,[64836648]=20.0962,[64836673]=-85.6264,[64836701]=18.1223,[64840512]=6.15061,[64840704]=-19.1974,[64840705]=18.4869,[64840728]=-25.4798,[64840896]=-40.0575,[64840944]=-7.56998,[64840945]=-14.9288,[64840968]=-0.365936,[64840997]=3.61296,[64841040]=7.73067,[64841069]=4.7213,[64841424]=-27.6245,[64841452]=2.74509,[64844088]=-6.21883,[64844257]=131.951,[64844448]=94.0822,[64844545]=47.2572,[64844568]=67.9313,[64844617]=66.8412,[64844640]=-30.0845,[64844641]=-1.04895,[64844644]=17.5647,[64844645]=-9.51378,[64844664]=-12.1614,[64844714]=13.9345,[64844784]=83.0455,[64844832]=31.5328,[64844880]=2.62817,[64845312]=2.16301,[64845336]=22.2773,[64845768]=-1.92556,[64845769]=2.47012,[64845792]=-1.49698,[64845794]=-18.4818,[64845796]=-29.8181,[64845864]=4.00595,[64845888]=-4.84974,[64845912]=-12.9803,[64845936]=2.1902,[64845964]=13.1004,[64845984]=0.662606,[64868928]=20.8151,[64869024]=4.5267,[64869028]=-7.39833,[64871955]=253.609,[64872480]=-8.76907,[64873344]=-23.2108,[64873440]=44.6448,[64873632]=10.2771,[64873635]=-0.87178,[64891992]=-71.772,[64896576]=17.2534,[64896744]=-2.45754,[64896745]=-1.87318,[64900128]=50.8627,[64901089]=56.4543,[64901136]=-32.3653,[64901280]=7.58579,[64901304]=2.25738,[64901352]=-75.2268,[64901353]=-39.3023,[64902245]=40.6524,[64919232]=14.8588,[64919308]=18.8887,[64919331]=-15.6082,[64924083]=-55.7961,[64927108]=0.188634,[64927539]=-8.9579,[64928256]=92.9173,[64928544]=131.068,[64928736]=-26.5321,[64928741]=-1.32623,[64928832]=-6.9444,[64928907]=-53.594,[64928933]=-14.6345,[64946882]=-20.7632,[64951680]=-0.855977,[64951752]=-0.671504,[64955136]=5.41363,[64955160]=1.7265,[64955185]=-77.0744,[64955208]=-156.668,[64955212]=-4.30044,[64955236]=-9.65729,[64955280]=-34.9924,[64955304]=6.17474,[64955618]=-21.3437,[64956096]=-71.1454,[64956240]=-33.7833,[64956360]=-15.1581,[64956384]=-47.3992,[64956504]=3.60396,[64956600]=-2.25374,[65029729]=-12.6658,[65029803]=-16.262,[65029829]=2.71146,[65034240]=-1.60545,[65034629]=5.71718,[65034675]=25.4229,[65034699]=-0.843276,[65034721]=-6.60601,[65034723]=25.3516,[65034771]=-47.6897,[65034796]=13.2353,[65034816]=-29.9519,[65034913]=-40.9804,[65034914]=-3.27258,[65034916]=3.9326,[65037792]=-3.14066,[65037793]=-45.9118,[65037888]=25.0662,[65037984]=-30.6166,[65037986]=-8.41792,[65038059]=23.8088,[65038081]=37.8717,[65038154]=-0.697406,[65038224]=-26.8908,[65038251]=-34.7201,[65038320]=-34.0339,[65038323]=-37.3619,[65038347]=-28.2689,[65038368]=-6.96253,[65038752]=4.58922,[65038849]=-25.0917,[65038944]=-36.7715,[65039040]=14.9814,[65039065]=76.9976,[65039067]=5.92113,[65039069]=193.895,[65039091]=4.9477,[65039139]=70.6276,[65039140]=-0.729403,[65039141]=3.96274,[65039184]=-0.933143,[65039211]=67.8981,[65039232]=7.4126,[65039234]=-56.2065,[65039236]=0.342952,[65039283]=-2.70703,[65039307]=-13.3195,[65039424]=-56.5255,[65039520]=-3.76817,[65039523]=76.2937,[65039544]=4.58815,[65056992]=-21.6345,[65061984]=63.1068,[65062176]=-2.03378,[65065344]=-69.7759,[65065416]=-17.5531,[65065440]=-5.1221,[65065560]=-35.0678,[65065584]=-134.649,[65065896]=-45.2535,[65066497]=-11.1054,[65066616]=-10.291,[65066688]=170.715,[65066813]=11.932,[65066835]=0.675733,[65067073]=-14.0969,[65067216]=1.57066,[65085312]=-21.343,[65085412]=5.14305,[65085504]=3.05631,[65085506]=0.852037,[65089921]=10.4126,[65089995]=2.93213,[65090016]=45.9522,[65090112]=-23.5521,[65090115]=-8.71082,[65090209]=-45.3191,[65093377]=45.6223,[65093427]=32.9717,[65093451]=-3.87119,[65093472]=0.1623,[65093523]=-60.8279,[65093547]=-5.89245,[65093568]=14.2614,[65093569]=-49.8627,[65093667]=-11.1883,[65093739]=-75.9726,[65094528]=-48.6067,[65094529]=-2.86361,[65094531]=-11.3176,[65094532]=-24.7483,[65094533]=0.421987,[65094603]=-32.1676,[65094625]=-48.7249,[65094626]=-27.4484,[65094627]=-27.6459,[65094628]=-9.1782,[65094698]=-31.1224,[65094699]=-60.2285,[65094720]=-4.43309,[65094721]=14.322,[65094725]=0.0547563,[65094816]=-46.802,[65094819]=-27.5262,[65094820]=4.41617,[65094891]=54.3039,[65113152]=-78.8595,[65117568]=-44.8955,[65117572]=-3.61197,[65117665]=5.03961,[65117666]=-43.9202,[65117667]=1.41289,[65117760]=31.9052,[65117765]=-90.0813,[65117856]=-21.2319,[65117860]=-16.6364,[65121024]=-23.2596,[65121025]=-13.1268,[65121121]=-27.6494,[65121122]=-60.2701,[65121218]=-9.24048,[65121288]=-22.1367,[65121312]=9.61243,[65121315]=-19.9906,[65121989]=192.676,[65122176]=-43.5899,[65122177]=-103.243,[65122180]=-41.8468,[65122181]=2.79458,[65122200]=3.76304,[65122248]=-47.3724,[65122272]=-2.11591,[65122273]=-102.198,[65122296]=-135.858,[65122320]=-89.6718,[65122345]=-13.6766,[65122368]=6.04323,[65122373]=-42.0842,[65122464]=22.1978,[65122539]=-0.926645,[65140417]=-0.934884,[65140492]=-1.19164,[65140805]=4.70482,[65144499]=-14.4266,[65144832]=32.6234,[65144835]=-4.83664,[65144836]=-10.8538,[65145120]=14.322,[65145216]=16.7896,[65145217]=-12.5118,[65145243]=-19.1883,[65145483]=-7.26823,[65147979]=-0.120355,[65148288]=-10.4696,[65148651]=168.806,[65148672]=-15.297,[65148963]=-2.07361,[65149440]=0.487106,[65149632]=11.2593,[65149728]=51.3443,[65149824]=27.8123,[65149920]=-74.6957,[65149921]=0.109986,[65149944]=-84.917,[65150112]=4.39502,[65168280]=-12.1547,[65168352]=0.867828,[65168403]=0.633933,[65172864]=-11.715,[65173058]=-98.4283,[65173152]=0.732902,[65175984]=-111.728,[65176033]=-18.4772,[65176080]=-24.3428,[65177091]=0.330575,[65177184]=-74.4967,[65177569]=-66.7811,[65196005]=-176.55,[65200800]=-3.79372,[65200824]=-4.95024,[65204139]=21.1296,[65223600]=-16.0935,[65223697]=-28.7948,[65228499]=-5.49168,[65231712]=123.746,[65232865]=0.626594,[65232888]=0.549566,[65256101]=1.09237,[65259168]=-2.72466,[65278945]=-2.10883,[65283264]=-29.9807,[65283456]=15.7726,[65283480]=-15.7781,[65283508]=-1.49788,[65283744]=-22.1335,[65287968]=4.19851,[65288160]=0.182267,[65288352]=-44.2883,[65288353]=-6.30106,[65362081]=-36.03,[65366016]=-0.0684392,[65366112]=2.57926,[65366187]=-9.42619,[65366305]=-99.4188,[65366401]=10.7628,[65366474]=-0.229215,[65366496]=-9.80177,[65366497]=-7.11162,[65366592]=3.82589,[65366597]=-0.233625,[65366667]=-0.567948,[65366688]=-47.5792,[65366689]=-0.709937,[65366690]=-12.5668,[65366712]=-13.2406,[65366713]=-3.35007,[65366740]=-5.25256,[65369472]=22.4976,[65369568]=-2.87854,[65369569]=-0.168367,[65369570]=-57.0216,[65369572]=-25.8283,[65369592]=-0.396597,[65369760]=-14.8302,[65369761]=63.4494,[65369808]=-11.3132,[65369834]=-14.3584,[65369856]=47.5584,[65369860]=-12.6463,[65369956]=4.20383,[65370144]=36.7648,[65370720]=-7.53965,[65370771]=-9.9427,[65370816]=-19.3834,[65370912]=7.51431,[65370914]=-40.3457,[65371008]=2.70642,[65371012]=2.03747,[65371032]=1.37349,[65371082]=1.72477,[65371200]=-2.07583,[65371296]=5.67544,[65371299]=1.97983,[65371300]=-27.3164,[65371320]=3.62431,[65389536]=-20.8027,[65389776]=9.3897,[65393760]=-22.1285,[65394048]=-0.230628,[65394120]=-0.201456,[65394144]=-33.2889,[65394168]=-5.92397,[65394240]=-9.87557,[65394336]=-4.46534,[65394340]=-34.0391,[65394384]=-48.7683,[65397121]=43.1666,[65397336]=-29.6064,[65397337]=-31.8589,[65397408]=-0.523486,[65397624]=8.98162,[65397701]=8.42948,[65397744]=23.7763,[65397792]=72.2422,[65397840]=-68.7899,[65397841]=-0.84356,[65398080]=34.4898,[65398273]=4.64977,[65398274]=-14.6137,[65398633]=-9.40736,[65398752]=-3.48041,[65398781]=-4.53267,[65398944]=-37.0719,[65417184]=1.29849,[65417281]=12.3181,[65417284]=-17.3104,[65417380]=-3.63412,[65420736]=129.049,[65421696]=3.612,[65421697]=-15.8845,[65421699]=-0.858912,[65421770]=-23.1121,[65421792]=-10.4888,[65421795]=-13.6201,[65421890]=-0.418852,[65421984]=-10.6828,[65421985]=-5.26778,[65421988]=12.9656,[65422059]=-35.9351,[65425152]=30.6585,[65425155]=81.1123,[65425179]=-7.3917,[65425249]=17.1167,[65425250]=-8.1636,[65425251]=3.69494,[65425253]=13.3115,[65425322]=-3.5876,[65425345]=58.4598,[65425440]=62.2176,[65425444]=-1.89138,[65425464]=33.7499,[65425515]=27.0998,[65426304]=-9.68923,[65426305]=2.8683,[65426400]=-3.05004,[65426402]=-12.7684,[65426475]=-28.6403,[65426571]=-1.637,[65426592]=8.22696,[65426667]=2.74022,[65426668]=-11.952,[65427552]=16.356,[65444736]=-0.643402,[65444832]=-138.255,[65444836]=-27.6193,[65444880]=-15.6881,[65449344]=16.6672,[65449345]=16.6079,[65449347]=-32.0982,[65449349]=-6.11797,[65449440]=-29.4532,[65449464]=-44.2605,[65449538]=-28.8159,[65449539]=17.0245,[65449541]=-2.26707,[65449632]=-71.046,[65449635]=-6.6238,[65449636]=32.9704,[65449656]=-130.658,[65449657]=-16.8066,[65449704]=0.034554,[65452800]=-12.9629,[65452801]=2.3491,[65452803]=-12.9078,[65452804]=23.8312,[65452897]=-73.6598,[65452899]=7.48207,[65452900]=6.37758,[65452992]=-2.43176,[65452996]=-9.79379,[65453016]=-51.6921,[65453040]=25.796,[65453064]=-15.5862,[65453088]=51.6262,[65453089]=111.312,[65453112]=-22.2162,[65453136]=-91.3672,[65453952]=-59.8168,[65453954]=-6.55577,[65453955]=3.56031,[65453980]=-5.36214,[65454048]=-2.56812,[65454049]=-1.95615,[65454050]=-25.7277,[65454144]=41.3902,[65454216]=-1.30859,[65454220]=-47.4329,[65454240]=-49.7029,[65454241]=-12.8076,[65454242]=-16.3431,[65454243]=-15.8256,[65454244]=-32.8856,[65454315]=-1.15945,[65472480]=-36.7043,[65472674]=-11.2128,[65472677]=24.46,[65476608]=-98.2965,[65476704]=21.5759,[65476992]=-1.29319,[65477067]=6.77085,[65477186]=-0.163897,[65477280]=-1.06577,[65480065]=56.8149,[65480184]=2.38448,[65480235]=3.06338,[65480352]=-5.94598,[65480568]=-2.72108,[65480737]=-2.48179,[65481216]=-42.1086,[65481408]=-15.1544,[65481601]=-7.10752,[65481792]=-38.2007,[65481888]=-57.8565,[65481891]=-15.8234,[65499840]=-40.5449,[65500224]=-11.2121,[65503968]=0.122147,[65504640]=-8.23379,[65504736]=-0.272385,[65504835]=1.47464,[65504857]=-8.89694,[65504880]=14.2268,[65504928]=-65.8732,[65504929]=21.1848,[65507904]=-39.0847,[65507905]=-24.0052,[65508000]=-16.7487,[65508096]=-58.0658,[65508098]=-2.40532,[65508197]=-1.68092,[65508264]=123.718,[65508360]=-11.7239,[65508484]=1.02016,[65508672]=31.5294,[65509104]=-94.5375,[65509249]=-6.60604,[65509440]=-28.7421,[65532604]=-2.59308,[65555521]=-53.9312,[65555568]=-14.9042,[65563491]=133.388,[65563680]=42.8786,[65583264]=-64.3264,[65587872]=-4.16902,[65587873]=-4.35895,[65592123]=-20.983,[65615040]=25.31,[65615427]=24.8374,[65618328]=-5.62559,[65618400]=-12.832,[65618688]=-0.98982,[65618880]=-19.4876,[65620128]=-51.2637,[65620130]=3.51633,[65692512]=-3.38392,[65692514]=-11.2513,[65693280]=31.8737,[65693664]=46.9537,[65693666]=-0.496728,[65693668]=2.94046,[65693760]=6.69682,[65697099]=62.4388,[65697120]=4.07208,[65697195]=65.5211,[65697506]=20.8748,[65697888]=98.9181,[65697892]=5.3872,[65697939]=30.2113,[65697963]=5.13848,[65698155]=172.022,[65698272]=124.354,[65698347]=96.0985,[65698539]=138.491,[65699499]=14.0367,[65701344]=-22.7126,[65702496]=203.27,[65702880]=101.922,[65703148]=2.92747,[65705568]=-37.5686,[65705571]=-32.5248,[65705643]=-48.7797,[65705957]=10.9183,[65706000]=0.753977,[65706009]=0.688824,[65706048]=-2.17015,[65706336]=-114.445,[65706340]=-65.3638,[65706341]=-76.7395,[65706342]=-39.4601,[65706347]=-86.5554,[65706387]=1.13801,[65706390]=-7.32526,[65706393]=-0.898916,[65706411]=0.605244,[65706432]=-1.27294,[65706486]=-21.3956,[65706777]=-430.925,[65706807]=0.129991,[65707106]=-421.831,[65707108]=-98.2829,[65707109]=-141.539,[65707110]=-27.2989,[65707128]=-20.4912,[65707152]=26.4395,[65707154]=-71.6335,[65707155]=-21.118,[65707161]=-55.5225,[65707163]=-8.34425,[65707167]=-75.252,[65707179]=3.28649,[65707185]=-368.551,[65707200]=19.3192,[65707202]=0.061667,[65707203]=-15.9649,[65707206]=-837.332,[65707251]=14.6909,[65707440]=9.90686,[65707488]=-91.4256,[65707490]=-110.781,[65707491]=-128.789,[65707492]=-85.5362,[65707493]=-231.374,[65707494]=-93.9298,[65707497]=-7.18472,[65707521]=-12.6163,[65707536]=-41.6989,[65707538]=-47.1597,[65707539]=-116.385,[65707540]=-25.5777,[65707541]=-245.096,[65707542]=-156.808,[65707544]=-55.8607,[65707545]=-610.298,[65707546]=-31.6136,[65707547]=-300.477,[65707562]=-78.8322,[65707563]=-1.7632,[65707564]=-337.131,[65707568]=-19.5687,[65707569]=-56.8111,[65707584]=-51.0077,[65707586]=-218.434,[65707636]=0.241857,[65707641]=12.6338,[65707642]=-11.6564,[65707643]=0.408558,[65707647]=-146.459,[65707682]=-412.022,[65708640]=-19.5453,[65708691]=3.87511,[65708697]=1.94194,[65708715]=0.733076,[65710227]=-103.787,[65710464]=15.287,[65710560]=-79.6719,[65710561]=2.4745,[65710608]=-4.69566,[65710609]=3.17499,[65710611]=-68.8164,[65710617]=3.74828,[65710634]=-4.27334,[65710656]=0.601456,[65710752]=-6.68235,[65710753]=64.0318,[65710803]=53.2762,[65710944]=-49.5357,[65710945]=-17.2103,[65710946]=-14.3607,[65710948]=-54.4929,[65710949]=-18.6635,[65710950]=4.79534,[65710992]=-22.0983,[65710993]=12.4409,[65710995]=-83.2443,[65710998]=-37.1079,[65710999]=-86.3146,[65711001]=4.46318,[65711019]=44.9551,[65711040]=-0.51236,[65711097]=-1.86471,[65711115]=-0.000269139,[65711328]=-0.286648,[65711335]=87.2149,[65711385]=-20.7873,[65711616]=12.216,[65711670]=-95.3067,[65711712]=-33.067,[65711713]=-15.6162,[65711714]=-67.8813,[65711715]=-25.7674,[65711716]=-5.13928,[65711718]=-1.63407,[65711721]=-2.73976,[65711724]=-3.20293,[65711761]=-6.88458,[65711766]=-190.436,[65711767]=-13.1891,[65711768]=-125.618,[65711769]=-12.6895,[65711770]=-6.70624,[65711771]=-8.51626,[65711793]=0.248164,[65711904]=55.749,[65711955]=39.8986,[65712000]=-12.0281,[65712001]=0.934969,[65712005]=0.16083,[65712051]=-24.7015,[65712096]=-0.263028,[65712097]=-22.238,[65712098]=-11.5243,[65712099]=-14.2017,[65712100]=-4.22865,[65712101]=-142.404,[65712102]=-54.5515,[65712145]=-6.76757,[65712147]=14.1201,[65712149]=3.37217,[65712151]=-83.5492,[65712152]=-42.998,[65712153]=2.68692,[65712154]=-27.5696,[65712155]=12.157,[65712159]=0.331349,[65712170]=-272.087,[65712171]=-0.688873,[65712172]=3.33608,[65712176]=-16.1739,[65712177]=-15.1477,[65712192]=-4.08639,[65712196]=-0.756827,[65712249]=-1.77318,[65712292]=32.1708,[65712864]=-41.5043,[65712865]=-1.74457,[65712921]=0.113614,[65712939]=1.17426,[65713248]=14.6771,[65713272]=-26.5557,[65713299]=1.99328,[65713306]=-4.89942,[65713323]=2.21944,[65715072]=7.33732,[65715168]=-3.76591,[65715169]=-17.1007,[65715170]=-5.74934,[65715171]=-4.50676,[65715172]=-0.0403511,[65715174]=-55.1419,[65715216]=3.41817,[65715219]=-12.2272,[65715222]=-7.22983,[65715225]=-37.2164,[65715242]=1.54627,[65715243]=-7.09537,[65715360]=31.6643,[65715411]=6.23593,[65715507]=12.963,[65715519]=-0.00457021,[65715552]=-24.7531,[65715553]=-9.75474,[65715554]=-131.607,[65715555]=-46.2688,[65715556]=-20.4974,[65715557]=-34.1514,[65715603]=43.0879,[65715609]=2.124,[65715626]=-18.3643,[65715627]=-12.2448,[65715628]=-9.50998,[65715633]=2.95908,[65715648]=0.578221,[65715705]=-4.28295,[65715744]=-2.33992,[65715795]=5.0133,[65715801]=7.16278,[65715819]=17.3764,[65715820]=0.597873,[65715939]=6.44937,[65715988]=10.1608,[65715990]=-4.8738,[65715993]=-7.89314,[65716185]=1.89407,[65716320]=-28.4692,[65716321]=-14.6574,[65716322]=-36.6055,[65716323]=-17.8011,[65716324]=-47.1421,[65716325]=-40.2387,[65716328]=-9.43061,[65716332]=-3.42259,[65716344]=34.6633,[65716371]=22.4514,[65716372]=-9.53255,[65716374]=-20.4232,[65716375]=-62.1196,[65716376]=-75.5336,[65716377]=-18.7891,[65716379]=-60.2613,[65716395]=5.90752,[65716396]=6.67169,[65716416]=26.6361,[65716465]=0.485815,[65716515]=-2.15564,[65716560]=7.83117,[65716571]=-4.67939,[65716608]=0.663486,[65716704]=-11.4262,[65716705]=-4.53112,[65716706]=-15.9569,[65716707]=-36.14,[65716708]=-30.153,[65716709]=-36.6949,[65716711]=-0.507212,[65716728]=6.72897,[65716754]=3.91362,[65716755]=1.38896,[65716757]=8.78668,[65716758]=-133.109,[65716759]=-1.07104,[65716760]=-94.2011,[65716761]=-26.1415,[65716762]=-4.35152,[65716763]=-24.8773,[65716767]=-1.21509,[65716779]=8.41872,[65716780]=0.0307596,[65716785]=13.0264,[65716800]=20.1793,[65716803]=0.19582,[65716848]=30.1851,[65716857]=29.9419,[65716875]=57.9604,[65716881]=8.98983,[65716898]=1.17608,[65716899]=-0.924503,[65716944]=-1.3028,[65716947]=5.95499,[65716953]=1.10763,[65716971]=-1.64666,[65717472]=-52.2097,[65717474]=1.92869,[65717535]=-0.962106,[65717664]=-0.848168,[65717717]=0.475903,[65717856]=4.29887,[65717904]=-93.7668,[65717905]=1.1773,[65717907]=-39.256,[65733600]=-4.96727,[65733706]=-36.5113,[65733984]=1.91671,[65733998]=-15.9037,[65734374]=-153.678,[65734422]=-9.35103,[65734752]=-7.19661,[65734758]=-38.7108,[65734759]=-23.721,[65734760]=-1891.3,[65734763]=-30.5177,[65734764]=-2.01981,[65734782]=-15.9472,[65734784]=-142.389,[65735046]=7.39829,[65735136]=-30.4925,[65735137]=-73.8649,[65735138]=2.33666,[65735141]=-8.48196,[65735143]=-110.165,[65735144]=-76.7506,[65735145]=-3.66782,[65735147]=-14.7934,[65735170]=-22.7623,[65735186]=-4.4503,[65735190]=0.272357,[65735191]=-33.3878,[65735215]=-2.90269,[65735911]=0.0154368,[65736288]=-4.98626,[65738592]=-9.46913,[65738593]=-13.5884,[65738595]=-2.70364,[65738622]=-7.76903,[65738664]=-13.6487,[65738689]=-0.0119099,[65738982]=0.568301,[65739006]=5.75471,[65739105]=-6.26547,[65739360]=20.3107,[65739366]=-35.7926,[65739368]=-145.059,[65739371]=0.733653,[65739390]=2.4809,[65739438]=0.432287,[65739744]=-1.58007,[65739745]=-7.37306,[65739750]=32.4596,[65739755]=7.39148,[65739756]=-13.104,[65739774]=-34.2142,[65739775]=-58.9237,[65739776]=-12.9832,[65739822]=1.49576,[65740158]=0.282718,[65740542]=-10.2447,[65740902]=-34.1039,[65740903]=0.893693,[65742823]=0.271919,[65742870]=-18.6425,[65743014]=7.65727,[65743200]=-4.46867,[65743201]=0.0450089,[65743205]=-2.64074,[65743248]=-22.9354,[65743392]=7.62124,[65743975]=39.6239,[65744046]=0.308518,[65744352]=-3.49862,[65744353]=-6.17225,[65744354]=-18.3771,[65744359]=-36.1452,[65744360]=1.70898,[65744361]=-36.7267,[65744362]=-14.3178,[65744406]=-9.74522,[65744430]=-22.8788,[65744448]=0.48602,[65745324]=-0.348838,[65747811]=-11.3322,[65748960]=-34.3189,[65748962]=-50.5087,[65748963]=10.7486,[65749012]=4.40194,[65749056]=-39.1074,[65753570]=111.043,[65753573]=18.2079,[65757024]=71.2144,[65758443]=3.86886,[65760864]=-42.9997,[65761632]=-408.544,[65761635]=-11.2113,[65761640]=-498.006,[65761643]=2.50354,[65761680]=-45.4702,[65761686]=-239.745,[65761691]=-20.4685,[65761707]=-57.7909,[65762694]=-175.162,[65762739]=-195.835,[65762784]=-24.7205,[65762787]=-9.25663,[65762788]=-41.9464,[65762789]=-440.076,[65762790]=-254.313,[65762795]=-297.567,[65762796]=-4.62235,[65762808]=18.9128,[65762832]=26.3686,[65762836]=-5.81739,[65762837]=-124.58,[65762838]=-149.876,[65762840]=-159.283,[65762841]=-33.1532,[65762843]=-72.8149,[65762844]=-9.94678,[65762858]=-739.619,[65762859]=-39.0229,[65762860]=-10.1635,[65762880]=-70.0342,[65762886]=-81.659,[65762892]=-7.37075,[65762937]=-263.088,[65763032]=-1830.58,[65763039]=-5.06669,[65763936]=-14.2515,[65763944]=6.57024,[65766201]=21.325,[65766207]=2.8962,[65766240]=-11.9274,[65766241]=-2.27444,[65766242]=-47.4835,[65766243]=6.26531,[65766246]=-26.1112,[65766247]=-139.082,[65766248]=-117.272,[65766291]=25.6515,[65766297]=12.5101,[65766303]=2.50544,[65766387]=-5.66139,[65766483]=6.38904,[65767296]=-10.0058,[65767347]=-16.7028,[65767351]=-107.937,[65767359]=-3.13075,[65767392]=-11.4964,[65767394]=-16.5986,[65767398]=-24.8722,[65767399]=-4.42102,[65767400]=-102.376,[65767401]=-50.5016,[65767402]=-72.0937,[65767407]=-3.22509,[65767422]=-35.4126,[65767424]=-76.712,[65767440]=-74.727,[65767441]=-0.793854,[65767442]=-8.5507,[65767443]=0.415287,[65767446]=-60.5585,[65767449]=-8.65861,[65767450]=-30.1305,[65767452]=-11.2322,[65767453]=0.180771,[65767467]=21.262,[65767473]=-8.95424,[65767494]=9.28071,[65767539]=1.53757,[65767545]=9.86714,[65767585]=25.6448,[65767641]=24.8507,[65767665]=15.7777,[65768548]=8.30302,[65768550]=-8.66938,[65768574]=-19.7118,[65768595]=43.2493,[65770758]=0.459796,[65770782]=-1.77802,[65770848]=-5.55908,[65770849]=-3.69177,[65770851]=-33.4523,[65770853]=-17.4684,[65770854]=6.24539,[65770855]=-94.8826,[65770861]=-6.53044,[65770899]=16.2071,[65770903]=-0.563489,[65770909]=-8.51976,[65770911]=-6.18895,[65770923]=-27.7929,[65771040]=-5.03859,[65771070]=32.0926,[65771097]=-10.765,[65771742]=61.8141,[65771904]=0.726581,[65772000]=-32.569,[65772001]=-2.6507,[65772002]=7.7386,[65772003]=-71.2615,[65772006]=-45.844,[65772007]=-3.7198,[65772008]=-56.5048,[65772012]=-19.9101,[65772030]=1.7217,[65772049]=17.7756,[65772051]=15.6819,[65772054]=-9.92065,[65772057]=-5.09436,[65772061]=-29.399,[65772062]=-4.49843,[65772075]=14.8284,[65772096]=29.982,[65772108]=12.4101,[65772126]=-28.0366,[65772155]=54.9765,[65772198]=26.7311,[65773156]=3.69241,[65789291]=8.06964,[65789310]=-147.837,[65790048]=-270.12,[65790342]=-6.32677,[65790432]=-166.801,[65790433]=-7.8084,[65790434]=-109.867,[65790438]=-44.2282,[65790439]=-98.5144,[65790441]=-144.538,[65790442]=-165.549,[65790443]=-7.98918,[65790444]=-52.1749,[65790445]=-9.13894,[65790446]=-10.9195,[65790462]=-4.87036,[65790463]=-56.2573,[65790486]=-47.1172,[65790510]=-43.3864,[65790512]=-68.1501,[65790516]=-3.13001,[65790540]=5.23055,[65790606]=-156.798,[65790638]=-107.431,[65790702]=-249.689,[65791596]=-5.84867,[65793894]=-13.7041,[65793895]=-16.5995,[65793896]=-12.5496,[65793898]=-26.118,[65793900]=-10.3203,[65793901]=-11.3008,[65793918]=-49.4969,[65793919]=8.92627,[65793945]=6.7878,[65794086]=2.13611,[65794957]=-11.7763,[65795040]=0.770695,[65795046]=-21.097,[65795047]=-32.8982,[65795048]=-74.3717,[65795049]=-6.23132,[65795055]=-18.5393,[65795071]=50.2213,[65795074]=-50.9673,[65795142]=-24.6267,[65795238]=-33.6087,[65795242]=72.42,[65796192]=1.17263,[65796198]=12.6252,[65796204]=-6.55903,[65798502]=10.6619,[65799654]=-104.779,[65799656]=-51.8546,[65799661]=-5.6963,[65799662]=-3.73614,[65799678]=9.49218,[65799729]=-11.9099,[65800806]=-26.0918,[65800807]=4.28526,[65802720]=-8.40684,[65803106]=-1.61964,[65803155]=-1.0891,[65803539]=3.3629,[65803872]=-5.3311,[65803876]=-1.59538,[65803896]=2.47045,[65803900]=-70.6731,[65803920]=-15.9443,[65803923]=-1.34486,[65804256]=26.9113,[65804307]=-60.7576,[65804352]=8.17576,[65804376]=-75.9999,[65807136]=161.377,[65807352]=15.7151,[65807379]=9.65289,[65807712]=5.72252,[65807736]=35.1419,[65807787]=-29.0083,[65808480]=55.8867,[65808484]=10.1254,[65808866]=10.8478,[65808868]=92.5669,[65808869]=34.8081,[65808888]=36.8002,[65808893]=20.3782,[65808939]=110.362,[65810016]=39.6765,[65810091]=9.71804,[65812395]=15.061,[65813088]=205.997,[65813189]=33.6541,[65813472]=123.217,[65813568]=57.6006,[65813569]=37.3049,[65813643]=57.5147,[65813664]=5.33946,[65816619]=-3.48407,[65816928]=-3.51175,[65816976]=-5.83848,[65817369]=-8.76988,[65817696]=-47.3408,[65817701]=18.3306,[65817759]=-97.5101,[65818041]=-1830.15,[65818080]=-5.31904,[65818083]=-10.7012,[65818106]=-28.6418,[65818108]=7.27147,[65818128]=16.689,[65818134]=-284.344,[65818137]=-52.9274,[65818143]=-181.074,[65818233]=-345.692,[65820768]=3.85467,[65820792]=3.08355,[65820824]=0.602799,[65821152]=11.7837,[65821203]=13.7107,[65821209]=9.56309,[65821401]=0.959847,[65821593]=8.77088,[65821785]=-74.4852,[65821975]=1.86695,[65822304]=44.5823,[65822328]=58.0892,[65822355]=5.55809,[65822361]=-33.8541,[65822379]=22.6467,[65822496]=40.0588,[65822688]=1.79868,[65822689]=-18.8885,[65822691]=8.62486,[65822712]=7.98436,[65822742]=-19.1503,[65822743]=-86.9702,[65822763]=16.3648,[65822769]=2.92477,[65822880]=50.2769,[65822882]=29.7628,[65822937]=72.8784,[65823456]=40.4439,[65823531]=21.817,[65825664]=14.0304,[65825761]=72.5157,[65825952]=17.2899,[65826048]=8.47511,[65826072]=8.23474,[65826105]=-7.95199,[65826144]=-4.84586,[65826198]=-30.1706,[65826201]=-3.49248,[65826393]=-16.4492,[65826912]=4.39413,[65826963]=9.95152,[65826969]=2.87862,[65826992]=-7.99778,[65827008]=35.5212,[65827059]=56.1501,[65827296]=-12.9855,[65827297]=30.8003,[65827320]=3.69825,[65827371]=138.917,[65844576]=-5.27659,[65845344]=8.74623,[65845374]=1.10418,[65845728]=40.2143,[65845758]=-169.815,[65845759]=-42.8422,[65845760]=13.532,[65845806]=-34.1713,[65849232]=-3.85764,[65849952]=44.0401,[65850385]=7.20953,[65850408]=2.84133,[65850510]=-148.064,[65850582]=-69.3915,[65853024]=0.0913061,[65853480]=9.46274,[65854014]=-77.4338,[65854656]=47.8963,[65854944]=15.2546,[65854974]=-61.6303,[65858405]=-11.1,[65859552]=-28.407,[65859555]=-112.988,[65859556]=-95.7725,[65859648]=-11.5025,[65863012]=3.88344,[65864160]=109.36,[65864163]=14.5575,[65867616]=84.7844,[65868769]=65.134,[65868773]=-7.23406,[65868864]=41.2316,[65873378]=-3.10574,[65873379]=-14.9648,[65873380]=-23.6936,[65873381]=-24.4406,[65873451]=25.1775,[65873472]=-5.7428,[65873568]=-107.152,[65876832]=5.92413,[65876883]=1.32632,[65877984]=16.9686,[65877989]=-12.1928,[65878008]=25.846,[65878059]=17.9147,[65878176]=19.7067,[65878178]=28.792,[65879136]=6.66409,[65882592]=10.9636,[65882643]=17.0183,[65882655]=-13.9315,[65882667]=15.1476,[65882688]=26.1431,[65882712]=22.0223,[65899872]=-15.7696,[65899875]=-21.0433,[65899877]=-21.4912,[65899920]=-24.151,[65899921]=-37.0187,[65899923]=-83.8909,[65901024]=-33.7335,[65901025]=-18.1871,[65901026]=-52.7716,[65901027]=-33.7483,[65901028]=-10.0304,[65901029]=-14.2643,[65901073]=-55.5621,[65901100]=-5.92903,[65901120]=13.1045,[65901217]=-235.915,[65901264]=-505.029,[65902176]=-3.81803,[65902248]=2.82762,[65904480]=-5.44483,[65904481]=2.11866,[65904482]=-19.0998,[65904483]=-18.3383,[65904528]=-1.73868,[65904529]=-3.12474,[65904530]=-4.16649,[65904553]=0.293049,[65904576]=0.938318,[65905536]=9.7368,[65905560]=1.05383,[65905632]=24.466,[65905637]=16.1424,[65905656]=43.3013,[65905683]=42.348,[65905685]=2.48725,[65905704]=7.01148,[65906784]=14.8253,[65906812]=37.1022,[65906832]=-2.84032,[65906833]=-1.74961,[65909088]=-2.97506,[65909089]=-0.0702305,[65909136]=-8.97418,[65909137]=1.42456,[65909184]=-0.585542,[65909280]=15.4435,[65909328]=5.97938,[65910240]=13.3667,[65910241]=-0.695903,[65910242]=0.114329,[65910243]=-0.230926,[65910264]=1.69026,[65910288]=15.3365,[65910336]=4.12643,[65913387]=9.62971,[65914080]=78.7271,[65914104]=2.54937,[65914467]=-9.33587,[65914469]=36.9895,[65914848]=-150.852,[65914850]=-139.644,[65914851]=-5.28954,[65918305]=5.08868,[65919072]=86.2249,[65924064]=0.252776,[65927520]=-7.3586,[65928096]=-22.6718,[65928288]=6.35227,[65928294]=-157.017,[65928339]=-4.9391,[65928384]=-5.22911,[65928672]=-4.54771,[65928747]=8.82065,[65931936]=76.734,[65932128]=-2.97392,[65932203]=76.219,[65932800]=13.6582,[65932896]=30.2444,[65932953]=37.6484,[65933280]=29.3186,[65934432]=9.54524,[65936407]=-8.92608,[65936409]=-29.1851,[65936427]=79.2546,[65937201]=2.01467,[65937504]=23.7177,[65937506]=-1.50116,[65937888]=3.8432,[65938047]=19.0033,[65955168]=-2.71377,[65955169]=-22.5493,[65955936]=-3.61268,[65955937]=-94.3425,[65955946]=7.68143,[65956320]=-7.23131,[65956322]=-37.6096,[65957472]=2.07703,[65959393]=64.5243,[65960544]=75.5058,[65960736]=82.6398,[65962080]=3.56879,[65964010]=-2.00851,[65965152]=23.7534,[65965536]=5.02564,[66025056]=21.62,[66025515]=30.6765,[66025521]=13.1301,[66028800]=62.747,[66028896]=63.4793,[66028920]=64.4114,[66029856]=112.37,[66029857]=184.7,[66030048]=45.2306,[66030123]=108.086,[66030240]=146.161,[66030291]=169.723,[66031200]=20.7879,[66034656]=115.01,[66034680]=102.076,[66034848]=6.28497,[66037732]=-80.3503,[66037733]=-55.4653,[66037779]=-3.43372,[66038112]=-52.8571,[66038114]=-51.2172,[66038117]=-168.718,[66038160]=-39.8977,[66038163]=-15.1576,[66038164]=0.209458,[66038169]=-16.3913,[66038187]=9.94251,[66038193]=-160.808,[66038496]=-54.0706,[66038571]=-173.753,[66038786]=-263.312,[66038880]=-203.961,[66038882]=-83.8902,[66038883]=-111.182,[66038885]=-121.885,[66038886]=-15.8061,[66038888]=-37.7892,[66038904]=-12.2155,[66038928]=-27.6447,[66038930]=-163.12,[66038932]=-18.9021,[66038933]=1.81258,[66038934]=-19.6566,[66038936]=-251.26,[66038937]=-66.987,[66038954]=-76.8953,[66038955]=-1.48093,[66038961]=-12.1127,[66038976]=9.11327,[66039006]=-181.602,[66039027]=5.26742,[66039075]=-8.38054,[66039168]=-56.0461,[66039264]=-106.101,[66039266]=-167.891,[66039267]=-265.982,[66039268]=-266.811,[66039269]=-248.497,[66039272]=-1070.73,[66039294]=-200.352,[66039296]=-659.951,[66039312]=-81.9901,[66039314]=-54.0972,[66039315]=-38.3932,[66039316]=-22.2851,[66039318]=-58.7043,[66039320]=-371.47,[66039321]=-23.2441,[66039322]=-68.3839,[66039338]=-113.09,[66039339]=-83.194,[66039340]=-11.4032,[66039344]=-46.8231,[66039345]=-66.5372,[66039346]=-27.386,[66039360]=-44.3701,[66039411]=4.21621,[66039458]=-332.227,[66039507]=-6.68237,[66040416]=5.30757,[66042003]=4.10825,[66042240]=20.3094,[66042336]=5.22415,[66042339]=-24.4481,[66042340]=-103.899,[66042341]=4.8,[66042360]=-59.262,[66042384]=16.4755,[66042393]=4.04714,[66042432]=-20.6593,[66042721]=-16.5157,[66042722]=-0.236154,[66042725]=-26.9396,[66042744]=11.1743,[66042769]=-17.585,[66042771]=0.971431,[66042774]=3.1646,[66042775]=11.2227,[66042777]=6.08384,[66042783]=-49.1766,[66042796]=-44.5857,[66042816]=0.0035925,[66042867]=-7.47117,[66042873]=5.55409,[66042963]=7.30003,[66043106]=-19.3049,[66043395]=-3.6532,[66043488]=-9.86247,[66043490]=-79.5858,[66043491]=-12.7799,[66043492]=-25.3189,[66043493]=-26.7525,[66043512]=14.2656,[66043518]=-26.2032,[66043538]=1.96353,[66043540]=0.757641,[66043542]=-35.1453,[66043543]=-13.4499,[66043551]=-21.3871,[66043563]=28.2556,[66043569]=-10.802,[66043608]=2.10598,[66043734]=132.46,[66043737]=-37.9038,[66043776]=1.19591,[66043777]=-17.1537,[66043827]=0.0482025,[66043872]=-48.3683,[66043873]=-17.8593,[66043874]=-47.8595,[66043875]=-0.861923,[66043876]=-121.93,[66043877]=-34.4016,[66043878]=-50.7542,[66043879]=2.63177,[66043880]=-12.1422,[66043896]=-23.1034,[66043902]=-6.57991,[66043921]=-19.761,[66043922]=-63.3091,[66043923]=-1.3308,[66043925]=-10.4551,[66043926]=-9.29613,[66043927]=-21.5289,[66043928]=-53.9932,[66043929]=-61.698,[66043948]=16.5218,[66043952]=-14.7548,[66043953]=6.88829,[66043968]=-2.76111,[66043969]=-3.21047,[66044043]=-1.35957,[66044065]=29.6629,[66044067]=9.00731,[66044069]=32.3357,[66044070]=100.285,[66044088]=71.9413,[66044114]=11.5011,[66044115]=58.6158,[66044118]=76.1182,[66044122]=62.9352,[66044640]=18.5982,[66044691]=20.3637,[66044697]=1.98386,[66045029]=-19.7504,[66045075]=-13.26,[66045087]=-1.12817,[66045099]=-0.0650087,[66046848]=-0.686242,[66046905]=-15.7601,[66046923]=-0.0601188,[66046944]=-26.7752,[66046945]=-6.71499,[66046946]=-22.5867,[66046948]=-10.3884,[66046996]=7.87559,[66046999]=-62.0485,[66047001]=-106.693,[66047019]=5.08705,[66047024]=-56.7591,[66047040]=3.6817,[66047136]=20.3814,[66047193]=-18.8554,[66047232]=0.0250833,[66047328]=-10.6809,[66047329]=-102.941,[66047330]=-29.8309,[66047331]=1.2373,[66047332]=-12.3445,[66047377]=13.5311,[66047382]=-20.0822,[66047385]=-35.2982,[66047403]=1.18308,[66047424]=-8.94151,[66047475]=5.51571,[66047520]=13.3206,[66047544]=-2.39812,[66047571]=20.069,[66047769]=2.38382,[66047793]=11.874,[66048096]=-38.175,[66048097]=3.22066,[66048099]=-33.8626,[66048100]=10.5877,[66048101]=-39.4457,[66048102]=-23.4158,[66048104]=-81.8516,[66048126]=-5.79005,[66048145]=16.7349,[66048147]=5.46692,[66048150]=-47.3987,[66048151]=-18.4656,[66048152]=-30.8753,[66048154]=-22.8235,[66048155]=-41.2354,[66048170]=-13.2996,[66048171]=-19.1463,[66048192]=33.6119,[66048249]=11.938,[66048481]=-9.16155,[66048483]=-3.71504,[66048484]=-17.4472,[66048485]=-56.3143,[66048492]=-7.97864,[66048531]=21.5807,[66048533]=2.60881,[66048534]=-52.7837,[66048535]=-18.7841,[66048537]=-20.4826,[66048538]=-35.6478,[66048539]=-46.0613,[66048555]=16.8598,[66048627]=20.8959,[66048672]=-70.7389,[66048720]=-93.9636,[66049632]=-123.225,[66065761]=-62.0886,[66065762]=-117.601,[66066150]=1.55533,[66066528]=-114.831,[66066530]=-178.339,[66066535]=-44.1148,[66066536]=-707.049,[66066537]=-594.203,[66066538]=-60.5912,[66066559]=-45.3554,[66066560]=1.51116,[66066606]=-21.6541,[66066912]=-12.1059,[66066921]=-17.4244,[66066942]=-33.2052,[66066944]=-302.368,[66066966]=-12.8456,[66066967]=-84.6476,[66066990]=-6.2656,[66067008]=-3.14566,[66067014]=15.7255,[66067038]=-88.6452,[66068068]=0.696937,[66069984]=3.72028,[66069988]=-6.69387,[66070372]=-12.6543,[66070374]=20.5494,[66070464]=-0.236291,[66070560]=5.89915,[66070566]=36.5545,[66070758]=16.8573,[66071136]=-8.61327,[66071144]=-81.0747,[66071166]=8.27565,[66071170]=-64.5912,[66071334]=15.9685,[66071424]=-22.6531,[66071520]=0.117428,[66071521]=-4.81,[66071522]=-16.7552,[66071526]=0.357334,[66071527]=-5.18658,[66071532]=-35.8196,[66071550]=-0.104891,[66071575]=4.66592,[66071712]=6.64316,[66072672]=-8.4808,[66074976]=-21.9337,[66074982]=-36.7518,[66074983]=-40.3439,[66074985]=-1.58649,[66075054]=182.177,[66075056]=282.865,[66075057]=192.103,[66075744]=4.095,[66075750]=-10.3229,[66075751]=-34.045,[66076128]=-22.4404,[66076129]=-7.45729,[66076134]=-2.64057,[66076230]=57.25,[66079584]=72.3579,[66080736]=59.0693,[66084096]=86.0977,[66084192]=76.7252,[66084960]=94.3239,[66085344]=113.035,[66085349]=14.8595,[66085419]=29.9375,[66085536]=166.528,[66086496]=40.7601,[66088800]=81.0075,[66090049]=232.74,[66093411]=2.89698,[66093412]=-23.2037,[66093417]=-94.1312,[66093459]=-9.49738,[66093461]=-4.17593,[66093464]=-135.733,[66093483]=-17.2954,[66094233]=-38.1024,[66094464]=-71.307,[66094470]=-168.139,[66094518]=-143.898,[66094560]=-472.659,[66094562]=-32.5218,[66094563]=-55.7983,[66094564]=-115.169,[66094565]=-39.5101,[66094566]=-53.6551,[66094568]=-231.822,[66094569]=-97.9379,[66094571]=-134.406,[66094572]=-205.555,[66094575]=-21.6673,[66094584]=-27.1618,[66094586]=-89.491,[66094608]=-89.4508,[66094610]=-48.6301,[66094611]=-61.7807,[66094612]=-16.7601,[66094613]=-77.9174,[66094614]=-520.394,[66094616]=-945.851,[66094617]=-79.9342,[66094618]=-5.73541,[66094619]=-16.6615,[66094623]=1.12512,[66094634]=-171.557,[66094635]=-234.533,[66094636]=-148.957,[66094640]=-120.659,[66094641]=-129.712,[66094656]=-28.668,[66094707]=4.02172,[66094756]=-28.9036,[66094758]=-19.4166,[66095714]=2.09541,[66095760]=-5.35974,[66095787]=12.5596,[66097638]=2.3858,[66097683]=0.465581,[66097926]=13.3905,[66097971]=11.8617,[66098016]=-9.79988,[66098017]=-9.9442,[66098022]=-11.3168,[66098023]=14.9688,[66098024]=-51.1366,[66098040]=43.0834,[66098051]=14.4358,[66098067]=16.3954,[66098068]=0.615209,[66098079]=-9.83937,[66098091]=-6.7899,[66098096]=-210.838,[66098259]=44.197,[66099126]=-30.919,[66099129]=-1.80461,[66099168]=-0.176129,[66099169]=11.5101,[66099170]=-4.57263,[66099171]=-22.9562,[66099173]=-7.2802,[66099174]=-1.48611,[66099176]=-37.2524,[66099177]=-20.9467,[66099180]=-3.73298,[66099181]=-37.4708,[66099182]=-22.0694,[66099184]=-4.88636,[66099185]=8.03518,[66099192]=-32.1626,[66099199]=4.13972,[66099216]=-35.056,[66099217]=-7.64692,[66099218]=-90.7802,[66099220]=11.3148,[66099221]=5.01118,[66099222]=-51.6924,[66099225]=-24.6853,[66099226]=-88.4794,[66099227]=-35.9183,[66099228]=-11.8095,[66099243]=-8.66348,[66099244]=-8.81882,[66099249]=-2.082,[66099264]=-35.9816,[66099321]=-12.8669,[66099361]=45.0198,[66099362]=22.0822,[66099366]=10.2422,[66099372]=19.8571,[66099411]=57.3181,[66099414]=3.09027,[66099417]=29.4698,[66100320]=27.5674,[66100326]=2.50905,[66100332]=1.4125,[66100350]=26.1965,[66100371]=7.16528,[66100377]=3.68315,[66100416]=-4.88061,[66102624]=-9.40844,[66102626]=-34.5549,[66102628]=-10.805,[66102631]=-8.05861,[66102675]=17.7948,[66102678]=-43.8469,[66102681]=7.03184,[66102684]=-10.7333,[66102698]=6.01666,[66102699]=-25.4488,[66102777]=5.07459,[66102816]=5.06005,[66102822]=11.2032,[66102867]=34.0053,[66102873]=2.07223,[66102891]=3.99528,[66103776]=-12.2831,[66103777]=-4.55423,[66103779]=-6.05319,[66103780]=-4.72078,[66103781]=-9.40286,[66103782]=-8.80772,[66103783]=2.79006,[66103784]=-162.489,[66103785]=-65.8594,[66103806]=-67.4101,[66103808]=12.5544,[66103824]=28.5048,[66103827]=16.042,[66103830]=-36.5275,[66103831]=-36.6672,[66103833]=-12.0924,[66103851]=2.62057,[66103852]=-3.05587,[66103878]=21.0646,[66103882]=40.4111,[66103923]=33.4104,[66104979]=-27.9208,[66121056]=-32.0565,[66121058]=-120.044,[66121059]=-127.636,[66121067]=6.33028,[66121068]=-34.6071,[66121071]=-18.2086,[66121086]=-13.5181,[66121110]=-82.0852,[66121830]=-260.488,[66121878]=-61.2671,[66122112]=-19.2998,[66122119]=-318.61,[66122208]=45.6514,[66122215]=-300.814,[66122216]=-141.942,[66122217]=-66.5016,[66122218]=-36.5807,[66122219]=-229.892,[66122220]=-1.13202,[66122224]=-34.024,[66122238]=19.1443,[66122240]=-1899.46,[66122264]=-81.2188,[66122286]=23.3857,[66122304]=-132.946,[66122334]=-72.0788,[66122400]=-673.543,[66125664]=-1.35015,[66125670]=12.1459,[66125676]=-7.31342,[66125677]=-10.3195,[66125680]=2.82435,[66125742]=11.1429,[66125772]=-0.102005,[66125872]=4.8863,[66126817]=-49.63,[66126819]=-17.0311,[66126822]=11.931,[66126825]=1.11112,[66126826]=4.8645,[66126831]=-9.44848,[66126846]=13.2613,[66126866]=-4.02327,[66126894]=-14.4375,[66126895]=-54.8619,[66126924]=-1.79466,[66127014]=147.72,[66127974]=-41.8901,[66127975]=-10.6825,[66127982]=-15.6033,[66130182]=-15.6885,[66130278]=-14.2049,[66130285]=-14.498,[66130464]=5.7741,[66130476]=7.33843,[66130494]=1.6991,[66130542]=1.95134,[66131424]=-5.0143,[66131430]=-43.6912,[66131431]=-18.2682,[66131432]=-64.2963,[66131433]=-7.62334,[66131436]=-3.97173,[66131437]=-5.12937,[66131439]=-1.13126,[66131455]=39.2705,[66131478]=4.93492,[66131502]=3.64985,[66131526]=4.31261,[66131671]=29.7074,[66132630]=-45.1161,[66134880]=-9.50429,[66134882]=-29.5731,[66135266]=-65.56,[66135288]=-5.18933,[66135648]=20.129,[66135672]=-26.8103,[66135674]=18.6472,[66135699]=-3.5716,[66136032]=-83.4877,[66136034]=8.66926,[66136058]=20.0873,[66136083]=64.3919,[66136107]=-1.08854,[66136128]=0.184879,[66136203]=-46.311,[66138936]=73.5892,[66139104]=109.297,[66139200]=9.4489,[66139488]=83.2681,[66139512]=-5.12272,[66139513]=1.03169,[66139563]=68.9384,[66140256]=41.6384,[66140448]=81.6202,[66140472]=99.5255,[66140640]=20.0128,[66140641]=55.6774,[66140669]=25.3651,[66140715]=61.101,[66140832]=161.719,[66141432]=48.9856,[66141792]=53.619,[66143712]=5.89984,[66143717]=-1.56193,[66143763]=-52.8394,[66144172]=18.5449,[66144864]=133.728,[66145248]=188.84,[66145274]=11.3994,[66145299]=216.831,[66148320]=7.6976,[66148754]=-58.3161,[66149376]=27.8822,[66149477]=5.37477,[66149496]=-9.50421,[66149529]=-19.6364,[66149532]=91.0771,[66149546]=-12.0651,[66149547]=-18.4715,[66149835]=31.1394,[66149856]=-183.982,[66149858]=-2.81008,[66149859]=-30.9283,[66149861]=-31.1983,[66149907]=13.673,[66149910]=-91.0806,[66149913]=-891.658,[66151012]=-5.26705,[66152928]=15.3683,[66152985]=-29.1591,[66153291]=21.7621,[66153312]=5.05441,[66153363]=6.41405,[66153369]=0.932822,[66153387]=27.4238,[66153753]=-45.2277,[66154080]=25.3076,[66154104]=27.5996,[66154135]=10.888,[66154138]=9.63295,[66154272]=56.1744,[66154464]=-19.2716,[66154465]=12.5382,[66154466]=-21.098,[66154468]=-9.42879,[66154489]=63.6913,[66154492]=23.3728,[66154518]=-20.7189,[66154521]=-87.6913,[66154539]=42.4343,[66154656]=72.1742,[66155289]=11.4685,[66155307]=9.84542,[66155616]=25.1178,[66157152]=83.8257,[66157176]=22.4491,[66157464]=13.3142,[66157491]=17.1388,[66157536]=31.4229,[66157587]=20.9768,[66157593]=-39.9081,[66157728]=3.23917,[66157920]=10.493,[66157983]=-83.3233,[66157995]=4.341,[66158361]=-39.7793,[66158385]=14.1545,[66158689]=33.4941,[66158745]=6.98998,[66158769]=-22.3771,[66158784]=41.1692,[66159072]=3.25386,[66159073]=-9.49018,[66159074]=-1.22852,[66159096]=25.6036,[66159123]=17.5212,[66159126]=-96.5888,[66159129]=-2.17647,[66159147]=5.6124,[66176352]=-10.6471,[66177120]=-78.6969,[66177121]=13.1195,[66177510]=3.68405,[66177528]=17.9303,[66177558]=18.3898,[66180576]=5.03706,[66180600]=17.6019,[66180606]=-67.7162,[66180654]=1.06645,[66181920]=107.563,[66182112]=3.41418,[66182119]=-15.9088,[66182142]=26.2094,[66182160]=7.81978,[66182191]=3.11813,[66182928]=20.4704,[66183264]=8.96604,[66183270]=-33.0763,[66185592]=13.4164,[66185838]=-27.9929,[66186360]=158.848,[66186744]=22.7634,[66190176]=94.1529,[66190200]=62.3459,[66190252]=-14.9354,[66190272]=-0.403694,[66191328]=-51.6569,[66191331]=-31.6747,[66191332]=-48.5886,[66191333]=-54.8568,[66191403]=18.7974,[66194784]=73.5807,[66194786]=27.0642,[66194859]=16.1102,[66195936]=48.1767,[66195937]=46.2356,[66195940]=36.7994,[66195987]=2.6448,[66196128]=117.348,[66196129]=124.979,[66196130]=115.119,[66197088]=38.815,[66199008]=-1.68379,[66199392]=49.4284,[66199416]=1.81924,[66200544]=121.972,[66200640]=208.976,[66204024]=-9.34933,[66205056]=36.236,[66205154]=-140.929,[66205155]=0.867835,[66205157]=-5.0183,[66205214]=-517.229,[66205227]=10.6789,[66205323]=4.13343,[66208608]=3.46504,[66208609]=21.6217,[66208671]=-45.55,[66209761]=24.7362,[66209820]=8.95525,[66209823]=-57.4298,[66209835]=48.3551,[66209952]=45.8684,[66210912]=73.1115,[66210914]=15.0334,[66213195]=5.21526,[66213216]=9.40348,[66214369]=30.0051,[66214443]=29.1186,[66214513]=17.1511,[66214560]=7.97092,[66231648]=-82.2324,[66231649]=-75.9522,[66231653]=-24.4717,[66231672]=-16.9602,[66231697]=-50.3622,[66231720]=-43.3018,[66232704]=-20.5894,[66232709]=22.0196,[66232752]=21.3966,[66232800]=-31.0519,[66232801]=-8.23785,[66232802]=-59.8431,[66232803]=-135.79,[66232804]=-66.1608,[66232805]=-32.2887,[66232824]=-4.88948,[66232825]=17.5265,[66232851]=-7.01103,[66232872]=-79.0473,[66232873]=-6.76501,[66232874]=-120.159,[66232875]=-47.2531,[66232896]=-8.04247,[66232897]=1.09918,[66233953]=11.0739,[66233977]=3.83655,[66236256]=-3.94255,[66236257]=9.22201,[66236261]=3.49691,[66236283]=-3.84634,[66236305]=-3.38655,[66236306]=-1.59084,[66236352]=4.37635,[66236400]=1.66455,[66236448]=16.4265,[66236449]=13.4118,[66236450]=13.2508,[66237361]=-5.522,[66237408]=6.62885,[66237412]=-6.90404,[66237413]=5.75662,[66237432]=-1.14984,[66237433]=0.500455,[66237456]=9.10341,[66237459]=-10.3435,[66237480]=21.1961,[66237504]=-0.435364,[66237603]=59.9132,[66238561]=49.6346,[66238608]=7.4315,[66240864]=-13.2814,[66240865]=-0.556822,[66240888]=-14.4362,[66240912]=1.15286,[66240937]=-8.72641,[66240960]=0.794652,[66241056]=17.4123,[66241104]=5.15135,[66241633]=15.9155,[66242017]=7.78759,[66242021]=15.5845,[66242068]=32.3756,[66242092]=18.8,[66245088]=-41.6205,[66245472]=-14.9767,[66245856]=-204.552,[66246624]=-59.4567,[66246627]=43.5302,[66249939]=143.544,[66251136]=0.27404,[66251232]=86.2462,[66251234]=-5.84941,[66252384]=3.0701,[66254688]=85.7253,[66258912]=2.6951,[66258969]=0.217793,[66259320]=-1.66812,[66260064]=0.437163,[66260160]=0.773618,[66260448]=-11.4927,[66260511]=-152.163,[66260544]=-0.880712,[66260568]=-0.740285,[66260619]=-1.08872,[66261216]=-12.0941,[66263520]=28.9816,[66264675]=-15.5966,[66264720]=11.3625,[66264729]=-20.2824,[66264747]=18.81,[66265056]=24.9025,[66265080]=5.18913,[66265107]=23.427,[66265113]=-39.0669,[66265119]=4.76566,[66265248]=54.3472,[66265323]=76.6359,[66266208]=7.452,[66267744]=-0.0989956,[66268128]=2.44687,[66268209]=-11.4067,[66268512]=8.10795,[66269280]=104.572,[66269337]=-12.3775,[66269664]=3.10902,[66286560]=3.54842,[66286944]=-8.06816,[66287328]=-23.9951,[66287712]=-155.475,[66287713]=6.96406,[66288097]=-27.6719,[66288099]=-91.0264,[66288100]=-103.526,[66288120]=-20.7252,[66291360]=41.4232,[66292320]=17.1131,[66292704]=25.2103,[66293856]=11.5842,[66297313]=21.7184,[66297336]=30.9305,[66357312]=54.742,[66360672]=19.657,[66361440]=41.3369,[66361824]=22.4912,[66361848]=30.5095,[66369504]=-57.629,[66369505]=-16.6762,[66369508]=-14.0853,[66369510]=-5.49811,[66369511]=-66.133,[66369558]=-177.386,[66369888]=-24.4453,[66369891]=-19.3196,[66369894]=1.45813,[66369942]=-108.753,[66369943]=-46.8669,[66369953]=-10.7236,[66370272]=-132.302,[66370323]=-5.12629,[66370656]=-234.533,[66370657]=-350.696,[66370658]=-269.545,[66370661]=-5.67155,[66370662]=-31.6266,[66370663]=-41.0985,[66370688]=-71.9216,[66370707]=8.48793,[66370713]=-85.7661,[66370731]=1.56446,[66370950]=-295.588,[66371040]=-82.1958,[66371041]=-196.53,[66371042]=-405.124,[66371043]=-17.4698,[66371050]=-3.06907,[66371070]=-320.057,[66371073]=-27.829,[66371091]=-6.72626,[66371094]=-60.7373,[66371096]=-823.496,[66371098]=4.25266,[66371099]=-51.6391,[66371136]=-292.582,[66374112]=-7.82572,[66374118]=-51.0993,[66374163]=-29.2835,[66374164]=-11.975,[66374305]=-8.81983,[66374496]=-26.5593,[66374502]=-0.519405,[66374503]=10.1235,[66374553]=6.99682,[66374955]=56.1552,[66375264]=-3.45394,[66375265]=-19.4561,[66375267]=-42.7603,[66375268]=-0.253827,[66375271]=-22.2721,[66375272]=-36.9616,[66375273]=-8.19919,[66375294]=3.60265,[66375295]=-9.43009,[66375318]=-0.534096,[66375319]=0.34574,[66375321]=-33.0084,[66375339]=29.4661,[66375345]=-30.7309,[66375456]=33.1061,[66375462]=-11.0123,[66375465]=43.1195,[66375513]=24.3668,[66375648]=3.11792,[66375650]=-161.643,[66375651]=-19.9866,[66375654]=-25.1802,[66375655]=-44.2784,[66375656]=-154.871,[66375657]=-30.2377,[66375658]=-1.61299,[66375672]=6.24794,[66375702]=-5.42418,[66375703]=-38.4459,[66375706]=-18.8511,[66375707]=-22.0099,[66375711]=-0.309901,[66375723]=-17.4065,[66375846]=93.3181,[66375897]=38.4098,[66376416]=-0.936253,[66376417]=-0.448606,[66378393]=-21.4976,[66378534]=10.855,[66378720]=-4.91318,[66378721]=-10.1113,[66378726]=-117.19,[66379008]=0.134137,[66379109]=-7.56067,[66379158]=-27.2015,[66379160]=-33.8652,[66379161]=-39.0114,[66379296]=1.91248,[66379353]=33.0847,[66379371]=4.55645,[66379539]=19.4732,[66379542]=-3.83051,[66379543]=-17.1051,[66379545]=-13.6877,[66379872]=-26.0328,[66379873]=-12.2561,[66379874]=-91.2225,[66379875]=-27.1935,[66379876]=-31.009,[66379877]=-27.9407,[66379923]=-9.68025,[66379926]=-22.0901,[66379927]=-19.4071,[66379928]=-89.7589,[66379968]=5.89552,[66380256]=-26.8891,[66380257]=-22.9367,[66380258]=-16.6667,[66380259]=-33.5593,[66380260]=-34.2305,[66380261]=-20.9433,[66380262]=-62.4761,[66380263]=-23.5153,[66380264]=-23.2295,[66380286]=-12.2253,[66380287]=-12.1632,[66380310]=-63.0368,[66380311]=-38.2385,[66380312]=-12.5178,[66380313]=-43.9144,[66380315]=-22.1317,[66380336]=-39.3452,[66380337]=-64.4824,[66380343]=-17.3672,[66381054]=-11.1377,[66381438]=2.61612,[66397566]=-68.1848,[66398305]=-2.58602,[66398312]=-287.891,[66398334]=-16.4121,[66398358]=-72.7327,[66398695]=-55.6088,[66398696]=-45.6133,[66398718]=-27.7458,[66398719]=-30.9534,[66398720]=-774.302,[66398723]=-90.1291,[66399456]=-8.90286,[66401814]=-26.7401,[66402150]=26.5404,[66402156]=-14.457,[66402534]=4.53326,[66402912]=-31.1092,[66402913]=-17.916,[66402918]=37.8578,[66402966]=-26.4506,[66402990]=-2.97362,[66403206]=12.6957,[66403296]=-13.4734,[66403302]=-19.6171,[66403304]=26.3036,[66403305]=0.725154,[66403306]=-122.316,[66403326]=-154.977,[66403327]=5.697,[66403350]=-32.547,[66403351]=-4.85753,[66403422]=2.00801,[66403494]=95.1058,[66404454]=73.3201,[66406590]=2.61839,[66406662]=-13.737,[66406759]=2.3901,[66406806]=0.789161,[66406950]=7.6317,[66406974]=22.9602,[66407142]=2.67561,[66407526]=-16.0521,[66407528]=-16.2847,[66407550]=11.1035,[66407911]=-4.91204,[66407912]=-49.8784,[66412512]=-6.18414,[66412514]=-12.6951,[66412608]=13.8383,[66416352]=17.11,[66417120]=95.9516,[66421728]=64.1298,[66421824]=34.6706,[66421899]=15.0705,[66425184]=11.7109,[66425186]=-66.9295,[66425188]=-14.5753,[66425190]=-149.867,[66425193]=-66.5531,[66425239]=-35.937,[66425242]=-29.409,[66426247]=-125.659,[66426336]=-155.713,[66426337]=-292.612,[66426338]=-201.913,[66426340]=-144.474,[66426341]=-125.403,[66426342]=-330.474,[66426344]=-193.203,[66426345]=-488.89,[66426346]=-413.016,[66426347]=-37.6674,[66426366]=0.382188,[66426390]=-128.086,[66426391]=-61.9189,[66426392]=-130.111,[66426393]=-220.211,[66426396]=-85.8929,[66426399]=-55.7879,[66426417]=-427.308,[66426432]=-196.86,[66426438]=-533.086,[66426489]=-98.9962,[66426528]=-220.703,[66427488]=-4.56906,[66427494]=-2.86516,[66429792]=-96.43,[66429793]=-40.7927,[66429847]=-102.923,[66429867]=18.6249,[66429984]=-16.286,[66430047]=-0.214255,[66430945]=-59.3858,[66430946]=3.79008,[66430948]=-17.281,[66430949]=3.44267,[66430951]=-40.4153,[66430955]=34.0718,[66430956]=-18.2829,[66430974]=-70.6839,[66430975]=-30.1325,[66430976]=-16.8708,[66430999]=-90.4202,[66431001]=7.15656,[66431004]=-3.05757,[66431007]=-2.0956,[66431019]=27.0811,[66431024]=-33.2427,[66431025]=-0.304018,[66431046]=-13.1771,[66431136]=33.954,[66431137]=8.69099,[66431142]=73.1219,[66431147]=56.1949,[66431148]=22.3828,[66432153]=-2.75196,[66434304]=-3.43927,[66434400]=-1.33441,[66434402]=-11.7433,[66434592]=2.53849,[66434598]=13.9688,[66435552]=-48.1699,[66435553]=-14.5204,[66435554]=-36.3847,[66435555]=-42.5447,[66435556]=-15.3211,[66435557]=-16.9644,[66435558]=-39.6926,[66435559]=8.30998,[66435560]=-145.208,[66435561]=-50.0324,[66435564]=-10.6023,[66435582]=-8.32781,[66435583]=-8.45176,[66435607]=-7.40634,[66435608]=-24.2133,[66435609]=-19.112,[66435610]=-54.0506,[66435613]=-22.0954,[66435615]=-29.2513,[66435648]=21.2646,[66452832]=-55.1348,[66452838]=-1.14217,[66453992]=-861.212,[66453994]=-116.004,[66453995]=-241.847,[66454014]=-15.3687,[66454063]=-29.793,[66454086]=-4.073,[66457446]=7.06688,[66457451]=-4.53522,[66457452]=4.59912,[66457471]=-12.8925,[66458406]=89.107,[66458502]=-95.8549,[66458526]=-5.9356,[66458592]=-5.66743,[66458598]=-16.4551,[66458601]=-3.7214,[66458602]=-36.0362,[66458604]=-2.50517,[66458622]=-19.3745,[66458623]=-23.7123,[66458814]=10.7716,[66459750]=2.82557,[66462054]=-19.0424,[66462078]=20.4243,[66462150]=0.610192,[66462246]=30.9394,[66463200]=-5.34721,[66463206]=-26.2044,[66463207]=-2.86305,[66463231]=-61.0048,[66463282]=5.1044,[66466656]=-24.9779,[66467424]=-30.7909,[66467425]=-36.9325,[66467426]=0.107163,[66467808]=-18.0605,[66472032]=35.9468,[66472035]=-5.26296,[66472416]=41.0793,[66481302]=-710.755,[66481305]=-87.894,[66481344]=-3.97124,[66481637]=24.1641,[66481689]=-22.2342,[66484761]=-24.864,[66485856]=22.1944,[66485862]=-16.7953,[66485910]=-74.905,[66485913]=6.9484,[66486102]=14.3301,[66486105]=-39.5992,[66486150]=-2.80354,[66486240]=12.1723,[66486264]=104.486,[66486297]=-156.192,[66486489]=29.2673,[66486513]=109.81,[66487449]=2.12251,[66489753]=-27.1221,[66490464]=8.48545,[66490518]=-13.7542,[66490521]=-16.6001,[66490848]=-3.51936,[66490849]=-0.84983,[66490902]=2.90662,[66490905]=-15.2343,[66491094]=36.0412,[66508128]=-24.2978,[66508896]=-36.1312,[66508898]=-38.512,[66508968]=-68.7242,[66509280]=40.3648,[66509286]=-42.9119,[66512736]=-5.57579,[66512737]=3.45767,[66512808]=-7.87672,[66513342]=-52.3778,[66513505]=1.50789,[66514086]=70.4285,[66514110]=220.734,[66518112]=-11.5372,[66518496]=-4.2906,[66518503]=39.7383,[66521952]=-71.8532,[66521953]=-101.506,[66521954]=-15.3503,[66521956]=-4.01535,[66523106]=-40.167,[66523107]=-61.4068,[66523109]=-15.7156,[66526560]=22.1908,[66527712]=118.47,[66527715]=79.937,[66528864]=-1.22568,[66531168]=81.255,[66532320]=10.3449,[66532416]=44.0934,[66536928]=-28.1981,[66536929]=1.06495,[66540288]=15.7319,[66540384]=-11.4974,[66540385]=12.2533,[66541536]=22.6613,[66541728]=30.1218,[66542688]=0.79178,[66544992]=1.63244,[66546144]=12.7182,[66564576]=-17.5049,[66564577]=-44.401,[66564578]=-123.578,[66564579]=-6.7073,[66564672]=19.2212,[66564768]=-44.4116,[66568032]=-14.021,[66568033]=5.54572,[66569185]=8.58874,[66569187]=-1.8592,[66570336]=10.0552,[66573792]=7.18947,[66578016]=-15.0809,[66578400]=-44.6212,[66578401]=-12.6871,[66578405]=-2.42141,[66581856]=7.53229,[66583008]=70.7045,[66587616]=22.9471,[66591846]=-550.529,[66596454]=-12.7042,[66596640]=59.8111,[66601056]=15.149,[66601062]=-9.35785,[66619488]=-18.5903,[66624097]=36.9659,[66692064]=82.4956,[66693216]=18.8779,[66693408]=93.9143,[66693504]=13.4556,[66693600]=42.7674,[66693792]=176.59,[66696672]=73.4729,[66697920]=142.779,[66701281]=-29.6704,[66701283]=-123.52,[66701284]=-13.4029,[66701286]=-6.83264,[66701721]=-35.4239,[66701745]=-21.1374,[66702048]=-2.9681,[66702050]=-137.543,[66702051]=-59.0194,[66702102]=-817.242,[66702433]=-29.2888,[66702434]=-136.894,[66702435]=-91.7318,[66702436]=-155.602,[66702437]=-343.267,[66702438]=-50.6291,[66702439]=-586.902,[66702462]=3.82664,[66702480]=2.45827,[66702481]=-19.3195,[66702486]=-257.339,[66702487]=-350.63,[66702488]=-308.177,[66702489]=-10.0758,[66702490]=-66.1058,[66702507]=-12.1058,[66702508]=-39.9722,[66702816]=-269.679,[66702817]=-319.062,[66702820]=-166.552,[66702821]=-42.9987,[66702823]=-243.802,[66702824]=-133.366,[66702825]=-38.712,[66702865]=26.4736,[66702912]=-65.4447,[66702913]=-12.8511,[66703008]=-51.8115,[66703014]=-63.9363,[66703641]=-27.1316,[66705888]=-18.8271,[66705890]=-74.196,[66705896]=-48.7725,[66705945]=-35.6179,[66705963]=-0.934495,[66706080]=8.25907,[66706272]=-107.971,[66706273]=-11.8858,[66706278]=-100.132,[66706323]=12.3017,[66706347]=-15.7034,[66706656]=-3.59863,[66706663]=5.20288,[66706710]=-110.556,[66706713]=-307.38,[66706854]=37.6699,[66707040]=2.4634,[66707041]=-26.192,[66707042]=-200.539,[66707043]=-26.8686,[66707044]=-87.2418,[66707045]=4.90634,[66707046]=-33.5642,[66707053]=-4.28184,[66707090]=1.57842,[66707091]=-6.14874,[66707095]=-46.1457,[66707096]=-149.304,[66707097]=-29.0205,[66707098]=1.50978,[66707115]=-7.6623,[66707136]=-26.5839,[66707237]=88.2081,[66707243]=18.5066,[66707262]=24.2278,[66707328]=-8.03961,[66707424]=-24.9775,[66707425]=-14.4506,[66707426]=-4.86074,[66707429]=-35.2398,[66707430]=9.01448,[66707431]=-32.3747,[66707478]=-33.6433,[66707481]=-7.91848,[66707482]=-61.499,[66707499]=50.4892,[66707505]=-17.2036,[66707520]=0.357585,[66707616]=65.9387,[66707622]=40.8998,[66707672]=11.4225,[66707673]=67.1487,[66708198]=10.9216,[66708576]=-7.3513,[66710496]=-44.4451,[66710497]=-18.1553,[66710498]=-3.53285,[66710499]=-35.9397,[66710500]=-9.13559,[66710547]=16.8824,[66710592]=1.818,[66710688]=19.0104,[66710880]=-14.9985,[66710882]=-13.1238,[66710883]=-30.9391,[66711264]=-18.3076,[66711270]=-23.5243,[66711649]=6.19477,[66711652]=12.522,[66711654]=-22.6185,[66711672]=26.5185,[66711699]=-2.13776,[66711702]=-103.805,[66711703]=-6.82842,[66711704]=-69.2603,[66711722]=-44.1021,[66711723]=6.42988,[66711744]=3.45619,[66712032]=-23.2058,[66712033]=-6.62917,[66712034]=-21.6836,[66712035]=-4.693,[66712037]=-5.20963,[66712038]=-13.0098,[66712039]=-12.5113,[66712040]=-14.3334,[66712043]=-126.962,[66712056]=21.7687,[66712086]=-63.6088,[66712087]=-43.871,[66712088]=-20.797,[66712091]=-4.11384,[66712095]=7.32762,[66712119]=-16.9777,[66712185]=-0.62734,[66712281]=-16.4919,[66730086]=-485.637,[66730087]=-40.5753,[66730089]=-866.167,[66730092]=-186.93,[66730110]=-14.6762,[66730134]=-18.4749,[66730464]=-16.6042,[66730470]=-13.3371,[66730473]=-3.25983,[66730566]=-14.4953,[66734688]=7.11067,[66734694]=25.6672,[66734695]=-56.8164,[66734719]=-91.4141,[66734982]=0.677637,[66734983]=-2.44144,[66735006]=-243.814,[66735078]=-13.6598,[66735079]=-6.39179,[66735103]=-52.4975,[66735150]=14.4566,[66735270]=34.313,[66738342]=-9.08386,[66739350]=-5.77482,[66739686]=-55.6887,[66739688]=15.1958,[66739782]=-2.06711,[66739878]=47.0798,[66743136]=32.5258,[66744288]=61.4341,[66744289]=-116.08,[66747744]=95.1767,[66748800]=8.33246,[66748896]=55.2125,[66749088]=180.945,[66750048]=29.9792,[66752352]=65.6021,[66753507]=171.519,[66756961]=-143.635,[66757014]=-17.3158,[66757015]=-112.785,[66757016]=-270.111,[66757017]=-139.362,[66758046]=-123.032,[66758112]=-171.733,[66758113]=-158.507,[66758114]=-588.998,[66758115]=-136.441,[66758117]=-184.357,[66758118]=-146.881,[66758119]=-269.026,[66758120]=-400.8,[66758121]=-359.817,[66758122]=-79.6782,[66758123]=-60.1728,[66758142]=-214.83,[66758166]=-35.4086,[66758167]=-823.905,[66758168]=-18.3216,[66758175]=-11.4671,[66758188]=-9.23185,[66759264]=2.13015,[66761569]=-5.55973,[66761598]=-7.53659,[66761599]=-3.91827,[66761622]=-5.95311,[66761625]=-45.9573,[66761762]=7.01271,[66762624]=-29.9053,[66762630]=-4.31271,[66762720]=-35.2204,[66762721]=-117.916,[66762722]=-44.5363,[66762723]=-19.4241,[66762724]=0.703941,[66762725]=-3.964,[66762726]=-55.5095,[66762727]=-63.0655,[66762728]=-17.0167,[66762729]=-17.8258,[66762730]=-3.44044,[66762731]=3.88985,[66762774]=-19.5288,[66762775]=2.88009,[66762777]=-71.7502,[66762779]=-2.58854,[66762796]=-14.2963,[66762801]=-47.3028,[66762816]=-7.9794,[66762912]=116.046,[66762919]=71.3472,[66762969]=9.22775,[66763872]=-8.3374,[66763878]=-12.3376,[66763879]=-0.493419,[66763929]=23.7806,[66766176]=-10.4145,[66766179]=-29.1483,[66766183]=16.9142,[66766184]=-135.679,[66766233]=-2.40332,[66766237]=-3.66706,[66766238]=0.1,[66766239]=0.111616,[66766278]=-27.5434,[66766431]=8.74991,[66767329]=-42.6091,[66767330]=-38.0294,[66767331]=-10.7693,[66767332]=-21.751,[66767333]=-6.89286,[66767334]=-98.8519,[66767335]=1.23672,[66767337]=-76.4894,[66767338]=-24.2187,[66767339]=-11.4018,[66767340]=-5.40881,[66767341]=-1.88726,[66767358]=-30.8616,[66767382]=-56.5069,[66767383]=-49.8096,[66767385]=-25.2986,[66767386]=-8.37437,[66767402]=-37.4224,[66767403]=-5.48131,[66767409]=-46.9447,[66767520]=19.9994,[66784608]=-44.8821,[66784614]=-24.6902,[66785675]=-736.882,[66785760]=-143.654,[66785766]=-23.0805,[66785767]=-442.061,[66785768]=-368.366,[66785769]=-96.1822,[66785770]=-65.2504,[66785772]=-14.0495,[66785790]=1.4757,[66785862]=-919.151,[66785863]=-23.3885,[66789223]=27.1049,[66789318]=2.16916,[66789438]=3.91705,[66790278]=-266.426,[66790372]=-51.1293,[66790377]=4.20816,[66790379]=-8.83836,[66790380]=-15.442,[66790398]=24.1688,[66790422]=-5.29594,[66790423]=-25.9601,[66790446]=4.12069,[66790470]=2.95771,[66790560]=53.2543,[66790572]=31.9098,[66791526]=12.1858,[66791550]=-10.6087,[66793830]=14.3872,[66794982]=-23.2964,[66794983]=-16.1692,[66794984]=-40.1415,[66795006]=0.857641,[66795030]=-44.7931,[66795054]=6.02806,[66795174]=43.1325,[66798433]=6.46428,[66799201]=-19.9658,[66799275]=-38.9927,[66799585]=28.17,[66802752]=18.2892,[66803808]=67.7112,[66804192]=49.3838,[66807648]=-0.521611,[66808416]=178.691,[66808440]=74.2543,[66812697]=-6.29442,[66813024]=-4.07225,[66813028]=-21.092,[66813078]=-74.1564,[66813081]=-112.047,[66813414]=-53.479,[66813415]=-41.7197,[66813462]=-159.255,[66816480]=2.78448,[66816486]=-6.71434,[66816537]=1.26941,[66817305]=-0.763581,[66817632]=-0.076004,[66817633]=17.5146,[66817683]=19.3331,[66817686]=-28.4701,[66817687]=20.0627,[66817728]=10.0004,[66818016]=65.9549,[66818073]=-3.1007,[66818784]=14.3029,[66820779]=35.656,[66821088]=9.84529,[66821145]=-53.861,[66821472]=-1.23817,[66821529]=-75.8231,[66821913]=-20.4909,[66822264]=27.4189,[66822624]=10.619,[66822681]=-0.308393,[66840672]=-100.376,[66840673]=2.41196,[66840966]=-964.564,[66841056]=0.137163,[66841059]=4.86188,[66841062]=-24.102,[66841066]=-33.5791,[66841086]=-840.195,[66843936]=12.5729,[66844512]=3.74773,[66844518]=8.85391,[66845280]=-52.6083,[66845472]=94.8571,[66845670]=-129.61,[66845671]=40.9325,[66845766]=-129.144,[66845856]=27.7757,[66845862]=-43.6301,[66849894]=-3.44005,[66853728]=28.457,[66853732]=5.22383,[66854880]=-110.736,[66854881]=-40.1751,[66854882]=-79.1482,[66858336]=93.2221,[66858432]=14.1508,[66859488]=41.1253,[66859491]=15.7532,[66859493]=43.6399,[66859563]=9.66703,[66859680]=153.404,[66859685]=132.883,[66860640]=41.2451,[66862948]=64.3954,[66863403]=16.589,[66864096]=112.222,[66868704]=-43.1977,[66868706]=-23.2745,[66868707]=-3.37535,[66868728]=-23.515,[66868767]=-44.9801,[66868779]=5.87006,[66872161]=21.0441,[66873312]=-27.1858,[66873313]=-3.62558,[66873314]=5.1303,[66876768]=17.9684,[66876843]=1.6396,[66877035]=5.9934,[66877920]=23.2951,[66878112]=7.13541,[66895200]=-95.1913,[66895201]=-20.3957,[66896256]=-62.1897,[66896352]=-22.889,[66896353]=-6.56623,[66896354]=-20.5836,[66896355]=-5.68804,[66896357]=-16.9306,[66896448]=-3.43729,[66897505]=-14.3544,[66897506]=-27.0724,[66899808]=58.7983,[66899904]=3.41465,[66900864]=2.36857,[66900960]=-3.41967,[66900961]=-0.321981,[66900962]=-6.82647,[66900963]=-5.64948,[66900964]=-0.239212,[66901032]=12.2505,[66901056]=5.14969,[66902112]=-5.48875,[66904416]=-0.765756,[66904680]=23.101,[66905640]=-47.5157,[66909408]=-166.271,[66909792]=10.1835,[66910178]=-113.701,[66910180]=-82.353,[66913248]=68.2273,[66914400]=8.88461,[66914784]=89.5535,[66918240]=79.7524,[66923232]=-1.86392,[66923616]=-91.2337,[66924001]=-68.0397,[66927457]=9.1289,[66928225]=0.64497,[66931680]=1.2504,[66931947]=25.6489,[66932832]=12.8463,[66933216]=13.8093,[66951264]=-33.8578,[66951265]=-12.5177,[66951648]=-109.768,[66951649]=-5.98797,[66956256]=1.5934,[66960480]=19.1633,[67033446]=-272.37,[67033447]=-65.9716,[67033824]=-15.0567,[67033830]=-205.172,[67034214]=-91.4832,[67034215]=-63.252,[67034216]=-388.961,[67034289]=-128.182,[67034502]=-188.302,[67034592]=-89.5574,[67034593]=-20.1041,[67034598]=-66.3899,[67034599]=-13.0425,[67034600]=-570.889,[67034601]=-24.9299,[67034602]=-64.5556,[67034622]=-153.938,[67034623]=-1.65782,[67034643]=-19.3715,[67034784]=-100.495,[67037670]=-5.25959,[67038048]=-26.5029,[67038054]=-0.607225,[67038058]=-35.9607,[67038078]=8.59882,[67038439]=-171.862,[67038534]=9.24137,[67038726]=-72.1354,[67038817]=-3.03777,[67038820]=-46.2354,[67038822]=-14.4625,[67038824]=-11.6806,[67038847]=7.76398,[67039104]=-93.3761,[67039110]=2.44153,[67039200]=-64.7638,[67039201]=-36.3322,[67039202]=-184.633,[67039203]=-12.371,[67039204]=-32.778,[67039206]=-71.3704,[67039207]=4.3665,[67039208]=-167.821,[67039209]=-3.04437,[67039210]=-18.6325,[67039211]=-25.8923,[67039231]=-112.476,[67039280]=-33.5738,[67039281]=-53.4242,[67039282]=-7.64416,[67039398]=22.3061,[67039399]=29.454,[67039974]=-13.8673,[67039975]=-3.94826,[67040358]=-13.2326,[67041894]=-45.1637,[67041895]=-29.778,[67042278]=-40.8666,[67042279]=-156.93,[67042280]=-84.7553,[67042281]=-4.93794,[67042374]=4.14112,[67042662]=-65.1398,[67042663]=-34.1177,[67042758]=-9.11132,[67042854]=31.3536,[67043424]=-130.22,[67043430]=-27.5561,[67043432]=-52.5661,[67043433]=-1.83294,[67043434]=-25.1453,[67043435]=-10.8384,[67043454]=-11.2901,[67043455]=-68.6812,[67043478]=-11.8079,[67043481]=-3.21294,[67043808]=-74.9651,[67043809]=-5.20606,[67043810]=0.345026,[67043811]=-12.5611,[67043814]=-13.3241,[67043815]=-93.9137,[67043816]=-67.61,[67043818]=-14.8435,[67043838]=-85.0992,[67043889]=-22.9447,[67043910]=16.4321,[67061096]=-121.756,[67061862]=-228.613,[67061863]=-285.177,[67061865]=-8.85071,[67061866]=-31.4759,[67061887]=-4.38612,[67062151]=-220.611,[67062246]=-56.9805,[67062247]=-32.367,[67062248]=-201.808,[67062249]=-193.7,[67062250]=-17.5627,[67062270]=-272.938,[67062273]=-1034.51,[67062294]=-63.4563,[67062295]=-5.03208,[67062296]=-418.781,[67062318]=-117.724,[67063398]=-26.0542,[67065696]=-36.8309,[67065705]=-24.1554,[67065750]=13.7636,[67066470]=-53.3522,[67066471]=-2.66349,[67066473]=-3.8271,[67066474]=-98.2935,[67066475]=7.00994,[67066494]=10.5452,[67066848]=-37.1491,[67066854]=24.0672,[67066857]=18.5462,[67066896]=2.69371,[67066926]=-24.2312,[67066950]=4.1608,[67068006]=2.28275,[67069974]=3.52828,[67070310]=-7.7425,[67071079]=-1.94049,[67071102]=-10.2638,[67071103]=-60.3926,[67071150]=36.1507,[67071270]=5.75636,[67071456]=-33.7834,[67071462]=-1.75661,[67071463]=-3.50946,[67071464]=-140.539,[67071465]=-10.7939,[67071486]=2.0411,[67071534]=-0.0621868,[67071606]=-46.6055,[67071630]=-15.7314,[67071654]=31.3952,[67074912]=19.1616,[67084128]=75.6254,[67088742]=-258.972,[67088743]=-83.2934,[67088746]=3.2065,[67089799]=-464.203,[67089888]=-178.304,[67089889]=-15.4785,[67089894]=-288.612,[67089895]=-409.986,[67089897]=-147.484,[67089898]=-196.369,[67089899]=-228.927,[67089918]=-280.629,[67089921]=-1754.79,[67089969]=-36.6895,[67089990]=-137.836,[67089991]=-30.6766,[67090014]=-29.3695,[67093344]=-101.814,[67093350]=-38.0533,[67093354]=-2.05731,[67093446]=-1.90914,[67094496]=-15.1379,[67094497]=-14.1238,[67094502]=-103.049,[67094503]=-32.8483,[67094505]=-40.8343,[67094506]=-39.342,[67094507]=-48.7248,[67094508]=-1.02602,[67094509]=-56.8054,[67094527]=-88.5972,[67094598]=0.518789,[67094694]=100.392,[67094695]=113.672,[67095655]=5.77635,[67097959]=-82.7207,[67097960]=-60.2503,[67097961]=-21.3786,[67097962]=-2.89498,[67097966]=4.26188,[67098150]=-10.5777,[67099104]=-6.2786,[67099106]=-34.9623,[67099107]=-31.0068,[67099108]=-24.0628,[67099110]=-37.651,[67099111]=-14.7127,[67099112]=-83.8373,[67099113]=-18.0938,[67099114]=-46.0621,[67099115]=-19.1094,[67099116]=-20.3883,[67099117]=-12.1524,[67099135]=13.818,[67099206]=6.28338,[67099306]=25.6333,[67100286]=70.2496,[67116391]=0.875991,[67116396]=-39.1825,[67117446]=-456.443,[67117542]=-148.518,[67117543]=-62.7342,[67117544]=-415.715,[67117545]=-15.539,[67117546]=-56.7162,[67117547]=-56.6555,[67117560]=-262.592,[67117566]=-113.603,[67117569]=-1.65556,[67117590]=-164.882,[67117591]=-37.5243,[67117592]=-140.717,[67117614]=-48.313,[67118694]=0.138306,[67118718]=-81.2463,[67120998]=15.4916,[67121023]=23.3395,[67121094]=9.33547,[67121166]=-4.77028,[67122150]=20.6371,[67122154]=-1.80765,[67122155]=24.5272,[67122174]=-130.721,[67122175]=-3.54871,[67122176]=-4.54717,[67122177]=-81.3758,[67122198]=-28.2932,[67122199]=-23.1581,[67122246]=-121.38,[67122342]=142.326,[67123302]=-1.82617,[67125630]=-114.626,[67125798]=-44.9836,[67126752]=-17.9969,[67126762]=27.0942,[67126783]=-126.324,[67126784]=-81.5661,[67126785]=-15.9742,[67126806]=-81.7358,[67126807]=-117.847,[67126950]=35.5076,[67127910]=-19.0806,[67127911]=-3.68807,[67131360]=0.810399,[67135584]=96.9838,[67144038]=-198.596,[67144806]=-1.46825,[67144998]=-1377.55,[67145094]=-95.5394,[67145184]=2.29181,[67145192]=-513.122,[67148646]=-36.6378,[67148838]=-24.2119,[67149408]=8.50214,[67149414]=4.03365,[67149606]=74.9966,[67149798]=1.40489,[67149894]=-41.6923,[67149895]=-13.6159,[67150590]=1.40266,[67150950]=-16.3445,[67154022]=-102.501,[67154023]=-25.1413,[67154024]=-26.4531,[67154025]=-15.2218,[67154097]=-13.2183,[67154406]=-8.88436,[67154407]=-13.8849,[67154409]=-7.85932,[67154502]=21.685,[67154598]=18.5402,[67171680]=-13.731,[67172454]=-1398.07,[67172478]=-142.267,[67172862]=20.0347,[67172934]=-40.5196,[67177057]=-0.388646,[67177062]=-50.7544,[67177063]=4.38268,[67177086]=-12.7208,[67177440]=0.52045,[67177494]=28.7672,[67182054]=-25.3425,[67182055]=-10.093,[67182056]=-8.17984,[67182120]=-5.22747,[67185504]=6.3179,[67186656]=-5.96525,[67186657]=-56.9477,[67191264]=45.1455,[67194720]=75.5754,[67200480]=20.7159,[67205088]=18.7591,[67205163]=108.138,[67209696]=10.6657,[67232736]=10.1382,[67237344]=-4.03401,[67255398]=-219.256,[67264614]=-12.2529,[67264615]=-11.3374,[67264616]=-124.299,[67264998]=-38.7313,[67264999]=2.13251,[67364832]=-230.869,[67364840]=-65.9317,[67364862]=-81.2866,[67365216]=3.71685,[67365222]=-8.35067,[67365223]=-117.456,[67365246]=-60.9057,[67365290]=-63.1143,[67365297]=-14.8742,[67365984]=12.0605,[67365987]=-530.891,[67365991]=-156.763,[67365992]=-997.633,[67365993]=-35.9439,[67365994]=-9.49927,[67365995]=-75.6439,[67366008]=-37.6573,[67366014]=-73.3572,[67366015]=-23.3809,[67366041]=-73.9956,[67366065]=-59.4053,[67366278]=-162.371,[67366369]=-139.124,[67366374]=-74.4577,[67366375]=-660.22,[67366376]=-36.1812,[67366377]=-101.044,[67366378]=-45.1045,[67366379]=-180.307,[67366399]=-150.298,[67366400]=-1826.59,[67366425]=-285.286,[67367142]=8.87451,[67369449]=-22.8318,[67369521]=-15.3604,[67369830]=-241.518,[67369831]=-8.23267,[67369854]=-4.14643,[67370215]=-39.148,[67370592]=-4.47205,[67370593]=-20.2233,[67370598]=-123.276,[67370599]=-12.5972,[67370600]=-132.965,[67370601]=-53.4488,[67370602]=-32.8669,[67370603]=5.49978,[67370622]=-64.1517,[67370623]=11.5611,[67370667]=2.58944,[67370673]=-0.193637,[67370788]=56.9986,[67370791]=27.4273,[67370865]=-20.6656,[67370976]=-80.3441,[67370978]=-52.2156,[67370979]=-101.517,[67370982]=-136.317,[67370983]=-58.7509,[67370984]=-34.9787,[67370985]=-25.1039,[67370987]=-45.1805,[67371000]=0.157445,[67371006]=-32.781,[67371027]=67.3017,[67371051]=-49.7964,[67371056]=-42.2144,[67371057]=-36.5639,[67371058]=-56.7476,[67371168]=10.3288,[67372134]=-18.4955,[67373670]=-118.258,[67373671]=-3.95107,[67374048]=-73.4609,[67374049]=-1.65985,[67374246]=3.49578,[67374432]=-130.721,[67374630]=38.7552,[67374816]=-1.8059,[67374822]=-19.3953,[67374823]=-16.5783,[67374846]=12.2152,[67375206]=-18.5275,[67375208]=-68.1293,[67375230]=-20.4794,[67375231]=-47.0236,[67375232]=-13.4856,[67375257]=-28.1173,[67375302]=-7.91909,[67375585]=11.5372,[67375590]=-64.4479,[67375591]=-20.9234,[67375592]=-119.541,[67375593]=-69.0037,[67375594]=-30.407,[67375641]=-12.389,[67393638]=-11.4471,[67393639]=-53.0765,[67393640]=-109.014,[67393641]=-26.5725,[67393643]=-100.907,[67393662]=-24.9405,[67393663]=-26.4815,[67393734]=-191.363,[67394016]=-111.636,[67394022]=-238.529,[67394024]=-124.845,[67394025]=-49.88,[67394027]=-200.034,[67394046]=-103.827,[67394070]=-134.836,[67394071]=-191.187,[67394094]=-175.014,[67394095]=-205.677,[67394214]=-169.163,[67397478]=-12.6315,[67397479]=-1.86829,[67397526]=-29.7769,[67397862]=6.77546,[67398054]=-74.9263,[67398240]=13.9983,[67398246]=-42.7045,[67398247]=-6.0969,[67398270]=-33.7503,[67398271]=-15.3118,[67398534]=3.5811,[67398624]=2.86902,[67398630]=-11.3474,[67398632]=-18.6652,[67398634]=5.02447,[67398635]=-211.744,[67398678]=-39.1304,[67398679]=9.67314,[67398702]=0.46454,[67398726]=7.61767,[67398823]=-66.1471,[67399782]=-3.78474,[67401774]=-76.6922,[67402855]=3.4234,[67402856]=-92.5352,[67402902]=-42.1068,[67403238]=-44.686,[67403239]=5.30174,[67403241]=5.06436,[67403262]=-2.04564,[67403310]=-1.94225,[67406688]=8.99486,[67411296]=78.4758,[67420512]=-181.939,[67420519]=0.386815,[67421664]=-131.196,[67421666]=-266.888,[67421667]=-67.2782,[67421668]=-67.3907,[67421671]=-50.6888,[67421672]=-557.541,[67421673]=-96.6973,[67421675]=-433.884,[67421677]=-14.327,[67421695]=-514.481,[67421718]=-110.515,[67421744]=-666.961,[67421766]=30.4164,[67421887]=-566.854,[67425127]=-80.7539,[67425150]=-285.368,[67426272]=-31.4964,[67426274]=-5.05036,[67426278]=-24.1734,[67426279]=-42.7048,[67426280]=-302.715,[67426281]=-58.6102,[67426282]=-31.912,[67426283]=-9.30201,[67426284]=-16.5389,[67426296]=3.05764,[67426302]=-45.0965,[67426304]=-131.44,[67426353]=-38.8353,[67426470]=50.7068,[67427430]=-27.9212,[67429734]=1.21795,[67429735]=-23.7327,[67429737]=-15.2248,[67429742]=-30.983,[67429743]=-1.14895,[67429744]=-7.88999,[67430502]=4.56573,[67430880]=-50.0079,[67430881]=-54.2967,[67430882]=-1.38109,[67430883]=-4.23399,[67430886]=-55.355,[67430887]=-45.2927,[67430888]=-159.504,[67430889]=-59.6716,[67430890]=-38.1377,[67430891]=-11.0931,[67430892]=-10.0507,[67430894]=-3.03393,[67430955]=67.9143,[67430976]=68.546,[67431078]=-6.56325,[67448166]=-0.0736929,[67448238]=-86.2226,[67449222]=-72.4297,[67449319]=-291.27,[67449320]=-168.359,[67449321]=-60.3463,[67449322]=-203.409,[67449323]=-49.9044,[67449342]=-392.849,[67449343]=-115.842,[67449344]=-106.201,[67449366]=-31.4312,[67449390]=-103.863,[67449392]=-1.31122,[67449393]=-12.3266,[67449414]=-77.746,[67449415]=-2.14214,[67449438]=4.08767,[67449511]=-186.228,[67449534]=-257.838,[67450471]=-0.00412294,[67452775]=7.68409,[67452798]=-24.0875,[67452822]=-16.6478,[67453854]=-31.3459,[67453902]=8.89965,[67453926]=-19.9383,[67453927]=-19.7858,[67453928]=-50.3432,[67453929]=-41.8315,[67453930]=-10.3437,[67453931]=-6.89107,[67453950]=-86.6395,[67453951]=-25.597,[67453953]=-7.17468,[67453974]=-99.1263,[67453975]=-6.80663,[67453998]=-39.9427,[67454000]=-9.42386,[67454118]=53.5824,[67454120]=136.627,[67454144]=-99.2032,[67455078]=-26.7909,[67455079]=-1.35291,[67455102]=-10.9139,[67457382]=-10.8858,[67457430]=-56.4467,[67457574]=23.1792,[67458534]=-4.46429,[67458535]=-38.1431,[67458536]=-31.1403,[67458537]=-18.7671,[67458538]=-14.6519,[67458558]=-19.3967,[67458559]=-17.4831,[67458582]=-140.339,[67458606]=-55.9293,[67459686]=-13.7341,[67462752]=-13.2507,[67475430]=-173.45,[67476633]=-246.299,[67476651]=-37.1174,[67476870]=-358.055,[67476960]=5.16745,[67476966]=-97.3055,[67477041]=-27.3511,[67481184]=-11.1078,[67481191]=-6.49552,[67481575]=-51.1309,[67481576]=-100.706,[67481577]=-26.9876,[67481598]=-14.5774,[67481649]=-6.65428,[67482726]=-7.28897,[67485414]=-19.1889,[67485792]=13.3604,[67485798]=-18.7424,[67485849]=6.52052,[67486178]=4.02223,[67486181]=26.2707,[67486182]=-5.21233,[67504662]=-224.491,[67508070]=-8.11138,[67508838]=33.6488,[67508839]=-17.6018,[67508886]=-68.8455,[67513446]=-12.2572,[67513470]=-23.547,[67513830]=-5.81429,[67517280]=1.31638,[67518432]=-13.189,[67521888]=65.435,[67523040]=2.84136,[67524192]=17.941,[67532160]=-11.936,[67532256]=-13.5274,[67532257]=-91.938,[67532331]=29.0343,[67536864]=13.6139,[67541472]=17.4668,[67559904]=-6.48837,[67564513]=2.6019,[67564608]=2.24758,[67564704]=41.5986,[67568064]=0.649714,[67569120]=17.028,[67586790]=-308.533,[67587174]=-41.3187,[67591783]=48.109,[67618278]=4.3736,[67683360]=57.4382,[67683435]=6.10331,[67684512]=75.2309,[67684563]=0.187935,[67684587]=8.55145,[67689120]=43.0486,[67689123]=41.7245,[67696800]=-22.4749,[67696802]=-19.7645,[67696803]=-204.416,[67696824]=-114.452,[67697184]=-3.48939,[67697186]=-52.1408,[67697188]=-402.354,[67697189]=-37.0539,[67697208]=-125.487,[67697210]=-285.911,[67697235]=-79.1087,[67697258]=-1265.98,[67697260]=-46.2515,[67697568]=-102.533,[67697952]=-161.477,[67697954]=-218.778,[67697955]=-192.85,[67697956]=-129.298,[67697957]=-459.74,[67697976]=-58.0451,[67697978]=-181.113,[67697979]=-214.01,[67697981]=-293.021,[67698000]=-20.6259,[67698003]=-12.2332,[67698026]=-199.66,[67698027]=-95.5062,[67698146]=-34.1673,[67698156]=-20.491,[67698336]=-239.567,[67698338]=-780.606,[67698339]=-235.354,[67698340]=-351.446,[67698341]=-262.679,[67698348]=-92.5897,[67698360]=-410.584,[67698362]=-408.921,[67698363]=-137.395,[67698364]=-11.4869,[67698365]=-54.9499,[67698384]=-96.516,[67698386]=-474.555,[67698387]=-331.139,[67698388]=-29.8482,[67698410]=-447.361,[67698411]=-117.285,[67698412]=-172.314,[67699104]=-28.4195,[67699488]=-147.934,[67699490]=16.4207,[67699512]=-72.4529,[67699563]=-26.6179,[67701409]=-155.409,[67701410]=-46.0936,[67701411]=-2.69102,[67701483]=15.5984,[67701792]=-38.7483,[67701793]=42.1269,[67701795]=5.80581,[67701866]=-40.8522,[67701868]=-203.645,[67702176]=-7.23416,[67702368]=-9.66864,[67702560]=-16.9758,[67702561]=-75.1233,[67702562]=-18.0346,[67702563]=-36.9679,[67702585]=-69.667,[67702586]=-24.7363,[67702752]=-18.2,[67702753]=6.3627,[67702944]=-27.0337,[67702945]=-26.4507,[67702947]=-73.9746,[67702949]=-49.2867,[67702968]=-175.626,[67702969]=-140.745,[67702973]=-120.85,[67702993]=-40.7733,[67702995]=-70.1306,[67703007]=-53.394,[67703018]=-204.776,[67703019]=-79.6134,[67703020]=-78.3309,[67703031]=-6.94056,[67704171]=2.59293,[67706016]=-13.7663,[67706067]=-88.5333,[67706208]=-36.8095,[67706210]=-2.77781,[67706400]=-39.3146,[67706401]=-13.8579,[67706451]=2.84019,[67706474]=-107.372,[67706475]=-55.8734,[67707171]=-10.5206,[67707192]=-18.8724,[67707360]=6.60178,[67707552]=-17.8193,[67707554]=-14.4457,[67707555]=-40.2296,[67707556]=-37.8947,[67707627]=-62.3197,[67707628]=-60.3917,[67725984]=-42.9917,[67726033]=37.0975,[67726036]=-596.608,[67726056]=-9.16298,[67727184]=-87.6216,[67730208]=-2.96096,[67730592]=35.0283,[67738656]=53.2912,[67739808]=119.153,[67739883]=24.3561,[67743267]=1.74683,[67744416]=20.7014,[67752480]=-375.249,[67752482]=-59.331,[67752483]=-241.81,[67752484]=-2.813,[67752485]=-262.255,[67752492]=-34.9044,[67752504]=4.57724,[67752556]=4.19837,[67753442]=2.99381,[67753632]=-319.394,[67753634]=-406.675,[67753635]=-381.523,[67753636]=-350.279,[67753637]=-271.339,[67753656]=-118.605,[67753658]=-2.02689,[67753680]=-5.10752,[67753682]=-68.9496,[67753683]=-59.9796,[67753706]=-257.86,[67753707]=-380.836,[67753718]=-250.373,[67754784]=-71.7653,[67757088]=-12.273,[67757089]=-133.071,[67757090]=-100.635,[67757091]=-30.4987,[67757112]=-18.3567,[67757113]=13.8023,[67757163]=-15.9412,[67758048]=-21.0987,[67758049]=-12.7825,[67758050]=-6.39851,[67758240]=-110.824,[67758241]=-59.2159,[67758242]=-157.107,[67758244]=-61.9475,[67758245]=-55.3778,[67758291]=-2.7663,[67758314]=-36.7895,[67758315]=-51.9294,[67759200]=-48.3315,[67761504]=16.1469,[67761507]=-8.20215,[67761696]=-28.2284,[67761697]=-16.3492,[67761701]=-33.3258,[67762848]=11.9342,[67762852]=-0.187182,[67762899]=11.1919,[67780128]=-8.30335,[67780200]=66.2625,[67781280]=-40.1394,[67781281]=-9.99341,[67781284]=-262.067,[67781352]=13.7178,[67787088]=13.0828,[67793568]=11.575,[67793952]=63.5514,[67794027]=-4.58758,[67795104]=47.9972,[67797792]=22.9729,[67798176]=1.75577,[67799712]=17.8791,[67799736]=-14.9617,[67807083]=-301.837,[67807467]=-62.2514,[67807468]=-114.059,[67807776]=-35.4186,[67807800]=17.4123,[67807851]=-4.56467,[67807852]=-26.4901,[67808235]=-10.4965,[67808546]=-56.0557,[67808547]=-579.842,[67808568]=-68.1623,[67808619]=-96.8563,[67808620]=-35.9923,[67808928]=-155.784,[67808978]=-253.389,[67808979]=-93.2409,[67809002]=-523.756,[67809003]=-309.362,[67812000]=-81.0763,[67812052]=-64.946,[67812075]=35.2523,[67812435]=-36.8967,[67813153]=-74.2123,[67813536]=-171.624,[67813538]=-232.905,[67813560]=-24.6188,[67813561]=-103.813,[67813587]=-45.0935,[67813611]=-39.4589,[67813612]=-12.0446,[67816992]=-15.9116,[67817067]=-10.4931,[67817760]=33.6112,[67818195]=-58.2628,[67818231]=4.53899,[67836624]=-171.609,[67841184]=11.6561,[67841185]=-88.2098,[67841208]=-116.191,[67845792]=-34.5732,[67849248]=45.9818,[67850402]=-5.32482,[67853856]=30.367,[67855008]=12.5235,[67905696]=51.7467,[67917984]=-108.44,[67918752]=-79.0096,[67918754]=-125.865,[67919136]=-39.8808,[67919138]=-486.53,[67922592]=-87.5597,[68015160]=27.4383,[68016288]=10.2526,[68016291]=31.8479,[68019744]=41.3204,[68019819]=34.0757,[68028576]=-135.889,[68028579]=-42.0127,[68028580]=-74.9178,[68028581]=-38.2868,[68028624]=-15.8258,[68028627]=-77.4319,[68028770]=-198.414,[68028963]=-21.6485,[68028964]=-306.141,[68028965]=-369.892,[68028984]=-637.433,[68029008]=-165.245,[68029011]=-15.8896,[68029034]=-231.832,[68029035]=-11.7602,[68029036]=-65.8316,[68029344]=17.683,[68029346]=-30.7476,[68029728]=-180.492,[68029730]=-534.399,[68029731]=-341.498,[68029732]=-425.214,[68029733]=-321.854,[68029752]=-296.204,[68029754]=-638.893,[68029776]=-23.0085,[68029778]=-68.5159,[68029779]=-78.1151,[68029780]=-15.6455,[68029781]=-120.631,[68029788]=-112.32,[68029814]=-340.581,[68029815]=-777.268,[68029920]=-1763.78,[68029932]=-133.818,[68030112]=-285.123,[68030114]=-638.831,[68030115]=-140.094,[68030116]=-144.68,[68030117]=-185.288,[68030136]=-12.3796,[68030138]=-256.628,[68030139]=-18.6673,[68030140]=-161.645,[68030160]=-124.262,[68030162]=-177.023,[68030163]=-293.052,[68030165]=-146.044,[68030172]=-12.2032,[68030175]=-100.396,[68030186]=-418.555,[68030187]=-136.784,[68030188]=-270.755,[68030198]=-1802.07,[68030200]=-75.6724,[68031264]=-398.693,[68031266]=9.87273,[68032800]=25.5451,[68033185]=19.1845,[68033247]=10.8997,[68033259]=-222.951,[68033568]=-33.8434,[68033569]=37.6392,[68033571]=5.45217,[68033593]=10.3553,[68033619]=2.91303,[68033643]=22.6984,[68033952]=22.1769,[68034144]=-21.8249,[68034336]=-97.433,[68034337]=-7.74538,[68034338]=-69.7832,[68034339]=-107.504,[68034340]=-64.0187,[68034360]=-46.7749,[68034384]=-49.2131,[68034387]=-7.5426,[68034410]=-6.77722,[68034411]=-80.0706,[68034528]=2.76467,[68034720]=-52.3983,[68034721]=-6.88933,[68034722]=-15.4001,[68034723]=-8.82099,[68034724]=-15.998,[68034745]=12.0958,[68034768]=-19.9654,[68034771]=-45.5019,[68034773]=-22.2901,[68034794]=-81.8292,[68034795]=-31.8041,[68034796]=-124.758,[68034806]=-172.032,[68035296]=-15.2825,[68035488]=-34.3465,[68035872]=-77.1253,[68035896]=-3.88523,[68035923]=-82.715,[68037997]=-11.1594,[68038944]=-31.4077,[68038949]=-22.7036,[68038968]=-38.8528,[68039328]=-104.762,[68039329]=-2.49817,[68039330]=-31.0661,[68039332]=-17.9283,[68039333]=-24.3819,[68039403]=-62.3894,[68039404]=-9.48038,[68056608]=-37.3523,[68056609]=-18.1424,[68061288]=44.3608,[68075040]=34.7374,[68084256]=-7.66119,[68084258]=-171.979,[68084259]=-300.3,[68084260]=-26.7719,[68084261]=-326.982,[68084304]=-8.5287,[68084307]=-87.5753,[68084319]=-25.2517,[68084330]=-101.163,[68084331]=-32.6783,[68084332]=-75.102,[68085216]=-1184.28,[68085218]=-50.5803,[68085408]=-249.064,[68085410]=-266.244,[68085411]=-245.457,[68085412]=-207.06,[68085413]=-141.56,[68085432]=-297.103,[68085434]=-146.561,[68085456]=-121.928,[68085459]=-10.6322,[68085483]=-196.02,[68085484]=-391.294,[68086562]=-34.0213,[68086584]=18.037,[68088672]=-5.27066,[68088865]=56.4102,[68088868]=31.0132,[68088876]=1.25775,[68088938]=-301.249,[68088939]=-15.4028,[68088940]=59.7698,[68089825]=-46.1586,[68090016]=-30.4867,[68090017]=-80.5792,[68090018]=-10.0611,[68090019]=-89.7062,[68090020]=-37.7506,[68090021]=-152.038,[68090042]=1.69153,[68090067]=-37.1147,[68090090]=-181.579,[68090091]=-24.0161,[68090092]=-55.3443,[68090103]=-32.2598,[68091168]=-53.3112,[68091169]=-51.1409,[68093472]=-37.585,[68094432]=7.34881,[68094624]=-13.6497,[68094625]=-2.28187,[68094626]=-49.682,[68111904]=10.9901,[68111905]=-10.5331,[68111928]=8.47616,[68111976]=-49.7465,[68111977]=-42.5308,[68111978]=-370.34,[68113056]=-26.9476,[68113059]=-11.5014,[68116513]=66.8795,[68116584]=58.0878,[68117664]=-19.8989,[68117688]=36.9779,[68117736]=-7.76595,[68125344]=-2.57959,[68125728]=4.20877,[68125779]=48.0358,[68126496]=-47.8714,[68126520]=17.5474,[68126880]=40.1673,[68126883]=16.8418,[68129952]=30.8339,[68130387]=41.8003,[68139168]=-64.6669,[68139243]=-85.5301,[68139552]=-99.8494,[68139555]=-29.5827,[68139556]=-2.53634,[68139576]=-10.1905,[68139578]=-189.284,[68139603]=-28.6742,[68139627]=-63.7992,[68139960]=-47.6551,[68140320]=27.7853,[68140344]=-221.086,[68140371]=-49.7604,[68140394]=-84.1242,[68140395]=-90.8056,[68140704]=-513.12,[68140706]=-127.06,[68140707]=-151.393,[68140708]=-468.941,[68140709]=-61.16,[68140728]=-8.59829,[68140752]=-9.51899,[68140754]=-297.68,[68140755]=-205.435,[68140756]=-504.375,[68140778]=-845.81,[68140779]=-80.4881,[68143416]=29.5479,[68143776]=-127.296,[68144160]=36.5886,[68144184]=45.1687,[68144211]=37.9042,[68144236]=27.5659,[68144619]=18.6489,[68145003]=-70.784,[68145312]=-146.511,[68145313]=-86.4681,[68145314]=-40.2354,[68145360]=-2.14282,[68145363]=-13.9128,[68145365]=-6.41355,[68145386]=-117.558,[68145399]=3.23081,[68146464]=-8.78412,[68149536]=-17.6788,[68149560]=-66.7562,[68149611]=-27.1614,[68149944]=-142.076,[68149971]=-4.77768,[68149995]=-12.3614,[68181024]=-11.9694,[68182178]=4.36898,[68182179]=-2.46735,[68185632]=31.7291,[68185633]=24.5501,[68185636]=-2.56265,[68200490]=-55.4579,[68203946]=3.29787,[68203947]=-1.30313,[68203948]=0.206206,[68240928]=-7.88552,[68250912]=-41.1321,[68255520]=-31.5872,[68255595]=-41.2725,[68347680]=-7.51019,[68348064]=108.798,[68359968]=-31.7352,[68360352]=-38.6072,[68360355]=-165.53,[68360427]=-193.286,[68360736]=-59.9164,[68360737]=-176.669,[68360738]=-48.1212,[68360760]=-57.8752,[68360811]=-294.978,[68361120]=-1284.84,[68361121]=-68.1192,[68361122]=-99.4647,[68361144]=-143.281,[68361504]=-200.593,[68361505]=-134.739,[68361506]=-431.983,[68361507]=-180.828,[68361508]=-154.925,[68361509]=-222.784,[68361528]=-23.4585,[68361552]=-82.1575,[68361555]=-11.3772,[68361567]=-32.5079,[68361578]=-359.249,[68361579]=-104.465,[68361591]=-6.98238,[68361888]=-373.287,[68361889]=-128.675,[68361890]=-90.5794,[68361891]=-77.2339,[68361892]=-132.872,[68361893]=-129.745,[68361900]=-141.201,[68361901]=-110.577,[68361903]=-14.8392,[68361924]=-59.2914,[68361936]=-197.742,[68361938]=-11.8008,[68361962]=-532.603,[68361963]=-27.2685,[68361964]=-56.7976,[68363040]=-9.21036,[68364963]=-16.6297,[68364984]=-23.0628,[68365056]=-2.47895,[68365152]=-40.5594,[68365248]=-5.34298,[68365344]=-2.0617,[68365345]=-21.3509,[68365728]=-47.5276,[68366112]=-12.2354,[68366114]=-97.9685,[68366115]=-47.0906,[68366117]=-40.7871,[68366124]=-74.382,[68366136]=-42.3299,[68366304]=-92.5724,[68366496]=-131.908,[68366497]=-32.3661,[68366498]=-17.5314,[68366499]=-22.0412,[68366520]=-96.4725,[68366521]=-27.375,[68366544]=-61.7815,[68366570]=-96.5406,[68366571]=-75.2129,[68367456]=11.2192,[68369378]=-10.1263,[68369568]=-9.22203,[68370720]=5.27004,[68370725]=-33.4824,[68371104]=-21.0146,[68371106]=8.19298,[68388384]=-47.8559,[68388385]=7.43665,[68389152]=-167.628,[68389536]=-31.9187,[68389584]=-2.36477,[68394144]=-36.991,[68403360]=103.231,[68407968]=63.5654,[68415840]=-9.23941,[68416032]=-62.8468,[68416033]=-4.88872,[68416034]=-188.443,[68416035]=-80.3617,[68416036]=-639.401,[68416037]=-73.1661,[68416056]=-83.1032,[68416095]=-51.2651,[68416992]=-51.2887,[68416993]=-417.619,[68416994]=-38.9336,[68417184]=-211.463,[68417185]=-205.681,[68417186]=-433.498,[68417187]=-141.614,[68417188]=-191.539,[68417189]=-433.769,[68417196]=-155.193,[68417232]=-1333.2,[68417233]=-65.7371,[68417235]=-37.3415,[68417244]=-10.8423,[68417245]=-135.371,[68417246]=-13.1439,[68417247]=-4.57013,[68417248]=-72.1856,[68417258]=-210.877,[68417259]=-248.423,[68417260]=-13.457,[68417271]=-395.78,[68418336]=38.9674,[68418337]=-49.1044,[68418338]=-5.93762,[68420448]=-27.7402,[68420449]=-12.9932,[68420450]=-23.3061,[68420641]=-33.2446,[68420643]=47.3621,[68421600]=-39.0022,[68421601]=-163.513,[68421603]=-33.0951,[68421604]=-3.80628,[68421792]=-37.1614,[68421793]=-40.787,[68421794]=-88.7559,[68421795]=-40.985,[68421796]=-74.5557,[68421797]=-43.9929,[68421804]=0.409516,[68421855]=-190.57,[68421866]=-49.6358,[68421867]=-26.8882,[68422944]=43.3229,[68425061]=-23.6552,[68425248]=-32.4979,[68426208]=-24.9895,[68426304]=25.3069,[68426401]=-35.6597,[68426403]=-30.7738,[68426405]=-18.5937,[68443680]=-3.74045,[68443704]=-137.515,[68444833]=-35.7372,[68444835]=-95.5831,[68444836]=-261.8,[68444837]=-77.3052,[68444880]=-59.3782,[68444904]=-13.4363,[68449440]=-3.87848,[68449442]=-307.357,[68450592]=-0.102431,[68454048]=1.14313,[68461728]=3.86555,[68463264]=55.918,[68470944]=-18.1315,[68471328]=-794.817,[68471329]=-46.3647,[68471712]=-20.007,[68471715]=-25.6151,[68472096]=-126.745,[68472097]=-539.572,[68472098]=-121.597,[68472099]=-71.9904,[68472100]=-329.226,[68472101]=-225.208,[68472120]=92.5176,[68472144]=-31.2695,[68472147]=-566.202,[68472171]=-359.459,[68472480]=-93.8624,[68472481]=-47.635,[68472483]=-56.3854,[68472484]=-169.073,[68472485]=-40.4548,[68472504]=-313.164,[68472505]=-72.4347,[68472506]=-260.304,[68472507]=-232.964,[68472531]=-36.3519,[68472555]=-56.6842,[68473632]=-369.87,[68475173]=34.5421,[68476320]=-63.5172,[68476706]=-397.721,[68477088]=-37.8744,[68477089]=-128.57,[68477090]=-154.579,[68477164]=-23.4056,[68481120]=17.4063,[68481697]=-7.50383,[68498592]=-17.5163,[68498976]=-142.501,[68499748]=-125.249,[68500128]=-126.064,[68500176]=-9.7944,[68504736]=-142.92,[68512801]=40.9098,[68513953]=9.12645,[68513954]=-36.3295,[68517408]=19.98,[68518560]=59.6409,[68518561]=57.9239,[68532192]=-16.1494,[68532384]=-2.81472,[68536800]=-18.1306,[68569248]=20.4447,[68581536]=-289.625,[68582688]=-3.96825,[68582689]=-1539.79,[68582691]=-57.0312,[68582712]=-47.148,[68582739]=-484.082,[68609184]=-89.5482,[68610336]=-15.8018,[68614944]=-38.3488,[68679457]=-3.27006,[68679840]=51.1057,[68691744]=-3.08536,[68692129]=-144.957,[68692130]=-163.697,[68692131]=-161.782,[68692132]=-66.6401,[68692133]=-74.3778,[68692152]=-107.357,[68692179]=-99.2578,[68692202]=-314.288,[68692512]=-10.9206,[68692513]=-160.076,[68692514]=-150.871,[68692515]=-58.8489,[68692516]=-15.2904,[68692896]=-139.826,[68692897]=-65.21,[68692971]=-32.3445,[68693280]=-557.052,[68693281]=-279.357,[68693282]=-302.519,[68693283]=-177.083,[68693284]=-266.724,[68693285]=-215.217,[68693293]=-92.2641,[68693331]=-304.438,[68693664]=-212.362,[68693665]=-127.017,[68693666]=-222.125,[68693667]=-199.525,[68693668]=-241.856,[68693669]=-393.734,[68693676]=-13.8547,[68693688]=-71.8586,[68693689]=-50.7925,[68693690]=-169.086,[68693700]=-34.6465,[68693712]=-72.1788,[68693715]=-16.3569,[68693727]=-143.675,[68693738]=-183.037,[68693739]=-66.1867,[68693751]=-262.725,[68694048]=-18.6208,[68696736]=-34.465,[68696737]=33.8996,[68696738]=-51.0999,[68696799]=-0.916593,[68697121]=15.9244,[68697124]=-110.948,[68697504]=-49.762,[68697505]=-30.5096,[68697888]=-11.2493,[68697889]=-55.1641,[68697890]=-118.258,[68697892]=-53.8954,[68698155]=-2.38298,[68698272]=-26.9677,[68698273]=-32.4828,[68698276]=-44.5688,[68699040]=-105.069,[68701536]=-10.5203,[68702496]=-16.6619,[68702688]=-31.2091,[68702881]=-35.1344,[68702955]=-19.8735,[68719776]=-117.524,[68720544]=-131.777,[68720928]=-191.256,[68720929]=-85.73,[68721000]=-494.68,[68721312]=-437.293,[68721313]=-198.657,[68721314]=-157.783,[68721315]=-28.4313,[68724384]=13.7017,[68725921]=-34.3203,[68730528]=-15.829,[68733984]=17.369,[68735136]=35.9037,[68738592]=30.9455,[68747808]=-350.936,[68747809]=-261.002,[68747811]=-69.1453,[68747812]=-275.145,[68747832]=-21.914,[68748768]=-536.37,[68748773]=-220.432,[68748960]=-222.321,[68748961]=-244.538,[68748962]=-388.887,[68748963]=-366.005,[68748964]=-538.531,[68748965]=-153.602,[68748973]=-191.017,[68748986]=-334.718,[68748988]=-65.3583,[68749008]=-46.6909,[68749009]=-42.6519,[68749010]=-212.062,[68749011]=-7.61791,[68749021]=-50.5639,[68749023]=-78.6884,[68749034]=-966.304,[68749035]=-140.534,[68749036]=-157.963,[68749046]=-28.0546,[68749047]=-46.2641,[68750112]=-109.12,[68752224]=27.6743,[68752416]=41.4366,[68752417]=38.6482,[68752419]=-8.64476,[68753376]=1.83248,[68753377]=-64.232,[68753378]=-57.0293,[68753379]=-32.6588,[68753380]=2.0839,[68753568]=-36.9452,[68753569]=-121.034,[68753570]=-106.563,[68753571]=-29.7725,[68753572]=-59.5452,[68753573]=-58.0064,[68753592]=-90.8399,[68753593]=7.06114,[68753619]=-1.87141,[68753629]=-6.22845,[68753633]=-20.0196,[68754528]=-45.9691,[68754720]=-246.449,[68754721]=-78.7152,[68757984]=-30.0576,[68758176]=-15.8207,[68758178]=-102.935,[68758179]=-16.7749,[68758180]=-46.0907,[68758200]=-76.7853,[68775456]=-31.2741,[68775457]=-1136.71,[68776608]=-576.234,[68776609]=-334.911,[68776610]=-158.984,[68776611]=-404.282,[68776612]=-8.69112,[68776613]=-153.024,[68776632]=-87.524,[68777760]=-791.903,[68780064]=-29.8411,[68780065]=38.3304,[68781216]=-4.59546,[68781217]=-95.3321,[68781219]=-0.716429,[68781221]=-142.382,[68790049]=-39.5103,[68793888]=27.1071,[68802336]=5.10045,[68802720]=-46.3132,[68802721]=-540.604,[68802723]=-51.9633,[68803104]=-15.3072,[68803105]=-267.05,[68803106]=-109.454,[68803107]=-147.093,[68803108]=-6.51202,[68803488]=-42.7483,[68803489]=-178.246,[68803575]=-23.3229,[68803872]=22.3695,[68803873]=-134.996,[68803875]=7.01472,[68803876]=-384.809,[68803877]=-558.46,[68803896]=-205.166,[68803947]=-40.7185,[68804256]=-95.8598,[68804257]=-9.04683,[68804258]=-383.612,[68804259]=-225.016,[68804260]=-91.6149,[68804261]=-169.279,[68804280]=-139.094,[68804281]=-34.0121,[68804282]=-196.568,[68804307]=-8.73748,[68804330]=-176.492,[68804331]=-82.165,[68804332]=-53.034,[68805408]=-56.7141,[68807403]=6.91159,[68807712]=9.79813,[68808096]=-74.8559,[68808480]=-5.08181,[68808481]=-20.126,[68808864]=-127.967,[68808865]=-12.8273,[68808866]=-61.9164,[68808867]=-37.8973,[68808888]=19.7681,[68813088]=-12.747,[68813089]=-22.9044,[68813091]=-58.9752,[68813472]=-67.5219,[68813497]=-17.7106,[68813523]=-49.7124,[68831520]=-48.9825,[68831904]=-43.3137,[68831905]=-253.856,[68836512]=-9.40426,[68836536]=-7.90189,[68844579]=12.1926,[68845729]=-19.9497,[68845731]=-42.0705,[68849184]=37.2471,[68849188]=7.02077,[68862816]=0.740724,[68863968]=-34.8289,[68864223]=-45.5469,[68904480]=5.73603,[68913312]=-133.78,[68913720]=-80.9952,[68914464]=-28.1255,[68914465]=8.40643,[68914515]=-27.7499,[68917920]=19.2208,[68917944]=22.408,[68918688]=-187.352,[68918689]=-35.7485,[68919072]=-10.9426,[68919073]=-31.3971,[69023520]=-789.058,[69023904]=-127.769,[69023905]=-172.813,[69024312]=-279.897,[69024363]=-78.7446,[69024747]=27.2993,[69025056]=-132.676,[69025057]=-193.173,[69025058]=-50.3945,[69025130]=-26.9319,[69025131]=-189.917,[69025440]=-9.63299,[69025441]=-145.218,[69025442]=-450.952,[69025443]=-115.114,[69025515]=-7.71748,[69025516]=-51.1148,[69028203]=-16.2726,[69028512]=-67.1958,[69028513]=-23.8461,[69028899]=-5.851,[69028971]=-51.0997,[69029665]=-50.6338,[69029666]=-112.903,[69029713]=4.36022,[69030050]=19.227,[69030122]=-161.445,[69034656]=11.2843,[69034731]=-24.8149,[69053088]=-96.9419,[69079584]=-87.689,[69079585]=-27.8585,[69079596]=-5.53641,[69079635]=-51.8749,[69079659]=-189.979,[69079660]=-108.378,[69080736]=-178.452,[69080737]=-227.949,[69080738]=-147.549,[69080739]=-197.682,[69080740]=-68.1797,[69080741]=-244.608,[69080787]=-39.2765,[69080810]=-127.989,[69080811]=-111.59,[69080812]=-520.456,[69080823]=-51.5373,[69081888]=-37.7393,[69085344]=-100.216,[69085345]=-68.6994,[69085348]=-237.123,[69085349]=-67.9802,[69085418]=-82.6578,[69089952]=-6.6078,[69107232]=-35.3163,[69107233]=-2.30417,[69108384]=-497.745,[69108385]=-158.026,[69108386]=-221.716,[69108456]=-125.619,[69112992]=-79.2433,[69112993]=-67.1296,[69112994]=-155.477,[69113064]=-37.1988,[69113065]=-3.6044,[69117600]=-87.9607,[69134496]=-85.3243,[69134880]=-163.48,[69135264]=-100.317,[69135648]=-105.087,[69163681]=-179.512,[69167904]=-58.2066,[69195744]=-43.2938,[69195745]=-2.99309,[69346464]=18.3722,[69355681]=-22.1949,[69355682]=-62.5104,[69356064]=-79.5471,[69356139]=5.25199,[69356256]=-149.914,[69356448]=-14.0126,[69356449]=-437.254,[69356641]=-58.1291,[69356642]=-81.6815,[69356832]=-121.2,[69356833]=-209.808,[69356836]=-18.2405,[69356907]=-82.0899,[69356908]=-95.9766,[69357024]=-56.1454,[69357216]=-141.377,[69357217]=-147.789,[69357218]=-134.288,[69357219]=-140.448,[69357221]=-87.4071,[69357228]=-511.207,[69357240]=-173.775,[69357290]=-14.611,[69358368]=-153.889,[69359904]=39.1071,[69360288]=-16.7593,[69360480]=20.8369,[69361056]=-13.744,[69361248]=-67.7317,[69361249]=-64.4299,[69361250]=-112.173,[69361440]=0.40078,[69361442]=-47.4879,[69361491]=3.52164,[69361515]=-50.5749,[69361707]=-52.4656,[69361824]=-31.3303,[69361825]=-10.9401,[69361826]=-98.7686,[69366048]=-9.99952,[69366432]=-2.1405,[69384864]=-15.6341,[69411168]=-189.881,[69411360]=-94.0153,[69411361]=-842.025,[69411362]=-57.5625,[69411364]=-48.78,[69411435]=-73.3572,[69412320]=-62.0376,[69412512]=-163.754,[69412513]=-228.679,[69412514]=-175.132,[69412515]=-199.009,[69412516]=-454.354,[69412517]=-167.959,[69412586]=-108.288,[69412587]=-432.222,[69412588]=-249.204,[69413664]=-439.079,[69415776]=30.1817,[69415968]=-57.4575,[69415969]=-13.5902,[69415973]=-46.1602,[69416043]=-92.8591,[69416928]=-48.4184,[69417003]=-84.2848,[69417121]=-172.875,[69417122]=-87.9548,[69417123]=-23.7124,[69417194]=-7.91589,[69417195]=-23.6756,[69417206]=4.41887,[69420579]=-10.6402,[69421536]=-54.3982,[69421728]=-13.531,[69421730]=-34.4864,[69421803]=-32.8195,[69439008]=-157.407,[69440160]=-280.049,[69440161]=-416.63,[69440164]=-406.083,[69440165]=-10.1748,[69441312]=-367.695,[69444768]=-75.6569,[69444769]=-71.5381,[69453600]=-2.92923,[69466272]=-953.867,[69466347]=-55.3469,[69466657]=-90.1209,[69467040]=-70.1364,[69467041]=-316.842,[69467424]=-82.1961,[69467425]=-21.7577,[69467809]=-678.615,[69467810]=-190.72,[69472032]=-20.6263,[69472033]=-17.551,[69472034]=-27.6889,[69472416]=-14.0943,[69477026]=-35.6403,[69495456]=-160.243,[69509280]=-4.79613,[69512736]=30.1252,[69522912]=-406.472,[69527520]=1.56273,[69578016]=-49.5171,[69582240]=-136.049};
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
