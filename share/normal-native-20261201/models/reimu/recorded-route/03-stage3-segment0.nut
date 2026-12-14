local practice_code=0;
local practice_stage=3,practice_slot=1,practice_native=true;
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
local AE_TARGET=3;
local AE_PRACTICE=false;
local AE_LAST_STAGE=6;
local AE_WIN="reimu_stage3_win";
local AE_NEXT="reimu_stage4";
local AE_ENDING="ending/reimu";
local AE_SEED=1935285;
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
local AE_CHECKPOINT={["stage"]=2.0,["phase"]=1.0,["ehp"]=-4.0,["emax"]=300.0,["hp"]=80.0,["shield"]=0.0,["water"]=920.0,["water_max"]=1000.0,["stock"]=0.0,["energy"]=0.0,["enabled"]=0.0,["event"]="reimu_stage2_win",["continues"]=0.0,["px"]=3936.0,["py"]=319.0,["ex"]=4158.5,["ey"]=230.85,["com"]=0.0,["attack"]=0.0,["frame"]=17340};
local AE_EVALUATION=false;
local AE_Q={[95560728]=36.5651,[95561088]=115.144,[95561089]=77.1371,[95561138]=26.9322,[95561472]=150.598,[95561476]=28.3251,[95561477]=24.9316,[95561523]=99.3155,[95561856]=36.4476,[95561860]=9.53625,[95562243]=70.2774,[95562244]=26.9431,[95562245]=8.25966,[95562290]=12.6322,[95562291]=31.6554,[95562624]=98.2295,[95562628]=24.5756,[95562648]=101.908,[95562675]=79.1609,[95562677]=22.0986,[95585712]=-11.7827,[95589168]=56.4119,[95589936]=20.6682,[95589960]=7.26225,[95590296]=24.9347,[95590320]=-2.74657,[95613312]=18.3464,[95616768]=93.7371,[95616773]=28.2316,[95617536]=1.44069,[95617920]=78.4412,[95617921]=34.379,[95617924]=79.2638,[95617971]=64.7234,[95617995]=9.87331,[95644464]=-78.2313,[95645568]=45.169,[95645592]=48.2587,[95645616]=36.8096,[95645617]=17.2164,[95668273]=4.47985,[95668608]=2.82816,[95668659]=68.6401,[95668661]=2.16525,[95668683]=12.3245,[95671320]=45.2311,[95671344]=40.4846,[95671345]=42.4646,[95671347]=24.4976,[95671680]=112.579,[95671684]=45.4511,[95671755]=64.6868,[95672064]=95.037,[95672088]=72.1823,[95672112]=31.3914,[95672115]=136.271,[95672117]=25.6672,[95672138]=32.0604,[95672139]=82.5968,[95672500]=27.4488,[95672523]=26.644,[95672832]=87.9909,[95672833]=67.7008,[95672834]=42.3095,[95672836]=35.6996,[95672856]=12.8521,[95672880]=94.8591,[95672881]=15.6573,[95672882]=14.2203,[95672883]=19.8605,[95672884]=4.20828,[95672906]=93.3762,[95672907]=23.4988,[95673216]=88.4468,[95673217]=116.584,[95673219]=81.9564,[95673220]=31.6129,[95673221]=81.5713,[95673240]=112.439,[95673264]=96.6577,[95673265]=67.1375,[95673266]=68.6244,[95673267]=65.4131,[95673269]=57.3737,[95673291]=94.8516,[95673292]=43.6837,[95696304]=-4.85585,[95696305]=22.2183,[95699376]=113.252,[95699377]=54.5098,[95699379]=20.9993,[95699380]=29.4765,[95699381]=81.5057,[95700481]=3.50507,[95700484]=11.5332,[95700533]=16.6749,[95700552]=19.9988,[95700864]=74.5607,[95700868]=0.249919,[95700912]=88.1209,[95700913]=7.61357,[95700937]=44.6876,[95723906]=1.70638,[95723928]=20.6612,[95723957]=10.556,[95726976]=25.6959,[95727360]=90.5201,[95727361]=40.4101,[95727362]=44.8342,[95727364]=35.1699,[95727384]=97.9041,[95727385]=25.767,[95727408]=38.2127,[95727410]=42.8125,[95727411]=87.0509,[95727413]=49.4467,[95727434]=11.5063,[95727435]=49.8249,[95727436]=55.1126,[95728179]=4.05427,[95728512]=89.702,[95728513]=105.149,[95728514]=47.7468,[95728515]=12.9542,[95728516]=19.4032,[95728517]=56.4344,[95728536]=102.403,[95728538]=8.68067,[95728541]=11.6571,[95728560]=64.9991,[95728561]=50.8177,[95728562]=17.8208,[95728563]=94.4646,[95728564]=67.8386,[95728565]=76.848,[95728586]=74.445,[95728587]=81.7213,[95728588]=83.4429,[95751552]=8.92735,[95751577]=30.0081,[95751578]=2.05331,[95756160]=55.9348,[95756163]=68.5848,[95756165]=38.9059,[95756185]=74.8267,[95756208]=76.7775,[95756209]=19.8723,[95756232]=26.4977,[95756236]=48.9355,[95778816]=1.57779,[95779253]=25.7803,[95781891]=69.5896,[95781936]=48.1485,[95782272]=84.994,[95782273]=52.2973,[95782274]=56.5969,[95782275]=68.3278,[95782276]=63.1298,[95782277]=45.8987,[95782321]=32.0983,[95782322]=32.8317,[95782323]=109.884,[95782656]=76.8745,[95782657]=67.3344,[95782658]=68.2523,[95782659]=40.7731,[95782660]=45.5842,[95782680]=75.9804,[95782683]=30.7974,[95782685]=-2.28316,[95782707]=45.3672,[95782730]=-11.2735,[95782731]=38.7662,[95783040]=18.2297,[95783042]=-0.0288485,[95783043]=53.3719,[95783424]=96.0261,[95783425]=110.764,[95783426]=59.2532,[95783427]=15.7048,[95783428]=22.7093,[95783429]=55.1862,[95783448]=97.0957,[95783472]=100.594,[95783475]=74.9811,[95783499]=69.4134,[95783808]=97.8543,[95783809]=96.9707,[95783810]=80.9866,[95783811]=85.857,[95783812]=78.7154,[95783813]=103.966,[95783832]=54.0699,[95783833]=101.216,[95783834]=24.4373,[95783835]=69.0476,[95783837]=39.8579,[95783859]=108.719,[95783883]=59.8125,[95809536]=62.9341,[95809540]=29.7871,[95809920]=115.009,[95809921]=84.1604,[95809922]=83.6764,[95809925]=92.6187,[95810304]=81.1207,[95810352]=69.8013,[95811072]=110.784,[95811124]=28.3407,[95811144]=25.1882,[95811456]=108.678,[95811458]=39.1434,[95811461]=34.3813,[95811504]=19.41,[95811509]=7.38707,[95892480]=10.8634,[95892481]=110.366,[95892864]=88.7641,[95892865]=40.5571,[95892866]=78.635,[95892867]=26.0193,[95892868]=63.0701,[95892869]=69.8604,[95892893]=-8.30621,[95892914]=32.2602,[95892915]=81.4384,[95892939]=21.2869,[95892940]=5.78446,[95893248]=105.139,[95893249]=80.8995,[95893250]=47.9613,[95893272]=61.9474,[95893274]=2.36365,[95893299]=64.6289,[95893300]=7.57656,[95893323]=70.9848,[95894016]=134.995,[95894017]=20.3789,[95894018]=67.7688,[95894020]=81.3392,[95894021]=76.0382,[95894045]=26.0395,[95894064]=10.9686,[95894091]=54.9359,[95894400]=102.72,[95894401]=77.8547,[95894402]=28.5117,[95894403]=8.58728,[95894404]=46.3535,[95894405]=62.2996,[95894424]=114.2,[95894451]=59.7175,[95894453]=-10.3624,[95894475]=93.3512,[95894476]=32.6071,[95917057]=1.44321,[95917104]=-8.97827,[95920128]=48.5769,[95920512]=94.9807,[95920513]=59.7093,[95920515]=40.7092,[95920516]=15.5675,[95920517]=46.037,[95920896]=46.7092,[95920899]=-14.6754,[95920920]=78.3341,[95920944]=40.5286,[95921280]=62.657,[95921664]=139.615,[95921712]=-16.3089,[95922048]=117.644,[95922051]=17.4174,[95922072]=87.0687,[95922096]=52.016,[95922098]=-0.207967,[95922101]=5.38228,[95945089]=15.9901,[95948235]=136.777,[95948544]=128.697,[95948545]=67.0174,[95948546]=-42.7234,[95948547]=34.1532,[95948549]=20.6756,[95948595]=53.5749,[95949312]=16.8396,[95949696]=49.8491,[95949697]=113.105,[95949698]=99.7171,[95949699]=14.6601,[95949700]=24.4785,[95949701]=99.1545,[95949720]=28.6525,[95949749]=60.0232,[95949771]=40.9745,[95972784]=-3.67851,[95975813]=97.0134,[95976240]=-52.214,[95976241]=-12.3166,[95977344]=83.9986,[95977345]=48.1857,[95977347]=20.9538,[95977392]=20.4165,[95977393]=50.072,[95977396]=78.6857,[95977397]=7.43756,[95977421]=88.3348,[96000000]=6.10501,[96000385]=36.954,[96000432]=85.0437,[96000459]=19.5406,[96003072]=65.0971,[96003076]=-24.0329,[96003148]=4.98412,[96003456]=75.7791,[96003457]=39.6548,[96003458]=11.1484,[96003459]=34.3351,[96003461]=79.4023,[96003480]=65.3922,[96003481]=5.38365,[96003483]=12.3098,[96003507]=68.72,[96003531]=58.2816,[96003532]=17.7867,[96003840]=74.256,[96003841]=36.1819,[96003842]=18.1387,[96003843]=71.1367,[96003845]=28.5493,[96003864]=82.737,[96003867]=19.8414,[96003888]=61.8223,[96003891]=94.7496,[96003893]=27.3976,[96003915]=88.126,[96004228]=5.29406,[96004275]=12.1232,[96004608]=148.301,[96004609]=6.13882,[96004610]=54.2386,[96004612]=53.3062,[96004632]=107.789,[96004637]=27.3497,[96004657]=92.3645,[96004659]=73.2404,[96004682]=104.367,[96004683]=48.9124,[96004992]=106.248,[96004994]=9.68713,[96004995]=68.7184,[96004996]=89.8571,[96004997]=75.484,[96005016]=113.851,[96005020]=49.7372,[96005021]=103.071,[96005040]=96.8566,[96005042]=48.337,[96005043]=81.43,[96005044]=45.3123,[96005045]=83.8414,[96005066]=82.2594,[96005067]=114.571,[96005068]=62.3387,[96027336]=-0.465776,[96027648]=1.89517,[96028032]=4.20824,[96028104]=10.2599,[96030722]=17.2382,[96031104]=19.7361,[96031105]=22.2256,[96031107]=9.34131,[96031152]=56.9647,[96031154]=-25.6366,[96031155]=-19.2426,[96031488]=34.1334,[96031512]=215.824,[96031536]=86.5659,[96031872]=3.24783,[96031925]=4.22697,[96032256]=116.45,[96032258]=55.3238,[96032259]=8.02844,[96032260]=20.4009,[96032261]=24.3334,[96032304]=27.6499,[96032308]=61.2006,[96032328]=76.7228,[96032640]=84.5694,[96032641]=66.0441,[96032688]=65.1203,[96032692]=6.84392,[96032712]=44.0652,[96032716]=29.5968,[96055680]=2.56853,[96055682]=23.3259,[96055708]=-0.92641,[96055731]=8.45389,[96055733]=1.29729,[96055754]=0.972432,[96055755]=-0.520961,[96058372]=43.0094,[96058803]=-4.61407,[96059136]=107.489,[96059140]=22.7008,[96059141]=60.2423,[96059160]=72.4511,[96059165]=65.26,[96059185]=32.6118,[96059186]=-32.7527,[96059187]=79.1222,[96059210]=7.20214,[96059211]=75.5972,[96059212]=48.3606,[96059979]=29.2126,[96060288]=110.336,[96060289]=12.8781,[96060290]=53.4424,[96060291]=43.0246,[96060292]=27.492,[96060293]=93.2003,[96060312]=82.7109,[96060313]=20.534,[96060314]=20.3954,[96060315]=21.2831,[96060317]=18.8138,[96060336]=135.737,[96060337]=102.166,[96060338]=91.615,[96060339]=103.732,[96060340]=88.391,[96060341]=44.4512,[96060362]=86.8666,[96060363]=106.632,[96060364]=71.2732,[96086784]=93.7617,[96086786]=13.1092,[96087936]=109.739,[96087939]=48.7665,[96087941]=32.1877,[96087960]=86.0533,[96087984]=45.5154,[96087986]=-24.2353,[96088008]=95.2011,[96088009]=7.21239,[96088010]=-32.9405,[96109825]=59.3341,[96109848]=52.2172,[96110592]=88.3847,[96110597]=-6.84689,[96110976]=-1.83989,[96110977]=43.0534,[96113664]=76.7615,[96113666]=9.89383,[96113667]=39.7578,[96113669]=38.2144,[96113692]=-24.8394,[96114048]=71.8288,[96114049]=10.9763,[96114050]=26.1904,[96114051]=68.9124,[96114052]=54.6382,[96114053]=54.1072,[96114099]=119.33,[96114123]=110.461,[96114432]=88.9375,[96114433]=69.7546,[96114434]=74.4853,[96114435]=76.5041,[96114436]=31.1697,[96114437]=1.17859,[96114456]=14.6092,[96114483]=66.8209,[96114484]=24.8616,[96114507]=71.1187,[96114508]=16.1176,[96114816]=76.2135,[96114818]=37.2984,[96114840]=75.9309,[96115200]=116.626,[96115201]=84.5229,[96115202]=66.926,[96115204]=83.9298,[96115205]=9.62734,[96115226]=43.9044,[96115227]=80.0534,[96115248]=6.80592,[96115250]=81.2548,[96115251]=-46.1668,[96115274]=10.0879,[96115275]=122.865,[96115276]=81.908,[96115584]=113.953,[96115585]=78.9134,[96115586]=25.2637,[96115587]=79.5781,[96115588]=54.4904,[96115589]=85.1146,[96115612]=81.7512,[96115632]=19.2293,[96115634]=8.31111,[96115635]=127.787,[96115637]=103.438,[96115658]=107.437,[96115659]=8.83268,[96115660]=110.259,[96137859]=-0.450293,[96137904]=-0.438526,[96138624]=3.23356,[96141312]=49.0687,[96141316]=13.571,[96141336]=-20.9285,[96141360]=-9.72178,[96141696]=83.2817,[96141697]=43.8348,[96141698]=13.5254,[96142085]=47.7713,[96142465]=80.4358,[96142468]=19.3209,[96142848]=112.473,[96142849]=-4.87903,[96142851]=22.5289,[96142852]=22.4249,[96142853]=101.23,[96142872]=58.532,[96142877]=37.5967,[96142896]=74.3575,[96142920]=61.0039,[96143232]=129.752,[96143236]=32.1801,[96143237]=18.6868,[96143280]=-24.0301,[96143306]=27.6257,[96225867]=20.0966,[96226176]=47.7318,[96226179]=1.72964,[96280368]=-16.1225,[96280371]=-62.9897,[96281472]=39.7366,[96281473]=99.0311,[96304515]=7.35209,[96308736]=9.57714,[96309168]=22.3773,[96331776]=13.9366,[96331779]=5.66726,[96335232]=77.4971,[96335256]=8.61258,[96336384]=30.4891,[96336387]=7.58312,[96336389]=72.7045,[96336408]=2.8035,[96336768]=7.74001,[96336769]=50.9435,[96336770]=18.3215,[96336771]=79.7652,[96336772]=24.2491,[96336773]=52.3245,[96336843]=22.1104,[96364080]=-12.7627,[96364419]=0.903783,[96364464]=39.0806,[96387072]=18.0338,[96387456]=-2.89197,[96387531]=10.9519,[96390912]=79.6593,[96390914]=18.381,[96390917]=48.8299,[96391680]=22.3554,[96392064]=79.6523,[96392065]=58.008,[96392067]=9.99147,[96392068]=46.9662,[96392069]=31.2021,[96392116]=23.7889,[96392138]=-7.08286,[96392139]=26.0138,[96419712]=21.9544,[96419713]=88.5675,[96419715]=17.3049,[96419736]=29.6769,[96442752]=-2.2942,[96445824]=73.6907,[96445825]=18.9123,[96446208]=-13.7272,[96446210]=79.0846,[96446283]=32.4989,[96446284]=7.66486,[96446592]=43.6934,[96446976]=86.8449,[96446977]=54.1942,[96446978]=15.5223,[96446979]=46.9216,[96446980]=18.4226,[96446981]=50.0394,[96447027]=44.1025,[96447051]=27.2924,[96447360]=92.2948,[96447362]=56.2802,[96447363]=35.3158,[96447364]=9.13957,[96447365]=18.744,[96447411]=15.1496,[96447434]=39.6215,[96447435]=48.2749,[96447436]=26.9328,[96473090]=48.285,[96474624]=21.7654,[96474700]=39.7138,[96475008]=19.8018,[96475012]=8.81228,[96475056]=45.2746,[96475080]=25.873,[96556056]=39.1431,[96556416]=76.5355,[96556417]=37.4641,[96556418]=64.5158,[96556420]=100.846,[96556421]=5.59192,[96556467]=30.2952,[96556800]=25.064,[96556802]=-1.955,[96556803]=109.488,[96556805]=7.12431,[96556824]=184.949,[96556851]=78.3678,[96557184]=12.3405,[96557568]=96.3313,[96557573]=18.6041,[96557619]=8.80555,[96557952]=89.9215,[96557953]=8.1824,[96557955]=21.9089,[96557957]=10.7488,[96581045]=20.3151,[96584064]=93.7822,[96584065]=7.92495,[96584066]=43.3086,[96584068]=40.4105,[96584448]=87.08,[96584449]=9.36577,[96585216]=21.9147,[96585217]=6.14131,[96585219]=11.1332,[96585220]=54.4799,[96585221]=104.383,[96585240]=7.96345,[96585264]=49.4996,[96585600]=41.3759,[96585602]=78.0854,[96585603]=33.2456,[96585624]=21.6089,[96585648]=30.3654,[96585650]=41.9796,[96612096]=71.2351,[96612097]=25.4161,[96612098]=20.3671,[96612100]=60.7065,[96612101]=13.3105,[96612147]=64.796,[96613248]=77.9592,[96613249]=1.7465,[96613250]=10.0037,[96613251]=37.1202,[96613252]=13.8904,[96613299]=8.12553,[96639744]=88.7708,[96639749]=4.39498,[96640896]=80.023,[96640897]=78.6002,[96640900]=23.2295,[96640944]=23.9421,[96663936]=1.15376,[96666624]=83.0213,[96666627]=2.49675,[96666629]=60.0669,[96666648]=35.6649,[96666675]=-31.4956,[96667008]=80.1374,[96667010]=66.7674,[96667392]=96.5578,[96667393]=71.5222,[96667394]=33.4039,[96667397]=81.3603,[96667776]=42.0504,[96668160]=37.0526,[96668162]=83.4635,[96668165]=24.5953,[96668211]=49.0443,[96668544]=87.6554,[96668547]=8.88603,[96668549]=37.0013,[96668568]=15.3167,[96691584]=2.47912,[96694272]=15.9194,[96694656]=56.2503,[96694680]=26.5764,[96695428]=10.4025,[96695451]=13.4693,[96695808]=37.8618,[96695809]=28.7896,[96695810]=122.174,[96695858]=55.6503,[96695861]=16.384,[96696192]=90.2502,[96696216]=19.6095,[96696240]=38.5228,[96718872]=6.91008,[96719232]=1.50894,[96722688]=69.46,[96722690]=25.1327,[96722691]=5.75606,[96722692]=24.379,[96723072]=17.6293,[96723456]=15.9262,[96723840]=111.149,[96723841]=61.3053,[96723842]=103.607,[96723843]=5.42819,[96723844]=103.01,[96723845]=38.1268,[96723891]=18.3672,[96746880]=7.87732,[96750336]=85.8749,[96750720]=74.7319,[96751488]=136.059,[96751489]=36.3975,[96751490]=16.1571,[96751492]=14.6929,[96751493]=96.2757,[96751560]=44.582,[96774144]=-3.58412,[96777216]=72.6283,[96777218]=73.6792,[96777220]=17.7178,[96777221]=31.355,[96777600]=54.0768,[96777984]=51.6437,[96777985]=-4.80348,[96777989]=19.7534,[96778369]=29.0344,[96778370]=53.375,[96778371]=19.9972,[96778752]=75.9715,[96778753]=92.0269,[96778754]=17.6657,[96778755]=77.2572,[96778757]=38.1281,[96778803]=7.85361,[96779136]=58.4892,[96779137]=27.0141,[96779139]=49.3418,[96779140]=52.2592,[96779187]=7.61894,[96805249]=51.04,[96805297]=14.1466,[96806016]=-60.619,[96806400]=84.9811,[96806401]=23.2886,[96806402]=40.6783,[96806448]=24.0344,[96806784]=94.7325,[96806785]=18.9327,[96889728]=35.2631,[97000320]=-9.74418,[97000321]=8.60338,[97051013]=14.1786,[97054464]=39.0772,[97055620]=57.976,[97055691]=15.459,[97078656]=15.971,[97078684]=9.5285,[97078728]=12.3398,[97083264]=32.4639,[97083266]=-1.91827,[97110529]=26.8268,[97219588]=3.00459,[97220352]=109.408,[97221171]=15.6928,[97221504]=-17.0405,[97221528]=21.8929,[97247616]=-19.274,[97247617]=7.56113,[97248773]=33.6924,[97249152]=14.8192,[97275264]=9.94985,[97276800]=-0.262812,[97276801]=40.5976,[97276875]=17.6298,[97303296]=54.4728,[97304448]=50.1312,[97304496]=21.7464,[97304499]=13.6774,[97304520]=14.2664,[97330563]=102.129,[97330944]=52.5227,[97331712]=49.6254,[97359360]=91.7957,[97359770]=36.0918,[97386240]=79.9762,[97386241]=72.4458,[97386242]=60.2328,[97386243]=65.7964,[97386244]=57.9817,[97386245]=38.3625,[97387392]=106.35,[97387397]=51.7058,[97387443]=17.5283,[97387467]=22.5738,[97413888]=82.569,[97415040]=87.4363,[97415112]=17.2521,[97441152]=29.8613,[97442304]=84.4723,[97442309]=77.9218,[97442354]=17.3236,[97442355]=19.0655,[97442688]=57.0308,[97442692]=6.35199,[97542148]=6.98204,[97542528]=52.4435,[97542533]=11.9199,[97542912]=67.6193,[97542917]=72.3937,[97542987]=21.0563,[97544067]=56.3264,[97544088]=36.531,[97544139]=14.1353,[97546752]=55.7495,[97546756]=6.27814,[97547136]=74.1748,[97547137]=38.1995,[97547138]=13.3954,[97547139]=44.6047,[97547140]=10.7448,[97547160]=44.1503,[97547187]=12.9938,[97547211]=12.3307,[97547212]=13.1337,[97547520]=65.368,[97547521]=75.1119,[97547523]=7.15288,[97547524]=18.8864,[97547525]=116.565,[97547544]=45.9133,[97547571]=11.3571,[97547595]=8.98135,[97547596]=46.3445,[97547909]=5.43718,[97548288]=65.9847,[97548290]=81.7446,[97548291]=68.4401,[97548292]=57.8009,[97548672]=81.2357,[97548674]=34.0806,[97548723]=77.7689,[97548724]=28.7387,[97548747]=8.41076,[97548748]=8.65213,[97551360]=62.367,[97551744]=59.262,[97551745]=31.4393,[97551746]=20.8151,[97551747]=50.7765,[97551748]=43.4136,[97551749]=40.7732,[97551768]=21.9806,[97551820]=66.7298,[97552128]=81.8623,[97552129]=18.0629,[97552131]=27.1266,[97552132]=61.1741,[97552133]=10.6415,[97552179]=5.5462,[97552203]=69.4478,[97552204]=37.265,[97552512]=8.18854,[97552896]=45.6188,[97552897]=37.9964,[97552900]=15.5248,[97552947]=23.5139,[97553280]=60.828,[97553281]=8.74574,[97553285]=15.944,[97553355]=69.0916,[97556352]=16.6454,[97556787]=-191.087,[97557552]=-1.99388,[97557936]=-3.02495,[97557939]=-56.772,[97560576]=-9.97076,[97560627]=-96.4234,[97560629]=2.02542,[97560965]=-18.1772,[97561012]=4.09249,[97561395]=6.29001,[97561396]=-11.327,[97561776]=17.5053,[97561780]=19.449,[97562112]=-4.28941,[97562113]=5.45736,[97562160]=28.3321,[97562161]=19.5607,[97562163]=-17.0922,[97562165]=7.02396,[97562496]=55.0388,[97562497]=18.6051,[97562499]=13.274,[97562501]=38.9388,[97562544]=9.8758,[97562546]=-5.83482,[97562547]=5.76753,[97562548]=14.0641,[97562549]=5.48452,[97565616]=37.0991,[97565621]=12.723,[97565952]=-65.6239,[97565953]=-12.5492,[97565954]=1.2766,[97566000]=-39.0885,[97566001]=3.69592,[97566003]=-1.10965,[97566336]=-9.72565,[97566384]=-13.685,[97566385]=-7.7495,[97566387]=-0.314801,[97566388]=14.3634,[97566720]=-4.8062,[97566768]=-45.7443,[97566769]=-8.05632,[97566770]=3.14221,[97566771]=-19.1506,[97567104]=-62.1119,[97567105]=24.0966,[97567107]=4.84113,[97567108]=2.45698,[97567109]=-33.6083,[97567153]=-4.84459,[97567154]=-33.3775,[97567155]=-25.4512,[97567156]=-19.5454,[97567157]=-17.8327,[97567178]=7.76472,[97598208]=57.3082,[97598211]=-10.0491,[97598283]=16.601,[97599360]=73.053,[97599435]=81.2948,[97602436]=29.3749,[97602816]=69.7554,[97602817]=40.8157,[97602818]=20.0883,[97602891]=50.1809,[97603968]=91.1877,[97603970]=17.1831,[97604042]=108.88,[97604043]=79.4463,[97607427]=26.8778,[97607429]=85.9211,[97607500]=46.3886,[97608576]=82.9408,[97608651]=73.3948,[97613235]=-20.1853,[97616640]=-4.35088,[97616691]=-0.410394,[97617459]=28.2947,[97617792]=12.2488,[97617796]=2.61322,[97617843]=8.55533,[97617867]=2.4181,[97621248]=-15.7549,[97621249]=0.964682,[97621299]=8.22835,[97621323]=-41.4567,[97622400]=11.1964,[97622402]=-21.4644,[97622405]=12.4762,[97622448]=-29.4744,[97622449]=10.9637,[97622451]=-6.71786,[97622452]=3.77211,[97622474]=-19.5569,[97622476]=1.19943,[97653120]=79.3144,[97653168]=6.13423,[97653171]=-10.6579,[97653195]=45.7494,[97653504]=96.5652,[97653509]=16.9454,[97653533]=8.31815,[97653555]=50.889,[97653556]=23.0636,[97653579]=66.8407,[97653939]=9.21061,[97654274]=12.0553,[97654323]=6.90888,[97654656]=150.211,[97654658]=6.86365,[97654680]=9.79306,[97654682]=54.9747,[97654707]=55.5064,[97654730]=27.9246,[97654731]=106.513,[97657344]=16.5833,[97657728]=74.9705,[97657731]=39.9641,[97657778]=-1.15519,[97657779]=52.778,[97657803]=59.5544,[97658112]=109.278,[97658113]=42.0676,[97658114]=20.782,[97658115]=34.2223,[97658117]=81.7108,[97658136]=89.9994,[97658138]=45.3022,[97658139]=35.3013,[97658163]=93.2683,[97658165]=31.255,[97658186]=-2.85797,[97658187]=82.4742,[97658188]=31.0899,[97658496]=27.7516,[97658880]=98.3044,[97658881]=48.2508,[97658882]=31.0324,[97658884]=73.5978,[97658885]=48.118,[97658905]=149.413,[97658930]=10.9208,[97658931]=61.0977,[97658955]=91.3006,[97659264]=121.223,[97659265]=84.5287,[97659266]=103.99,[97659267]=64.6343,[97659268]=80.7891,[97659269]=35.4049,[97659288]=103.009,[97659292]=28.0961,[97659313]=61.9298,[97659314]=115.24,[97659315]=98.6749,[97659316]=48.8962,[97659317]=64.7611,[97659338]=136.413,[97659339]=129.955,[97661952]=70.0841,[97662336]=100.816,[97662360]=103.408,[97662365]=9.73013,[97662386]=40.2647,[97662387]=48.0396,[97662410]=6.7737,[97662411]=40.5869,[97662720]=84.9479,[97662722]=5.83713,[97662723]=55.4018,[97662724]=33.8959,[97662725]=20.3858,[97662744]=53.7426,[97662747]=47.3731,[97662771]=75.9535,[97662772]=60.6333,[97662773]=50.4688,[97662794]=26.7326,[97662795]=85.2822,[97662796]=9.373,[97663104]=11.2458,[97663128]=11.0243,[97663488]=74.6717,[97663490]=43.3874,[97663491]=13.4359,[97663512]=36.4639,[97663539]=50.2201,[97663563]=21.1423,[97663872]=86.7851,[97663877]=56.2156,[97663896]=94.5743,[97663897]=41.1766,[97663899]=41.123,[97663920]=34.2465,[97663921]=21.1624,[97663923]=60.107,[97663924]=35.6176,[97663925]=61.065,[97663946]=137.755,[97663947]=82.6277,[97667352]=15.2992,[97667356]=-43.7473,[97667379]=107.878,[97667403]=-11.5835,[97667712]=-15.4044,[97667762]=3.64369,[97668096]=12.2364,[97668120]=0.994485,[97668144]=16.2442,[97668146]=-21.3565,[97668147]=-8.07919,[97668172]=32.6104,[97668480]=31.8836,[97668484]=21.9924,[97668485]=24.436,[97668504]=22.6513,[97668507]=34.4088,[97668528]=0.474359,[97668531]=35.1045,[97668554]=10.4901,[97668555]=-11.1803,[97671192]=-63.2007,[97671552]=28.1549,[97671603]=-7.64135,[97671604]=-28.0164,[97671628]=11.4689,[97671936]=36.4818,[97671937]=25.4293,[97671939]=6.62995,[97671940]=10.3306,[97671960]=14.9339,[97671984]=39.7583,[97671986]=0.433645,[97671987]=6.32025,[97671988]=11.748,[97672010]=-33.0622,[97672011]=-16.0172,[97672012]=45.3636,[97672320]=16.492,[97672368]=20.5222,[97672370]=11.3288,[97672395]=7.38771,[97672704]=34.7875,[97672705]=10.7703,[97672755]=21.845,[97672757]=-114.402,[97672779]=4.95434,[97673088]=56.5812,[97673089]=54.3734,[97673090]=90.8215,[97673091]=14.3411,[97673092]=3.34862,[97673093]=10.7059,[97673112]=69.9376,[97673114]=13.2143,[97673136]=14.2253,[97673138]=16.0869,[97673139]=9.99631,[97673140]=11.9065,[97673141]=19.0225,[97673162]=58.6716,[97673163]=43.3831,[97675825]=7.94099,[97676208]=19.4043,[97676210]=13.0472,[97676211]=-33.1999,[97676234]=4.48561,[97676235]=27.8247,[97676544]=42.4182,[97676545]=11.087,[97676546]=40.736,[97676547]=1.03871,[97676548]=25.8737,[97676549]=24.3349,[97676568]=39.8271,[97676595]=-22.2481,[97676596]=-6.49087,[97676619]=40.7096,[97676928]=-25.9337,[97676929]=8.75649,[97676932]=0.739694,[97676952]=2.98582,[97676976]=-34.7711,[97676977]=-68.956,[97676978]=10.8608,[97677003]=4.22093,[97677312]=8.0186,[97677313]=25.0831,[97677315]=8.42149,[97677360]=-43.5096,[97677363]=-33.9814,[97677364]=10.4893,[97677386]=29.9179,[97677696]=42.8474,[97677697]=41.4576,[97677698]=80.3912,[97677699]=29.4911,[97677700]=30.4175,[97677701]=49.7863,[97677720]=39.8809,[97677722]=3.6178,[97677724]=-2.74601,[97677744]=5.30103,[97677745]=13.0788,[97677747]=1.74591,[97677748]=10.079,[97677749]=23.6586,[97677770]=47.9671,[97677771]=21.9599,[97699584]=24.1632,[97699585]=3.31696,[97700736]=27.6274,[97700740]=54.191,[97700741]=5.37222,[97705344]=28.5696,[97705348]=7.24213,[97705392]=4.86547,[97708416]=56.0871,[97708800]=94.7332,[97708803]=4.48635,[97708824]=52.9271,[97708851]=77.4885,[97708875]=93.772,[97708876]=5.13037,[97709952]=10.4463,[97710000]=23.3944,[97710002]=133.902,[97710003]=139.186,[97710004]=8.71827,[97710005]=9.14624,[97710028]=24.9166,[97713408]=94.9197,[97713409]=46.1624,[97713411]=87.5125,[97713412]=58.7099,[97713432]=64.32,[97713435]=10.0475,[97713456]=17.4775,[97713459]=96.6854,[97713461]=24.9814,[97713483]=92.0146,[97713484]=14.1442,[97714560]=143.127,[97714562]=4.17001,[97714565]=41.0024,[97714584]=109.746,[97714589]=23.5316,[97714608]=98.8215,[97714609]=84.1844,[97714610]=125.846,[97714611]=120.15,[97714612]=56.4599,[97714613]=58.4775,[97714634]=19.604,[97714635]=106.114,[97714636]=49.6948,[97717635]=19.2547,[97718016]=116.969,[97718017]=23.5117,[97718019]=8.42959,[97718020]=31.4277,[97718040]=118.764,[97718041]=27.2113,[97718067]=97.0322,[97718090]=-5.74345,[97718091]=79.5707,[97719168]=99.4542,[97719169]=96.9107,[97719171]=53.3289,[97719172]=17.8176,[97719192]=84.8657,[97719216]=27.9522,[97719217]=77.7724,[97719218]=23.0213,[97719219]=94.2512,[97719221]=25.9379,[97719242]=43.6221,[97719243]=63.5301,[97722672]=0.739544,[97722675]=-5.92012,[97722699]=7.97196,[97722700]=0.758241,[97723778]=-36.0126,[97723781]=8.9873,[97723824]=17.3948,[97723827]=-51.1701,[97723850]=19.3972,[97723851]=-15.9541,[97723852]=-0.418376,[97727232]=8.00077,[97727233]=38.8192,[97727237]=11.5628,[97727256]=-3.72404,[97727280]=40.831,[97727283]=13.9512,[97727284]=5.16494,[97727306]=-11.9793,[97727307]=13.7689,[97727308]=11.2614,[97728384]=44.3389,[97728385]=26.3483,[97728386]=36.0316,[97728408]=48.7143,[97728432]=33.5297,[97728433]=-14.4,[97728434]=2.91437,[97728435]=5.48703,[97728436]=23.7951,[97728437]=0.426864,[97728458]=-23.9426,[97728459]=18.0517,[97728460]=8.58487,[97731840]=7.68473,[97731843]=14.4821,[97731845]=5.48724,[97731864]=21.1631,[97731889]=22.0597,[97731890]=-8.08349,[97731891]=-5.02772,[97731892]=-2.18478,[97731893]=11.1979,[97731914]=-32.3355,[97731915]=-0.578955,[97731916]=-42.9451,[97732992]=13.9189,[97732994]=20.8396,[97733016]=33.1745,[97733018]=-16.4747,[97733040]=57.172,[97733041]=12.8519,[97733042]=-11.589,[97733043]=6.14259,[97733044]=-3.77832,[97733045]=-17.931,[97733066]=15.3921,[97733067]=7.60922,[97733068]=3.08078,[97750344]=35.5746,[97751424]=23.2711,[97751472]=18.523,[97754880]=45.6932,[97754904]=47.8389,[97754908]=11.0182,[97754928]=70.0275,[97756032]=87.1026,[97756033]=14.0701,[97756035]=12.1562,[97756037]=47.1073,[97756056]=91.3115,[97756080]=65.6661,[97756084]=8.64068,[97756104]=13.6599,[97759488]=62.9448,[97759512]=65.1762,[97759536]=2.51136,[97760640]=39.8818,[97760641]=72.5039,[97760642]=23.9243,[97760643]=3.3031,[97760644]=9.53499,[97760645]=67.4419,[97760664]=48.1717,[97760666]=7.722,[97760688]=63.809,[97760692]=0.803344,[97760693]=14.3186,[97760712]=50.929,[97760713]=27.9199,[97760715]=21.6188,[97763328]=55.651,[97763332]=68.9731,[97763712]=60.0065,[97763715]=9.94359,[97763716]=14.2909,[97763717]=8.93866,[97764096]=43.3742,[97764147]=8.86126,[97764480]=95.5857,[97764868]=57.8164,[97764869]=11.1382,[97765251]=64.3114,[97765253]=5.32446,[97765323]=27.6551,[97767936]=79.527,[97768320]=115.086,[97768321]=30.0961,[97768322]=44.1112,[97768323]=-6.90837,[97768344]=108.021,[97768371]=47.2153,[97768394]=12.5863,[97768395]=45.4156,[97768704]=82.9599,[97768705]=21.2337,[97768707]=5.27533,[97768708]=9.50059,[97768779]=33.7091,[97769088]=64.4933,[97769472]=107.948,[97769474]=101.026,[97769475]=109.109,[97769476]=92.6038,[97769477]=2.5182,[97769547]=40.0351,[97769856]=123.994,[97769857]=7.52532,[97769859]=28.2017,[97769860]=85.0345,[97769861]=19.6679,[97769907]=28.9561,[97769930]=57.711,[97772544]=50.0886,[97772545]=40.2703,[97772546]=7.73941,[97772548]=119.478,[97772928]=93.8387,[97772929]=124.94,[97772931]=43.9689,[97772933]=64.1922,[97772952]=48.3147,[97772957]=72.7096,[97772979]=41.4539,[97773003]=4.76043,[97773312]=132.206,[97773313]=41.2456,[97773316]=112.38,[97773317]=62.2234,[97773336]=22.1036,[97773363]=1.64869,[97773387]=19.4702,[97773700]=7.99725,[97774080]=85.3722,[97774081]=4.55529,[97774131]=130.276,[97774155]=8.38859,[97774464]=78.4168,[97774468]=23.9525,[97774488]=40.3232,[97774539]=15.7101,[97777152]=-25.3452,[97777920]=61.3483,[97777995]=11.8636,[97778304]=-11.7709,[97778308]=-0.673954,[97778688]=22.021,[97779072]=12.974,[97779074]=-0.903387,[97779076]=8.30999,[97779120]=16.5583,[97779125]=8.28617,[97781760]=10.7479,[97781765]=3.66681,[97781784]=7.86485,[97782144]=10.3266,[97782146]=32.226,[97782149]=12.5884,[97782195]=-15.5407,[97782528]=30.7993,[97782529]=-1.2014,[97782530]=-7.84747,[97782531]=6.42322,[97782532]=-10.2833,[97782577]=-0.407483,[97782579]=-17.3612,[97782580]=-19.8439,[97782603]=19.6189,[97782913]=10.1491,[97782914]=21.8223,[97782915]=27.5322,[97782916]=11.9299,[97782917]=62.7538,[97782960]=14.1824,[97783296]=37.5592,[97783297]=43.4449,[97783320]=27.7649,[97783344]=12.2253,[97783345]=-21.1033,[97783346]=7.37685,[97783347]=-12.1166,[97783370]=-27.501,[97783371]=48.3088,[97783680]=24.9109,[97783681]=-11.2015,[97783682]=-4.79139,[97783684]=5.4473,[97783685]=34.6331,[97783728]=-17.6839,[97783729]=-6.91085,[97783730]=-1.29692,[97783731]=0.193376,[97783732]=4.70936,[97783733]=12.3404,[97783754]=0.948342,[97783755]=19.4837,[97783756]=16.8146,[97786443]=-67.9741,[97786752]=20.939,[97786753]=14.148,[97786755]=-0.297538,[97786803]=38.3585,[97786827]=3.4951,[97787136]=18.5904,[97787137]=-1.92224,[97787138]=5.71559,[97787139]=4.71494,[97787140]=2.65054,[97787141]=15.0933,[97787160]=-0.488701,[97787161]=-3.23329,[97787162]=2.38617,[97787187]=33.3317,[97787189]=-42.8397,[97787210]=-33.1589,[97787211]=19.6586,[97787212]=-40.277,[97787520]=1.31699,[97787521]=22.7834,[97787522]=17.8829,[97787524]=40.8054,[97787525]=26.8033,[97787571]=27.7764,[97787595]=0.208712,[97787904]=16.9946,[97787906]=6.02916,[97787907]=1.74461,[97787908]=22.8438,[97787909]=32.9691,[97787928]=13.0621,[97787952]=-8.76542,[97787953]=-22.2625,[97787954]=-3.28979,[97787955]=-25.8802,[97787956]=-24.838,[97787957]=1.61143,[97787979]=13.3951,[97788288]=29.6732,[97788289]=26.1746,[97788290]=30.0187,[97788291]=20.519,[97788292]=20.4574,[97788293]=20.4376,[97788312]=13.7184,[97788336]=-18.1351,[97788337]=-12.5848,[97788338]=37.2545,[97788339]=21.3266,[97788340]=22.7719,[97788341]=14.6231,[97788362]=-28.1421,[97788363]=20.8627,[97788364]=-7.41508,[97806338]=29.9751,[97809408]=2.16164,[97809412]=-8.48637,[97809792]=13.9198,[97809796]=9.35235,[97810944]=52.3385,[97810948]=61.6547,[97811328]=11.4599,[97814400]=10.2884,[97814402]=21.1342,[97814784]=2.57723,[97814785]=7.4943,[97815168]=-0.819877,[97815552]=16.7053,[97815625]=1.97522,[97815936]=71.007,[97815938]=17.153,[97874304]=48.0902,[97874308]=26.7545,[97874688]=80.4535,[97874712]=73.1535,[97874763]=14.9419,[97874764]=9.95193,[97875460]=27.7339,[97875843]=28.2393,[97875914]=4.23244,[97878528]=30.3888,[97878912]=104.36,[97878913]=4.87852,[97878915]=10.861,[97878916]=5.27447,[97878936]=13.7147,[97878987]=7.04688,[97879296]=89.2076,[97879299]=3.01895,[97879347]=33.3638,[97879371]=39.2093,[97879682]=47.0083,[97880064]=50.0901,[97880065]=67.049,[97880066]=63.3111,[97880067]=35.8212,[97880139]=25.9158,[97880448]=102.115,[97880452]=16.5721,[97880472]=22.8011,[97880477]=6.80377,[97880497]=10.9049,[97880523]=6.40862,[97883136]=74.4458,[97883138]=21.0081,[97883520]=68.5998,[97883521]=19.6434,[97883522]=35.5662,[97883523]=64.7569,[97883524]=5.54473,[97883525]=24.0444,[97883544]=72.477,[97883904]=89.1147,[97883905]=47.375,[97883907]=10.8829,[97883908]=25.3155,[97883952]=34.1158,[97883978]=2.29074,[97883980]=53.9168,[97884292]=10.248,[97884672]=57.8901,[97884674]=38.3997,[97884677]=16.2523,[97884699]=8.72237,[97884747]=5.56721,[97885056]=62.2349,[97885059]=7.51167,[97885130]=42.3915,[97888512]=125.139,[97889331]=-8.8214,[97889712]=3.4591,[97889716]=-116.854,[97892403]=-13.0813,[97892736]=-3.55648,[97892787]=4.17154,[97893171]=-9.84331,[97893555]=-11.0089,[97893889]=17.8346,[97893936]=15.929,[97893939]=2.47032,[97893963]=6.97047,[97894272]=15.1565,[97894273]=8.80373,[97894322]=-19.2651,[97894323]=11.1721,[97894325]=36.7725,[97897344]=2.8204,[97897776]=18.4905,[97897777]=-25.4885,[97897779]=-33.0652,[97898163]=17.9363,[97898164]=17.4431,[97898165]=-14.7976,[97898496]=9.27576,[97898497]=11.6046,[97898498]=5.00977,[97898544]=5.11087,[97898547]=2.27964,[97898549]=-55.8084,[97898880]=-25.3452,[97898928]=-2.0182,[97898929]=5.76146,[97898930]=-40.3882,[97898931]=1.86519,[97898932]=-12.9193,[97929600]=-22.6775,[97929984]=76.6819,[97929987]=5.02139,[97930059]=42.7055,[97931136]=129.76,[97931212]=3.93379,[97934208]=24.1164,[97934592]=105.541,[97934595]=32.0235,[97934667]=16.6468,[97935744]=127.988,[97935745]=31.1653,[97935747]=8.67235,[97935749]=20.2576,[97939200]=92.742,[97939201]=17.53,[97939203]=23.427,[97939204]=62.4876,[97940352]=66.1173,[97940353]=38.6232,[97940355]=34.8852,[97940427]=30.2879,[97940428]=117.934,[97944960]=-66.2423,[97945011]=-67.6335,[97948416]=2.57175,[97948467]=-108.969,[97948491]=-3.8993,[97949570]=16.6923,[97949573]=7.98565,[97949619]=6.78087,[97953024]=5.86613,[97954177]=26.1202,[97954224]=15.2188,[97954252]=5.74369,[97984896]=100.35,[97984947]=29.9751,[97985280]=96.3235,[97985331]=57.6842,[97985355]=52.4592,[97986048]=46.8692,[97986053]=55.5857,[97986123]=43.0742,[97986432]=56.1034,[97986456]=55.2878,[97986458]=96.0657,[97986459]=17.5618,[97986482]=11.2781,[97986485]=64.3126,[97986506]=1.85052,[97986507]=50.3589,[97989195]=22.8341,[97989504]=78.4197,[97989508]=43.1567,[97989532]=74.1351,[97989578]=21.646,[97989579]=80.8267,[97989888]=97.6101,[97989890]=23.4467,[97989891]=59.2097,[97989892]=51.5411,[97989893]=37.7895,[97989912]=62.8404,[97989913]=22.1944,[97989937]=44.5734,[97989939]=94.0418,[97989941]=19.8349,[97989962]=13.5947,[97989963]=78.0364,[97989964]=63.1383,[97990273]=25.0584,[97990656]=87.0805,[97990659]=36.8721,[97990681]=21.4209,[97990707]=35.8065,[97990731]=39.3768,[97991040]=82.5252,[97991042]=113.341,[97991043]=32.4563,[97991064]=89.6714,[97991067]=79.5927,[97991068]=48.857,[97991069]=4.34432,[97991088]=121.37,[97991089]=67.3599,[97991090]=22.7107,[97991091]=94.2243,[97991092]=39.0805,[97991093]=20.279,[97991115]=103.501,[97991116]=65.1992,[97993728]=30.8251,[97993729]=26.627,[97994112]=58.347,[97994160]=17.7003,[97994163]=122.127,[97994186]=-13.3016,[97994187]=28.6236,[97994496]=77.2258,[97994497]=31.0132,[97994498]=4.20851,[97994499]=37.9994,[97994500]=27.7943,[97994501]=71.9977,[97994520]=67.5565,[97994524]=17.6907,[97994544]=9.45802,[97994545]=9.91184,[97994546]=34.7425,[97994547]=90.885,[97994570]=43.4663,[97994571]=95.5743,[97994572]=35.879,[97995264]=34.4769,[97995266]=88.963,[97995288]=27.3938,[97995315]=12.925,[97995338]=36.5565,[97995339]=30.2821,[97995648]=67.7701,[97995649]=36.6073,[97995652]=13.3785,[97995672]=59.105,[97995674]=27.1878,[97995699]=41.5386,[97995701]=111.993,[97995723]=71.9736,[97995724]=32.2583,[97998720]=-32.4892,[97998771]=-15.7793,[97999104]=2.27087,[97999130]=-25.3141,[97999154]=1.6962,[97999179]=-6.85559,[97999488]=16.4958,[97999872]=4.40543,[97999920]=-9.01675,[97999925]=1.33734,[97999947]=7.90742,[98000256]=121.212,[98000258]=-34.3504,[98000260]=27.3899,[98000280]=13.671,[98000283]=15.2855,[98000307]=-15.7282,[98000330]=48.9944,[98000331]=-5.76936,[98000332]=-12.0497,[98002995]=25.216,[98003328]=-40.2501,[98003333]=27.6712,[98003376]=-17.4238,[98003377]=24.6114,[98003379]=7.66232,[98003403]=24.9612,[98003712]=12.9545,[98003713]=46.4863,[98003715]=27.872,[98003736]=13.6213,[98003761]=49.6696,[98003763]=-23.5977,[98003765]=5.25344,[98003787]=38.4282,[98003788]=17.3781,[98004147]=-9.42117,[98004171]=10.771,[98004481]=45.1798,[98004485]=16.0029,[98004528]=-16.3992,[98004529]=28.2037,[98004531]=32.372,[98004533]=26.2371,[98004554]=9.04085,[98004555]=29.0635,[98004864]=57.3583,[98004866]=33.5519,[98004869]=39.1507,[98004888]=31.7184,[98004893]=34.9353,[98004912]=27.3454,[98004914]=8.4736,[98004915]=15.3708,[98004916]=16.0761,[98004917]=11.2441,[98004939]=34.1407,[98007603]=36.8681,[98007936]=35.2839,[98007985]=32.4795,[98007987]=-10.3455,[98008320]=1.25537,[98008321]=-3.63547,[98008324]=6.50655,[98008325]=19.6237,[98008345]=15.9873,[98008349]=12.8312,[98008368]=10.4237,[98008369]=-15.5023,[98008370]=29.0427,[98008371]=-17.29,[98008372]=-25.4502,[98008373]=-0.968562,[98008394]=29.9191,[98008395]=-13.0438,[98008396]=-6.04535,[98008708]=-2.19419,[98008752]=53.3845,[98008753]=11.5925,[98008755]=14.9722,[98009088]=1.94107,[98009089]=4.07816,[98009092]=14.0654,[98009093]=11.0407,[98009112]=11.2957,[98009136]=-22.1843,[98009139]=7.52358,[98009140]=8.18117,[98009141]=-5.03659,[98009163]=-18.095,[98009164]=37.1394,[98009472]=17.3564,[98009475]=16.0823,[98009476]=21.8727,[98009496]=88.4213,[98009500]=11.2304,[98009520]=31.7624,[98009521]=35.9011,[98009522]=23.0894,[98009523]=34.3299,[98009525]=7.54138,[98009546]=9.44533,[98009547]=14.6253,[98027976]=16.7517,[98031361]=-0.181297,[98031432]=27.8786,[98031433]=8.57612,[98032512]=1.92233,[98032584]=4.47304,[98035968]=7.17704,[98035973]=-0.531716,[98036041]=6.99185,[98036789]=-14.1409,[98037121]=-1.78631,[98037122]=21.8351,[98037173]=0.937112,[98040197]=33.9358,[98040576]=84.6655,[98040650]=6.65764,[98041728]=73.068,[98041732]=19.5222,[98041752]=24.1724,[98041754]=57.0796,[98041779]=25.2752,[98041781]=12.6528,[98041802]=11.6816,[98041803]=79.1585,[98045184]=117.266,[98045186]=9.76926,[98045187]=44.104,[98045208]=41.3986,[98045235]=73.8336,[98045259]=71.7718,[98046336]=127.526,[98046337]=64.8713,[98046339]=9.34664,[98046341]=81.7335,[98046360]=102.572,[98046384]=95.5474,[98046387]=116.687,[98046388]=71.3402,[98046389]=7.26011,[98046411]=114.63,[98046412]=40.0131,[98049792]=78.6925,[98049795]=21.095,[98049796]=19.0494,[98049797]=25.5182,[98049816]=105.688,[98049819]=81.9126,[98049843]=58.6208,[98049845]=55.2421,[98049866]=12.9135,[98049867]=68.5273,[98049868]=39.1479,[98050635]=10.7673,[98050944]=75.593,[98050945]=23.9914,[98050949]=10.1205,[98050968]=41.4207,[98050969]=19.4171,[98050994]=14.3434,[98050995]=71.0161,[98050997]=8.03795,[98051018]=9.02058,[98051019]=72.2584,[98051020]=73.9002,[98054402]=-53.8839,[98054451]=-45.1325,[98054475]=-76.2343,[98055552]=4.04058,[98055556]=-10.8498,[98055581]=-22.207,[98055600]=-37.3239,[98055603]=4.42572,[98055626]=-50.4582,[98055627]=-87.9892,[98055628]=31.5965,[98059008]=1.67043,[98059009]=-7.51672,[98059010]=-64.0463,[98059012]=-5.47174,[98059013]=2.80837,[98059032]=8.91274,[98059057]=-19.5557,[98059059]=-82.8095,[98059061]=33.023,[98059082]=-35.2817,[98059083]=-0.78429,[98059084]=-22.2441,[98059392]=5.52,[98060160]=21.3672,[98060163]=0.697762,[98060165]=50.2178,[98060184]=69.0499,[98060208]=-33.2429,[98060209]=28.133,[98060210]=-31.6316,[98060211]=-10.556,[98060212]=-17.7066,[98060213]=-53.9191,[98060234]=31.9477,[98060235]=32.8041,[98060236]=3.32869,[98063283]=-3.06633,[98063616]=26.6846,[98063621]=3.82146,[98063641]=-8.88543,[98063642]=1.94242,[98063665]=8.43357,[98063666]=-0.348464,[98063667]=-46.2069,[98063668]=7.14625,[98063669]=-14.2766,[98063690]=-67.0883,[98063691]=6.27107,[98063692]=-43.9951,[98064000]=17.388,[98064459]=-9.74089,[98064768]=25.9013,[98064770]=-48.5241,[98064773]=-11.5576,[98064792]=-11.7186,[98064793]=6.54777,[98064794]=2.87323,[98064796]=1.69777,[98064816]=-11.9168,[98064817]=-27.9138,[98064818]=-16.0003,[98064819]=-14.9215,[98064821]=13.3955,[98064842]=-9.62469,[98064843]=1.74092,[98064844]=-9.60517,[98065995]=29.2176,[98083200]=33.2756,[98083248]=42.2036,[98086728]=8.99992,[98087808]=33.4171,[98087809]=5.03176,[98087835]=24.3431,[98087856]=75.659,[98087880]=59.3328,[98091264]=30.7695,[98091336]=64.3406,[98092416]=63.8484,[98092464]=20.3357,[98092466]=-5.76676,[98092488]=30.6313,[98092490]=84.6199,[98092491]=23.3987,[98095488]=86.7739,[98095493]=28.5119,[98095872]=81.1939,[98095875]=6.74024,[98096640]=113.971,[98096643]=22.1074,[98096664]=35.2602,[98097024]=27.8368,[98097026]=99.9465,[98097029]=14.5794,[98097099]=5.11296,[98099712]=90.3914,[98099717]=45.3723,[98100096]=98.1183,[98100097]=12.3348,[98100098]=43.7873,[98100099]=54.1575,[98100100]=-11.0368,[98100101]=4.16509,[98100120]=39.5946,[98100123]=3.69435,[98100171]=74.2831,[98100480]=114.593,[98100481]=33.4852,[98100484]=78.0839,[98100504]=27.2752,[98100864]=19.5752,[98100865]=49.6453,[98100867]=9.50453,[98100938]=43.5049,[98101248]=102.245,[98101249]=71.8536,[98101251]=46.178,[98101252]=9.03667,[98101253]=90.984,[98101272]=51.9522,[98101299]=25.0475,[98101632]=81.3084,[98101637]=50.0319,[98101656]=17.6571,[98101707]=53.3238,[98104320]=-39.6517,[98104321]=46.275,[98104348]=40.5835,[98104704]=99.561,[98104708]=37.9445,[98104728]=67.2413,[98104779]=39.0723,[98105088]=105.703,[98105089]=23.9502,[98105091]=1.70683,[98105092]=4.06878,[98105139]=11.5382,[98105163]=53.5026,[98105164]=15.9297,[98105472]=14.6871,[98105856]=65.1431,[98105858]=-11.3817,[98105859]=60.377,[98105907]=39.9985,[98105909]=53.1319,[98105931]=73.3734,[98106240]=62.1033,[98106241]=96.0415,[98106242]=38.2354,[98106244]=57.0245,[98106245]=40.436,[98106265]=22.9676,[98106316]=79.0036,[98109312]=-23.5091,[98109317]=40.0524,[98109363]=62.1542,[98109364]=4.30764,[98109696]=10.5981,[98109698]=5.94597,[98109744]=-57.4786,[98109747]=-103.246,[98109749]=-75.5461,[98110080]=2.96227,[98110464]=23.9821,[98110469]=-7.43286,[98110539]=-9.0095,[98110850]=23.1588,[98110852]=-11.6476,[98110899]=5.16321,[98110901]=0.205803,[98110922]=9.75733,[98110924]=27.3236,[98113536]=2.82275,[98113537]=-14.4814,[98113587]=-6.90955,[98113589]=6.10477,[98113920]=-8.43599,[98113922]=17.3744,[98113925]=-43.1379,[98113971]=-37.4661,[98113973]=6.07136,[98113994]=-73.3042,[98113995]=-38.0177,[98114304]=-16.1597,[98114306]=-15.1702,[98114307]=22.3877,[98114308]=6.98062,[98114309]=-7.48512,[98114328]=4.58722,[98114352]=-14.4876,[98114353]=13.8198,[98114355]=-11.9909,[98114356]=7.74226,[98114378]=-40.6902,[98114379]=9.69136,[98114380]=28.2448,[98114688]=40.2332,[98114690]=-2.04469,[98114692]=16.7864,[98114738]=6.89369,[98114739]=8.17947,[98114762]=3.68136,[98115072]=42.0305,[98115073]=28.0043,[98115074]=74.1058,[98115075]=-2.98762,[98115096]=-23.6525,[98115097]=0.0231753,[98115120]=7.17178,[98115123]=-23.9975,[98115146]=23.8037,[98115456]=15.5494,[98115457]=6.7956,[98115458]=-44.9296,[98115459]=6.10186,[98115460]=-6.34929,[98115461]=30.4747,[98115504]=12.2545,[98115505]=-6.09353,[98115506]=-53.9865,[98115507]=29.3176,[98115508]=5.97703,[98115530]=30.639,[98115531]=24.273,[98115532]=22.5431,[98118144]=-45.4473,[98118193]=-8.67279,[98118195]=-68.5239,[98118219]=-81.0633,[98118528]=16.355,[98118529]=12.8938,[98118531]=3.87443,[98118532]=6.44942,[98118533]=3.77617,[98118552]=13.2781,[98118579]=18.432,[98118580]=19.7694,[98118603]=-15.2886,[98118604]=19.3287,[98118912]=3.27008,[98118913]=-11.4856,[98118914]=-8.91664,[98118915]=3.4723,[98118916]=1.58794,[98118961]=-20.6757,[98118963]=-5.93035,[98118964]=8.83005,[98118965]=-16.6592,[98118986]=5.71185,[98118987]=37.6223,[98118988]=19.3948,[98119296]=20.5993,[98119297]=-19.349,[98119344]=-13.0728,[98119345]=29.549,[98119370]=14.6299,[98119371]=-1.94809,[98119372]=-51.0152,[98119680]=-16.587,[98119681]=-38.003,[98119682]=-6.69489,[98119683]=7.77664,[98119684]=26.1417,[98119729]=13.5278,[98119731]=1.37291,[98119754]=-2.33635,[98119755]=-23.48,[98119756]=-29.7419,[98120064]=-9.85406,[98120065]=22.5494,[98120066]=6.74833,[98120067]=-18.9169,[98120068]=10.7794,[98120069]=19.9917,[98120112]=-20.231,[98120113]=-14.7905,[98120115]=-12.9208,[98120116]=9.1805,[98120117]=-44.1389,[98120138]=-3.47296,[98120139]=16.4778,[98120140]=12.4448,[98138112]=1.72126,[98138184]=-10.6044,[98138496]=32.6675,[98138570]=41.33,[98141568]=3.68462,[98141640]=-19.5002,[98141955]=-2.9434,[98142024]=69.9354,[98142025]=20.6271,[98142336]=31.8913,[98142408]=40.381,[98142720]=25.013,[98142721]=53.2737,[98142744]=2.5142,[98142792]=72.3444,[98143104]=10.6212,[98143105]=36.5827,[98143181]=52.9273,[98146176]=83.2786,[98146248]=-21.2274,[98146560]=13.9735,[98146564]=-1.22431,[98146632]=45.8777,[98146635]=16.5536,[98146637]=8.58293,[98146944]=-11.5332,[98146945]=9.34621,[98146992]=-4.01055,[98147016]=2.92979,[98147329]=42.9583,[98147352]=20.2389,[98147378]=3.0875,[98147400]=53.3796,[98147402]=-2.3744,[98147712]=-10.4112,[98147713]=7.31242,[98147715]=0.924673,[98147717]=16.4594,[98147784]=29.6853,[98147788]=5.18983,[98147789]=12.4302,[98155776]=8.87753,[98207232]=5.28387,[98210304]=28.063,[98210688]=78.5611,[98210692]=14.3245,[98210693]=14.0376,[98211072]=15.5,[98211075]=15.5416,[98211456]=9.32749,[98211840]=53.2709,[98211845]=79.5822,[98212224]=10.3625,[98214912]=20.7894,[98215296]=107.772,[98215299]=17.3235,[98216450]=44.2509,[98216452]=7.93382,[98220288]=-17.1222,[98220723]=6.18204,[98220747]=4.76165,[98221056]=2.85311,[98221107]=-20.1095,[98221445]=9.84699,[98224563]=-9.96515,[98224896]=7.34007,[98224901]=3.5562,[98224925]=-7.116,[98225280]=-4.43256,[98225665]=13.2495,[98225666]=4.32127,[98225669]=12.9252,[98225714]=24.7236,[98225739]=21.0568,[98225740]=3.935,[98226048]=23.6379,[98226050]=-13.2326,[98226097]=15.8996,[98226100]=4.81645,[98226124]=6.4027,[98229120]=23.6364,[98229171]=4.74186,[98229505]=28.3762,[98229555]=39.2297,[98229580]=26.8605,[98229888]=-39.0425,[98230274]=-26.6979,[98230275]=-44.0596,[98230321]=-21.743,[98230323]=3.81194,[98230657]=19.4329,[98230659]=-0.0279769,[98230660]=-9.8903,[98230704]=-6.03586,[98230705]=-23.5223,[98230707]=-41.1017,[98230709]=4.45673,[98261760]=6.00986,[98266368]=55.3266,[98266371]=24.822,[98266373]=38.468,[98267520]=16.6864,[98267525]=10.5518,[98270976]=186.302,[98271744]=37.1124,[98275584]=-57.7246,[98276740]=-54.2086,[98280243]=-1.3356,[98280268]=-8.52594,[98281344]=13.195,[98281345]=-3.72683,[98281349]=-20.0607,[98281395]=15.0803,[98281419]=4.73547,[98284800]=-24.7358,[98284851]=9.96173,[98284875]=0.245627,[98285954]=0.629797,[98285957]=57.8795,[98286000]=1.47321,[98286001]=-10.4132,[98286003]=5.75433,[98286026]=1.47195,[98286027]=-2.60365,[98286028]=0.735082,[98316672]=27.1169,[98317056]=8.61679,[98317826]=5.53103,[98320896]=5.02426,[98321280]=60.1273,[98321283]=0.939944,[98321284]=39.3387,[98321285]=72.7277,[98321665]=26.1296,[98321668]=8.50115,[98321669]=16.0219,[98322432]=71.5675,[98322437]=9.10577,[98325507]=59.425,[98325888]=86.2627,[98325889]=34.708,[98325891]=16.9562,[98325893]=12.4616,[98326272]=41.6467,[98326273]=33.7457,[98326656]=22.4861,[98327040]=72.0921,[98327115]=10.3606,[98327424]=30.8557,[98330880]=-70.4685,[98331264]=12.2093,[98331648]=-11.292,[98332032]=36.1039,[98332033]=11.9202,[98332107]=38.3143,[98334720]=8.84443,[98334722]=-15.2177,[98335104]=27.3918,[98335109]=7.47462,[98335490]=-23.2066,[98335492]=1.35055,[98335539]=55.6801,[98335563]=-22.4274,[98335873]=30.7764,[98335877]=11.4312,[98335923]=3.94486,[98335946]=4.76943,[98336256]=4.22361,[98336257]=17.9498,[98336258]=21.2597,[98336304]=6.09282,[98336308]=20.182,[98336331]=13.1466,[98336640]=46.1201,[98336641]=24.6931,[98336642]=44.5542,[98336644]=1.74703,[98336645]=-3.20495,[98336691]=-6.48308,[98336715]=24.2949,[98339328]=1.0322,[98339712]=14.3424,[98339717]=5.87466,[98339763]=6.17077,[98339787]=26.3439,[98340096]=54.0348,[98340100]=3.04252,[98340144]=-6.34315,[98340147]=-16.5549,[98340149]=8.97218,[98340171]=-12.6807,[98340172]=-4.09244,[98340480]=-26.8834,[98340481]=-0.374546,[98340554]=1.00263,[98340864]=10.8559,[98340865]=14.9598,[98340867]=34.0292,[98340868]=0.56855,[98340869]=-13.4366,[98340913]=3.10705,[98340915]=7.38764,[98340938]=7.21465,[98340939]=27.4545,[98340940]=-13.6682,[98341248]=24.6211,[98341296]=15.1657,[98341298]=7.86534,[98341324]=15.8906,[98359297]=2.43192,[98362368]=23.9149,[98362752]=23.2505,[98363904]=62.3027,[98363905]=5.10355,[98363906]=11.8673,[98363909]=-1.15928,[98364288]=20.9731,[98364292]=8.30158,[98367360]=47.8628,[98367744]=9.07121,[98368130]=26.9405,[98368512]=32.0596,[98368515]=-10.5371,[98368516]=-3.11937,[98368517]=-7.00436,[98368896]=-4.19939,[98368920]=6.32094,[98372352]=98.1903,[98372355]=3.59474,[98372356]=2.42158,[98373504]=46.7371,[98376960]=91.8309,[98376961]=47.7071,[98376962]=0.88758,[98376965]=30.6405,[98377013]=49.7404,[98377730]=26.017,[98378112]=91.203,[98378115]=1.26592,[98378117]=48.6531,[98381184]=11.0902,[98381568]=65.2484,[98381569]=55.35,[98381570]=5.80961,[98381572]=50.6234,[98381573]=34.8085,[98381643]=11.5013,[98382720]=33.9257,[98382722]=38.7036,[98382724]=47.1394,[98382725]=7.3089,[98386176]=35.062,[98387328]=78.4264,[98387329]=54.524,[98387332]=57.9364,[98387333]=23.6909,[98387377]=7.31836,[98387378]=18.3558,[98387379]=-56.5002,[98387380]=-16.6934,[98387381]=-69.9999,[98390451]=-25.7341,[98390784]=57.7178,[98390786]=13.7441,[98390837]=-7.66353,[98390859]=13.3764,[98391936]=66.9294,[98391937]=25.8404,[98391938]=46.727,[98391939]=71.9057,[98391941]=66.5417,[98391984]=-7.20452,[98391987]=1.12775,[98391988]=-4.18346,[98391989]=-21.9572,[98392010]=-54.7461,[98392011]=40.6401,[98395008]=27.5851,[98395392]=45.0807,[98395393]=29.2688,[98395395]=2.89934,[98395396]=7.70411,[98395416]=-2.75023,[98395440]=-7.82958,[98395443]=-31.5725,[98395467]=4.53,[98395468]=4.02459,[98396544]=55.574,[98396545]=16.9944,[98396546]=-8.66126,[98396547]=38.75,[98396548]=12.752,[98396549]=49.3523,[98396592]=-22.1259,[98396593]=1.4125,[98396595]=-16.0363,[98396596]=-28.2511,[98396618]=9.15073,[98396619]=38.6555,[98413824]=73.1284,[98413848]=28.5122,[98414976]=128.306,[98414977]=66.3188,[98414979]=-1.91525,[98414980]=8.51579,[98418432]=65.7358,[98418434]=13.0301,[98418435]=8.32272,[98418437]=28.5842,[98418480]=21.993,[98419584]=92.8487,[98419585]=85.8331,[98419586]=40.4363,[98419587]=3.26468,[98419588]=48.7431,[98419589]=74.0433,[98419610]=1.75427,[98419636]=13.7248,[98419656]=58.7119,[98422656]=3.83176,[98423040]=64.1364,[98423044]=0.509806,[98423064]=5.40015,[98424192]=66.8745,[98424193]=15.0621,[98424194]=9.39143,[98424195]=7.43111,[98424196]=51.1737,[98424197]=59.9462,[98424216]=16.7435,[98424240]=6.38355,[98424264]=1.72129,[98428032]=8.31732,[98428416]=5.80803,[98431488]=52.1354,[98431489]=-11.1986,[98431493]=19.1628,[98431539]=21.8951,[98431872]=25.8833,[98431873]=48.7466,[98431874]=4.20461,[98431876]=8.50951,[98432256]=56.3922,[98433024]=53.8035,[98433408]=7.02946,[98436096]=89.3025,[98436101]=21.8287,[98436480]=91.3214,[98436483]=5.87171,[98436484]=56.2738,[98436864]=122.232,[98437248]=29.8507,[98437251]=-11.744,[98437253]=3.12304,[98437632]=44.8038,[98438016]=5.48147,[98438019]=4.3005,[98441088]=63.885,[98441472]=3.15878,[98441856]=-0.535605,[98441931]=9.68734,[98442240]=-14.8313,[98442242]=21.7215,[98442624]=14.1937,[98442625]=-10.8047,[98445312]=15.9498,[98445317]=6.45961,[98445696]=19.7382,[98445700]=-3.0422,[98445771]=12.8498,[98446080]=21.178,[98446081]=32.4573,[98446131]=-18.231,[98446464]=64.0694,[98446469]=20.1436,[98446848]=6.52448,[98446850]=39.5457,[98446851]=9.19241,[98446852]=9.7008,[98446899]=29.4447,[98447232]=46.355,[98447233]=-2.36888,[98447235]=7.21865,[98447236]=2.85728,[98447237]=33.1226,[98447282]=0.946044,[98447283]=3.72438,[98447308]=12.4498,[98449920]=6.46647,[98449924]=-12.7222,[98450304]=40.6964,[98450305]=34.7979,[98450306]=4.75791,[98450309]=1.36609,[98450357]=4.59215,[98450688]=24.1565,[98450690]=-2.7503,[98450739]=34.1727,[98450763]=4.34671,[98451072]=19.3538,[98451073]=7.95277,[98451075]=6.25296,[98451076]=5.66389,[98451123]=-4.75431,[98451456]=19.476,[98451457]=29.0816,[98451458]=17.3923,[98451459]=6.23055,[98451460]=-9.77415,[98451461]=20.5371,[98451480]=68.2667,[98451504]=-1.00031,[98451506]=7.16933,[98451507]=29.4824,[98451509]=6.81835,[98451840]=16.9288,[98451841]=11.6803,[98451843]=8.0957,[98451844]=1.57824,[98451864]=5.99735,[98451889]=4.03152,[98451891]=-7.75005,[98451892]=-1.79062,[98451915]=24.7296,[98451916]=6.46893,[98472964]=2.56944,[98472965]=3.33949,[98473344]=-49.3609,[98473345]=31.9791,[98473347]=1.64983,[98473348]=-6.44266,[98473733]=1.7753,[98474115]=-3.39215,[98474116]=21.4717,[98474497]=-6.28922,[98474499]=21.1127,[98474500]=35.7121,[98474880]=34.8999,[98477570]=-28.4857,[98477952]=28.4853,[98478336]=2.06762,[98478337]=4.50326,[98478340]=0.557489,[98478720]=-38.1517,[98478722]=8.64043,[98478723]=7.31311,[98478725]=7.79097,[98478744]=-0.646507,[98478768]=9.69557,[98479104]=14.79,[98479105]=-10.5803,[98479107]=-0.692317,[98479108]=11.8869,[98479488]=64.5629,[98479489]=2.78338,[98479492]=15.0453,[98537856]=23.6472,[98538240]=36.9041,[98538624]=-1.59677,[98538629]=-2.07022,[98542464]=78.1831,[98542465]=26.0542,[98542467]=35.3568,[98542469]=37.4556,[98542853]=21.3815,[98543232]=47.9,[98543616]=7.94031,[98543619]=78.7426,[98544004]=22.4685,[98547072]=95.6723,[98547075]=34.393,[98547459]=51.1535,[98548224]=16.7528,[98548225]=24.548,[98555904]=-13.0358,[98556288]=-1.83946,[98556289]=11.6145,[98556339]=25.5129,[98556672]=18.0052,[98556677]=-1.02168,[98556723]=14.3617,[98557440]=11.968,[98557514]=0.0477411,[98557829]=17.0775,[98560898]=-17.6572,[98560945]=10.4664,[98560947]=42.0228,[98561280]=-2.21768,[98561285]=46.6863,[98561331]=-31.1905,[98561333]=-55.5184,[98561666]=-11.457,[98561715]=12.5025,[98562048]=28.6922,[98562053]=1.20697,[98562097]=0.978749,[98562099]=25.4204,[98562100]=24.9598,[98562123]=3.98467,[98562432]=-13.1481,[98562433]=-42.6066,[98562434]=-15.7877,[98562436]=16.9866,[98562437]=-14.8807,[98562480]=0.0890883,[98562483]=-42.1181,[98562484]=4.34265,[98594304]=34.5239,[98598144]=35.6603,[98599298]=33.3108,[98602752]=63.4545,[98603904]=20.8937,[98607360]=2.0804,[98608587]=14.5661,[98611972]=15.9984,[98612019]=12.3168,[98613171]=28.3455,[98613195]=2.21001,[98616576]=6.0883,[98616627]=-9.01756,[98616629]=-19.1699,[98617395]=11.4146,[98617728]=10.7244,[98617729]=-14.3153,[98617730]=1.04507,[98617732]=0.576652,[98617733]=21.7956,[98617776]=-38.4484,[98617777]=-66.9805,[98617778]=-18.0016,[98617779]=-5.09796,[98617780]=19.0333,[98648448]=37.5564,[98648472]=30.2561,[98648496]=20.5207,[98648501]=26.0088,[98648833]=31.641,[98648837]=58.3335,[98649219]=-2.69319,[98649600]=21.806,[98649602]=-9.14728,[98652676]=21.37,[98653056]=85.036,[98653061]=19.2089,[98653104]=9.13409,[98653107]=11.8307,[98653440]=86.2398,[98653444]=39.639,[98654208]=112.694,[98654213]=68.3292,[98654283]=53.6227,[98654592]=10.1504,[98657281]=24.5497,[98657664]=85.3406,[98657665]=15.3674,[98658048]=106.044,[98658437]=8.68195,[98658816]=34.9068,[98659200]=59.3233,[98661888]=23.3802,[98662272]=-53.4815,[98663424]=-43.0373,[98663808]=10.1683,[98666880]=-31.0653,[98666881]=-2.96382,[98666882]=8.41464,[98666883]=10.3127,[98666930]=-14.2771,[98666931]=20.4849,[98667264]=-8.6225,[98667265]=25.8429,[98667267]=3.00683,[98667313]=-7.94233,[98667315]=6.59439,[98667648]=31.67,[98667699]=44.4852,[98668032]=25.5825,[98668034]=3.65942,[98668035]=7.51849,[98668083]=-0.210159,[98668416]=8.89005,[98668419]=9.32182,[98668420]=15.9239,[98668464]=21.1822,[98668467]=-9.98544,[98671488]=-1.43615,[98671489]=30.3286,[98671493]=1.48011,[98671539]=42.0511,[98671872]=35.5977,[98671877]=10.4647,[98671923]=23.5863,[98672256]=31.1296,[98672259]=8.23267,[98672304]=-12.3462,[98672305]=-3.51439,[98672307]=-16.1591,[98672309]=-10.2133,[98672640]=-5.25765,[98672641]=-2.54364,[98672642]=-32.8779,[98672643]=5.43059,[98672664]=-44.8283,[98672690]=23.7835,[98672691]=-5.77061,[98672692]=21.8418,[98673024]=-5.29536,[98673028]=9.28716,[98673029]=13.3223,[98673048]=4.53608,[98673074]=-2.12698,[98673075]=14.9853,[98690308]=15.4159,[98690309]=19.5286,[98694912]=35.3973,[98695685]=78.8028,[98696064]=8.77545,[98700288]=24.3965,[98700289]=32.027,[98700672]=-0.0233456,[98705280]=38.71,[98705282]=48.0509,[98705355]=47.935,[98708736]=46.4671,[98708737]=99.2266,[98708739]=17.8048,[98708741]=17.9487,[98709504]=47.7019,[98709888]=98.2882,[98709892]=31.5208,[98709893]=16.3815,[98709963]=33.1076,[98712960]=49.6682,[98713344]=87.8085,[98713347]=30.7615,[98714496]=40.3151,[98714497]=26.2113,[98714499]=51.102,[98717952]=-51.6786,[98717976]=-520.133,[98718003]=-51.1765,[98719104]=7.50504,[98719105]=19.0578,[98719107]=-24.84,[98719109]=-4.31313,[98719128]=-81.0933,[98719155]=13.1908,[98719179]=-51.4977,[98722176]=15.4627,[98722560]=22.4262,[98722561]=-19.5494,[98722562]=-17.5959,[98722564]=-1.85318,[98722584]=-92.9154,[98722611]=-91.2449,[98722635]=24.91,[98723328]=34.4686,[98723712]=38.1579,[98723713]=9.4387,[98723714]=-40.9385,[98723715]=31.9299,[98723716]=19.4019,[98723717]=46.7143,[98723736]=-17.671,[98723737]=-16.2351,[98723741]=22.2566,[98723760]=9.6492,[98723762]=-19.2918,[98723763]=-25.0786,[98723787]=22.526,[98727168]=19.1297,[98727171]=-12.7145,[98727172]=18.4235,[98727173]=-1.37675,[98727194]=-9.80755,[98727216]=-12.5613,[98727217]=-20.6948,[98727218]=-22.4311,[98727219]=-115.025,[98727220]=-13.1458,[98728320]=21.0203,[98728321]=14.5369,[98728322]=-12.1081,[98728323]=-3.30192,[98728324]=4.7768,[98728325]=15.4428,[98728344]=46.2675,[98728368]=-25.4858,[98728369]=-8.8153,[98728370]=-9.62635,[98728371]=-32.2062,[98728372]=-29.4582,[98728373]=-22.1204,[98728395]=-35.3036,[98728396]=19.0327,[98750208]=27.239,[98750232]=-11.1536,[98751360]=48.5088,[98751361]=4.49909,[98751362]=-13.1385,[98751364]=6.95797,[98751365]=35.2414,[98754816]=61.8683,[98754817]=14.4953,[98754840]=-7.3964,[98754864]=27.8727,[98755968]=51.3231,[98755970]=1.46906,[98755972]=-5.17439,[98756017]=4.45295,[98759040]=50.1524,[98759044]=13.6521,[98759425]=13.6659,[98763264]=36.2933,[98763648]=111.198,[98763651]=11.2155,[98764036]=8.556,[98764800]=81.4484,[98764803]=43.8724,[98765184]=-7.31909,[98765187]=-5.65881,[98767877]=20.14,[98768256]=53.6656,[98768258]=2.84366,[98768261]=61.5627,[98768307]=41.7988,[98768640]=13.9307,[98769408]=30.1065,[98769409]=7.52168,[98769795]=-7.55403,[98769797]=58.6385,[98772864]=62.7668,[98773248]=-31.9105,[98774016]=14.3618,[98774020]=-0.172659,[98774067]=-27.2728,[98774400]=10.1111,[98774451]=17.17,[98777088]=18.9872,[98777089]=-48.5994,[98777472]=-34.7104,[98777474]=-5.20323,[98777475]=-34.5672,[98777476]=12.1082,[98777477]=-4.65548,[98777523]=-9.13956,[98777856]=-3.76849,[98777858]=10.9699,[98777861]=20.104,[98777905]=7.51431,[98777907]=-6.12191,[98777931]=-11.9892,[98778240]=28.5658,[98778244]=7.1522,[98778624]=20.8532,[98778625]=-2.62782,[98778626]=79.7072,[98778627]=4.55343,[98778628]=30.8857,[98778629]=4.11811,[98778675]=45.084,[98779008]=46.3942,[98779009]=5.43157,[98779010]=71.0938,[98779013]=9.63549,[98779056]=3.69724,[98779058]=9.68079,[98779059]=47.3589,[98779060]=-9.76208,[98781696]=-34.6663,[98781697]=9.25382,[98782080]=51.6464,[98782081]=33.1321,[98782128]=13.2423,[98782131]=-40.9555,[98782132]=10.7325,[98782155]=4.97814,[98782464]=-48.0538,[98782465]=-8.81575,[98782512]=-1.88382,[98782513]=-12.0509,[98782514]=-2.6229,[98782515]=-25.4353,[98782516]=5.37956,[98782539]=-28.2211,[98782848]=11.1986,[98782849]=-0.0215927,[98782851]=12.2136,[98782853]=-0.400081,[98782896]=5.31597,[98782897]=1.60138,[98782899]=22.6816,[98782901]=-23.1124,[98783232]=25.0787,[98783233]=-3.88758,[98783234]=-31.6241,[98783235]=-9.24904,[98783236]=3.80969,[98783237]=13.071,[98783282]=10.1771,[98783283]=17.7206,[98783284]=15.2043,[98783285]=5.36062,[98783616]=-18.7542,[98783617]=-7.32417,[98783618]=29.1696,[98783621]=1.89586,[98783664]=5.29297,[98783665]=-36.4144,[98783667]=9.74814,[98783669]=8.06808,[98783691]=11.0707,[98800512]=71.9081,[98801280]=2.26905,[98801664]=1.3089,[98805888]=8.36407,[98805912]=6.63493,[98806272]=37.9343,[98810496]=10.9989,[98810881]=1.31135,[98810882]=-0.360544,[98811264]=2.37108,[98811266]=18.9394,[98874240]=2.64861,[98878852]=26.5153,[98878853]=33.4211,[98884608]=0.91082,[98885043]=1.20713,[98885067]=10.2699,[98888138]=-9.02145,[98889216]=6.097,[98889600]=1.48205,[98889628]=3.62979,[98889651]=9.7151,[98889675]=1.86034,[98893440]=32.1384,[98894283]=-20.1484,[98929920]=44.707,[98931072]=29.2069,[98934532]=33.2972,[98940362]=-19.1517,[98943744]=-1.92823,[98944896]=31.2527,[98944899]=-3.51733,[98944971]=12.5158,[98944972]=-21.5066,[98948352]=8.17143,[98949504]=-16.3453,[98949509]=-0.763105,[98949555]=6.73055,[98980227]=27.1921,[98980608]=33.5975,[98984832]=54.2767,[98985216]=18.9831,[98985221]=11.6161,[98989440]=92.9107,[98989441]=31.14,[98989444]=6.72073,[98989445]=29.0765,[98989824]=11.4522,[98990594]=11.0067,[98994432]=25.1958,[98995200]=-38.1425,[98995201]=8.84623,[98995635]=12.8581,[98995658]=-0.0536295,[98998272]=12.9427,[98998656]=-12.2382,[98998659]=31.1127,[98999040]=37.1077,[98999091]=32.6174,[98999115]=39.8177,[98999424]=22.4337,[98999808]=21.3354,[98999813]=5.64886,[98999859]=5.17009,[99000192]=40.2175,[99000195]=1.80565,[99000268]=26.2719,[99003264]=84.1398,[99003265]=4.78448,[99003648]=66.372,[99003652]=34.7055,[99003653]=10.2161,[99004032]=5.91829,[99004033]=0.170189,[99004416]=3.89969,[99004467]=-1.64709,[99004491]=4.78615,[99004802]=4.33458,[99004875]=29.9882,[99021696]=96.1594,[99022080]=5.55127,[99022849]=-22.8407,[99026307]=6.04058,[99026688]=-3.60119,[99026689]=8.78132,[99027456]=29.4932,[99027457]=32.4183,[99027458]=13.0782,[99027460]=-2.22947,[99030912]=38.3018,[99030960]=40.6042,[99031296]=16.0351,[99031297]=81.7702,[99031368]=16.1546,[99031372]=10.6009,[99031680]=-10.3512,[99032064]=0.0403219,[99032066]=63.8725,[99032088]=13.5991,[99032448]=16.9936,[99032472]=7.97501,[99035904]=20.5336,[99035909]=-10.5985,[99037061]=68.3142,[99040512]=58.0218,[99040513]=19.904,[99040517]=13.2403,[99040563]=27.064,[99045123]=46.0618,[99045125]=123.585,[99045195]=41.7641,[99046272]=22.0516,[99046275]=18.1635,[99046323]=6.51912,[99049728]=34.0247,[99050880]=30.3107,[99050882]=12.5917,[99050884]=53.3973,[99054027]=29.19,[99054336]=33.9267,[99054337]=9.5506,[99054338]=16.8465,[99054339]=7.8315,[99054387]=-54.3922,[99054411]=29.562,[99055488]=49.1382,[99055489]=5.67823,[99055490]=55.6663,[99055491]=22.0542,[99055492]=-1.29968,[99055493]=26.0905,[99055512]=-30.6769,[99055537]=1.38097,[99055538]=-16.7668,[99055539]=-34.2672,[99055562]=-24.3927,[99055563]=-12.4149,[99055564]=10.982,[99058944]=50.5526,[99058947]=9.9387,[99058968]=-1.5206,[99058995]=13.2124,[99059019]=7.61195,[99059787]=-3.80202,[99060096]=37.5896,[99060097]=9.43998,[99060098]=-11.0266,[99060100]=27.9299,[99060101]=-18.7052,[99060120]=-7.0647,[99060144]=-13.7204,[99060146]=-17.4322,[99060147]=-32.8105,[99060148]=5.31344,[99060170]=2.5633,[99060171]=-7.61795,[99060172]=4.94188,[99077376]=6.44446,[99078528]=69.7528,[99078530]=-3.26563,[99078532]=-6.56344,[99078533]=1.85905,[99078600]=-1.23579,[99081984]=74.902,[99083136]=45.6898,[99083137]=11.2893,[99083138]=7.6974,[99083141]=64.6897,[99083160]=17.7325,[99083161]=42.2244,[99083187]=9.07682,[99083211]=18.7335,[99086236]=20.4926,[99086592]=44.9462,[99086593]=23.8629,[99086595]=11.2588,[99086596]=16.4152,[99086664]=12.0306,[99087744]=42.8037,[99087745]=18.5826,[99087747]=-3.82391,[99087748]=18.1824,[99087749]=45.0389,[99087768]=6.07735,[99087772]=7.84282,[99087793]=0.59098,[99087794]=56.7352,[99087816]=-10.1031,[99087819]=27.2498,[99090816]=14.799,[99090821]=9.36861,[99095424]=85.6581,[99095428]=15.7555,[99100032]=45.1661,[99100037]=23.8071,[99100420]=19.4705,[99104640]=2.93057,[99105408]=10.3868,[99105459]=8.01683,[99105792]=20.7158,[99105796]=-0.43046,[99105843]=16.0553,[99106176]=-5.90017,[99106228]=1.58994,[99108864]=25.6173,[99109251]=28.8283,[99109323]=20.4172,[99109637]=15.793,[99109707]=-13.9968,[99110016]=35.5123,[99110067]=1.74417,[99110090]=25.1083,[99110401]=33.7596,[99110405]=2.49274,[99110448]=12.1921,[99110784]=13.0257,[99110786]=12.2074,[99110789]=7.73559,[99110834]=-13.7652,[99110835]=33.2605,[99110859]=2.11339,[99113472]=-2.34686,[99113856]=18.5344,[99113931]=3.02596,[99114240]=26.2084,[99114245]=13.3905,[99114624]=-3.67685,[99114627]=0.769379,[99114628]=-15.2266,[99114699]=2.99047,[99114700]=15.1962,[99115008]=24.5087,[99115009]=5.73713,[99115010]=-15.7475,[99115011]=29.437,[99115012]=-8.08518,[99115083]=-23.5971,[99115392]=5.88181,[99115395]=3.97905,[99133440]=-29.9698,[99136896]=-28.8698,[99136897]=4.95025,[99137664]=10.3857,[99138048]=29.3842,[99138049]=31.2431,[99138098]=0.919945,[99138433]=19.7264,[99138436]=2.82913,[99141120]=-13.2087,[99141504]=14.7563,[99141888]=0.584114,[99142273]=8.11415,[99142296]=6.15682,[99142656]=3.43245,[99142657]=16.8066,[99142659]=15.3734,[99142660]=-20.9787,[99142728]=6.10126,[99143040]=17.6799,[99206067]=14.3628,[99206400]=10.5804,[99207171]=-0.600756,[99211011]=16.4151,[99211778]=9.5691,[99215616]=19.3205,[99219891]=4.82909,[99220224]=3.58584,[99220609]=10.6577,[99220661]=26.3007,[99220992]=6.57967,[99221376]=60.048,[99221378]=-36.0714,[99221381]=6.33727,[99221427]=5.99612,[99224837]=7.37676,[99225267]=-2.88563,[99226035]=23.2109,[99226058]=10.5058,[99257088]=6.51772,[99257164]=8.14708,[99270912]=26.9163,[99275525]=-4.59592,[99275571]=4.18988,[99276672]=15.0085,[99276721]=47.3586,[99276723]=12.2395,[99276724]=4.72255,[99280179]=32.2938,[99280203]=22.5066,[99281280]=5.78899,[99281284]=1.37028,[99281331]=-3.58833,[99281355]=-0.705582,[99312459]=10.5553,[99317760]=32.3852,[99325824]=-63.5968,[99325875]=38.9616,[99326592]=-16.9007,[99326979]=-11.8334,[99327027]=-12.8679,[99330048]=29.7315,[99330099]=30.6948,[99330432]=-19.8861,[99330436]=54.082,[99330456]=27.2368,[99330483]=12.7097,[99330816]=14.1273,[99330867]=16.4657,[99331200]=35.7843,[99331205]=4.90334,[99331251]=26.4232,[99331584]=19.8477,[99331586]=25.998,[99331587]=-11.5375,[99331613]=2.28348,[99331635]=19.7504,[99331968]=2.81829,[99334656]=37.2234,[99334707]=38.9607,[99335041]=66.78,[99335091]=-6.56552,[99335808]=6.83646,[99336192]=-14.8025,[99336193]=-2.21426,[99336197]=22.1415,[99336218]=-0.0794567,[99336240]=11.7046,[99336576]=-35.2181,[99336627]=22.3405,[99358080]=-0.323106,[99359616]=6.37682,[99363840]=0.653517,[99363844]=6.68955,[99372290]=6.49189,[99372292]=-2.18006,[99372293]=66.9762,[99373440]=74.3998,[99373491]=16.1641,[99373516]=12.9111,[99376896]=-10.2928,[99376897]=56.1781,[99378050]=62.0803,[99378051]=9.1337,[99378053]=-4.6604,[99378124]=-5.92504,[99382324]=-7.47371,[99382656]=31.484,[99382660]=-16.3598,[99382731]=-9.81253,[99386112]=36.1573,[99386113]=11.7738,[99386116]=-1.31428,[99386163]=8.35102,[99386496]=36.3616,[99387264]=-0.984624,[99387265]=31.998,[99387266]=25.1486,[99387267]=-15.4617,[99387268]=4.94912,[99387269]=19.3943,[99387312]=-21.6498,[99387313]=-26.3008,[99387315]=16.2036,[99387316]=-35.102,[99387317]=-42.3408,[99387338]=-32.1269,[99387339]=-6.69781,[99387340]=29.536,[99390336]=0.289417,[99390720]=30.6027,[99390771]=11.7928,[99391872]=0.222007,[99391873]=9.44688,[99391874]=1.85492,[99391875]=8.44911,[99391876]=13.3523,[99391877]=-13.8094,[99391896]=2.81277,[99391899]=-3.76646,[99391920]=-51.9487,[99391921]=-3.54784,[99391923]=0.117872,[99391925]=-17.0833,[99391946]=3.97669,[99391947]=-15.8728,[99414912]=7.36861,[99414917]=32.6139,[99414936]=4.30042,[99414988]=1.50671,[99418368]=16.7344,[99419520]=-5.1032,[99419521]=30.8001,[99419548]=3.44111,[99419592]=16.3314,[99427200]=18.4101,[99427248]=12.8792,[99433344]=-7.68981,[99436416]=-61.0201,[99437184]=15.0839,[99437235]=11.8835,[99437568]=0.742583,[99437571]=1.31727,[99437952]=-8.63767,[99440640]=-83.4643,[99440641]=5.42021,[99441024]=-19.0514,[99441025]=-3.88355,[99441026]=5.91743,[99441072]=20.5407,[99441075]=-36.9236,[99441408]=14.191,[99441459]=-21.3806,[99441792]=59.0595,[99441843]=46.3689,[99441845]=-10.162,[99442176]=39.4746,[99442179]=-4.88164,[99442180]=-34.1778,[99442181]=32.2811,[99442227]=18.677,[99442560]=10.1282,[99442561]=33.051,[99442562]=-4.87957,[99442608]=10.9802,[99442635]=10.5664,[99445248]=32.5835,[99445299]=39.668,[99445632]=-59.0702,[99445635]=17.8262,[99445680]=2.80637,[99445683]=-67.3548,[99446016]=7.40526,[99446067]=18.3674,[99446400]=23.7208,[99446402]=-31.5145,[99446405]=0.0119572,[99446451]=42.9351,[99446452]=-3.67043,[99446453]=-6.55498,[99446784]=0.714602,[99446785]=1.66022,[99446786]=-1.2309,[99446788]=-2.504,[99446789]=18.4854,[99446833]=29.9584,[99446834]=12.9678,[99446835]=9.04742,[99446836]=1.72942,[99447168]=-2.3022,[99447171]=3.17726,[99447172]=-6.47755,[99447216]=-15.1772,[99447219]=-0.233878,[99464832]=1.73252,[99465216]=0.989684,[99468672]=3.16765,[99469440]=-54.9502,[99469824]=3.34107,[99469825]=4.02894,[99469826]=17.2002,[99469827]=3.06381,[99470208]=11.4372,[99470209]=1.74432,[99474432]=-14.1141,[99474816]=26.1705,[99532800]=46.767,[99532875]=17.7381,[99533184]=63.2167,[99533186]=11.7811,[99533187]=59.6135,[99533188]=-5.68416,[99533189]=65.5047,[99533208]=52.2181,[99533237]=9.10642,[99533568]=77.8661,[99533571]=80.2699,[99533572]=15.6552,[99533573]=64.7262,[99533619]=57.4716,[99533621]=28.8231,[99533642]=19.3349,[99533643]=5.23344,[99533952]=50.697,[99533954]=28.7948,[99534336]=76.4538,[99534338]=82.3751,[99534339]=55.0421,[99534340]=38.666,[99534341]=-5.14384,[99534720]=15.375,[99534723]=4.27393,[99534771]=6.16734,[99534795]=14.8912,[99537408]=49.8459,[99537413]=13.7403,[99537792]=61.8358,[99537793]=42.5276,[99537794]=17.0194,[99537795]=53.7676,[99537796]=8.2985,[99537797]=51.6726,[99537821]=10.0187,[99537843]=39.9903,[99537845]=30.1911,[99537867]=38.0801,[99538176]=84.6241,[99538177]=15.6932,[99538178]=1.84072,[99538179]=66.0392,[99538180]=79.4836,[99538200]=10.4313,[99538251]=42.9622,[99538560]=42.0574,[99538944]=104.16,[99538945]=7.72087,[99538948]=45.254,[99538949]=16.0273,[99539328]=113.707,[99539379]=9.57345,[99539403]=48.5989,[99542400]=8.30174,[99542401]=10.7789,[99542405]=10.6817,[99542784]=9.74387,[99542789]=8.57526,[99543552]=2.06994,[99543937]=2.71097,[99546675]=16.9693,[99547008]=-47.5175,[99547012]=27.1752,[99547032]=16.0154,[99547058]=-83.7094,[99547059]=-1.76465,[99547083]=10.9171,[99547392]=21.9011,[99547394]=-490.519,[99547395]=-2.44604,[99547396]=4.56695,[99547416]=-68.233,[99547440]=-307.63,[99547443]=-101.873,[99547466]=-21.6944,[99547467]=-16.0729,[99547776]=-71.9498,[99547778]=7.58442,[99547827]=-9.20344,[99548160]=-146.49,[99548162]=0.15186,[99548163]=-65.9018,[99548164]=2.25108,[99548165]=7.1456,[99548187]=1.59436,[99548208]=-137.184,[99548210]=-56.2919,[99548211]=-206.464,[99548213]=-18.4378,[99548234]=-539.06,[99548235]=17.5461,[99548544]=-47.1962,[99548546]=-146.256,[99548547]=-6.01672,[99548548]=-344.223,[99548549]=-27.494,[99548568]=47.3572,[99548570]=42.5059,[99548594]=-114.192,[99548595]=9.29138,[99548596]=-84.1942,[99548618]=85.2226,[99548619]=8.25043,[99548620]=2.81833,[99551232]=-9.56686,[99551283]=-17.3665,[99551616]=3.15118,[99551617]=-120.35,[99551619]=21.6628,[99551665]=-143.686,[99551666]=-46.6495,[99551667]=-86.3456,[99551668]=-2.46425,[99551669]=-89.5084,[99551691]=4.60426,[99552000]=-18.5355,[99552001]=-32.3099,[99552002]=-27.8642,[99552004]=-38.9554,[99552024]=42.7278,[99552028]=2.71778,[99552049]=-8.39878,[99552051]=-23.394,[99552075]=35.9251,[99552388]=-17.0998,[99552435]=-21.1127,[99552436]=4.90548,[99552768]=-42.077,[99552769]=-57.0902,[99552771]=4.21467,[99552772]=-6.05217,[99552816]=-40.087,[99552817]=-92.6701,[99552818]=-78.5182,[99552819]=-121.465,[99552820]=-22.9653,[99552821]=-98.9631,[99552843]=18.061,[99552844]=-0.313018,[99553152]=21.7763,[99553153]=-20.5594,[99553154]=-46.5704,[99553155]=12.3611,[99553157]=-2.42351,[99553176]=44.6397,[99553200]=-24.5927,[99553201]=-5.17449,[99553202]=7.89912,[99553203]=-70.8264,[99553205]=-28.7124,[99553226]=-12.5986,[99553227]=-42.956,[99553228]=27.1133,[99556224]=-60.7078,[99556226]=-46.0134,[99556272]=7.76504,[99556275]=-31.2491,[99556608]=-46.3359,[99556609]=-9.6502,[99556610]=-36.7628,[99556632]=-4.04133,[99556659]=-50.6846,[99556683]=3.27744,[99557760]=-3.25511,[99557784]=1.85331,[99557811]=1.00216,[99557812]=-38.7564,[99575040]=54.6979,[99575092]=25.3752,[99575813]=30.3892,[99579288]=71.7203,[99579648]=19.5232,[99580805]=59.915,[99585413]=0.406721,[99588096]=27.3537,[99588864]=80.532,[99588867]=61.0632,[99588868]=22.7342,[99588939]=81.458,[99590016]=67.0775,[99590020]=16.7688,[99593472]=75.3452,[99593474]=38.6621,[99593547]=89.5224,[99594624]=99.1778,[99594699]=31.779,[99599232]=9.33001,[99602688]=-1.64471,[99602739]=-27.6878,[99603840]=-154.675,[99603842]=-696.881,[99603843]=2.95736,[99603844]=-30.4307,[99603845]=-43.5171,[99603890]=-63.6695,[99603891]=12.6827,[99603892]=-44.135,[99603893]=-34.0676,[99603915]=26.1687,[99607296]=29.8338,[99607297]=2.08774,[99607344]=33.0363,[99607347]=11.0945,[99608448]=13.8729,[99608449]=38.2519,[99608450]=-64.3663,[99608452]=22.4508,[99608496]=-86.4213,[99608497]=-29.5394,[99608499]=-72.2534,[99611904]=-25.4921,[99613056]=2.21737,[99631488]=38.9384,[99643392]=70.6025,[99643776]=83.7787,[99643779]=56.549,[99643780]=56.8529,[99643781]=31.5892,[99643800]=105.507,[99643827]=111.622,[99643851]=54.6319,[99644160]=79.9634,[99644162]=56.1579,[99644163]=58.9366,[99644164]=28.9921,[99644165]=57.8104,[99644184]=70.8477,[99644187]=48.9808,[99644189]=-9.5789,[99644208]=68.5893,[99644211]=73.8582,[99644213]=18.3541,[99644235]=75.6491,[99644236]=24.2754,[99644595]=32.8836,[99644928]=46.0693,[99644930]=27.6476,[99644932]=25.8687,[99644933]=23.9258,[99644952]=105.132,[99644979]=0.99225,[99645003]=48.2978,[99645312]=98.2199,[99645314]=45.2993,[99645316]=-9.74098,[99645317]=85.2186,[99645336]=75.9011,[99645338]=45.5828,[99645363]=57.8413,[99645365]=40.8539,[99645386]=37.7248,[99645387]=41.931,[99645388]=33.8342,[99648384]=35.0613,[99648385]=54.9914,[99648389]=34.017,[99648408]=38.1315,[99648435]=44.0815,[99648459]=41.5817,[99648768]=82.3975,[99648769]=63.9646,[99648772]=27.647,[99648792]=71.7607,[99648793]=32.9449,[99648816]=67.2475,[99648817]=42.7413,[99648818]=-9.10607,[99648819]=72.5919,[99648843]=60.0096,[99648844]=4.90978,[99649176]=124.367,[99649536]=76.5726,[99649587]=22.5076,[99649611]=48.235,[99649612]=84.7082,[99649920]=90.4531,[99649921]=35.0518,[99649922]=45.0353,[99649924]=28.2469,[99649925]=96.9281,[99649944]=98.346,[99649970]=120.763,[99649971]=76.0905,[99649973]=38.7886,[99649995]=76.6819,[99649996]=97.0272,[99653043]=52.4218,[99653376]=13.2191,[99653451]=0.534257,[99654144]=12.222,[99654195]=13.7497,[99654603]=3.35613,[99657216]=35.9354,[99657600]=-96.2652,[99657602]=-197.902,[99657651]=-112.458,[99657653]=-68.2293,[99657675]=0.674896,[99657676]=43.9577,[99657984]=-13.274,[99657986]=30.2038,[99658008]=-157.334,[99658032]=-63.3743,[99658034]=-32.9042,[99658035]=-27.938,[99658036]=-0.657707,[99658059]=-11.1597,[99658060]=-240.027,[99658368]=-31.6068,[99658370]=31.2212,[99658419]=55.0799,[99658752]=-119.785,[99658754]=-45.4086,[99658757]=-1.83731,[99658778]=-150.579,[99658779]=3.33387,[99658802]=-48.0116,[99658803]=-37.345,[99658804]=-171.899,[99658826]=-5.62107,[99658827]=-132.073,[99659136]=-40.1112,[99659139]=-172.634,[99659141]=-28.162,[99659160]=-27.4908,[99659164]=-14.5416,[99659165]=-5.94281,[99659184]=-46.7954,[99659186]=-120.906,[99659187]=-25.467,[99659188]=-68.6331,[99659189]=-56.6877,[99659210]=-436.176,[99659211]=0.240708,[99661848]=18.9421,[99661899]=33.9806,[99662208]=41.3734,[99662233]=4.91097,[99662256]=28.4086,[99662259]=-38.2633,[99662282]=80.652,[99662283]=5.21888,[99662284]=25.3238,[99662592]=27.2739,[99662593]=0.419642,[99662616]=57.0706,[99662643]=1.00512,[99662644]=24.8211,[99662667]=23.8583,[99662668]=16.2816,[99663000]=-15.641,[99663026]=-38.1359,[99663360]=31.9316,[99663409]=-101.625,[99663411]=8.53429,[99663412]=24.0342,[99663435]=33.6545,[99663744]=26.3526,[99663746]=20.9046,[99663747]=-31.2542,[99663748]=-1.69256,[99663749]=19.103,[99663768]=25.4913,[99663770]=23.7742,[99663793]=8.91468,[99663794]=11.3913,[99663795]=15.1477,[99663796]=-25.7656,[99663818]=19.1295,[99663819]=8.07588,[99663820]=9.22976,[99666483]=-16.4183,[99666816]=1.85484,[99666864]=-8.2784,[99666865]=5.74695,[99666867]=-93.1674,[99667200]=-27.0599,[99667251]=-5.45904,[99667274]=-30.6767,[99668017]=1.83444,[99668019]=1.90314,[99668043]=-15.9266,[99668352]=-4.66918,[99668400]=-39.9769,[99668403]=-18.3588,[99685320]=5.05388,[99685632]=-18.7444,[99685633]=86.4656,[99685656]=50.8891,[99685680]=-34.3367,[99686401]=15.2828,[99686424]=-79.8628,[99686449]=-34.6689,[99686450]=35.1989,[99686472]=-77.2411,[99686784]=44.7321,[99686808]=-27.1628,[99686837]=37.3838,[99686857]=48.3284,[99686861]=35.0441,[99689856]=17.2179,[99689880]=22.6327,[99690240]=33.6671,[99690264]=63.3797,[99690289]=25.3169,[99691056]=-10.4983,[99691057]=-39.7104,[99691080]=19.0367,[99691392]=37.3543,[99691397]=16.9337,[99691441]=20.1509,[99691464]=1.66167,[99691465]=-41.5743,[99691467]=-10.0375,[99691469]=-14.8013,[99694848]=6.61969,[99694920]=-17.9462,[99695664]=0.460678,[99699456]=62.6356,[99699458]=61.3937,[99699460]=68.007,[99699480]=102.018,[99699507]=75.0718,[99699530]=46.4216,[99699531]=66.6106,[99699532]=24.6681,[99700224]=47.7926,[99700608]=75.1874,[99700610]=46.0262,[99700611]=36.9014,[99700612]=73.1736,[99700632]=52.2404,[99700634]=43.9639,[99700656]=15.9104,[99700659]=117.541,[99700682]=37.2214,[99700683]=74.6157,[99700684]=9.73893,[99704064]=77.6428,[99704065]=61.6156,[99704066]=7.10391,[99704067]=17.6562,[99704069]=79.4332,[99704088]=89.1601,[99704112]=78.9671,[99704114]=60.1482,[99704115]=63.5029,[99704138]=-1.7372,[99704139]=84.9126,[99704140]=5.61212,[99704832]=64.0869,[99705216]=86.1929,[99705217]=91.4117,[99705219]=17.7134,[99705240]=60.7761,[99705267]=72.7535,[99705291]=100.015,[99705292]=58.8808,[99708672]=-0.282709,[99708696]=6.61883,[99708747]=8.20023,[99709824]=9.66856,[99709899]=8.64382,[99713280]=-0.39751,[99713285]=-60.1734,[99713304]=-75.4327,[99713331]=-38.9349,[99713354]=-92.1238,[99713355]=-7.74308,[99713356]=-95.3388,[99714432]=-51.2473,[99714435]=18.0494,[99714456]=-25.3919,[99714458]=-9.5831,[99714480]=-25.9197,[99714483]=-7.10341,[99714485]=-0.681159,[99714506]=-101.124,[99714507]=-187.304,[99714508]=-29.2299,[99717888]=7.8007,[99717893]=26.1026,[99717912]=-1.19271,[99717939]=12.8651,[99717962]=-82.9802,[99717963]=23.4965,[99717964]=-23.4585,[99719040]=25.2982,[99719042]=54.8711,[99719043]=14.5041,[99719044]=8.73489,[99719045]=17.469,[99719065]=19.1845,[99719088]=-13.2119,[99719090]=15.5633,[99719091]=-34.221,[99719092]=19.942,[99719114]=-16.9456,[99719115]=-17.2621,[99719116]=-17.5874,[99722496]=14.042,[99722520]=11.1158,[99722547]=-28.0033,[99722571]=-4.64506,[99723672]=2.40756,[99723699]=-2.04028,[99723724]=-12.8337,[99740929]=72.6646,[99740976]=25.8914,[99742080]=50.8184,[99742129]=4.76061,[99742152]=-28.6429,[99742154]=-168.127,[99742155]=-45.2419,[99742156]=-18.1253,[99742157]=23.4104,[99745536]=41.9981,[99745608]=19.8631,[99745610]=-1.78529,[99745611]=-1.51275,[99746352]=-59.6762,[99746691]=37.5736,[99746693]=28.6842,[99746712]=31.9152,[99746736]=-53.1865,[99746737]=19.1021,[99746760]=53.2294,[99753987]=20.6618,[99753988]=9.68104,[99753989]=57.8278,[99754368]=72.9305,[99754371]=36.916,[99754372]=88.273,[99754373]=38.8157,[99754392]=67.3441,[99754419]=57.9043,[99754443]=130.786,[99754752]=70.8692,[99754754]=45.7734,[99754755]=33.1754,[99754756]=65.4701,[99754757]=67.5318,[99754803]=36.5263,[99754827]=100.537,[99754828]=36.221,[99755520]=87.3872,[99755523]=73.4604,[99755525]=59.8456,[99755571]=19.9727,[99755572]=25.3274,[99755595]=88.63,[99755904]=36.1888,[99755907]=64.5547,[99755908]=47.3122,[99755928]=84.2767,[99755955]=73.5509,[99755956]=36.7099,[99755979]=77.2422,[99758594]=26.2556,[99758597]=18.4082,[99758976]=67.1731,[99758977]=48.898,[99758980]=75.8021,[99758981]=99.9904,[99759000]=30.74,[99759027]=107.003,[99759051]=45.1031,[99759052]=76.521,[99759360]=53.639,[99759361]=46.0594,[99759363]=30.0181,[99759364]=84.1116,[99759365]=45.9782,[99759411]=135.614,[99759744]=138.759,[99760128]=103.461,[99760129]=19.517,[99760131]=25.2624,[99760179]=76.1691,[99760203]=44.9666,[99760512]=72.0964,[99760514]=159.776,[99760515]=106.384,[99760537]=52.1002,[99760563]=104.138,[99760587]=29.6866,[99760588]=12.0489,[99763584]=0.760141,[99763968]=20.6311,[99764019]=6.50945,[99765120]=43.5928,[99765122]=2.52053,[99767808]=-68.382,[99767811]=-13.2868,[99767812]=8.72733,[99767883]=24.0141,[99768192]=-2.21217,[99768195]=6.99466,[99768243]=11.8782,[99768244]=7.30463,[99768266]=-86.9704,[99768267]=-74.4581,[99768576]=-32.7878,[99768960]=20.2283,[99769344]=23.8984,[99769346]=-22.2098,[99769347]=-95.034,[99769348]=0.918761,[99769349]=3.8968,[99769368]=-58.0678,[99769372]=-422.765,[99769397]=22.5772,[99769419]=-91.8503,[99769420]=-4.97251,[99769728]=-72.7917,[99769730]=-190.094,[99769731]=-177.137,[99769732]=-203.81,[99769733]=-194.138,[99769755]=31.8918,[99769776]=-36.8587,[99769779]=-10.9801,[99769802]=-117.536,[99769803]=-136.893,[99772417]=17.7474,[99772800]=40.7297,[99772801]=29.6198,[99772805]=20.0081,[99772851]=41.9641,[99772874]=20.2703,[99772875]=5.85208,[99773184]=37.4025,[99773186]=7.77616,[99773188]=-2.85104,[99773233]=11.0418,[99773235]=33.2956,[99773259]=40.2789,[99773260]=11.2599,[99773568]=21.2224,[99773569]=-11.9843,[99773952]=13.5036,[99773953]=-11.2585,[99773954]=19.0053,[99773955]=23.5767,[99773957]=-36.2003,[99774000]=37.444,[99774026]=-6.34055,[99774027]=5.66235,[99774028]=-4.49119,[99774336]=8.26496,[99774338]=-44.0292,[99774339]=8.88937,[99774360]=31.0813,[99774411]=16.2335,[99777408]=3.15525,[99777483]=15.0387,[99777792]=8.51186,[99778560]=-13.9781,[99778634]=-43.7243,[99778944]=9.77945,[99778970]=19.5844,[99795456]=34.9686,[99795458]=-63.3817,[99795480]=17.7118,[99795504]=32.6253,[99795840]=-14.5688,[99795843]=2.17688,[99795888]=26.9918,[99795893]=19.6628,[99795912]=-10.6149,[99796224]=81.374,[99796296]=70.8193,[99796301]=4.33476,[99796608]=14.3113,[99796611]=71.364,[99796632]=20.7211,[99796656]=2.69661,[99796992]=17.0798,[99796996]=-15.0203,[99796997]=-0.0883282,[99797016]=-45.3473,[99797020]=5.6219,[99797040]=-35.7835,[99797042]=-83.2581,[99797044]=-22.4016,[99797065]=62.7069,[99797067]=-1.58425,[99797376]=-18.9617,[99797377]=61.5724,[99797424]=37.8572,[99797449]=3.46786,[99800064]=14.6957,[99800112]=16.4448,[99800448]=56.1273,[99800472]=18.8432,[99800496]=47.9783,[99800501]=-19.8317,[99800520]=-5.54472,[99800832]=72.6608,[99800834]=-1.61321,[99800856]=26.4927,[99800904]=-73.0897,[99801220]=23.0086,[99801600]=37.1965,[99801603]=4.15423,[99801605]=24.3679,[99801628]=43.0921,[99801649]=-1.66339,[99801672]=-4.40651,[99801984]=39.1512,[99801988]=-1.08056,[99802008]=10.458,[99802032]=16.7144,[99805056]=35.1202,[99805080]=6.8929,[99805104]=26.7241,[99806208]=9.71276,[99806232]=17.2117,[99806233]=-4.96964,[99806256]=-34.2037,[99806281]=-3.26368,[99806592]=5.79912,[99806596]=11.5865,[99864576]=77.6567,[99864579]=33.6052,[99864960]=78.2864,[99864962]=17.406,[99864963]=61.734,[99864964]=63.2492,[99864965]=45.63,[99865035]=8.37212,[99865344]=99.1701,[99865347]=97.9378,[99865348]=102.389,[99865349]=111.766,[99865368]=41.8825,[99865395]=76.8712,[99865419]=73.9748,[99866112]=2.12774,[99866114]=79.6501,[99866115]=40.8287,[99866116]=72.9722,[99866187]=37.3077,[99866496]=74.6487,[99866499]=23.2246,[99866500]=26.0798,[99866547]=14.2225,[99866570]=58.4751,[99866571]=-11.9628,[99869184]=67.7737,[99869187]=22.3353,[99869189]=8.29911,[99869568]=80.0613,[99869569]=62.7695,[99869570]=-56.6088,[99869571]=52.533,[99869572]=63.6444,[99869573]=68.7103,[99869619]=41.0528,[99869952]=80.9315,[99869954]=23.1175,[99869955]=72.9007,[99869956]=78.1073,[99869957]=32.2714,[99870003]=52.8885,[99870027]=49.6106,[99870336]=19.9758,[99870337]=44.7685,[99870720]=85.758,[99870721]=44.8779,[99870723]=16.4078,[99870724]=18.4535,[99870744]=25.1777,[99871104]=91.6605,[99871105]=72.1979,[99871109]=25.26,[99874176]=0.773546,[99874560]=18.9055,[99874562]=13.5406,[99878402]=27.1212,[99878405]=26.6033,[99878451]=-115.245,[99878784]=-49.8652,[99878787]=-12.744,[99878832]=-427.852,[99878834]=-106.628,[99878835]=-155.792,[99878836]=-140.348,[99878837]=-366.725,[99879168]=-33.2024,[99879172]=-43.2036,[99879192]=9.70972,[99879216]=-481.134,[99879218]=-186.89,[99879219]=-88.4587,[99879220]=-24.3172,[99879221]=2.71894,[99879243]=-2.2262,[99879603]=-259.563,[99879936]=-172.403,[99879938]=-69.7546,[99879940]=-69.3038,[99879941]=-144.593,[99879960]=-0.872285,[99879984]=-166.634,[99879986]=-997.67,[99879987]=-189.987,[99879988]=-357.702,[99879989]=-189.446,[99880011]=-18.3396,[99880320]=-8.3288,[99880322]=-407.996,[99880323]=-39.1478,[99880324]=-172.089,[99880325]=-27.5233,[99880344]=-2.15578,[99880346]=-24.0765,[99880347]=-3.48703,[99880368]=-20.971,[99880370]=-78.0961,[99880371]=-105.859,[99880372]=-186.856,[99880373]=-39.5811,[99880395]=24.4457,[99880396]=-48.4614,[99883083]=18.5292,[99883392]=-11.181,[99883394]=-47.4095,[99883396]=23.6613,[99883416]=-28.6909,[99883441]=-130.043,[99883442]=-202.898,[99883443]=-17.9211,[99883444]=8.73463,[99883445]=-4.90921,[99883466]=-7.77193,[99883467]=-25.8776,[99883776]=1.57677,[99883778]=-50.7052,[99883779]=5.0216,[99883780]=-22.4116,[99883781]=1.52721,[99883800]=29.7548,[99883824]=-20.0112,[99883826]=-53.0881,[99883827]=-16.835,[99883828]=-40.3348,[99883851]=36.8295,[99884160]=-28.9607,[99884163]=-24.1254,[99884165]=-7.36253,[99884212]=-9.98674,[99884234]=5.76637,[99884544]=-23.1636,[99884545]=-4.09855,[99884546]=18.1255,[99884548]=-21.8597,[99884549]=-7.15528,[99884568]=-5.75654,[99884592]=-19.8443,[99884593]=-37.0791,[99884595]=-30.5661,[99884596]=-76.0506,[99884597]=-86.97,[99884618]=-45.9264,[99884619]=14.817,[99884928]=10.6257,[99884929]=-56.8936,[99884930]=-13.9782,[99884931]=-8.37749,[99884932]=-0.271883,[99884952]=4.66858,[99884953]=-10.1841,[99884955]=-2.35195,[99884976]=-47.2711,[99884977]=-12.7526,[99884978]=-26.9068,[99884979]=-38.0932,[99884980]=-46.3565,[99884981]=-24.8235,[99885002]=11.7807,[99885003]=13.5066,[99888000]=-21.4652,[99888004]=9.70783,[99888051]=1.26704,[99888384]=-12.2732,[99888386]=-37.8921,[99888408]=3.99521,[99888432]=-22.1823,[99888435]=-81.2159,[99888459]=-36.328,[99889152]=-20.4352,[99889156]=8.70879,[99889203]=-2.56117,[99889204]=-13.1183,[99889536]=-43.4289,[99889537]=-11.1327,[99889540]=6.82899,[99889560]=9.4352,[99889587]=-19.1618,[99889588]=-68.1594,[99889611]=8.19065,[99906816]=47.357,[99907656]=18.519,[99907992]=28.637,[99911496]=29.6849,[99912576]=-9.96592,[99912579]=9.73067,[99912600]=43.8049,[99912628]=31.4204,[99920256]=52.8568,[99920640]=104.102,[99920643]=1.63669,[99920644]=55.0719,[99920645]=26.9525,[99920715]=30.5986,[99921792]=86.8272,[99921794]=101.911,[99921795]=21.164,[99921796]=10.608,[99921867]=24.967,[99924868]=45.9427,[99925248]=87.6881,[99925249]=75.6541,[99925251]=29.3312,[99925252]=34.8504,[99926400]=69.2412,[99926401]=90.8319,[99926402]=17.759,[99926405]=15.3465,[99929856]=20.0076,[99934464]=-20.8166,[99934466]=-28.9088,[99934467]=-72.8032,[99934468]=-64.6509,[99934469]=-45.9289,[99934515]=-40.4871,[99934848]=-91.4673,[99935616]=-231.336,[99935618]=-649.18,[99935619]=-239.833,[99935620]=-124.871,[99935621]=-124.438,[99935640]=-181.999,[99935664]=4.44536,[99935667]=-132.307,[99935691]=-32.3866,[99938739]=-4.27481,[99939072]=4.74855,[99939076]=32.2853,[99939120]=-14.0685,[99939123]=-105.376,[99940224]=-7.2946,[99940225]=21.7562,[99940226]=-35.2366,[99940227]=11.7446,[99940228]=-4.48581,[99940229]=0.942178,[99940248]=-26.5343,[99940249]=13.4319,[99940272]=-2.97466,[99940275]=-95.1114,[99943680]=-0.178469,[99944115]=-9.92048,[99975552]=77.1021,[99975554]=-26.9434,[99975556]=5.62617,[99975557]=41.9246,[99975576]=75.3453,[99975603]=69.0655,[99975627]=60.9082,[99975628]=-1.57246,[99975936]=89.9262,[99975938]=12.4777,[99975939]=55.6451,[99975940]=63.9153,[99975941]=48.2099,[99975960]=81.0982,[99975963]=25.2513,[99975964]=25.1378,[99975984]=83.3677,[99975987]=88.9208,[99975988]=48.152,[99975989]=60.854,[99976010]=18.8224,[99976011]=61.0711,[99976012]=27.8829,[99976322]=85.7758,[99976704]=90.4728,[99976706]=24.8228,[99976708]=14.3603,[99976752]=20.3903,[99976754]=23.3516,[99976755]=77.5764,[99976779]=124.343,[99977088]=73.1696,[99977090]=-208.027,[99977091]=-1.90649,[99977093]=39.292,[99977112]=93.3612,[99977139]=51.763,[99977163]=84.9257,[99977164]=63.7352,[99979776]=32.0291,[99980160]=63.3928,[99980163]=30.0788,[99980164]=45.1955,[99980165]=29.0827,[99980184]=43.8687,[99980187]=35.6213,[99980211]=45.3329,[99980235]=-18.722,[99980236]=16.9948,[99980544]=81.2613,[99980545]=87.9632,[99980547]=54.0947,[99980568]=83.5654,[99980570]=-1.61689,[99980571]=29.3135,[99980595]=96.6324,[99980618]=74.1451,[99980619]=67.0791,[99980620]=54.1026,[99980928]=16.1568,[99981312]=89.4041,[99981336]=37.0181,[99981362]=30.1068,[99981363]=43.2458,[99981386]=45.4074,[99981387]=76.4958,[99981388]=29.038,[99981696]=90.7458,[99981699]=5.7462,[99981700]=11.5142,[99981701]=27.2823,[99981720]=87.3456,[99981722]=54.9526,[99981724]=50.5524,[99981747]=43.8552,[99981771]=75.376,[99985176]=15.0326,[99985227]=1.07339,[99986379]=1.56029,[99988992]=-62.0177,[99988995]=-10.8698,[99989016]=-0.333818,[99989067]=25.1116,[99989376]=-18.5424,[99989380]=-30.5466,[99989381]=-275.308,[99989400]=-44.2644,[99989424]=-49.0535,[99989426]=-80.9938,[99989427]=-81.5814,[99989428]=-35.7096,[99989429]=-157.135,[99989450]=-221.601,[99989451]=-2.40882,[99989452]=-53.4171,[99989760]=1.53429,[99989762]=-21.3058,[99989763]=-14.3735,[99989765]=-47.6216,[99989784]=-43.2654,[99989811]=5.22677,[99989812]=18.2917,[99989813]=-1.36349,[99989835]=11.3987,[99989836]=-8.15398,[99990197]=23.0914,[99990219]=-18.476,[99990528]=-23.6461,[99990530]=-92.6668,[99990531]=-84.2287,[99990532]=14.208,[99990552]=-13.2345,[99990576]=1.25586,[99990579]=-19.6598,[99990580]=-467.061,[99990581]=-361.861,[99990602]=-261.56,[99990603]=-8.20548,[99990604]=-122.391,[99990912]=-306.555,[99990914]=-24.9734,[99990915]=-8.7369,[99990917]=-24.3173,[99990936]=27.9039,[99990960]=-82.7762,[99990962]=-141.771,[99990963]=-38.8835,[99990964]=-36.3934,[99990965]=-156.749,[99990986]=-432.681,[99990987]=-111.318,[99990988]=-117.825,[99993624]=-35.4839,[99993651]=24.2436,[99993675]=21.2229,[99993984]=62.2992,[99993988]=-7.4723,[99994008]=6.37559,[99994035]=17.1451,[99994037]=-72.8424,[99994058]=-59.7133,[99994059]=0.276368,[99994368]=-7.05624,[99994369]=4.86068,[99994370]=-44.77,[99994392]=9.32297,[99994397]=14.1188,[99994417]=17.1134,[99994419]=2.4404,[99994421]=-29.0873,[99994442]=28.3831,[99994443]=36.0744,[99994444]=14.9232,[99994752]=32.0158,[99994803]=-13.9218,[99994826]=-34.4629,[99994827]=-5.22982,[99995136]=17.8066,[99995139]=-8.22134,[99995140]=4.78698,[99995141]=5.69859,[99995161]=-23.1492,[99995162]=-6.60582,[99995164]=8.78786,[99995185]=-10.6788,[99995187]=-38.6972,[99995188]=-89.2456,[99995189]=-24.9861,[99995211]=-3.0509,[99995212]=-13.8717,[99995520]=15.1365,[99995523]=21.5497,[99995525]=18.8357,[99995544]=20.0226,[99995545]=38.9315,[99995547]=6.9382,[99995549]=18.0429,[99995568]=-49.1818,[99995569]=-33.3591,[99995571]=-2.84055,[99995572]=-6.6681,[99995594]=-16.645,[99995595]=0.188255,[99995596]=-30.209,[99998208]=2.03394,[99998592]=4.85965,[99998616]=1.97122,[99998642]=15.4179,[99998643]=13.8252,[99998667]=2.98347,[99998976]=1.14335,[99998977]=-38.7448,[99998980]=-6.073,[99999000]=-0.990207,[99999002]=0.643702,[99999003]=-2.45395,[99999027]=-70.4062,[99999793]=13.6669,[99999795]=-49.7643,[99999819]=7.58383,[100000128]=-27.1586,[100000129]=-6.83938,[100000176]=-30.4632,[100000179]=-50.8848,[100000181]=-8.85686,[100000204]=-5.34301,[100016640]=37.6955,[100017072]=1.54424,[100017096]=-39.8735,[100017101]=29.0171,[100017408]=29.5546,[100017411]=-8.47455,[100017413]=50.6964,[100017432]=-5.07781,[100017456]=-52.7828,[100017457]=-62.5303,[100017480]=-2.08114,[100018176]=9.03526,[100018177]=56.6736,[100018224]=29.0495,[100018248]=-67.5382,[100018560]=7.24811,[100018562]=-23.8678,[100018584]=57.3564,[100018609]=15.9783,[100018633]=-5.23383,[100021248]=-7.9976,[100021632]=68.5951,[100021680]=51.0137,[100021684]=-25.1521,[100021685]=-0.436461,[100021704]=6.84067,[100022016]=93.2438,[100022021]=28.6504,[100022040]=33.8741,[100022064]=-16.0624,[100022088]=34.6122,[100022424]=-89.181,[100022448]=-26.3622,[100022784]=12.0457,[100022832]=25.389,[100022856]=-27.6387,[100022857]=6.94197,[100023168]=22.3426,[100023169]=7.10527,[100023170]=45.6347,[100023171]=8.92284,[100023173]=4.83286,[100023220]=28.4642,[100023221]=48.7457,[100023240]=9.73806,[100026288]=-9.83925,[100026314]=20.8955,[100026648]=-16.5269,[100026672]=4.92902,[100027780]=5.10376,[100030899]=32.8938,[100031232]=82.1365,[100031235]=25.0128,[100031236]=64.654,[100031237]=38.8986,[100031256]=125.452,[100031261]=25.2055,[100031280]=35.6143,[100031283]=84.3547,[100031285]=84.8133,[100031306]=33.9173,[100031307]=88.3379,[100031308]=46.6574,[100032384]=57.5299,[100032386]=86.3229,[100032388]=-109.705,[100032408]=92.671,[100032432]=102.312,[100032435]=44.6826,[100032436]=13.4561,[100032458]=86.7326,[100032459]=76.6761,[100032460]=56.1273,[100035840]=90.809,[100035844]=-0.400124,[100035845]=62.8558,[100035864]=62.8018,[100035865]=38.3919,[100035891]=86.7167,[100035915]=87.6638,[100035916]=79.6527,[100036611]=8.99669,[100036683]=10.0407,[100036992]=67.0692,[100036993]=80.5029,[100036997]=42.5172,[100037016]=119.807,[100037017]=26.3153,[100037018]=44.0534,[100037041]=16.6295,[100037043]=79.384,[100037066]=49.6024,[100037067]=84.7872,[100037068]=16.7713,[100041675]=18.9122,[100045056]=-2.40695,[100045059]=39.3202,[100045060]=-55.4373,[100045080]=6.91857,[100045107]=10.0704,[100045130]=-5.7917,[100045131]=-10.087,[100046210]=-290.209,[100046211]=15.8489,[100046213]=11.301,[100046232]=-8.63422,[100046234]=-31.071,[100046235]=0.294291,[100046256]=-228.073,[100046258]=-78.8292,[100046259]=-5.63145,[100046260]=-0.584186,[100046282]=-53.134,[100046283]=6.24305,[100046284]=-168.224,[100048922]=-50.1261,[100049331]=3.80951,[100049664]=16.1711,[100049668]=-25.7168,[100049688]=7.11182,[100049715]=7.70444,[100049739]=-3.65644,[100049740]=-6.20486,[100050816]=-3.92598,[100050817]=15.6861,[100050818]=8.47191,[100050841]=-38.5478,[100050844]=7.71808,[100050864]=0.422151,[100050865]=-34.0407,[100050868]=-20.9613,[100050890]=-119.013,[100050891]=-12.2671,[100050892]=-72.2248,[100054272]=-18.512,[100054274]=-25.7934,[100054323]=13.8678,[100054346]=-30.1468,[100054347]=-16.3269,[100055448]=12.0013,[100055498]=-33.55,[100055499]=-6.84938,[100055500]=4.37605,[100072704]=79.4077,[100072705]=17.4384,[100072728]=48.8866,[100072752]=-39.0712,[100072776]=-6.99903,[100072778]=8.61741,[100073544]=19.7655,[100073548]=-18.7412,[100073856]=27.9739,[100073860]=26.3495,[100073882]=-8.91068,[100073904]=-21.9784,[100073905]=-45.6667,[100073906]=-5.38621,[100073928]=-215.931,[100073929]=9.88357,[100076573]=32.2463,[100077000]=6.09305,[100077313]=27.0142,[100077336]=93.5313,[100077360]=-8.92311,[100077363]=-11.2828,[100077384]=33.2747,[100077388]=13.7361,[100078152]=23.8866,[100078464]=31.1628,[100078469]=19.1684,[100078488]=42.0526,[100078512]=36.7227,[100078515]=-10.7269,[100078536]=6.98721,[100078537]=-1.28265,[100078539]=9.07849,[100081920]=-18.0949,[100085760]=95.0032,[100086144]=75.8177,[100086146]=51.151,[100086147]=44.4654,[100086148]=79.424,[100086149]=44.5448,[100086173]=105.243,[100086195]=81.4469,[100086219]=92.2056,[100086528]=95.4078,[100086530]=74.8671,[100086531]=18.8,[100086533]=76.9561,[100086552]=30.9059,[100086603]=89.9295,[100086915]=43.2018,[100087296]=101.149,[100087299]=25.4968,[100087301]=36.4604,[100087371]=16.9354,[100087680]=63.6663,[100087682]=81.6046,[100087683]=32.808,[100087684]=-5.85958,[100087731]=74.7207,[100090368]=46.3158,[100090752]=98.1567,[100090754]=75.1826,[100090756]=31.9439,[100090757]=61.8365,[100090827]=88.4507,[100091136]=86.9038,[100091138]=23.5358,[100091140]=64.0678,[100091160]=59.9293,[100091210]=38.4462,[100091211]=73.7374,[100091520]=53.4084,[100091525]=92.131,[100091904]=24.8108,[100091906]=26.8095,[100091907]=71.8491,[100091908]=29.9787,[100091928]=52.8477,[100091955]=59.6949,[100091979]=81.2242,[100091980]=51.9875,[100092288]=91.7325,[100092289]=56.7435,[100095360]=12.2791,[100095819]=-10.4904,[100096587]=15.0167,[100096971]=10.9541,[100099584]=-73.0488,[100099968]=7.56968,[100099970]=-30.6076,[100099973]=-10.0825,[100100018]=-92.2336,[100100019]=4.76987,[100100043]=-33.628,[100100352]=-52.0346,[100100354]=-104.972,[100100355]=-9.84326,[100100426]=-131.336,[100100427]=-29.6194,[100100428]=17.5373,[100100736]=-123.83,[100100740]=3.4768,[100101120]=-456.634,[100101123]=-19.1787,[100101124]=40.9664,[100101125]=-255.658,[100101146]=-21.5285,[100101171]=-76.7016,[100101172]=44.9246,[100101194]=-42.0519,[100101195]=12.7383,[100101504]=-2.92425,[100101506]=-23.8738,[100101507]=-16.9455,[100101508]=-14.4891,[100101509]=-28.1187,[100101555]=20.7251,[100101578]=-60.0716,[100101579]=-0.256619,[100104192]=5.20676,[100104243]=14.095,[100104267]=38.9219,[100104576]=32.0195,[100104577]=16.7781,[100104579]=9.96285,[100104581]=17.6941,[100104625]=-3.65666,[100104626]=-23.5018,[100104627]=36.5119,[100104629]=6.69542,[100104651]=10.642,[100104652]=18.4227,[100104960]=28.758,[100104961]=37.5756,[100104964]=50.4858,[100104984]=25.3547,[100105011]=18.7205,[100105035]=36.8823,[100105344]=26.2498,[100105349]=6.98892,[100105368]=-23.0065,[100105395]=-7.34989,[100105419]=5.56362,[100105728]=32.7766,[100105729]=23.2449,[100105731]=10.1701,[100105732]=-1.94433,[100105733]=14.4181,[100105753]=-23.3889,[100105776]=8.83635,[100105778]=-31.7898,[100105779]=5.67326,[100105780]=7.23261,[100105802]=5.83476,[100105803]=36.6228,[100106112]=13.0159,[100106113]=9.79987,[100106114]=-7.48229,[100106116]=-68.0728,[100106117]=11.2412,[100106136]=-5.45798,[100106162]=-12.9737,[100106163]=-0.355071,[100106165]=-13.4561,[100106186]=-35.0143,[100106187]=17.2111,[100108801]=-0.360763,[100109184]=10.4667,[100109232]=-24.24,[100109235]=5.98696,[100109568]=11.1357,[100109643]=-1.22487,[100110336]=-18.2859,[100110384]=7.43151,[100110387]=-0.860576,[100110744]=7.74291,[100110795]=-8.66242,[100127256]=-2.13798,[100127616]=25.9472,[100127640]=42.3234,[100127644]=-84.1701,[100127664]=10.1287,[100127667]=25.8349,[100127688]=6.76061,[100128000]=67.7072,[100128024]=92.9803,[100128048]=60.9382,[100128072]=55.5656,[100128384]=-0.0751577,[100128385]=33.3505,[100128409]=-3.89209,[100128436]=-116.03,[100128768]=26.3817,[100128770]=-149.432,[100128772]=-33.9724,[100128773]=-4.94183,[100128792]=40.3059,[100128816]=-47.5065,[100128820]=-36.9034,[100128821]=43.1387,[100128840]=23.3227,[100128844]=-2.63206,[100129152]=2.37851,[100129155]=26.6707,[100129225]=2.59826,[100131840]=44.9855,[100131865]=25.6942,[100131888]=48.4407,[100131890]=39.4886,[100132224]=29.5236,[100132226]=-2.56017,[100132227]=-10.8771,[100132229]=-7.79148,[100132248]=-10.5725,[100132272]=40.2952,[100132296]=-17.4511,[100132300]=-2.21674,[100132608]=11.6748,[100132632]=-2.56711,[100132633]=33.384,[100132658]=44.4955,[100132680]=17.7156,[100132992]=-46.8121,[100132993]=-35.9133,[100132994]=-4.10231,[100133017]=-12.5626,[100133376]=3.00999,[100133377]=11.6331,[100133380]=12.1628,[100133400]=12.1988,[100133402]=-38.1512,[100133405]=15.1157,[100133424]=-22.459,[100133425]=-4.82105,[100133426]=-17.5703,[100133427]=-3.15423,[100133428]=-14.9308,[100133449]=-0.393738,[100133760]=17.4252,[100133761]=-6.03175,[100133764]=-9.14052,[100133784]=12.0541,[100133808]=-2.16586,[100133809]=8.34275,[100133832]=-57.2887,[100136448]=7.0054,[100136496]=11.5555,[100136832]=2.23148,[100136836]=-31.8993,[100136856]=-11.3245,[100136883]=3.13436,[100136904]=2.8967,[100137984]=6.61725,[100137987]=-4.54368,[100138008]=-1.54794,[100138009]=-26.0756,[100138032]=-8.03135,[100138033]=15.5155,[100138392]=8.28101,[100138416]=6.53648,[100196352]=72.3963,[100196736]=89.0582,[100196739]=50.3331,[100196740]=70.5724,[100196741]=67.8027,[100197120]=30.0236,[100197121]=29.8824,[100197123]=98.586,[100197124]=51.3187,[100197125]=115.098,[100197504]=55.0165,[100197889]=-130.319,[100197963]=31.238,[100198272]=37.39,[100200960]=10.9761,[100200963]=7.87576,[100201344]=23.8576,[100201345]=56.3851,[100201349]=59.0521,[100201728]=92.7741,[100201732]=35.7028,[100201733]=171.905,[100202497]=67.7867,[100202498]=86.5615,[100202500]=79.3208,[100210176]=24.9497,[100210227]=-370.133,[100210560]=-121.842,[100210563]=31.3358,[100210609]=11.4811,[100210611]=-18.7573,[100210612]=-1.88703,[100210944]=-121.136,[100210945]=26.0326,[100210947]=22.9835,[100210968]=-13.0846,[100210995]=-21.1534,[100211376]=13.6993,[100211380]=26.9654,[100211381]=19.2832,[100211713]=9.15799,[100211715]=-19.8361,[100211736]=7.57077,[100211740]=-122.376,[100211761]=-19.6785,[100211763]=-39.3063,[100212096]=0.875809,[100212097]=-39.6241,[100212099]=-35.9739,[100212100]=7.93617,[100212101]=-25.5292,[100212120]=6.19603,[100212146]=-16.5535,[100212147]=-26.5535,[100212148]=-7.10751,[100212172]=26.7602,[100215168]=55.9049,[100215219]=-10.595,[100215552]=5.06535,[100215555]=40.2439,[100215600]=-5.62323,[100215603]=-87.0136,[100215604]=-23.099,[100216322]=38.2128,[100216369]=-13.1019,[100216371]=-14.5004,[100216395]=-27.7114,[100216704]=2.30863,[100216705]=-58.7713,[100216706]=-33.1878,[100216728]=-20.3984,[100216752]=12.0101,[100216754]=-51.1963,[100216779]=11.7989,[100219827]=-3.65461,[100220165]=-35.4988,[100221312]=-29.5166,[100238208]=43.821,[100239363]=32.2971,[100239432]=7.4378,[100239744]=13.9369,[100252416]=82.0346,[100252419]=37.5942,[100257024]=139.048,[100266240]=28.7698,[100266241]=-48.6891,[100266291]=-47.9,[100266315]=-1.60057,[100266316]=-9.41374,[100267392]=-23.4668,[100267393]=-57.9794,[100267394]=22.6041,[100267395]=7.00833,[100267418]=-29.3922,[100267440]=-3.88526,[100270464]=10.3601,[100270848]=-26.2525,[100270851]=37.9273,[100270872]=-8.30988,[100272000]=-51.8412,[100272001]=17.0526,[100272003]=22.6688,[100272004]=-19.8665,[100272051]=-4.74581,[100275456]=-9.58918,[100275480]=5.23959,[100275531]=-0.570652,[100276656]=4.71117,[100295040]=22.0738,[100295045]=11.7772,[100306945]=20.5833,[100307328]=104.303,[100307331]=30.1945,[100307332]=26.8812,[100307404]=55.1756,[100307712]=27.6838,[100307713]=75.3811,[100307717]=83.1824,[100307787]=69.1385,[100308096]=-0.29486,[100308101]=-0.311272,[100308481]=59.3121,[100308482]=22.5161,[100308865]=-97.144,[100308868]=23.0718,[100308869]=9.72893,[100308915]=34.3405,[100311552]=33.733,[100311936]=15.827,[100311937]=30.1949,[100311987]=10.0783,[100312320]=59.2907,[100313090]=19.0349,[100316544]=14.6446,[100316547]=23.3133,[100316549]=18.3879,[100316928]=7.05387,[100320768]=27.9866,[100320819]=-279.611,[100321152]=-12.5867,[100321154]=12.9395,[100321203]=-24.0478,[100321227]=-13.8968,[100321228]=-44.6359,[100321536]=-18.8866,[100321540]=12.0386,[100321611]=-46.0873,[100321612]=-26.3523,[100321920]=61.414,[100321925]=-62.9469,[100322304]=-13.1001,[100322306]=0.199706,[100322308]=11.3802,[100322309]=-618.749,[100322352]=35.478,[100322353]=25.723,[100322354]=-163.341,[100322355]=-54.0364,[100322356]=-10.3227,[100322378]=-570.68,[100322379]=-38.8386,[100322380]=-555.649,[100322688]=-81.7304,[100322689]=6.87901,[100322691]=-309.092,[100322763]=-62.1147,[100322764]=-4.13131,[100325376]=24.0141,[100325427]=-64.6133,[100325760]=5.9868,[100325811]=8.63687,[100325813]=28.5188,[100326144]=3.10073,[100326148]=13.4001,[100326195]=1.35503,[100326219]=7.83242,[100326528]=16.3335,[100326912]=30.2347,[100326914]=58.5848,[100326917]=21.1418,[100326937]=2.48986,[100326960]=11.669,[100326987]=-14.8515,[100327296]=-1.11548,[100327300]=-17.0107,[100327347]=-15.6153,[100327371]=-6.65133,[100330752]=14.9785,[100330827]=-1.56667,[100331906]=1.62605,[100348800]=-62.29,[100348848]=-69.4594,[100348872]=-7.08139,[100349184]=19.3522,[100349187]=-64.7265,[100349232]=44.5527,[100349570]=31.2585,[100349957]=18.9838,[100349976]=20.1968,[100350024]=-44.9935,[100350029]=-367.83,[100350336]=-16.0708,[100350337]=12.1548,[100350339]=36.1511,[100350340]=14.4684,[100350360]=-18.6914,[100350384]=8.40835,[100350412]=6.75647,[100353024]=-84.8271,[100353408]=21.248,[100353413]=-30.9142,[100353456]=-2.07701,[100353457]=-117.357,[100353795]=8.47873,[100354203]=37.7518,[100354564]=-0.508353,[100354565]=4.87279,[100354584]=-44.7615,[100354609]=-5.7887,[100354613]=4.05279,[100354633]=6.66952,[100354944]=-58.9971,[100354992]=-37.8396,[100359168]=0.5076,[100359220]=0.725724,[100359240]=-17.4967,[100359244]=-11.3438,[100359600]=5.03605,[100362624]=71.7616,[100363008]=75.7453,[100363013]=20.944,[100363776]=7.15743,[100364160]=53.5872,[100364162]=72.24,[100364163]=21.6648,[100367616]=21.3859,[100367617]=8.7261,[100367618]=21.094,[100368768]=27.2102,[100368773]=24.7024,[100376832]=-59.0128,[100376833]=-79.0007,[100376837]=-56.5199,[100376907]=-30.3359,[100377985]=-45.0438,[100377986]=-271.81,[100377987]=13.8367,[100377988]=-51.0569,[100378059]=-23.5205,[100381440]=-15.4846,[100381441]=-38.6659,[100381515]=-36.9563,[100382592]=-44.3849,[100382594]=-38.693,[100382595]=-71.8063,[100382596]=-16.3759,[100382640]=-86.6306,[100386048]=0.216939,[100386049]=12.0943,[100386051]=-10.5585,[100387200]=-11.3698,[100387201]=-13.5264,[100404480]=0.753163,[100404528]=-664.668,[100404553]=-23.3082,[100405632]=-43.1852,[100405633]=24.0264,[100405637]=-32.4976,[100405656]=-4.78677,[100405680]=-55.5909,[100405681]=3.16244,[100405684]=-48.9263,[100405704]=2.99148,[100409161]=7.05849,[100410240]=26.7476,[100410264]=43.4779,[100410289]=-7.49,[100410312]=1.9163,[100413696]=-21.5194,[100417536]=-26.5394,[100417537]=24.8005,[100417920]=77.2757,[100417923]=56.9376,[100417924]=46.1717,[100417925]=67.0655,[100418304]=99.9739,[100419072]=-0.0387887,[100419077]=74.7321,[100419456]=87.4895,[100419457]=18.7692,[100422144]=43.2617,[100422528]=55.8456,[100422912]=67.5682,[100423296]=97.4376,[100423680]=87.544,[100424064]=87.0913,[100424067]=31.8709,[100424139]=46.1678,[100427520]=10.4506,[100431744]=-18.761,[100431770]=-113.12,[100432514]=28.9534,[100432562]=-140.081,[100432896]=-76.3489,[100432900]=0.587044,[100432946]=-337.396,[100432947]=5.56688,[100432970]=33.7562,[100433281]=-1.51444,[100433282]=-13.2957,[100433306]=14.8182,[100433328]=11.2141,[100433354]=23.319,[100435968]=15.0752,[100436352]=14.5938,[100436402]=14.8229,[100436427]=16.9349,[100436736]=12.6091,[100437120]=14.1768,[100437122]=20.7201,[100437504]=7.34126,[100437506]=-94.6575,[100437508]=17.5238,[100437533]=-42.121,[100437552]=13.0124,[100437579]=10.2877,[100437888]=33.7073,[100437889]=9.29891,[100437939]=-88.1928,[100459008]=-5.3557,[100459056]=21.426,[100459392]=-111.672,[100459393]=-76.7314,[100459416]=-640.518,[100459440]=-88.9717,[100459445]=-58.3966,[100459776]=-442.33,[100460544]=15.0586,[100460545]=-21.5273,[100460549]=-5.30399,[100460592]=-34.7861,[100463664]=20.3967,[100464000]=10.7705,[100464001]=-89.2722,[100464432]=20.9956,[100464768]=-30.5196,[100465152]=3.15362,[100465153]=18.6809,[100465201]=3.28822,[100465536]=-3.41253,[100465584]=8.27884,[100468656]=11.4426,[100469761]=-3.49946,[100469808]=-2.78255,[100487424]=-22.0265,[100493186]=15.9806,[100496640]=8.93633,[100496643]=9.96336,[100497792]=-16.1016,[100516296]=17.4018,[100528128]=34.647,[100528512]=95.9651,[100528513]=46.7539,[100528514]=-78.9959,[100528515]=12.0504,[100528517]=39.1843,[100528587]=32.5193,[100528896]=56.9962,[100528897]=33.5521,[100528900]=46.4886,[100529664]=43.234,[100529665]=80.8023,[100530048]=54.9423,[100532736]=81.819,[100532737]=11.0268,[100533120]=81.7281,[100533121]=46.3954,[100533123]=38.3507,[100533504]=37.1833,[100533507]=91.6767,[100533509]=36.7527,[100533888]=20.6845,[100534272]=20.213,[100534275]=8.1217,[100541952]=-61.8131,[100541953]=17.3357,[100542336]=35.2505,[100542340]=-142.779,[100542360]=-71.4898,[100542361]=9.1626,[100542387]=-13.5139,[100542389]=-4.6494,[100542720]=-7.89016,[100542723]=-31.3203,[100542725]=-24.5902,[100542744]=-4.65412,[100542768]=-28.9357,[100542769]=-11.6212,[100542771]=28.9028,[100542795]=-29.2956,[100543108]=-140.976,[100543488]=-417.842,[100543489]=-29.0862,[100543491]=-2.55304,[100543493]=-265.34,[100543512]=-31.4688,[100543514]=-88.1159,[100543536]=-362.804,[100543537]=-3.83384,[100543538]=2.80079,[100543539]=-18.8615,[100543563]=24.2622,[100543872]=-29.6311,[100543873]=-67.0317,[100543874]=-80.3363,[100543875]=-2.10938,[100543876]=-23.2324,[100543877]=-1.27972,[100543920]=-19.6823,[100543921]=-432.716,[100543922]=-29.341,[100543923]=-25.4502,[100543946]=24.2849,[100546560]=9.96486,[100546608]=15.1256,[100546944]=6.27802,[100546945]=29.8232,[100546947]=9.87704,[100546992]=-6.49765,[100546995]=-1.16209,[100547328]=-7.48749,[100547330]=5.26036,[100547331]=15.6989,[100547352]=-32.0984,[100547377]=15.1167,[100547379]=11.3966,[100547712]=14.0698,[100547761]=-5.08832,[100547763]=-32.7552,[100548096]=-1.0627,[100548097]=33.8006,[100548099]=-57.9738,[100548101]=14.114,[100548124]=-21.7205,[100548144]=-68.5602,[100548145]=-44.1191,[100548147]=-12.592,[100548171]=-1.69913,[100548172]=-8.50092,[100548480]=-31.4736,[100548481]=-26.858,[100548483]=-56.7048,[100548484]=-24.6399,[100548485]=-50.3872,[100548504]=28.0488,[100548508]=-1.58019,[100548528]=-43.0638,[100548529]=-5.85425,[100548530]=-13.6676,[100548531]=-45.4212,[100551168]=3.08763,[100551552]=-2.39693,[100551576]=-18.0179,[100551601]=7.71667,[100551603]=-5.16483,[100551605]=14.1312,[100551936]=-24.0123,[100551937]=3.74267,[100552011]=-1.53325,[100552704]=4.3883,[100552752]=3.96546,[100552754]=-46.0646,[100552755]=-23.3392,[100553088]=-51.9241,[100553089]=5.36167,[100553139]=-7.88963,[100570369]=37.4005,[100570440]=-12.0159,[100574976]=-4.88691,[100575360]=-10.2805,[100576130]=-45.1217,[100583808]=44.7631,[100584192]=115.827,[100585346]=45.635,[100588416]=10.1511,[100588800]=109.729,[100588803]=55.8014,[100589952]=27.9037,[100589954]=19.8744,[100598016]=-1.89127,[100598018]=-214.819,[100598019]=-421.003,[100598069]=-23.4437,[100599168]=-13.071,[100599169]=-30.8565,[100599170]=-229.079,[100599171]=-38.7858,[100599172]=4.9949,[100599173]=1.45946,[100599192]=6.76235,[100599219]=1.39229,[100601856]=19.3339,[100602624]=-17.9622,[100602626]=-3.64704,[100602627]=1.18793,[100603008]=4.9481,[100603776]=13.7925,[100603777]=-15.0408,[100603780]=1.28318,[100603781]=6.34897,[100603805]=0.580638,[100603824]=-5.31762,[100603826]=0.497812,[100603827]=1.02102,[100606852]=-3.0702,[100607232]=4.49487,[100608384]=6.7651,[100638720]=28.5702,[100638725]=-12.9955,[100639104]=83.5419,[100639105]=69.6277,[100639109]=43.1202,[100639128]=34.6723,[100639179]=17.9768,[100639488]=97.9538,[100639493]=18.8477,[100639512]=36.3388,[100639517]=28.7141,[100639539]=68.8405,[100639875]=32.2256,[100640256]=-3.30311,[100640640]=22.3084,[100640641]=58.4586,[100640643]=16.5009,[100643328]=64.0617,[100643715]=40.3645,[100643716]=35.6677,[100643717]=67.3218,[100644096]=83.7644,[100644097]=42.1834,[100644098]=5.04579,[100644099]=36.0033,[100644100]=57.1766,[100644864]=77.1776,[100645248]=41.3545,[100645249]=11.2417,[100645251]=72.9282,[100652544]=15.1068,[100652546]=-107.091,[100652619]=2.96433,[100652928]=-6.65471,[100652929]=-38.1869,[100652930]=-27.6739,[100652931]=13.8376,[100652976]=-46.315,[100652977]=-16.837,[100652979]=-20.147,[100653003]=-5.87265,[100653004]=-90.8247,[100653312]=-25.3042,[100653314]=21.4567,[100653315]=-15.1881,[100653336]=-33.0267,[100653388]=-15.0624,[100654080]=0.757261,[100654081]=-384.335,[100654082]=-130.322,[100654085]=-81.0182,[100654128]=-2.00622,[100654129]=-8.00288,[100654131]=-40.549,[100654155]=27.3132,[100654464]=5.13163,[100654488]=19.7333,[100654512]=-81.5421,[100654515]=-90.7423,[100657153]=-36.1215,[100657176]=13.1529,[100657226]=8.85147,[100657536]=39.0753,[100657540]=8.76825,[100657586]=-12.8189,[100657588]=-2.18846,[100657611]=45.9076,[100657920]=14.9059,[100657925]=34.602,[100657995]=-3.92698,[100658304]=-36.3636,[100658355]=1.28939,[100658688]=0.300674,[100658690]=0.469211,[100658712]=-12.0725,[100658736]=-57.7354,[100658737]=15.1824,[100658739]=-32.1737,[100658740]=-41.6022,[100658762]=-32.8105,[100658763]=-63.662,[100659072]=11.9134,[100659073]=-0.888116,[100659077]=-5.97788,[100659096]=-38.2786,[100659120]=-12.0767,[100659147]=-32.031,[100659148]=0.684425,[100661760]=2.38352,[100662144]=-34.3063,[100662195]=-19.4677,[100662219]=-16.9278,[100662963]=-29.1932,[100663296]=4.89966,[100663346]=-34.4668,[100663347]=-11.7754,[100663371]=7.41664,[100663756]=-28.8424,[100680240]=-1.19374,[100680576]=-15.2745,[100680624]=-107.352,[100680960]=-17.6034,[100680961]=37.1468,[100681344]=-1.82082,[100681729]=17.8377,[100681730]=0.984653,[100681752]=-53.9683,[100681776]=-4.80404,[100681777]=1.44204,[100681801]=-18.9821,[100682112]=8.18522,[100682115]=-1.4684,[100682160]=-13.5126,[100682161]=35.2664,[100682184]=-30.4905,[100685184]=53.4257,[100685188]=26.8851,[100685232]=-51.9444,[100685256]=-28.943,[100685257]=-6.03058,[100685259]=-13.6505,[100685568]=7.78312,[100685573]=-26.3271,[100685616]=16.5343,[100685640]=17.7926,[100685952]=-17.4902,[100686024]=13.0955,[100686336]=6.4377,[100686337]=37.0903,[100686360]=25.1321,[100686384]=-16.6765,[100686410]=2.03369,[100686411]=4.56711,[100686720]=-14.9654,[100686721]=10.4086,[100686724]=20.0825,[100686725]=16.4117,[100686768]=38.7827,[100686792]=-12.4076,[100686793]=19.0412,[100689480]=1.36006,[100689792]=-9.76994,[100689816]=-6.84688,[100690968]=-17.2838,[100691328]=3.26992,[100691381]=1.61423,[100694784]=81.6424,[100694789]=43.3855,[100695554]=-53.6029,[100695936]=38.7942,[100695939]=46.8515,[100699012]=8.9858,[100699392]=120.684,[100699397]=17.7081,[100700160]=18.5986,[100700544]=60.048,[100700546]=12.0741,[100700549]=15.8536,[100708608]=8.05769,[100708659]=-22.2838,[100709760]=-15.9913,[100709761]=-87.41,[100709765]=-41.931,[100713216]=-3.25256,[100713221]=-68.0458,[100714368]=-34.8239,[100714369]=12.6839,[100714370]=-55.348,[100714372]=-10.6662,[100717824]=-25.5112,[100717825]=-43.3258,[100718981]=-10.5326,[100736256]=36.5593,[100736304]=-20.4794,[100736328]=-28.4077,[100736332]=-7.02349,[100737408]=4.42599,[100737412]=29.5959,[100737433]=-6.73743,[100737456]=5.31504,[100737457]=-176.496,[100737480]=-26.3104,[100737482]=-59.5589,[100740864]=26.0704,[100740888]=42.4121,[100740936]=19.2075,[100742016]=38.2405,[100742020]=20.0565,[100742040]=-13.0762,[100742065]=3.50912,[100742089]=3.35428,[100746701]=-22.6582,[100749312]=74.0542,[100749696]=62.5585,[100749700]=11.6999,[100750080]=80.7212,[100750084]=12.8749,[100750848]=33.2221,[100750850]=80.8475,[100751232]=74.8472,[100751236]=57.4508,[100753920]=32.0564,[100754304]=107.09,[100754688]=11.9209,[100754691]=16.6609,[100754692]=24.5623,[100754693]=31.038,[100755456]=37.7701,[100755840]=65.1942,[100763140]=27.6981,[100763520]=0.34526,[100763521]=-228.706,[100763522]=20.9954,[100763523]=1.32917,[100763595]=10.3505,[100763904]=-34.9167,[100763905]=24.6086,[100763956]=-19.8621,[100763979]=-62.3365,[100764288]=24.3533,[100764338]=-24.3099,[100764672]=-28.7083,[100764673]=-144.716,[100764674]=-58.9192,[100764675]=-42.8578,[100764676]=-529.986,[100764723]=-92.8998,[100764747]=-125.836,[100765057]=-140.656,[100765058]=-123.577,[100765080]=-640.246,[100765107]=-200.617,[100765131]=-96.5226,[100765132]=-129.635,[100767744]=10.8476,[100767745]=11.4702,[100767795]=-29.917,[100768128]=53.1932,[100768152]=-20.9757,[100768896]=-29.2294,[100768900]=19.0409,[100769280]=24.4417,[100769281]=-43.9321,[100769283]=11.3252,[100769331]=5.34441,[100769356]=4.49281,[100769688]=13.7535,[100769716]=-13.9433,[100790785]=-78.4164,[100790808]=4.95915,[100791168]=-150.66,[100791216]=-103.294,[100791217]=-15.2339,[100791220]=-41.0884,[100791600]=48.5073,[100791937]=-92.0593,[100791938]=-842.757,[100791960]=-47.2905,[100791984]=27.5394,[100792320]=-286.945,[100792321]=-35.5386,[100792322]=-23.266,[100792345]=-19.2659,[100792368]=-135.78,[100792369]=-54.7229,[100792370]=-117.315,[100792371]=5.61956,[100792392]=-27.1054,[100792704]=19.2921,[100792708]=-81.117,[100795393]=32.9901,[100795397]=33.2281,[100795776]=-10.1868,[100795824]=-95.4245,[100796160]=-1.45142,[100796161]=31.2335,[100796208]=-0.241614,[100796544]=-34.6389,[100796545]=-4.00516,[100796549]=-9.20317,[100796568]=-13.8781,[100796592]=-4.32355,[100796928]=22.055,[100796978]=-71.1116,[100796979]=-54.7553,[100797312]=13.4214,[100797362]=-122.329,[100800384]=-16.2857,[100800433]=17.0739,[100805376]=19.3504,[100809984]=49.6363,[100846896]=-70.843,[100851456]=-2.8718,[100859907]=81.8074,[100860288]=100.74,[100864896]=45.009,[100873779]=-51.0651,[100874112]=-28.0766,[100874115]=-21.2521,[100874160]=23.8829,[100874496]=-80.2244,[100874499]=4.5369,[100874547]=-0.0121182,[100875266]=-484.71,[100875267]=-20.0046,[100875315]=4.42269,[100875316]=-39.1565,[100875651]=-2.19443,[100875652]=-14.0874,[100875696]=-11.7325,[100875698]=-48.8101,[100875699]=-37.002,[100875723]=-72.4745,[100878720]=-20.8175,[100878721]=4.63816,[100878768]=7.57013,[100878771]=-44.2178,[100879104]=11.5437,[100879108]=-55.1298,[100879109]=-26.0653,[100879155]=-18.8507,[100879489]=-3.56686,[100879872]=-2.14908,[100879920]=13.2438,[100879921]=-25.9134,[100879923]=-33.5884,[100880256]=-41.2163,[100880282]=-2.86237,[100880307]=8.80911,[100884531]=-2.23769,[100884864]=-37.6066,[100884915]=-11.1199,[100902144]=70.0142,[100903296]=2.4911,[100917125]=-20.758,[100921732]=24.0646,[100929792]=-1.3433,[100929843]=3.21538,[100930944]=-49.6446,[100930945]=12.5948,[100930946]=-23.1528,[100930968]=1.53321,[100930992]=-40.2759,[100930993]=-23.6515,[100930995]=-5.33604,[100931019]=-3.22256,[100934400]=-14.7679,[100935552]=-17.7654,[100935600]=3.36875,[100940160]=1.01503,[100958592]=-55.4807,[100958593]=-29.6982,[100958594]=-98.2716,[100958595]=1.83812,[100963248]=-0.0334906,[100970882]=-48.5611,[100970883]=73.0436,[100975488]=46.327,[100975493]=37.1317,[100975873]=36.4935,[100977024]=18.1102,[100984704]=-77.816,[100984707]=-18.5003,[100984755]=-22.438,[100985856]=-31.1917,[100985857]=-349.035,[100985931]=11.8107,[100986291]=24.3633,[100989363]=-49.2507,[100990465]=-1.61452,[100990466]=-22.9579,[100990515]=10.9812,[100990517]=6.80966,[100990849]=-15.393,[101013123]=4.22309,[101013504]=-55.6297,[101013528]=-68.5948,[101013552]=-25.6373,[101013576]=2.14634,[101013888]=-27.9852,[101013889]=10.1581,[101013936]=14.9347,[101016960]=60.1791,[101018112]=1.98808,[101018116]=-31.3325,[101018544]=-13.3974,[101022720]=4.98488,[101041536]=13.6055,[101069184]=1.06318,[101081475]=17.7594,[101081856]=53.6008,[101095296]=-79.3815,[101095347]=-60.4643,[101096448]=-120.502,[101096449]=39.351,[101123328]=-47.4747,[101124096]=10.445,[101127552]=-42.8012,[101127600]=-3.3337,[101128704]=-6.65274,[101128705]=0.863219,[101192064]=95.4602,[101193216]=50.4861,[101196672]=41.9243,[101197824]=60.7857,[101205555]=-6.82131,[101205888]=-53.417,[101205912]=-88.3904,[101205939]=9.67892,[101206272]=-53.8258,[101206273]=11.1267,[101206323]=18.4627,[101206347]=-49.9581,[101206707]=-7.09505,[101207040]=-173.382,[101207043]=-107.23,[101207044]=20.5231,[101207424]=-6.97611,[101207426]=-9.26733,[101207427]=-10.2454,[101207428]=3.29988,[101207453]=-212.756,[101207472]=-35.2183,[101207475]=-91.5514,[101207476]=-112.346,[101210496]=4.98355,[101210497]=-4.11454,[101210880]=8.13104,[101210881]=37.6993,[101211312]=-54.613,[101211648]=-25.706,[101211649]=-126.382,[101211650]=-16.1928,[101211651]=-21.0179,[101211699]=-31.0586,[101212032]=-26.8163,[101212033]=-51.2253,[101212034]=-85.2623,[101212035]=-13.4116,[101212036]=8.10591,[101212037]=-10.2478,[101212080]=-25.02,[101212083]=-30.1858,[101215104]=8.60672,[101215877]=-50.2759,[101216256]=-37.9496,[101216307]=-38.3326,[101216641]=-17.4934,[101216643]=-34.8715,[101233536]=11.0087,[101233920]=20.5565,[101235072]=-14.0959,[101235144]=-8.7981,[101239752]=3.49616,[101247744]=45.561,[101248900]=42.2785,[101261568]=-28.3585,[101261571]=25.4462,[101261619]=-21.4862,[101262721]=23.1075,[101262768]=-41.1558,[101262771]=4.15684,[101262795]=-3.69763,[101266179]=19.8418,[101267328]=-47.3817,[101267330]=-1.28548,[101267331]=1.80535,[101267377]=-54.2112,[101271939]=-17.0992,[101290368]=3.98311,[101290369]=-258.951,[101290370]=-327.86,[101294977]=4.34237,[101302656]=12.2792,[101303811]=28.787,[101304195]=56.6434,[101308800]=11.1606,[101316096]=-6.67646,[101316097]=3.09309,[101316480]=-149.245,[101316481]=-41.247,[101316483]=14.1878,[101317299]=5.37618,[101317632]=-61.3372,[101317633]=-245.674,[101317634]=-89.3488,[101317635]=-21.7516,[101317707]=-0.125337,[101318016]=2.22977,[101318018]=26.7625,[101321088]=-35.6722,[101321092]=10.0413,[101321856]=16.5662,[101322240]=-0.836637,[101322241]=-17.7098,[101322242]=-98.0993,[101322244]=-2.84728,[101322245]=-26.256,[101322288]=-66.7579,[101322291]=8.452,[101322624]=14.1774,[101322699]=-7.96128,[101325747]=-3.2066,[101326896]=-30.458,[101326897]=4.79823,[101344128]=5.67332,[101344512]=-15.506,[101344560]=11.4005,[101345280]=-69.7863,[101345281]=-47.0573,[101345664]=0.458775,[101345668]=-8.42702,[101345713]=-369.592,[101348739]=-3.98757,[101348784]=-6.73608,[101349888]=14.7732,[101349936]=-75.7931,[101349940]=-19.0532,[101349960]=18.8701,[101350273]=-2.08795,[101350274]=-5.25694,[101354880]=-12.442,[101358336]=26.4993,[101358340]=11.8985,[101373315]=12.2381,[101400960]=-48.6156,[101400961]=-26.7426,[101400985]=22.1742,[101405568]=-71.7325,[101410178]=-65.9907,[101413248]=11.2196,[101413632]=7.27996,[101417861]=54.6868,[101427072]=-38.8552,[101427505]=-35.2957,[101428224]=-14.2183,[101428659]=-19.381,[101431680]=-30.3182,[101432832]=5.5287,[101432883]=-12.2155,[101454337]=-45.9235,[101454720]=-95.967,[101454723]=-67.3719,[101454768]=-5.47441,[101455872]=-210.71,[101455873]=42.2703,[101455898]=-146.68,[101455944]=-13.4088,[101459328]=45.7912,[101482827]=-26.0076};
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
