// Read-only features for a new Q schema. Existing Q keys are incompatible.
local function naf_read(o,k,f=null){if(o==null)return f;try{return o[k];}catch(error){return f;}}
local function naf_num(o,k){local v=naf_read(o,k);return typeof v=="integer"||typeof v=="float"?v:0.0;}
local function native_attack_class(e){
    if(naf_num(e,"weak_time")>0)return 0;
    local motion=naf_read(e,"motion");if(typeof motion!="string")return 0;
    if(motion=="invisible")return 3;
    if(motion=="stump" || motion.find("pre")!=null || motion.find("charge")!=null)return 1;
    if(motion.find("attack")==0 || motion.find("graze_")==0 || motion=="roll" ||
       motion.find("jump_")==0)return 2;
    return 0;
}
local function native_arena_edge(p,world){
    local left=naf_read(world,"left"),right=naf_read(world,"right");
    if(left==null || right==null || right<=left)return 1;
    local margin=(right-left)*0.10;if(margin>40)margin=40;
    local x=naf_num(p,"x");return x<left+margin?0:x>right-margin?2:1;
}
local function native_attack_signal(p,e){
    local w=null;try{w=::getroottable().world;}catch(error){}
    return native_attack_class(e)*3+native_arena_edge(p,w);
}
local function native_edge_keys(p,plan,world){
    if(plan==null || plan.find("@TH175REC_STOP")!=null || naf_read(p,"enable_input")!=true)return plan;
    local left=naf_read(world,"left"),right=naf_read(world,"right"),x=naf_num(p,"x");
    if(left==null || right==null || right<=left)return plan;
    local blocked=x<left+18?"LEFT":x>right-18?"RIGHT":null;
    if(blocked==null || plan.find(blocked)==null)return plan;
    local keys=clone plan;keys.remove(keys.find(blocked));
    local toward=blocked=="LEFT"?"RIGHT":"LEFT";if(keys.find(toward)==null)keys.append(toward);
    return keys;
}

local k7_healthy_entry=true;
local context_q_choose=null;

local recovery_current_frame=0;
local function recovery_read(object,key,fallback=null){
    if(object==null)return fallback;
    try{local value=object[key];return value==null?fallback:value;}catch(error){return fallback;}
}
local function recovery_in_hitstun(player){
    local timer=recovery_read(player,"damage_time",0),active=recovery_current_frame>=0;
    if("kanako"!=null){
        local root=::getroottable(),contents=recovery_read(recovery_read(root,"scene"),"contents");
        local story=recovery_read(contents,"story_event"),session=recovery_read(recovery_read(root,"lib"),"session_data");
        active=active && recovery_read(story,"player_char")=="kanako" &&
            recovery_read(session,"stage_number")==7;
    }
    if(!active)return (typeof timer=="integer"||typeof timer=="float") && timer>0;
    local motion=recovery_read(player,"motion");
    if(typeof motion!="string")return true;
    return motion=="damage" || motion.find("damage_")==0 || motion=="dead" || motion=="ko" || motion=="ko2";
}
local trained_kanako_waterhell_beam=[[59400, 13], [59880, 19], [60360, 7], [60840, 19], [61320, 18], [61800, 11], [62280, 0], [62760, 0], [63240, 0], [63720, 0], [64200, 7], [64680, 7], [65160, 16], [65640, 2], [66120, 18], [66600, 19], [67080, 7], [67560, 7], [68040, 7], [68520, 7], [69000, 0], [69480, 0], [69960, 0], [70440, 0], [70920, 2], [71400, 18], [71880, 13], [72360, 18], [72840, 7], [73320, 2], [73800, 19], [74280, 2], [74760, 17], [75240, 16], [75720, 11], [76200, 4], [76680, 18], [77160, 0]];
local trained_kanako_story_d=[[52200, 0], [52680, 8], [53160, 14], [53640, 7], [54120, 9], [54600, 7], [55080, 13], [55560, 0], [56040, 5], [56520, 15], [57000, 4], [57480, 8], [57960, 0], [58440, 11], [58920, 11]];
local trained_kanako_story_b=[[34320, 11], [34920, 11], [35520, 0], [36120, 7], [36720, 11], [37320, 2], [37920, 12], [38520, 5], [39120, 4], [39720, 8], [40320, 4], [40920, 0], [41520, 8], [42120, 11], [42720, 10], [43320, 11], [43920, 9], [44520, 7], [45120, 6], [45720, 7], [46320, 5], [46920, 4], [47520, 7], [48120, 8], [48720, 1], [49320, 2], [49920, 2], [50520, 0], [51120, 0], [51720, 0]];
local trained_segments=[[11640, 6], [12120, 3], [12600, 2], [13080, 2], [13560, 2], [14040, 8], [14520, 8], [15000, 6], [15480, 1], [15960, 4], [16440, 6], [16920, 0], [17400, 0], [17880, 0], [18360, 0], [18840, 0], [19320, 2], [19800, 6], [20280, 6], [20760, 4], [21240, 0], [21720, 2], [22200, 7], [22680, 0], [23160, 0], [23640, 0], [24120, 0], [24600, 7], [25080, 4], [25560, 4], [26040, 7], [26520, 7], [27000, 4], [27480, 0], [27960, 2], [28440, 2], [28920, 2], [29400, 2], [29880, 2], [30360, 2], [30840, 6], [31320, 0], [31800, 0], [32280, 0], [32760, 0], [33240, 0], [33720, 2]];
local verified_actions=[[6120, 0], [6600, 3], [7080, 4], [7560, 0], [8040, 0], [8520, 0], [9000, 0], [9480, 0]];
goal_character <- "kanako"; goal_variant <- 0;
local coach=[[1875, 38, 24], [1875, 39, 175], [1875, 88, 17], [1907, 88, 17], [1911, 38, 24], [1939, 88, 17], [1947, 38, 24], [1971, 88, 17], [1983, 38, 22], [2003, 88, 17], [2005, 67, 45], [2035, 88, 15], [2058, 90, 2], [2062, 38, 22], [2062, 39, 607], [2062, 88, 1], [2062, 90, 82], [2075, 88, 13], [2100, 38, 34], [2100, 88, 13], [2125, 88, 13], [2150, 38, 24], [2150, 88, 13], [2175, 88, 13], [2199, 67, 106], [2303, 40, 140], [2305, 88, 8], [2325, 88, 13], [2350, 88, 13], [2375, 88, 13], [2400, 88, 13], [2425, 88, 13], [2450, 88, 13], [2475, 88, 13], [2479, 38, 5], [2489, 67, 50], [2500, 38, 34], [2500, 88, 13], [2525, 88, 13], [2549, 90, 120], [2550, 38, 34], [2550, 88, 13], [2575, 88, 13], [2600, 38, 34], [2600, 88, 13], [2625, 88, 13], [2650, 38, 34], [2650, 88, 13], [2669, 37, 110], [2675, 88, 13], [2700, 38, 34], [2700, 88, 13], [2725, 88, 13], [2750, 38, 34], [2750, 88, 13], [2775, 88, 13], [2779, 39, 650], [2779, 90, 125], [2800, 38, 34], [2800, 88, 13], [2825, 88, 13], [2850, 38, 34], [2850, 88, 13], [2875, 88, 13], [2900, 38, 34], [2900, 88, 13], [2925, 88, 13], [2950, 88, 9], [2959, 67, 106], [3063, 40, 140], [3075, 88, 13], [3100, 88, 13], [3125, 88, 13], [3150, 88, 13], [3175, 88, 13], [3200, 88, 13], [3225, 88, 13], [3249, 67, 50], [3250, 38, 34], [3250, 88, 13], [3275, 88, 13], [3300, 38, 34], [3300, 88, 13], [3309, 90, 120], [3325, 88, 13], [3350, 38, 34], [3350, 88, 13], [3375, 88, 13], [3400, 38, 34], [3400, 88, 13], [3425, 88, 13], [3429, 37, 110], [3450, 38, 34], [3450, 88, 13], [3475, 88, 13], [3500, 38, 34], [3500, 88, 13], [3525, 88, 13], [3539, 39, 650], [3539, 90, 125], [3550, 38, 34], [3550, 88, 13], [3575, 88, 13], [3600, 38, 34], [3600, 88, 13], [3625, 88, 13], [3650, 38, 34], [3650, 88, 13], [3675, 88, 13], [3700, 88, 13], [3719, 67, 106], [3823, 40, 140], [3825, 88, 13], [3850, 88, 13], [3875, 88, 13], [3900, 88, 13], [3925, 88, 13], [3950, 88, 13], [3975, 88, 13], [4000, 38, 34], [4000, 88, 13], [4009, 67, 50], [4025, 88, 13], [4050, 38, 34], [4050, 88, 13], [4069, 90, 120], [4075, 88, 13], [4100, 38, 34], [4100, 88, 13], [4125, 88, 13], [4150, 38, 34], [4150, 88, 13], [4175, 88, 13], [4189, 37, 110], [4200, 38, 34], [4200, 88, 13], [4225, 88, 13], [4250, 38, 34], [4250, 88, 13], [4275, 88, 13], [4299, 39, 650], [4299, 90, 125], [4300, 38, 34], [4300, 88, 13], [4325, 88, 13], [4350, 38, 34], [4350, 88, 13]];
local choice=goal_character;
local function read(x,k){if(x==null)return null;try{return x[k];}catch(e){return null;}}
local function num(x,k,fallback=0){local v=read(x,k);return typeof v=="integer"||typeof v=="float" ? v : fallback;}
local function str(x,k,fallback="-"){local v=read(x,k);return typeof v=="string" ? v : fallback;}
local function match(obj,name){local c=read(obj,name);return c!=null&&read(obj,"func_update")==c;}
local function abs(v){return v<0 ? -v:v;}
local function scalar(v){local t=typeof v;return t=="string"||t=="integer"||t=="float"||t=="bool" ? ""+v : "-";}
local wait_for=1450;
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
    if (choice=="murasa" && lesson>=2240 && lesson<3000) {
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


    if(lesson==3840 && x<4300) {
        if(x<3320){
            if(read(player,"ground")==true && n%80<28)return ["RIGHT","UP"];
            return ["RIGHT","UP","C"];
        }
        local beat=(n+variant*11)%170;
        if(variant==1)return ["RIGHT","C"];
        if(variant==2)return beat<70 ? ["RIGHT"] : ["RIGHT","C"];
        if(variant==3)return beat<61 ? ["RIGHT","DOWN","C"] : ["RIGHT","C"];
        if(variant==4)return beat<35 ? ["RIGHT","DOWN","C"] : beat<110 ? ["RIGHT","C"] : ["RIGHT","UP","C"];
        if(variant==5)return beat<80 ? ["RIGHT"] : ["RIGHT","UP","Z"];
        if(variant==6)return beat<70 ? ["RIGHT","DOWN"] : ["RIGHT","C"];
        if(variant==7)return beat<63 ? ["RIGHT","DOWN","C"] : ["RIGHT","UP","Z"];
        if(variant==8)return beat<82 ? ["RIGHT","DOWN","C"] : ["RIGHT","Z"];
        return beat<50 ? ["RIGHT","DOWN","C"] : beat<140 ? ["RIGHT","C"] : ["RIGHT","UP","C"];
    }
    if(lesson==4480 && num(enemy,"life")<=0)return ["RIGHT"];
    if(lesson>=4160 && lesson<4480){
        if(wet<full && x>lesson+270)return ["LEFT","C"];
        if(wet<full)return n%145<99 ? ["RIGHT","C"] : ["C"];
        return ["RIGHT","C"];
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
            local k=[];
            local cycle=(n+variant*7)%93;
            local range=variant%3==0 ? 65 : variant%3==1 ? 108 : 36;
            local above=by < -55;
            if(abs(bx)>range || (bx>=0&&facing<0)||(bx<0&&facing>0))k.append(toward);
            if(cycle<8 && above)k.append("UP");
            if(abs(bx)<range+48 && cycle>=8 && cycle<=15) {
                if(above || variant==3)k.append("UP");
                if(variant==4)k.append("DOWN");
                k.append("X");
            }
            if(abs(bx)<range+48 && cycle>=19 && cycle<72 && (cycle+variant*2)%13<(variant%3==1?10:6))k.append("X");
            return k;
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
            !field(player, "enable_input", false) || recovery_in_hitstun(player)) return;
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
    if (!field(player, "enable_input", false) || recovery_in_hitstun(player)) return null;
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
local function native_role_policy_frame(n){
    local variant=goal_variant;
    foreach(span in verified_actions){
        if(n<=span[0]){variant=span[1];break;}
    }
    if(n>5280 && n<=5760)variant=8;
    if(n>11160){
        foreach(choice in trained_segments){
            if(n<=choice[0]){variant=choice[1];break;}
        }
    }
    if(n>33720){
        foreach(choice in trained_kanako_story_b){
            if(n<=choice[0]){variant=choice[1];break;}
        }
    }
    if(n>51720){
        foreach(choice in trained_kanako_story_d){
            if(n<=choice[0]){variant=choice[1];break;}
        }
    }
    if(n>58920){
        foreach(choice in trained_kanako_waterhell_beam){
            if(n<=choice[0]){variant=choice[1];break;}
        }
    }
    if("native_practice_variant" in this)variant=this.native_practice_variant;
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
            entered=true;learned_at=n;
            ::print("AUTOPLAY_GOAL_BEGIN "+n+" "+actual+" "+diff+" "+stage+"\n");
        }
        if(n%12==0)::print("AUTOPLAY_METRIC "+n+" "+event+" "+stage+" "+phase+" "+clear+" "+enemyLife+" "+enemyMax+" "+playerLife+" "+num(enemy,"baria_life")+" "+continued+" "+num_kos+" "+num(player,"x")+" "+num(enemy,"com_val")+" "+num(player,"y")+" "+num(player,"water_pre_charge")+" "+num(player,"water_reload")+" "+num(player,"water_charge_max")+"\n");
        if(stage==0 && n-learned_at+1875<=4370)return seed_action(n-learned_at+1875,coach);

        if(stage==7 && enemyMax<=1 && read(read(contents,"talk"),"state")==2) {
            if(n%95<62)return ["C"];
            if(n%95<68)return ["X"];
            return n%95<74 ? ["Z"]:null;
        }
        if(read(read(contents,"talk"),"state")==1 || scene!=1 || read(player,"enable_input")!=true)
            return n%21<2 ? ["Z"] : null;
        if(recovery_in_hitstun(player))return null;
        if(stage==0)return tutorial(n,player,enemy,variant);
        if(enemyMax<=0)return ["RIGHT"];




        if(variant>=16){
            local x=num(player,"x"), y=num(player,"y"), ex=num(enemy,"x"), ey=num(enemy,"y");
            local dx=ex-x, dy=ey-y, distance=abs(dx), face=num(player,"direction_h");
            local water=num(player,"water_pre_charge"), full=num(player,"water_charge_max",1000);
            local low=read(player,"ground")==true, t=(n+variant*17)%126;
            local toward=dx>0 ? "RIGHT":"LEFT", back=dx>0 ? "LEFT":"RIGHT";
            local keys=[], shield=num(enemy,"baria_life"), wet=water<full;
            scan_projectiles(n,player,enemy,x,y);
            local p0=risk(n,x,y,[0,0],ex,ey), pleft=risk(n,x,y,[-5.5,0],ex,ey), pright=risk(n,x,y,[5.5,0],ex,ey);
            local arena=field(::getroottable(),"world"),arena_left=field(arena,"left",0),arena_right=field(arena,"right",640);
            local left=x>arena_left+24 && (x>arena_right-24 || pleft<pright);
            if(!wet && num(player,"water_reload")==0 && distance<305 && abs(dy)<150 && n%28<10)
                return [toward,"C"];
            if(!field(player,"is_graze",false) && p0>(variant==19?1.1:2.7) &&
                p0>(left?pleft:pright)+0.6){
                local evade=left?"LEFT":"RIGHT";
                return dy< -60 && !low ? [evade,"UP","Z"]:[evade,"Z"];
            }
            local reach=variant==16?101:variant==17?145:75;
            if(distance>reach+26 || (dx>0&&face<0)||(dx<0&&face>0))keys.append(toward);
            else if(distance<reach-44 && shield>0 && x>arena_left+24 && x<arena_right-24)keys.append(back);
            if(dy< -62){
                if(low){keys.append("UP"); if(variant==19 && t<42)keys.append("Z");}
                else if(wet && (t<88 || variant==17)) {
                    keys.append("UP");keys.append("C");return keys;
                }
            }
            if(wet && variant!=18 && t<60 && distance>105 && p0<2 &&
                ::_liquid_hitcount(x-82,y-120,164,190)>12){
                keys.append("C");return keys;
            }
            if(distance<265 && abs(dy)<139){
                if(low && shield>0 && variant!=17 && t<21){keys.append("DOWN");keys.append("X");}
                else if(t>24 && (n%14<7 || num(enemy,"damage_time")>0 && n%8<5))keys.append("X");
            }
            return keys;
        }
        if(variant>=13){
            local x=num(player,"x"), y=num(player,"y"), ex=num(enemy,"x"),ey=num(enemy,"y");
            local dx=ex-x, dy=ey-y, dist=abs(dx), center=dx>=0?"RIGHT":"LEFT", retreat=dx>=0?"LEFT":"RIGHT";
            local grounded=read(player,"ground")==true, wet=num(player,"water_pre_charge");
            local full=num(player,"water_charge_max",1000), f=num(player,"direction_h");
            local t=(n+variant*23)%153, space=variant==13?112:variant==14?165:82;
            scan_projectiles(n,player,enemy,x,y);
            local static_risk=risk(n,x,y,[0,0],ex,ey);
            local e1=risk(n,x,y,[-4,0],ex,ey), e2=risk(n,x,y,[4,0],ex,ey),
                  e3=risk(n,x,y,[dx>0?3:-3,-5],ex,ey);
            if(!field(player,"is_graze",false) && static_risk>(variant==13?0.8:1.4)){
                if(e3<e1 && e3<e2)return [center,"UP","Z"];
                return [e1<e2?"LEFT":"RIGHT","Z"];
            }
            local k=[];
            if(dist>space+30 || (dx>=0&&f<0)||(dx<0&&f>0)){k.append(center);}
            if(dist<space-39 && num(enemy,"baria_life")>0 && variant!=15){k.append(retreat);}
            if(abs(dy)<120 && dist<300 && wet>=full && num(player,"water_reload")==0 && t<125){
                k.append("C");return k;
            }
            if(dy< -54 && (grounded || variant==15 || t<62))k.append("UP");
            if(dy< -58 && !grounded && wet<full && variant!=15 && t<92){
                k.append("C");return k;
            }
            if(t>=106 && wet<full && static_risk<0.9 && dist>125 && ::_liquid_hitcount(x-65,y-70,130,120)>2){
                k.append("C");return k;
            }
            if(dist<275 && abs(dy)<125) {
                if(t<25 && grounded && variant!=14){k.append("DOWN");k.append("X");}
                else if(n%20<9)k.append("X");
            } else if(t<25 && dist>175)k.append("Z");
            return k;
        }
        if(variant>=9){
            local x=num(player,"x"),y=num(player,"y"),ex=num(enemy,"x"),ey=num(enemy,"y");
            local dx=ex-x,dy=ey-y, dist=abs(dx);
            local toward=dx>=0 ? "RIGHT":"LEFT", back=dx>=0 ? "LEFT":"RIGHT", facing=num(player,"direction_h");
            local grounded=read(player,"ground")==true, t=(n+variant*23)%148;
            local water=num(player,"water_pre_charge"), full=num(player,"water_charge_max",1000);
            local shield=num(enemy,"baria_life");
            scan_projectiles(n,player,enemy,x,y);
            local nose=risk(n,x,y,[dx>=0?4.5:-4.5,dy< -44 ? -2.0:0.0],ex,ey);
            local still=risk(n,x,y,[0,0],ex,ey);
            if(nose>(variant==9?2.0:3.2) && !field(player,"is_graze",false)){
                local dodge=risk(n,x,y,[dx>=0?-5:5,-3.0],ex,ey);
                if(dodge<nose)return dy< -20 ? [back,"UP","Z"] : [back,"Z"];
            }
            local keys=[];
            local space=variant==9?100:variant==10?146:variant==11?75:120;
            if(dist>space+29 || (dx<0&&facing>0)||(dx>=0&&facing<0))keys.append(toward);
            else if(dist<space-44 && shield>0)keys.append(back);
            if(dy< -75 && grounded && (t<58 || variant==11))keys.append("UP");
            if(dy< -66 && !grounded && water<full && (variant==10 || variant==11) && t<72) {
                keys.append("UP");keys.append("C");return keys;
            }
            if(water>=full && dist<280 && abs(dy)<135 && t>=16 && t<58){
                keys.append("C");return keys;
            }
            if(water<full && t>=117 && dist>=95 && still<1.3 &&
                 ::_liquid_hitcount(x-50,y-70,100,120)>5){
                keys.append("C");return keys;
            }
            if(dist<235 && abs(dy)<128){
                if((variant==9 || variant==12) && grounded && t<15){
                    keys.append("DOWN");keys.append("X");
                } else if(n%18<8)keys.append("X");
            } else if (t>=72 && t<105 && variant!=10)keys.append("Z");
            return keys;
        }
        if(variant==4)return evade_and_press(n,contents,story,arena,player,enemy);
        if(variant>0){
            local dx=num(enemy,"x")-num(player,"x"),dy=num(enemy,"y")-num(player,"y");
            local reach=variant%3==0 ? 87 : variant%3==1 ? 142 : 107;
            local faction=dx>=0 ? "RIGHT" : "LEFT";
            local away=dx<0 ? "RIGHT" : "LEFT";
            local x=num(player,"x"),y=num(player,"y");
            local facing=num(player,"direction_h"), wet=num(player,"water_pre_charge");
            local full=num(player,"water_charge_max",1000);
            local t=(n+variant*13)%113;
            local k=[];
            if(abs(dx)>reach+24 || (dx>=0&&facing<0)||(dx<0&&facing>0))k.append(faction);
            else if(abs(dx)<reach-56 && variant%2==0)k.append(away);
            if(variant>=5){
                scan_projectiles(n,player,enemy,x,y);
                if(!field(player,"is_graze",false) && risk(n,x,y,[num(player,"vx")*0.3,num(player,"vy")*0.3],num(enemy,"x"),num(enemy,"y"))>1.9){
                    local l=risk(n,x,y,[-6.5,0],num(enemy,"x"),num(enemy,"y"));
                    local r=risk(n,x,y,[6.5,0],num(enemy,"x"),num(enemy,"y"));
                    return [l<r ? "LEFT" : "RIGHT", "Z"];
                }
            }
            if(abs(dx)<300 && abs(dy)<115 && wet>=full && t<35){k.append("C");return k;}
            if(dy < -73 && (variant%2==0 || t<52)){
                if(read(player,"ground")==true || t<24)k.append("UP");
                if(read(player,"ground")!=true && wet<full && t<76)k.append("C");
            }
            if(abs(dx)<240 && abs(dy)<135){
                if(variant==2 || variant>=6){
                    if(t>=10 && t<23){k.append("DOWN");k.append("X");}
                    else if(t>=28 && t<89 && n%15<8)k.append("X");
                }else if(n%27<13){k.append("X");}
            }else if(t<23 && abs(dx)>200)k.append("Z");
            return k;
        }
        return battle(n,player,enemy,variant);
    }
    if(entered)return n%20<2 ? ["Z"] : null;
    if(n<wait_for)return null;
    if(match(title,"update_menu1")){
        if(num(title,"difficulty")>-1)return tap(n,"LEFT");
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
        ::print("AUTOPLAY_STAGE_PICK "+n+" "+num(selector,"index",-1)+" "+num(selector,"num_items",-1)+"\n");
        if(num(selector,"index")!=7)return tap(n,"DOWN",28);
        return tap(n,"Z",75);
    }
    return null;
}




local role_practice_variants=[12, 12, 14];

local role_practice_phase=0,role_practice_max=-1,role_practice_enemy=-1;
local role_practice_continue=-1,role_practice_entered=false,role_practice_stop=0,role_first_enemy_ready=false,role_first_battle_ready=false;
local function before_recovery_input(n){
    local root=::getroottable(),contents=read(read(root,"scene"),"contents");
    local story=read(contents,"story_event"),event=str(story,"event_id");
    local session=read(read(root,"lib"),"session_data"),stage=num(session,"stage_number",-1);
    local objects=read(read(contents,"battle_stage"),"obj"),player=read(objects,"player"),enemy=read(objects,"enemy");
    local current=num(session,"continue_count"),maximum=num(enemy,"life_max"),health=num(enemy,"life");
    if(stage==7 && str(story,"player_char")=="kanako"){
        role_practice_entered=true;
        if(role_practice_continue!=current){role_practice_continue=current;role_practice_phase=k7_healthy_entry?3:0;k7_healthy_entry=false;role_practice_max=-1;}
        if(num(story,"scene_id")==1 && maximum>1 && num(player,"life")>0){
            if(role_practice_max>1 && (maximum!=role_practice_max || (role_practice_enemy<=0 && health>0)))++role_practice_phase;
            role_practice_max=maximum;role_practice_enemy=health;
        }
        local q2_threat=0.0;
        if(num(story,"scene_id")==1 && num(enemy,"life_max")>1){
            scan_projectiles(n,player,enemy,num(player,"x"),num(player,"y"));
            q2_threat=risk(n,num(player,"x"),num(player,"y"),[num(player,"vx")*0.3,num(player,"vy")*0.3],num(enemy,"x"),num(enemy,"y"));
        }
        this.native_practice_variant <- context_q_choose(n,player,enemy,story,role_practice_phase,
            role_practice_variants[role_practice_phase%role_practice_variants.len()],q2_threat,0);
    }
    local keys=native_role_policy_frame(n);
    if(!role_first_enemy_ready && stage==7 && maximum>1 && health>0){
        role_first_enemy_ready=true;
        keys=keys==null?[]:clone keys;
        keys.append("@STAGE7 ROLE_ENEMY_READY "+"kanako"+" "+n);
    }
    if(!role_first_battle_ready && stage==7 && maximum>1 && health>0 &&
       num(story,"scene_id")==1 && read(player,"enable_input")==true){
        role_first_battle_ready=true;
        keys=keys==null?[]:clone keys;
        keys.append("@STAGE7 ROLE_BATTLE_READY "+"kanako"+" "+n);
    }
    local won=event=="kanako_stage7_win";
    if("kanako"=="toutetu" && role_practice_entered && stage>7)won=true;
    if(won && role_practice_stop==0)role_practice_stop=n+120;
    if(false && role_practice_stop>0 && n>=role_practice_stop)return ["@TH175REC_STOP"];
    if(n%12==0 && stage==7 && num(story,"scene_id")==1 && maximum>1){
        local out=keys==null?[]:clone keys;
        out.append("@STAGE7 ROLE "+"kanako"+" "+stage+" "+role_practice_phase+" "+maximum+" "+health+
            " "+num(player,"life")+" "+num_kos+" "+num(player,"x")+" "+num(player,"y"));
        return out;
    }
    return keys;
}

local function options_base_frame(n){recovery_current_frame=n;return before_recovery_input(n);}

// Versioned, bounded option learning. Never reuse v1 Q keys with this schema.
local function kl_read(o,k,f=null){if(o==null)return f;try{local v=o[k];return v==null?f:v;}catch(error){return f;}}
local function kl_num(o,k,f=0){local v=kl_read(o,k);return typeof v=="integer"||typeof v=="float"?v:f;}
local function kl_flags(p,air_bonus){
    if(kl_read(p,"enable_input")!=true || kl_num(p,"life")<=0)return 0;
    local free=kl_read(p,"state")==null,cancel=kl_num(p,"enable_cancel").tointeger();
    local z=(free || (kl_num(p,"graze_time")>=1 && (cancel&1)!=0)) &&
        (kl_read(p,"ground")==true || kl_num(p,"dash_limit")<1+air_bonus);
    local c=kl_num(p,"water_reload")<=0 && (free || (cancel&4)!=0);
    return (z?1:0)+(c?2:0)+(kl_read(p,"water_capture")!=null?4:0);
}
local function kl_category(p){
    local root=::getroottable(),session=kl_read(kl_read(root,"lib"),"session_data");
    local flags=kl_flags(p,kl_num(session,"air_graze"));
    return (flags&1)!=0?1:(flags&6)!=0?2:0;
}
local function make_kanako_legal_dodge(){
    local previous=false;
    return function(n,p,keys,air_bonus){
        if(keys==null || keys.find("@TH175REC_STOP")!=null)return keys;
        local z=keys.find("Z"),flags=kl_flags(p,air_bonus);
        local enough=kl_num(p,"graze_time")>=20 || kl_num(p,"water_pre_charge")>=kl_num(p,"water_charge_max",1000);
        if(z==null || (flags&1)!=0 || (flags&6)==0 || !enough){previous=false;return keys;}
        local out=clone keys;out.remove(z);
        if(out.find("C")==null)out.append("C");
        if(!previous || n%24==0)out.append("@STAGE7 K_LEGAL_DODGE z_to_c dash="+kl_num(p,"dash_limit")+
            " bonus="+air_bonus+" cancel="+kl_num(p,"enable_cancel")+" capture="+((flags&4)!=0));
        previous=true;return out;
    };
}

local function make_native_q_v2(palette,seed_values,seed_visits,seed,epsilon,minimum_phase=0,remaining_defeats=1){
    local values=clone seed_values,visits=clone seed_visits,notes=[];
    local pending=false,last_state=0,last_action=0,since=0,reward=0.0;
    local old_hp=0.0,old_enemy=0.0,old_max=0.0,old_shield=0.0,old_phase=0,old_n=-1;
    local old_weak=false,old_hazard=0,old_signal=-1;
    local function read(o,k){if(o==null)return null;try{return o[k];}catch(error){return null;}}
    local function num(o,k,f=0){local v=read(o,k);return typeof v=="integer"||typeof v=="float"?v:f;}
    local function abs(v){return v<0?-v:v;}
    local function min(a,b){return a<b?a:b;}
    local function max(a,b){return a>b?a:b;}
    local function random_unit(){seed=(seed*1664525+1013904223)&0x7fffffff;return seed/2147483648.0;}
    local function get(key){return key in values?values[key]:0.0;}
    local function state_id(p,e,phase,threat,hazard){
        local dx=abs(num(e,"x")-num(p,"x")),dy=num(e,"y")-num(p,"y");
        local state=phase*3+(dx<70?0:dx<170?1:2);
        state=state*3+(dy< -90?0:dy>60?2:1);
        state=state*2+(read(p,"ground")==true?1:0);
        state=state*2+(num(e,"weak_time")>0?1:0);
        state=state*2+(num(e,"baria_life")>0?1:0);
        state=state*2+(num(read(p,"shion"),"mode")>=3?1:0);
        state=state*2+(num(p,"life")<=40?1:0);
        state=state*3+(hazard==2?2:threat>1.5?1:0);
        return ((state*12+native_attack_signal(p,e))*6+(num(p,"water_pre_charge")>=num(p,"water_charge_max",1000)?2:num(p,"water_pre_charge")<250?0:1)*2+(num(p,"graze_time")>=30?1:0))*3+kl_category(p);
    }
    local function greedy(state,prior){
        local best=0;
        foreach(i,variant in palette)if(variant==prior){best=i;break;}
        local highest=get(state*palette.len()+best);
        foreach(i,variant in palette){local value=get(state*palette.len()+i);if(value>highest){best=i;highest=value;}}
        return best;
    }
    local function store(key,value){
        if(!(key in values) && values.len()>=4096){
            local victim=null,count=2147483647;
            foreach(k,v in values){local c=k in visits?visits[k]:0;if(c<count){victim=k;count=c;}}
            if(victim!=null){delete values[victim];if(victim in visits)delete visits[victim];}
        }
        values[key]<-value;visits[key]<-(key in visits?visits[key]:0)+1;
    }
    local function update(next_state,terminal,elapsed,prior,reason){
        local key=last_state*palette.len()+last_action;
        local future=terminal?0.0:get(next_state*palette.len()+greedy(next_state,prior));
        store(key,get(key)+0.15*(reward+0.95*future-get(key)));
        notes.append("Q2TD "+last_state+" "+last_action+" "+reward+" "+next_state+" "+(terminal?1:0)+" "+elapsed+" "+reason);
        pending=false;reward=0.0;
    }
    local function choose(n,p,e,story,phase,prior,threat,hazard=0){
        local hp=num(p,"life"),enemy=num(e,"life"),maximum=num(e,"life_max"),shield=num(e,"baria_life");
        local weak=num(e,"weak_time")>0,signal=native_attack_signal(p,e)*3+kl_category(p);
        local active=read(p,"enable_input")==true && read(story,"scene_id")==1 && maximum>1 && hp>0 && enemy>0 && phase>=minimum_phase;
        local terminal=hp<=0 || maximum<=1 || enemy<=0 || phase<old_phase || n<old_n;
        local hit=old_n>=0 && hp<old_hp,opened=weak && !old_weak,wave=hazard==2 && old_hazard!=2;
        if(pending && n>old_n){
            reward-=0.01*(n-old_n);
            if(hit){
                local high=max(0.0,old_hp-max(40.0,hp));
                local low=max(0.0,min(40.0,old_hp)-max(0.0,hp));
                reward-=(high*8.0+low*16.0)*(remaining_defeats==0?1.5:1.0);
            }
            if(maximum==old_max && phase==old_phase){
                if(enemy<old_enemy)reward+=(old_enemy-max(0.0,enemy))*2.0;
                if(shield<old_shield)reward+=(old_shield-shield)*35.0;
                if(enemy<=0 && old_enemy>0 && hp>0)reward+=100.0+hp*2.0;
            }else if(phase>old_phase && hp>0)reward+=100.0+hp*2.0;
            if(hp<=0)reward-=remaining_defeats==0?1200.0:600.0;
        }
        local state=active?state_id(p,e,phase,threat,hazard):0;
        if(pending && terminal)update(state,true,max(1,n-since),prior,1);
        else if(pending && active && (n-since>=30 || hit || opened || wave || phase>old_phase || signal!=old_signal))
            update(state,false,max(1,n-since),prior,hit?2:opened?3:wave?4:phase>old_phase?5:signal!=old_signal?6:0);
        local selected=prior;
        if(active){
            if(!pending){
                local action=greedy(state,prior);
                if(random_unit()<epsilon)action=(random_unit()*palette.len()).tointeger();
                last_state=state;last_action=action;since=n;pending=true;
            }
            selected=palette[last_action];
        }
        old_hp=hp;old_enemy=enemy;old_max=maximum;old_shield=shield;old_phase=phase;old_n=n;
        old_weak=weak;old_hazard=hazard;old_signal=signal;
        return selected;
    }
    return {choose=choose,drain=function(){local out=notes;notes=[];return out;},
        values=values,visits=visits,key=function(){return last_state*palette.len()+last_action;}};
}

// Classify the existing bounded guard scan; include visible pre-active waves.
local function native_q_v2_hazard(shots,p){
    local function field(o,k,f=0){try{local v=o[k];return typeof v=="integer"||typeof v=="float"?v:f;}catch(error){return f;}}
    local x=field(p,"x"),y=field(p,"y");
    foreach(s in shots){
        if(s.len()<8 || typeof s[7]!="string")continue;
        if(s[7].find("toutetu_spell12_groundwave")!=0 && s[7].find("bloodpilar")==null)continue;
        foreach(t in [0,12,24,36]){
            local dx=s[0]+s[2]*t-x,dy=s[1]+s[3]*t-y;
            if(dx> -120 && dx<120 && dy> -140 && dy<110)return 2;
        }
    }
    return 0;
}

local context_q=make_native_q_v2([12, 15, 14, 17, 16, 9],{[1137402]=17.535865508320576,[1137404]=12.009585883950166,[1137414]=14.482539383506772,[1137416]=10.407136965860257,[1167858]=2.4855028082493185,[1167859]=1.6634584021157508,[1167870]=3.0771530395650952,[1167871]=1.9955156630735598,[1167875]=1.414361448318299,[1259850]=5.959599026763291,[1259886]=-10.48210910207508,[1260486]=-7.311784055547989,[1260487]=-2.9069249691090384,[1260491]=4.8402752700790295,[1260498]=-11.07410048397416,[1260499]=2.24117443275529,[1260501]=15.309566946683645,[1260502]=-5.278233264975542,[1260522]=24.287119483683156,[1260523]=39.67597684094288,[1260524]=29.908789896121558,[1260530]=52.678679214517395,[1260536]=29.11822283794638,[1260537]=11.378541534837941,[1260538]=7.454328002663241,[1260572]=47.310343925894344,[1261137]=7.283521561749275,[1261149]=8.814252270188978,[1261170]=-8.05360198538956,[1261782]=1.6249902996765835,[1261783]=3.7129724886504722,[1261784]=7.85146082889729,[1261785]=12.017959444972233,[1261795]=4.000931356407243,[1261796]=9.495483158130028,[1261797]=2.2397297621541252,[1261800]=6.8181027914596575,[1261805]=2.5931994605858253,[1261812]=15.408245099939966,[1261822]=7.822559408867969,[1261832]=15.299090721624466,[1261834]=9.994327002223267,[1264410]=13.797721153516505,[1264411]=9.765847004206472,[1264422]=16.680193069859126,[1264423]=11.375095504977505,[1291028]=56.26507113907437,[1292242]=-18.979416835525658,[1292243]=-10.97347333272462,[1292248]=-14.430585299843251,[1322088]=-6.263993120302316,[1322718]=-4.841605334398511,[1322738]=25.788369628362737,[1324019]=2.436773107903008,[1353160]=-8.352296742558213,[1384905]=-0.35794469710065024,[1384938]=4.271180101294571,[1384939]=4.565834648298454,[1384940]=2.9184693909637955,[1384949]=3.546990683135003,[1384954]=6.391764301809817,[1386198]=5.117028185391428,[1386200]=3.735235122590151,[1386201]=11.599781633448266,[1386212]=4.568205587613454,[1386233]=1.956736904822753,[1386235]=4.69732248071724,[1386239]=-1.0753776329988158,[1386245]=3.220783038891242,[1386246]=-40.03221164401149,[1386247]=5.573430445681746,[1386251]=-1.8492172928672928,[1390135]=8.32332816118938,[1415399]=5.194519291997875,[1416673]=8.724110238567128,[1416685]=-67.54889111950754,[1416691]=10.774645222092303,[1416695]=4.419079248257974,[1416701]=4.049592719546789,[1416705]=6.290773449252928,[1448453]=2.5127020384398633,[1508601]=11.977844220969798,[1508613]=14.477364040901623,[1508706]=23.642559273704897,[1508712]=19.79680242031832,[1508779]=6.215892785764458,[1508781]=4.245703048598842,[1508787]=5.136970003669493,[1509248]=61.35786000612334,[1509249]=13.986625972028618,[1509255]=15.489320666014326,[1509318]=2.5195618249562823,[1509324]=3.073981059643873,[1509336]=13.739365546244745,[1509354]=12.601307958739902,[1509355]=6.60897770440252,[1509357]=12.749479487974838,[1509359]=47.42328747135678,[1509366]=9.339932829775815,[1509367]=7.7731266196166935,[1509368]=12.845421925953179,[1509369]=13.5476691884853,[1509406]=61.02881557597851,[1509407]=56.32250838842947,[1509463]=9.554979189198319,[1509475]=11.496180500919545,[1509908]=30.148127645304136,[1509966]=2.271731620272931,[1510050]=28.237557775765325,[1510074]=2.8388388285319044,[1510090]=7.555621685012749,[1510544]=43.10237583622778,[1510547]=16.615295521592433,[1510550]=51.47900152223882,[1510614]=4.158945143620676,[1510617]=1.3004464358237307,[1510623]=1.5929181849263852,[1510644]=9.519673988843724,[1510650]=14.925514814759678,[1510651]=22.329722407183418,[1510654]=51.26697836908533,[1510655]=21.457140119309727,[1510656]=16.559115052466318,[1510661]=9.137514755915229,[1510662]=7.834398855475852,[1510663]=43.03467646850029,[1510664]=6.296646754461383,[1510665]=12.401701325862648,[1510667]=39.89976325585557,[1510690]=72.5190353442166,[1510739]=9.169042639408554,[1512713]=11.760350770069559,[1513355]=17.018788021854572,[1513361]=19.850469725985736,[1513367]=20.580512100094268,[1514003]=14.126803731990892,[1514646]=21.0196840443991,[1514651]=16.554699062218873,[1539810]=1.3420884029251596,[1539811]=6.467504726129045,[1539813]=0.5092807599634128,[1539815]=1.5168542433050956,[1539817]=7.715643587568751,[1539822]=3.2123508242782273,[1539824]=0.3544872601215822,[1539827]=1.4783094339277922,[1541070]=-18.374007570048608,[1541082]=-24.110762541182382,[1541106]=1.3739594339043804,[1541108]=0.4044530093365767,[1541111]=1.2355814393229638,[1541120]=0.5166722577379581,[1541121]=1.7681050212741987,[1570817]=9.935088990839187,[1571455]=6.666251950332212,[1571463]=8.064293616074265,[1571569]=21.029904927767337,[1571573]=9.297022062265805,[1572110]=36.07109124805767,[1572293]=3.639625803423624,[1572829]=1.249757586978521,[1572833]=2.0673955235644144,[1572846]=11.455427749701832,[1572869]=8.104017286176411,[1602025]=5.374122677520972,[1602133]=4.494309645313973,[1632998]=-43.83426287199323,[1633016]=0.46141472548185736,[1633020]=17.62253565103225,[1633026]=0.6294898011437081,[1633027]=1.0309400409125908,[1633028]=0.32645448197994453,[1633088]=3.390284649209332,[1633098]=9.021401531635332,[1633099]=-15.316803262550486,[1633100]=6.724713336258431,[1633122]=22.816934121492153,[1633123]=15.808292955978606,[1633124]=6.629583029692837,[1633125]=2.274678714591899,[1633126]=16.037499522242918,[1633127]=15.279223782297686,[1633129]=26.345016135283768,[1633134]=14.64917711818039,[1633135]=11.699367220819033,[1633136]=7.349897381992697,[1633137]=12.927339789396699,[1633138]=12.712055052533211,[1633139]=17.083781324035805,[1633195]=-32.494621488585366,[1633230]=16.737646018704076,[1633247]=21.288669036635987,[1633523]=-42.74788550492318,[1633628]=135.6692925065625,[1633646]=-27.131355980774522,[1633662]=51.380973700563544,[1633663]=18.382356604535573,[1633664]=17.64408627532329,[1633665]=14.389168119470662,[1633666]=18.82975678704894,[1633673]=18.456320513422202,[1633674]=3.4845043350016285,[1633676]=19.96313970018949,[1633677]=15.663847347667478,[1633678]=33.707145274049864,[1633700]=102.96433148915635,[1633706]=86.82264343291534,[1633712]=73.0565915387408,[1633734]=31.063331205572332,[1633735]=29.863788618961685,[1633736]=26.528759646787265,[1633737]=26.127067095271748,[1633738]=20.605387718052537,[1633739]=5.839802374666114,[1633740]=14.590364354220291,[1633741]=2.7796085228709995,[1633742]=33.1925781959797,[1633743]=39.924562265877015,[1633745]=4.963811846566633,[1633746]=23.248846774938457,[1633747]=28.133503436568834,[1633748]=16.283540224473086,[1633749]=7.657663775237798,[1633750]=36.163603932924524,[1633751]=18.807325893666487,[1633754]=-35.559830787408906,[1633766]=-46.73188322829297,[1633770]=7.888619392873159,[1633771]=17.734572281475597,[1633772]=3.7735145286364453,[1633773]=14.760452787691897,[1633774]=26.41936667807603,[1633775]=14.130917578006269,[1633776]=8.089717805043819,[1633777]=19.397109727481205,[1633778]=6.588822922761938,[1633779]=19.60896709538483,[1633780]=30.808513184074332,[1633781]=19.326856508759693,[1633782]=11.953035837826526,[1633783]=26.193951635901257,[1633784]=19.16736805725486,[1633785]=6.855381868955087,[1633786]=21.265028165678686,[1633787]=10.548097704720867,[1633811]=66.75524550468087,[1633842]=-56.206240764084775,[1633876]=-64.82921512266579,[1633879]=3.9353281261714765,[1633882]=15.374929793188443,[1633883]=19.780826016084646,[1633890]=40.225674955061194,[1633891]=8.798975515174977,[1633892]=6.485417691076744,[1633893]=17.54329075482012,[1633894]=15.559322365791694,[1633895]=13.471311683336518,[1634294]=20.70842569490644,[1634306]=-57.63568466812433,[1634312]=25.05475112363718,[1634383]=-21.04285351678916,[1634385]=10.774098550960131,[1634395]=-28.887885311650933,[1634399]=12.976525303808666,[1634418]=-12.946244895392653,[1634421]=-0.8931351375736305,[1634423]=7.465773818402055,[1634430]=13.604498192509475,[1634431]=-13.479904258827084,[1634432]=4.15430681694984,[1634433]=-2.6377206509702043,[1634434]=14.159110731515584,[1634435]=10.665523562014883,[1634454]=39.991050453131265,[1634460]=33.64958697829166,[1634531]=17.801945863325184,[1634942]=-33.332725297246114,[1634959]=17.808089416164318,[1634960]=129.59961337954402,[1634961]=24.439920685339587,[1634970]=6.175171945676474,[1634971]=-20.775543166482386,[1634972]=12.142612997758237,[1634973]=27.72243136653811,[1635030]=24.155265612631396,[1635031]=18.24802340857424,[1635032]=17.757449951387613,[1635034]=32.41408549875603,[1635035]=38.4927896417448,[1635036]=28.941663270160323,[1635042]=17.48299980859525,[1635043]=31.570341200679128,[1635044]=15.497493053765728,[1635045]=14.073250237576456,[1635046]=15.247957657312678,[1635047]=13.106516199096196,[1635050]=16.16844116855479,[1635062]=-61.24345800392167,[1635066]=19.536644151859715,[1635067]=18.783417712526273,[1635068]=13.721587517844345,[1635069]=2.6861682898556953,[1635070]=14.32517937099011,[1635071]=18.72690335468596,[1635072]=7.605415811194149,[1635075]=3.449063960952099,[1635076]=22.867773307275197,[1635078]=-9.302874162628596,[1635079]=-7.024182284378096,[1635080]=16.426572334878628,[1635081]=6.418362350187294,[1635082]=15.296770143584524,[1635141]=12.757840846401287,[1635147]=10.628650885850035,[1635153]=8.848967943291651,[1635154]=33.94550825963193,[1635160]=11.95224047283903,[1635174]=40.72352065103012,[1635175]=45.51339387506105,[1635176]=-3.0498793238032382,[1635177]=29.392790770158175,[1635178]=-18.17667773737416,[1635186]=-49.45705863853849,[1635187]=19.622450539985138,[1635189]=-15.18590860283519,[1635190]=-10.97572727690642,[1637010]=19.155290758831953,[1637011]=82.47884437699014,[1637012]=16.077112612786358,[1637014]=24.66146271749785,[1637015]=27.1588141489772,[1637022]=19.31161625625842,[1637023]=91.83655724525607,[1637025]=27.826025456501725,[1637026]=21.64805016953936,[1637123]=17.1151359036158,[1637550]=37.23434402642608,[1637562]=11.424481721909666,[1637563]=36.083256207465325,[1637658]=72.28010466228201,[1637659]=64.27809726170631,[1637662]=30.835012956089564,[1637663]=72.60997592610944,[1637670]=22.59604758490298,[1637671]=70.42458355531764,[1637672]=32.998372338865366,[1637673]=39.11286407215741,[1637674]=59.91978075499421,[1637675]=39.96158265725044,[1637771]=45.85719410565939,[1637778]=39.902540225161,[1637783]=22.162066859350503,[1638310]=-25.23743814712514,[1638318]=11.98837803575366,[1638319]=83.61294383883757,[1638322]=-19.236509535408857,[1638846]=27.08192572219128,[1638847]=11.512525876591992,[1638852]=13.858482740021064,[1638858]=16.950371254407962,[1638863]=23.876514165450544,[1638954]=-18.106424281137656,[1638955]=-16.496139952171255,[1638956]=21.102267874215016,[1638958]=49.417095584464235,[1638959]=27.499953807877556,[1638960]=20.272841361069034,[1638966]=-31.852497230299026,[1638967]=-102.06578545326907,[1638968]=19.957887411623982,[1638969]=25.86575332013992,[1638970]=20.55254684688267,[1638971]=33.04714893883152,[1639066]=37.82735628465615,[1639073]=23.94904614804785,[1639074]=38.90822670659929,[1639075]=74.24051676866134,[1639079]=35.48251795742371,[1664118]=8.592477153368746,[1664121]=6.117461222872767,[1664130]=7.110905340180276,[1664132]=10.367505248727618,[1664133]=5.136465660347081,[1664192]=55.26328784201457,[1664226]=2.360801273005802,[1664227]=57.58218849329598,[1664228]=6.884219715518794,[1664229]=71.4979561767994,[1664231]=2.3101876297311956,[1664235]=2.329072530574933,[1664238]=8.88600928791692,[1664239]=14.65027026672216,[1664240]=7.880697429315471,[1664241]=15.843414355623304,[1664243]=8.018654139306658,[1664264]=79.2175329946737,[1664270]=66.83492474191874,[1664298]=64.12227979407481,[1664300]=-1.8895758924588688,[1664334]=2.875877098107159,[1664335]=4.960272933700033,[1664338]=73.82704067782348,[1664346]=6.849527469876188,[1664347]=12.41728863514672,[1664348]=2.852336169360059,[1665428]=12.643785032901206,[1665453]=15.224674216327337,[1665481]=-74.26597938404944,[1665486]=-5.100599985741328,[1665487]=-13.777660134769103,[1665491]=-77.55647653015504,[1665498]=-3.9325125327571584,[1665499]=-23.439235847247314,[1665522]=16.03280098918422,[1665523]=1.451534915516891,[1665525]=16.542156382002005,[1665534]=13.585044351542631,[1665535]=17.879245879318788,[1665536]=8.90244106218615,[1665537]=-2.6573494498884536,[1665538]=13.903705904181193,[1665539]=-74.15407463528689,[1665598]=67.29735602848699,[1665630]=110.6601323340389,[1665642]=130.79237321390625,[1665645]=93.48263932124912,[1665647]=64.3040125944126,[1668118]=77.05454362414703,[1668128]=104.57036782171873,[1668130]=121.58243323946769,[1668131]=82.65996102568997,[1669357]=0.5990151901334668,[1669375]=0.9666723587163761,[1669415]=130.38001380390932,[1669427]=117.04606302374998,[1695336]=19.47873653534559,[1695337]=21.588473660316883,[1695942]=6.714442768406043,[1695949]=7.244691620373018,[1695953]=5.515830217467717,[1695985]=5.250251474665227,[1695989]=2.296477094722915,[1695994]=9.476082518722059,[1696632]=23.37750266104802,[1697244]=22.06409808723555,[1697245]=9.635538396269798,[1697246]=24.556522251197652,[1697247]=23.108234671380753,[1697279]=2.824825326471637,[1697282]=8.401322735868572,[1697283]=16.74884320897489,[1697284]=17.80860921844447,[1699764]=14.364558742394248,[1699765]=17.461599211935823,[1700609]=14.155648180309257,[1701174]=16.830253617550056,[1757551]=8.634754575888017,[1757645]=-63.05865127900196,[1757659]=10.738036012245654,[1757660]=14.770436797862514,[1757839]=6.765822772837373,[1757864]=7.1009580393233716,[1757875]=10.348318125261866,[1757877]=9.817375087375956,[1757879]=11.477851682047199,[1758078]=1.2494059810044784,[1758080]=4.93530836384326,[1758090]=1.4714501251441792,[1758091]=1.9766939015615483,[1758092]=3.886911349538381,[1758150]=9.552829901721594,[1758151]=9.81787653747497,[1758153]=1.6966210241307762,[1758154]=6.362644110464358,[1758157]=3.6302767473453845,[1758162]=-1.073224476315994,[1758163]=8.168812239822511,[1758167]=8.015621665491608,[1758168]=-15.148570844807688,[1758173]=-8.861180186567172,[1758180]=-3.7605906171116175,[1758185]=-11.593884405022594,[1758186]=10.821586312563435,[1758187]=6.075984420841619,[1758188]=6.433563080283348,[1758189]=-3.0016233114386215,[1758190]=16.425870514357364,[1758191]=4.811885321383348,[1758193]=3.802219532008867,[1758198]=-4.9882548410292635,[1758199]=12.336416534117673,[1758200]=10.115899602844923,[1758201]=-0.3194649762171551,[1758202]=8.910715030526198,[1758203]=10.038657518928646,[1758294]=-4.192561457425705,[1758295]=14.159878741875817,[1758297]=7.989749046693381,[1758298]=6.279295856175176,[1758299]=5.921653078760558,[1758306]=12.29572660356098,[1758307]=1.7644458343517178,[1758308]=-16.131667282685584,[1758309]=4.529562243518503,[1758310]=8.104511463294473,[1758311]=-2.3798743189682865,[1759125]=36.88355950273666,[1759174]=7.346698344998515,[1759341]=51.86247295231749,[1759368]=-65.16802720786939,[1759388]=6.042388479538864,[1759446]=-1.0953090093884408,[1759447]=1.8968953859907174,[1759448]=6.385292591916767,[1759449]=43.77016303696332,[1759450]=1.2774513409792152,[1759458]=7.673491215644052,[1759459]=7.811868048408033,[1759460]=6.143099092453641,[1759461]=1.9813539374635538,[1759463]=2.236130643956832,[1759464]=9.201751093788092,[1759465]=-29.1830570974366,[1759469]=1.897183436620788,[1759476]=10.999321090587651,[1759477]=-39.19562045012756,[1759481]=1.4126340608033714,[1759482]=17.431928541461183,[1759483]=10.719457077074129,[1759484]=-4.782451950849041,[1759485]=5.749356992369923,[1759486]=13.98619957231381,[1759487]=10.979375982878352,[1759489]=4.637856181263077,[1759492]=6.593682088359718,[1759494]=9.880098470234575,[1759495]=1.9056459397790082,[1759496]=-9.553381825825973,[1759497]=9.05891374220597,[1759498]=11.968379525968535,[1759499]=14.719846081133586,[1759572]=-21.88962122538218,[1759573]=-21.720422692493067,[1759574]=-21.20466907994618,[1759577]=2.084662157064072,[1759578]=5.874044683050228,[1759584]=-32.15480876150162,[1759589]=-27.835317159468655,[1759590]=3.042321984550249,[1759591]=5.723558795133288,[1759594]=6.970199494326765,[1759595]=8.626266817106035,[1759602]=2.5767226412390833,[1759603]=9.496200818210704,[1759604]=6.91840342152817,[1759606]=7.952652917679236,[1759607]=14.089517739457037,[1761763]=7.0914232083014035,[1761966]=46.604591221636326,[1761967]=92.60953491168615,[1761978]=42.9966563564577,[1762074]=42.25065358378378,[1762075]=20.33533825280801,[1762086]=35.359620354630806,[1762087]=21.537808036152747,[1762088]=50.37374926112087,[1763244]=11.65653317883856,[1763262]=12.079321538823901,[1763263]=24.755774395045815,[1763264]=35.82305116249076,[1763268]=29.757824236419125,[1763274]=17.82725631286378,[1763275]=54.579476418681075,[1763276]=65.25304523921692,[1763303]=77.7797869204268,[1763370]=25.88905347156084,[1763371]=6.831479975621569,[1763382]=35.679374490710856,[1763383]=18.76626575152671,[1788607]=4.4924875202025945,[1788610]=-3.17174770952215,[1788618]=5.4735620031682,[1788619]=3.618091721146546,[1788642]=5.266918618997879,[1788643]=6.023252006524721,[1788645]=21.53715350515665,[1788646]=25.87900071510409,[1788647]=4.780952061964781,[1788654]=10.770433208747216,[1788655]=6.383941802962714,[1788657]=5.077614173142214,[1788658]=6.095282069505522,[1788659]=7.014621700219788,[1788751]=3.6732078556983634,[1788763]=7.067126382562307,[1789885]=-43.12523867047696,[1789897]=-56.62899947719008,[1789904]=-6.434944592156742,[1789905]=31.00322172918394,[1789915]=-32.88729447674999,[1789933]=-51.524012396138225,[1789938]=5.7993347662453125,[1789939]=10.444419792209436,[1789940]=3.197756610729188,[1789941]=7.4724203454829885,[1789942]=4.2350852898352,[1789943]=6.284556224236638,[1789950]=8.156703751533865,[1789951]=7.5560245133976665,[1789952]=6.171383688802269,[1789953]=8.396346353433213,[1789954]=4.9283007986112475,[1789955]=5.227765920096806,[1789974]=18.23734962559659,[1790014]=-2.2404220357189066,[1790047]=4.2102171816564535,[1790049]=2.765673060554827,[1790058]=10.36947205510942,[1790059]=3.1523104956507364,[1790063]=8.339601845236158,[1792386]=130.43603062049624,[1792495]=2.6390365187367464,[1792531]=3.8032589277695688,[1792542]=4.578514769663339,[1792543]=3.046643178830677,[1792544]=5.778887070263693,[1793682]=154.31743600875,[1793718]=110.00905292336788,[1820401]=13.245152585666748,[1821697]=3.7076095765912225,[1825476]=21.47126399003597,[1881959]=4.1900283446310365,[1882067]=5.139250862429013,[1882460]=2.5201453026610596,[1882566]=2.0036909042213975,[1882567]=2.7784509182151944,[1882568]=6.107731505718551,[1882572]=2.454428889545316,[1882578]=4.0731269536785275,[1882580]=3.0605565397451424,[1882582]=4.998169996077239,[1882602]=6.775568171585713,[1882607]=11.574186600365511,[1882614]=9.145485164829921,[1882675]=1.8800924481909447,[1882678]=1.673667439635913,[1883862]=9.352832435149509,[1883863]=7.495765315956985,[1883864]=6.880548688339872,[1883866]=4.082148839150868,[1883867]=2.8831277286084465,[1883874]=8.221869651449563,[1883875]=12.869764423653795,[1883878]=6.888425107958646,[1883879]=4.636208112297923,[1883880]=4.888536788701166,[1883898]=12.788952329964854,[1883899]=31.541886640954164,[1883900]=4.037388504475083,[1883901]=11.99029575047169,[1883904]=5.700080440185748,[1883909]=11.036606498741392,[1883910]=8.541523273187227,[1883911]=9.431452717696196,[1883912]=11.090806938247125,[1883913]=8.249880153595875,[1883947]=43.37940126127441,[1883974]=2.7085178285651446,[1883980]=3.300378518782665,[1884007]=30.207672687442127,[1886494]=20.791821332416585,[1886506]=25.099734262406887,[1887790]=11.851048330306812,[1887798]=14.098303381690375,[1887799]=17.235516747408884,[1887802]=9.782979764513595,[1913035]=1.8707744511119495,[1913045]=7.431758451129229,[1913131]=1.19128656857869,[1913143]=1.9255375867166429,[1914318]=3.557211663435341,[1914330]=4.328156956242877,[1914355]=1.4306168989219479,[1914358]=1.3966913828995748,[1914363]=1.1158773788192422,[1914365]=9.012116263302508,[1944279]=6.345657344105948,[1944782]=5.009172314801233,[1944797]=3.3384126465205894,[1944803]=-72.0124340243273,[1944886]=1.1911317764922238,[1944892]=-73.84084433720037,[1945469]=7.7550725194118115,[1946077]=1.8905252982850302,[1946078]=2.6336023233203267,[1946094]=4.034021451743326,[1946113]=9.465328134583554,[1946188]=2.182753095154986,[1976555]=6.139520629689181,[1976568]=1.1562186526329365,[2006334]=10.346369410558404,[2006335]=6.718630418875367,[2006336]=4.266682700304798,[2006337]=7.422935159607059,[2006346]=10.94181756290693,[2006347]=6.359669930449839,[2006348]=3.711735678121391,[2006349]=6.027369177784359,[2006371]=13.871199504798735,[2006375]=4.107726420666203,[2006384]=5.049102615822276,[2006387]=3.8724409138667495,[2006406]=56.342431078492794,[2006418]=47.54299572003639,[2006660]=2.751727555221319,[2006874]=3.20090735953757,[2006876]=2.14907239958226,[2006877]=4.197429191391388,[2006886]=3.9592880563104607,[2006887]=1.8975819922871888,[2006888]=2.575294687948211,[2006912]=2.410615792427567,[2006915]=3.755955557686411,[2006922]=5.642260273789137,[2006924]=5.601150832256774,[2006925]=7.173245332782734,[2006982]=11.540608537329378,[2006983]=15.018019176665959,[2006984]=21.05881974950981,[2006985]=16.018545959048186,[2006986]=1.5947715132926463,[2006987]=12.351893241681996,[2006988]=7.349668015082175,[2006990]=3.862095564502227,[2006993]=-3.0730411827421498,[2006994]=-0.24119460406265425,[2006995]=15.797205024688424,[2006996]=12.208216957767045,[2006997]=-14.185495551942964,[2006998]=12.9138958372853,[2006999]=9.066005837685688,[2007012]=3.242897699639572,[2007017]=-54.81042042145751,[2007018]=16.60847056740275,[2007019]=23.2112235891292,[2007020]=14.474409170957363,[2007021]=17.74695445035141,[2007022]=13.577236408719356,[2007023]=14.371707995616626,[2007024]=17.710827210592964,[2007025]=5.279117587619891,[2007026]=7.2390702531513025,[2007030]=14.343901246591212,[2007031]=12.854433013488215,[2007032]=16.808820139017673,[2007033]=3.448471028942312,[2007034]=14.255688845462377,[2007035]=24.886248410896826,[2007090]=3.643607523700349,[2007091]=-73.30447468020824,[2007092]=2.4598932410540653,[2007095]=1.5875659181371784,[2007098]=3.1245709342177985,[2007102]=10.823444528475724,[2007107]=1.3468275300570371,[2007120]=2.653253278427862,[2007127]=4.5934986959464545,[2007131]=4.472453752623737,[2007138]=25.186095880877943,[2007139]=17.11748753951019,[2007631]=4.999364773184665,[2007632]=3.8885821025441167,[2007643]=-23.181744723445387,[2007670]=4.9224110986191185,[2007679]=11.605321141820172,[2007681]=4.041785424917826,[2007683]=5.673637591710334,[2008079]=3.529014324208596,[2008188]=-37.876489998359105,[2008204]=-49.71455582329323,[2008207]=3.400713038202917,[2008208]=1.2613790953476915,[2008211]=6.929924835680554,[2008218]=1.5680580793129808,[2008219]=2.1518818826390196,[2008220]=-0.03541314679349164,[2008221]=2.9974303367686344,[2008262]=2.446755985805523,[2008278]=4.3817092279383525,[2008279]=5.564342880941951,[2008280]=2.870642800945298,[2008281]=4.200893771949544,[2008282]=18.558233517034108,[2008283]=7.561357163614691,[2008284]=3.406867601456811,[2008285]=2.288433559527882,[2008286]=3.252118399447494,[2008290]=12.610826160212618,[2008291]=16.463158937338584,[2008292]=-12.15543903598787,[2008293]=9.654501726359705,[2008294]=7.755034246892314,[2008295]=2.8474670965972724,[2008314]=15.818201195660462,[2008315]=-0.31900914568468863,[2008316]=7.959939257358535,[2008317]=11.385824257045353,[2008318]=-22.606527123778605,[2008319]=7.724129324231978,[2008322]=14.162037973833762,[2008323]=8.304289772505875,[2008325]=17.65571316290738,[2008326]=12.203122503970853,[2008327]=18.413574326633153,[2008328]=6.777259736393066,[2008329]=0.6298134376941833,[2008330]=7.524975173283381,[2008331]=-6.209250363529789,[2008351]=51.799275427404254,[2008387]=-55.74964900285472,[2008388]=3.8194138929570016,[2008390]=4.024404254764915,[2008400]=4.31995133010604,[2008434]=6.305372450503211,[2008435]=5.046100241719733,[2010910]=8.502888827971205,[2010923]=6.010980838905824,[2011018]=4.893572554713273,[2011030]=3.9772476377600015,[2012206]=6.830664570903383,[2012218]=-143.88570542165337,[2037344]=6.9242680557740455,[2037345]=9.878720933055897,[2037369]=2.6123282813258824,[2037381]=2.139180046877734,[2037438]=6.42616941600632,[2037439]=62.751702430781314,[2037440]=4.617513563520054,[2037441]=14.465954228226737,[2037449]=15.157726647582958,[2037450]=14.495155556183978,[2037451]=-18.958537683891734,[2037452]=7.660445896234853,[2037453]=5.9714117619175,[2037454]=9.698834161125841,[2037455]=13.749334080702841,[2037473]=5.001773020353658,[2037474]=85.54125934511492,[2037475]=1.7706279312943707,[2037477]=7.001523824799596,[2037479]=1.8628627168288237,[2037486]=9.37718125718757,[2037487]=5.271128330855835,[2037490]=4.289336084604555,[2037547]=66.89489107754976,[2037548]=0.7008438306866964,[2037550]=2.3014304082980757,[2037551]=-25.97989237183801,[2037553]=-14.089752409054661,[2037563]=7.632208595848478,[2037581]=4.110998892129502,[2037583]=58.568468098396124,[2037586]=2.9503086876155753,[2038674]=0.21363396878535182,[2038675]=0.5022660128503513,[2038676]=-0.005726384704047877,[2038733]=4.2383752818321705,[2038734]=7.558812739009774,[2038735]=3.294977386641624,[2038736]=3.499759612014409,[2038738]=-17.251647503590195,[2038739]=8.259623197552667,[2038746]=5.159714305799897,[2038747]=6.253868713111764,[2038748]=3.625202338733594,[2038749]=11.976363435783579,[2038754]=0.5550064101809287,[2038756]=10.28875333855121,[2038766]=0.8114940745389216,[2038768]=-66.26201496707742,[2038770]=24.061802663428733,[2038771]=16.746304458347236,[2038772]=1.8869165460141706,[2038773]=2.9293340732889397,[2038774]=11.446641823465077,[2038775]=6.255092579308555,[2038778]=0.9697828701442797,[2038782]=5.113881768086402,[2038783]=-2.9635742476760556,[2038784]=4.996180113698918,[2038785]=1.3825290986379626,[2038786]=8.40000583767461,[2038825]=6.32856372905133,[2038843]=91.94938428179015,[2038854]=2.2713901275580723,[2038855]=-53.07760399533071,[2038859]=2.85443350502337,[2038879]=99.21048576692617,[2038882]=5.742612032561029,[2038890]=6.892783705280658,[2038894]=10.039026945908988,[2069196]=4.726491864607942,[2069197]=2.4298046387243493,[2069198]=4.108195349760659,[2069200]=2.8389191149492015,[2069201]=3.1500796021641957,[2069232]=9.68025147956488,[2069233]=5.69304717423356,[2069234]=11.060157002817617,[2069235]=20.080781155336954,[2070529]=12.613246315280549,[2099672]=1.7589817870258369,[2100935]=5.353332732001194,[2100953]=10.055748043156509,[2101057]=-4.350658354361137,[2131081]=-24.28276208320795,[2131086]=0.7148878201107858,[2131104]=1.6095060169365636,[2131123]=8.753491954628169,[2131235]=2.670930186052354,[2131286]=-42.308685416707334,[2131305]=8.010596223242246,[2131326]=4.603698931481797,[2131338]=4.74041774457849,[2131382]=-14.279897354248432,[2131392]=-32.18574344091632,[2131394]=-18.723775415129516,[2131398]=6.829811575171223,[2131399]=3.4833232768826536,[2131400]=-1.9684504976853217,[2131401]=1.5942507061360933,[2131403]=7.912654662461289,[2131404]=4.638888304518741,[2131406]=1.9885400993183482,[2131407]=2.4277305369499595,[2131408]=3.037571131517871,[2131409]=3.2854166374803966,[2131410]=4.744179909037737,[2131411]=4.635767938471719,[2131412]=1.8291956840695804,[2131413]=6.539711898600946,[2131414]=4.135075948416601,[2131415]=5.4563335628204275,[2131421]=-26.007630932102995,[2131428]=-34.155003807043414,[2131429]=-3.0449040143173294,[2131433]=-19.809399042304523,[2131434]=9.017019422270819,[2131435]=10.5871946242297,[2131436]=7.120155441968572,[2131437]=9.347251970444809,[2131439]=10.912354942862542,[2131441]=3.9772101888769136,[2131445]=6.485606792299436,[2131446]=11.152967254743302,[2131447]=10.184451071005725,[2131448]=9.793753355425116,[2131449]=13.003347925696525,[2131450]=8.443256831345586,[2131451]=13.07672573318699,[2131523]=2.004875626845952,[2131536]=2.002301522147321,[2131542]=16.81904891652689,[2131543]=11.61193771404671,[2131546]=3.1666206915827484,[2131549]=13.982350687665928,[2131554]=3.9121383189340384,[2131555]=3.608275291436615,[2131559]=3.2435231673315457,[2132048]=-2.3504101352367712,[2132310]=-21.882635623957817,[2132312]=1.9729411351112789,[2132313]=3.8681298694412964,[2132371]=-31.918221136622304,[2132372]=-3.0844495136750276,[2132385]=1.1517519854560603,[2132406]=17.211105407341247,[2132408]=1.4619490427752182,[2132410]=4.107363721303556,[2132411]=2.6037184773057436,[2132419]=4.496756582996863,[2132420]=1.708967282906908,[2132422]=4.216839931941544,[2132423]=3.089277027154452,[2132495]=1.3466674702509258,[2132512]=-55.37521453117438,[2132582]=-55.42346088341425,[2132634]=-18.79182951333265,[2132635]=1.2010514214664774,[2132636]=2.459528778089643,[2132678]=-24.554592587752648,[2132690]=-72.8108708100023,[2132694]=0.510503642943696,[2132695]=-7.736474206088484,[2132696]=0.6405832735087084,[2132697]=3.7144831385867807,[2132699]=2.326007043048491,[2132706]=-8.370178772235827,[2132707]=-5.574090565791357,[2132708]=-1.441387594821225,[2132709]=3.6538408159695566,[2132710]=4.838169145222542,[2132711]=1.3380328463416638,[2132712]=-1.473567235073964,[2132716]=-2.4075546235374206,[2132726]=-1.8733410477946895,[2132730]=14.29713784068246,[2132731]=10.742909199925156,[2132732]=18.902785469305456,[2132733]=6.761733031464181,[2132734]=3.7769094731527764,[2132735]=5.85499416963434,[2132737]=3.1110365543158203,[2132739]=9.030005577109613,[2132740]=9.817906719526016,[2132742]=17.3636829142449,[2132743]=8.952328332368896,[2132744]=13.457410562115276,[2132745]=-21.9681475762865,[2132746]=-5.352000243734495,[2132747]=5.863925965498505,[2132833]=-72.812951976463,[2132838]=3.8034136473458644,[2132843]=2.527269410473948,[2132844]=4.617019399309952,[2132849]=2.978859251082102,[2132855]=1.6867753256380411,[2135326]=17.972913693777684,[2135327]=8.120802536380022,[2135335]=7.301537439951834,[2135338]=9.897319796414594,[2136622]=12.200358707777964,[2136634]=14.807827434105308,[2136712]=2.391815779057269,[2136730]=3.1466510150192013,[2161784]=1.7253064828672235,[2161785]=1.9044755487942289,[2161789]=2.3809981593810567,[2161854]=5.703898785777345,[2161855]=7.567082758054613,[2161856]=1.968071473538274,[2161857]=1.2415318588516642,[2161859]=2.4351839867413423,[2161861]=-18.47358469776929,[2161866]=4.051120259473225,[2161867]=2.461730555100654,[2161868]=2.786048519000207,[2161869]=3.671560489387258,[2161871]=9.141643817714595,[2161884]=3.056241105301023,[2161889]=1.670754510535879,[2161890]=7.185814580467018,[2161891]=12.775546306108195,[2161892]=6.184241356861012,[2161893]=1.613199117058415,[2161894]=5.045675034580736,[2161895]=-3.28927197508435,[2161897]=3.0409260297823337,[2161901]=2.516531219027729,[2161902]=10.392973581865329,[2161903]=5.711639395158767,[2161904]=11.34014350241741,[2161905]=3.116376866788979,[2161906]=5.505907746759939,[2161907]=3.684453879730647,[2161962]=8.396981073750906,[2161963]=99.52743279060937,[2161964]=-3.437298951033214,[2161967]=-13.948795784867446,[2161974]=-55.617263051960805,[2161975]=10.982388939110315,[2161979]=0.45584841497236206,[2161992]=3.209374003096481,[2161993]=-71.74491548436758,[2161999]=20.209543487890492,[2162011]=24.300694478806697,[2162014]=-0.5714441870430775,[2163078]=1.4665926332204184,[2163079]=2.1992254587431193,[2163080]=1.1091969243485065,[2163090]=-3.3882785362330115,[2163091]=-4.992622625724069,[2163092]=2.092928258462792,[2163093]=3.962761443059588,[2163135]=6.494904814548709,[2163137]=3.4610135249913485,[2163150]=10.200482039799049,[2163151]=3.2572169177415797,[2163152]=19.983389585326577,[2163153]=0.9939130630623914,[2163155]=7.938691836417837,[2163158]=2.2171950154003777,[2163161]=7.906684624590769,[2163162]=2.3554181606870643,[2163163]=-34.50386911992217,[2163164]=5.246849150361708,[2163165]=3.0142618192096524,[2163166]=3.485509480022307,[2163167]=1.6323044736099654,[2163168]=1.013542880808021,[2163169]=-37.729828358479296,[2163173]=2.041941253068451,[2163180]=-22.755605760326745,[2163181]=-23.796127394591295,[2163182]=0.7992389950500998,[2163184]=-50.51097188784057,[2163186]=6.862735087512484,[2163187]=7.791675475569734,[2163188]=7.635634101757769,[2163189]=6.320393752964753,[2163190]=-1.8263557229230134,[2163191]=5.691100248330425,[2163192]=2.535399609632095,[2163193]=1.5088038524082203,[2163194]=1.8248527963551266,[2163198]=3.7865994954007904,[2163199]=19.115153323789706,[2163200]=2.658584855398056,[2163201]=4.607345878554012,[2163202]=-1.9041869991392102,[2163203]=1.4041772254027747,[2163222]=83.13007056939838,[2163223]=58.65408546478488,[2163227]=11.48088774273352,[2163235]=69.88064539215672,[2163245]=3.003975818031349,[2163253]=-69.59309059212923,[2163258]=12.814225251585578,[2163261]=140.08469541219156,[2163263]=1.011465897034152,[2163270]=0.7273939679474903,[2163271]=2.3634421734456406,[2163272]=1.0846907481779222,[2163275]=1.7521113147059262,[2163276]=3.7362925697860945,[2163277]=-41.528946336938844,[2163280]=-18.391145397490995,[2163288]=-42.11630556791128,[2163289]=-54.57778723445901,[2163292]=-13.788567690279413,[2163294]=118.27977886146269,[2163295]=79.85974659597741,[2163298]=3.0373414440588684,[2163306]=10.015315149543598,[2163307]=35.636267691608815,[2163310]=-19.565433076066284,[2163330]=51.197926149681706,[2163337]=42.83840292931757,[2165743]=1.640638100553904,[2165755]=2.065100616307733,[2167051]=1.328515783800372,[2193617]=1.4490532526229403,[2193647]=3.6123976261160884,[2193648]=5.145164142722377,[2193649]=6.089019834646585,[2193653]=-71.79237565493565,[2194911]=3.4702493739403737,[2194947]=5.895215057622829,[2194949]=9.217430934165883,[2195057]=2.1647022521531962,[2224105]=1.7963673712606465,[2224106]=2.7301068184809116,[2225407]=1.2887595538724357,[2441798]=132.00697754742686,[2441835]=145.3230251370599,[2445716]=97.39961094996733,[2445720]=82.20100291662038,[2445824]=115.22638350702614,[2753489]=111.51182175547765,[2753517]=87.1983964960434,[2753523]=122.72944077562613,[2753530]=103.55013013575012,[2757413]=81.72040576234598,[2818970]=139.3640730251385,[2819617]=69.08235151652345,[2819620]=97.34264411597694,[3126086]=129.9930396154514,[3126728]=114.00230607423897,[3126734]=125.18050940495097,[3126738]=94.12034297407452,[3126740]=111.15588164173404,[3126770]=73.30779364068745,[3126779]=61.54128009381515,[3126836]=49.32077088891333,[3126851]=58.98061199996993,[3126873]=43.17643546026681,[3126884]=51.60896275003276,[3130616]=74.33605963929986,[3130622]=104.73152534432036,[3130627]=88.32066477094027,[3130651]=57.51362080903737,[3130667]=68.61773123779395,[3188186]=49.17972925379945,[3188402]=34.41668142168057,[3188438]=36.11042024922705,[3188834]=58.69527359321493,[3188942]=70.01889746107108,[3189050]=41.22561146278666,[3192073]=43.85439893664376,[3192182]=124.03816253745856,[3192212]=137.03822543297784,[3192216]=115.61453286762122,[3192218]=99.22399653771883,[3192722]=52.31422169197256,[3192830]=62.426582197148704,[3192864]=117.54316200035528,[3192866]=98.93138801318122,[3192868]=58.67150075254275,[3380742]=3.35361309333828,[3380754]=4.098795465520197,[3499336]=5.366384075864936,[3499980]=6.524560854833844,[3500010]=18.901591688294282,[3503256]=10.085530422843771,[3503364]=8.18898681824145,[3503862]=9.054874413757243,[3503863]=11.346603850439681,[3503874]=13.610442325497825,[3503898]=21.21181203963074,[3503899]=8.111246477312196,[3503904]=20.8773312495969,[3503907]=14.126857393197326,[3503910]=11.508881900293673,[3503911]=11.807585042031167,[3505194]=15.266404960778605,[3561534]=3.414736670050483,[3561536]=11.104066114813847,[3561540]=8.974571171423356,[3561542]=3.9413505091551344,[3561575]=15.900937685149941,[3561576]=11.75395037813689,[3561577]=13.39270571589339,[3561578]=25.726958574403007,[3562188]=25.339160009748902,[3565566]=3.5787716439488357,[3565567]=4.404319604949101,[3565568]=6.596497677719995,[3565572]=5.369397076129715,[3566076]=1.009447578111887,[3566082]=-25.107952454564636,[3566108]=15.757926623331196,[3566112]=17.468322869032157,[3566113]=12.309061198748271,[3566116]=34.074869577897005,[3567408]=8.862416528700567,[3628290]=5.211995434917194,[3628291]=7.3675522755660605,[3628314]=7.267440729274414,[3628315]=12.695044079632535,[3628316]=21.5494471275217,[3628320]=25.517833933423734,[3628326]=16.42956123873086,[3629574]=8.887241071478684,[3629586]=10.702545486806534,[3629622]=12.528705886776853,[3752706]=8.027269907576517,[3752730]=13.441066434751201,[3752742]=14.616474388429094,[3753990]=-436.5364377793277,[3753991]=0.6758969987432439,[3753992]=1.210871156907129,[3753996]=0.7350513692078138,[3754026]=7.746905091364157,[3754038]=6.324784824002558,[3816204]=0.986731187783453,[3873216]=2.853178745973541,[3873222]=6.018370798014352,[3873223]=8.624948383824586,[3873234]=7.218559287101433,[3873235]=1.0380670669728558,[3873258]=2.3530370577140793,[3873266]=1.9099978300426335,[3873270]=-68.34441885577395,[3874518]=1.3277344167299603,[3874530]=3.376510272201025,[3874557]=-39.66757428028253,[3874566]=-52.1286134757007,[3876498]=24.051143857833978,[3876504]=35.479130898985325,[3876505]=7.128315618708832,[3876510]=28.771349840415073,[3876822]=9.114816151320467,[3876828]=11.07483503420367,[3877110]=49.082472114413335,[3877111]=7.633369478629442,[3877112]=-139.45518883507808,[3877113]=9.742550622898255,[3877114]=12.327264402889579,[3877115]=-114.94991509962806,[3877116]=21.096933753958893,[3877117]=28.09157213297707,[3877120]=-112.16175453824832,[3877122]=-25.349883657926778,[3877123]=-561.0886963726872,[3877124]=-10.526779055180452,[3877125]=-146.8813630892716,[3877146]=24.212593938940618,[3877147]=76.09224090805034,[3877148]=10.220621088051967,[3877149]=79.01895045337919,[3877150]=9.506159896433967,[3877151]=6.6091495317198685,[3877152]=31.90640993314858,[3877157]=34.02970794610919,[3877158]=22.46696678844643,[3877159]=14.419765922073903,[3877160]=23.456920271126492,[3877163]=4.635201566272469,[3877182]=42.33476632642746,[3877185]=83.32428068596583,[3877188]=78.27908304060568,[3877218]=6.974336899583282,[3877219]=9.66618790430953,[3878406]=-46.302441821286806,[3878407]=7.012392954002675,[3878408]=14.382272404878679,[3878409]=6.135507003389548,[3878418]=-135.716617071927,[3878419]=-141.94331595125044,[3878420]=9.720773497381622,[3878421]=10.488131441160885,[3878422]=7.770812299212586,[3878442]=14.72638966683308,[3878443]=2.3077685813788307,[3878444]=4.590983763516024,[3878445]=7.934892365467059,[3878446]=-166.28296131087228,[3878448]=7.054846460230258,[3878454]=-287.2740457432054,[3878455]=10.531313002891928,[3878457]=4.847073243360847,[3878459]=-135.59802542300173,[3878526]=4.84992321167338,[3878527]=6.027407636123435,[3907566]=23.626709953174327,[3907568]=23.709718976147666,[3907578]=28.25647760575939,[3907602]=28.839969468658847,[3907603]=24.062796015730402,[3907607]=28.466670307817438,[3907614]=25.54756851943022,[3907615]=33.86332679320598,[3907710]=12.861893010390009,[3907711]=8.982675874282135,[3908862]=11.217342054053354,[3908864]=15.96110931450223,[3908873]=10.236292213370609,[3908874]=24.959364242113548,[3908875]=12.945382621474648,[3908877]=22.30076803511634,[3908902]=9.259043233078794,[3908903]=15.36144210422724,[3908910]=26.5394561286746,[3908911]=22.67132720102564,[3908914]=25.264152059471655,[3935418]=3.4973931966726957,[3935430]=19.846262786969408,[3935431]=35.06140220031602,[3935436]=45.44953069821101,[3935472]=15.716589768051715,[3938706]=47.790409687873094,[3938707]=69.2800613912541,[3938712]=44.545143244280546,[3939318]=25.213297163640583,[3939324]=39.89520376924912,[3939325]=10.269977673585116,[3939327]=37.98670148148757,[3939328]=47.81750197056658,[3939329]=30.550107488331925,[3939354]=-5.964306029334372,[3939356]=26.02812552496075,[3939360]=12.251918119088295,[3939361]=31.015630239566775,[3939362]=21.88779905546391,[3939363]=16.740003394161,[3939365]=6.089074659784554,[3939462]=10.114175380889776,[3939468]=8.481573099429507,[3940620]=12.493259248299662,[3940656]=9.939424896598332,[3969782]=27.521783111166005,[3969814]=69.25250585399965,[3969816]=57.11117162091746,[3969924]=12.025699354543121,[3969925]=14.507471467868314,[3971076]=29.052020482477847,[3971080]=33.04739501845203,[3971106]=38.853829460812946,[3971112]=32.78267652483726,[3997632]=2.1492495390738284,[3997638]=3.536826795963055,[3997639]=4.010195926321685,[3997640]=10.197515055162167,[3997641]=2.083984833553517,[3997650]=2.1440106673380734,[3997651]=3.7736418403360834,[3997652]=4.396495959229017,[3997653]=5.849402707763703,[3997654]=8.451090358879851,[3997655]=7.609510655002824,[3997680]=13.027273197432088,[3998934]=5.114405055208047,[3998935]=7.091687670056318,[3998946]=1.3740123803440765,[3998947]=1.6876194135215523,[3998982]=-30.278155054733475,[4000916]=74.35950139696975,[4000923]=64.15761040290343,[4000930]=24.310699498494767,[4001244]=13.432833237939455,[4001526]=8.816296175720254,[4001527]=-7.051380267127916,[4001528]=10.909658138656257,[4001530]=16.60958321785578,[4001532]=-54.929500190171936,[4001538]=-25.55333032371775,[4001539]=11.253081030797572,[4001540]=-52.0183096684467,[4001541]=13.890812763877333,[4001562]=-0.1526133329856032,[4001563]=13.647549838412253,[4001564]=-48.41798485581176,[4001568]=10.337954246306609,[4001569]=30.853262765531984,[4001570]=-10.517821439840924,[4001574]=7.350020578016517,[4001575]=15.859060093775113,[4001576]=11.143790439681009,[4001577]=-59.643003884071305,[4001578]=16.995733501124956,[4001646]=8.010929351277884,[4001647]=11.552838568022946,[4002822]=17.394008441848044,[4002827]=-37.32779806096329,[4002832]=-26.985735992000507,[4002834]=18.955975500543385,[4002858]=-41.170581912571706,[4002859]=-52.34580320053284,[4002860]=-11.364010135181381,[4002861]=8.879322144224696,[4002862]=6.179149265979954,[4002864]=-145.38349451432913,[4002870]=-64.65451961977023,[4002871]=-4.325112115072502,[4002872]=-0.004996871622204857,[4002873]=4.80199595322561,[4002874]=-6.622605490386328,[4002875]=-101.75584370185648,[4028094]=0.07599846671353404,[4028095]=0.22279344431170167,[4028096]=0.7802453403670544,[4028106]=-0.16011865621899063,[4028107]=-0.1287292565829792,[4028108]=0.05919681271993364,[4028109]=0.3414278578938559,[4029372]=1.3337067723797782,[4029384]=1.6980042338309396,[4029390]=-0.2024870412832114,[4029391]=-0.134525962690693,[4029402]=-0.27040936242617664,[4029403]=0.096018937569541,[4029404]=0.6255669609153591,[4029405]=1.0226595607978575,[4031982]=6.380354447362789,[4031983]=5.946483562791018,[4031984]=16.01568667210382,[4031994]=19.22998826082191,[4031995]=5.037132444427638,[4031997]=24.861178880783662,[4032000]=-67.31744950563801,[4032012]=-88.51002824590527,[4032018]=29.649353186238336,[4032019]=42.27414870412989,[4032020]=27.5490713006692,[4032021]=86.90145206144275,[4032022]=14.005176122650493,[4032024]=73.16958052486059,[4032030]=10.93183902878945,[4032031]=30.153659710440305,[4032032]=37.541297799985,[4032033]=22.304746993805974,[4032034]=13.918347776743735,[4032035]=35.28076439127163,[4032090]=6.165969785444723,[4032102]=5.101527169925121,[4032126]=9.597945637123871,[4032138]=8.00824224696976,[4032139]=10.655576263417702,[4032140]=18.139654847002642,[4033278]=22.283305247338337,[4033281]=10.518388147274615,[4033282]=16.320542012593236,[4033290]=13.082857204715191,[4033291]=17.148897098639594,[4033292]=12.60119491785801,[4033294]=13.316106677283493,[4033296]=39.70313262438619,[4033308]=-116.21470144814838,[4033314]=9.533583471814758,[4033315]=23.673167924243774,[4033316]=12.128266789518372,[4033317]=18.111237786457306,[4033318]=34.29501453930814,[4033326]=12.22997565216073,[4033327]=33.583588377347134,[4033328]=38.76173583096612,[4033329]=29.192489415821058,[4033330]=11.446725837566666,[4033434]=7.448944678060934,[4122060]=7.171282076731703,[4123350]=8.623737429342818,[4125942]=-477.2476896198153,[4125943]=-66.1557598349453,[4125944]=-49.80051426575875,[4125945]=-2.3537850276145815,[4125948]=-96.93480391411653,[4125949]=-50.61835575538906,[4125950]=-50.28460597940217,[4125954]=-518.1312602703194,[4125984]=10.164864490296468,[4125990]=-896.9545255387499,[4127238]=-0.22417648238137344,[4127239]=-31.883960186166714,[4127250]=-12.669085387121761,[4127274]=8.43670947598555,[4127276]=5.486580149712418,[4184268]=0.7937929740960556,[4184304]=0.8743669663251582,[4184305]=1.31080551858751,[4184413]=-4.8184320489431745,[4184417]=-6.094180136356151,[4188084]=-56.8583828497605,[4188085]=-74.5677996111158,[4188156]=3.833675320872441,[4188192]=0.810912603035384,[4188195]=-31.028357193695104,[4188300]=-10.770218828708757,[4188301]=-13.925478530784547,[4189452]=-0.26733682962758265,[4189453]=-24.228938775651944,[4189488]=4.605556717599115,[4189493]=7.024125520738267,[4245822]=8.868524332418135,[4245823]=12.182785622409899,[4245824]=16.25256794684662,[4245828]=10.410978085876513,[4245829]=13.603668729948424,[4245830]=23.194987113626663,[4245831]=3.4024236918535786,[4245834]=9.725198208696497,[4245835]=19.44104506978661,[4246470]=6.83447002564012,[4246471]=11.105065475445157,[4246472]=-0.6839515093451105,[4246475]=6.706051045582084,[4246476]=16.647209080564803,[4246482]=7.958326887301082,[4246483]=4.115906354582277,[4246485]=8.119078407187537,[4246506]=-26.20644050692838,[4246507]=4.673957772443984,[4246508]=9.084435474966366,[4246511]=-1.6187251319738183,[4246512]=2.7990604378905317,[4246514]=-28.412912359715648,[4246518]=3.2711196911584897,[4246519]=-39.98922388737469,[4246520]=11.44689959749157,[4246614]=-13.084381775358219,[4246615]=-22.63403671543147,[4246620]=-17.20809640857167,[4246626]=-29.716064048265093,[4247766]=2.756004309390619,[4247767]=-44.754586638296146,[4247778]=-31.829048057557966,[4247802]=-3.4815820112010485,[4247814]=-2.652230833356547,[4247815]=-4.5154657532250635,[4249602]=-0.6354398399558389,[4249710]=14.402856710249116,[4249714]=-0.5389908219601875,[4249716]=12.518266417377882,[4249717]=32.07453180972896,[4249722]=13.332088611623275,[4249723]=26.946964944743875,[4249728]=1.0151450276092975,[4249740]=1.376521016110713,[4249746]=17.22851423008132,[4249750]=4.89425568058372,[4249752]=13.768530484403023,[4249753]=1.0883758568180317,[4249758]=20.711311597814216,[4249759]=4.11311407305739,[4249782]=67.70666534808369,[4249788]=57.04951624227836,[4250250]=-13.161355935546105,[4250251]=-1.303665389534596,[4250254]=-16.799777564768867,[4250256]=-22.361216392432627,[4250262]=-25.95815686509842,[4250264]=-58.11173846657511,[4250267]=-1.040613734796293,[4250286]=-6.565819497400381,[4250287]=-97.9106407763448,[4250288]=-724.5221202037529,[4250298]=-718.5576787627627,[4250340]=12.54927758363127,[4250343]=9.621167682320305,[4250352]=10.454651701694509,[4250353]=21.527307525668746,[4250358]=-324.25072132265996,[4250359]=-8.696027152932302,[4250360]=-96.5339508943088,[4250361]=-85.27684220071257,[4250362]=-55.64898030755664,[4250363]=-22.922186633777272,[4250364]=-76.3200135881456,[4250365]=-15.416050771598131,[4250366]=-33.82059487396264,[4250367]=0.9440557432572891,[4250368]=-41.933275289843166,[4250370]=-301.1420931575482,[4250371]=3.889385165436743,[4250372]=-189.77162075367798,[4250373]=-0.2072196759131888,[4250374]=-94.50203420165762,[4250375]=-64.04565297096588,[4250376]=0.37882561792765357,[4250377]=1.7203677377495428,[4250378]=1.7616203201884064,[4250382]=13.217052528552843,[4250385]=11.500552379196101,[4250388]=0.9424598942009689,[4250391]=12.526274450292314,[4250394]=30.728551194396072,[4250395]=-6.793504361540942,[4250396]=-9.923914130291744,[4250397]=-78.34363410316743,[4250398]=20.09336908412376,[4250399]=10.659797815316704,[4250400]=-24.50675394037005,[4250401]=15.664615813749755,[4250402]=-3.727430115266608,[4250403]=-128.16498839449045,[4250404]=-21.22974372558439,[4250405]=11.821819982672373,[4250406]=3.1039283170598595,[4250407]=-43.75317582419385,[4250408]=13.82667638930084,[4250409]=0.9746594076517954,[4250410]=7.975153805497161,[4250411]=-15.042491980104199,[4250436]=47.97922621272327,[4250442]=68.83863291870071,[4250446]=40.29630225896389,[4250502]=-10.245964835421894,[4250503]=4.0818640545752745,[4250504]=-8.531000758879403,[4250508]=-2.8835867105823807,[4250511]=-3.2332132063857695,[4250514]=2.3324186867878165,[4250515]=3.8101246100722865,[4250516]=-10.353039891345823,[4250517]=-24.886496773313063,[4251024]=17.02030353306113,[4251034]=20.287103530943426,[4251036]=0.7406326234844114,[4251054]=8.165595583000718,[4251548]=-44.21474927334709,[4251654]=-42.0194376252214,[4251655]=2.2439738283051223,[4251656]=-35.25465091989786,[4251657]=-2.523598549009568,[4251658]=-0.4154650721764354,[4251659]=-50.50533193679314,[4251660]=-3.432443671130786,[4251665]=-0.812306386355323,[4251666]=-24.930841863535786,[4251667]=-52.34740696295276,[4251668]=-239.13375394114655,[4251669]=-108.20616155978443,[4251670]=-390.23131021540263,[4251678]=24.08777887624289,[4251684]=0.536983700708927,[4251690]=17.566669269938977,[4251691]=-20.37802485026181,[4251692]=-381.7621745713345,[4251693]=12.626402473222518,[4251694]=12.437176344435485,[4251695]=2.240815143627196,[4251696]=-51.945592725510615,[4251697]=-1.5140732719587993,[4251698]=7.36511251120517,[4251702]=-7.669832181687638,[4251703]=-15.793728466601777,[4251704]=14.007566161686164,[4251705]=7.44587550828701,[4251706]=-76.3228566591984,[4251707]=16.864060843575643,[4251798]=1.7567098067357536,[4251800]=-1.209260516539341,[4251803]=4.941120876754246,[4251804]=8.616996919766123,[4251805]=-14.97385660304425,[4280814]=5.138364477074865,[4280850]=9.296491666935223,[4280851]=15.668294133396408,[4280862]=45.01020831055443,[4282111]=3.3816327756052083,[4282122]=4.152458912593906,[4282146]=22.363959937460592,[4282158]=12.941765009003337,[4282159]=12.952904631002504,[4308036]=9.356861058070423,[4308037]=7.979338573295274,[4308678]=27.122787171392833,[4308684]=27.72284402932473,[4308686]=5.2125382199833385,[4308687]=4.758548500646779,[4308690]=8.719281229648798,[4308720]=0.23403530447209192,[4308721]=17.6319740781861,[4308722]=13.088333783568721,[4308723]=4.29472508935839,[4308833]=-11.968349628299187,[4311918]=28.592545127396146,[4311924]=38.6662866166762,[4311927]=23.24972732711401,[4311954]=44.52204554757405,[4311956]=12.223996159120137,[4311960]=24.0335794995262,[4311961]=17.307352306622818,[4312464]=-14.794141564237432,[4312465]=-12.77405945406809,[4312500]=-5.046079361618038,[4312501]=-19.488011269042115,[4312502]=-25.396258057538965,[4312503]=-33.17026698977167,[4312504]=-43.39922611113048,[4312558]=25.612395132422282,[4312566]=38.689777353331415,[4312571]=20.49468597915844,[4312572]=18.367579772293688,[4312573]=-1.5555831704971292,[4312574]=-4.219340093794961,[4312575]=-7.7009332915759785,[4312576]=-4.928085275473565,[4312590]=1.3761258892840582,[4312602]=-67.97084158659078,[4312603]=1.0836392612642647,[4312604]=47.33868954136299,[4312608]=16.016399443288226,[4312609]=-0.8306743065112752,[4312610]=-5.872807597363156,[4312611]=-4.671770215909839,[4312612]=9.930391290981053,[4312613]=31.464184276165934,[4312710]=-0.8751876080244676,[4312716]=-7.702729416261685,[4312717]=-4.5751659206561435,[4312720]=-150.2738289289736,[4313868]=-20.287338890897026,[4313869]=-0.31449336412162576,[4313870]=-1.8278846598079332,[4313871]=0.6794613993904455,[4313872]=1.938532270660383,[4313901]=12.742202825096612,[4313904]=12.023918148766986,[4313905]=5.390552508702704,[4313906]=6.8159422659765205,[4314013]=-1.6815825063868972,[4314014]=4.079716502012464,[4343058]=82.75299537293992,[4343064]=69.5857489154747,[4370238]=23.784634033052704,[4370244]=28.346612292463124,[4370282]=3.885476683815473,[4370290]=3.2080598140621843,[4370886]=1.2569558247387351,[4370887]=1.093283530970969,[4370888]=1.6679613992941245,[4370889]=2.298307104484567,[4370890]=3.2616623099122024,[4370892]=33.853801813451426,[4370893]=1.9326831776849693,[4370898]=1.3745633561008006,[4370899]=1.9153601647263128,[4370900]=4.014428134661755,[4370901]=-56.310235750116476,[4370922]=-7.937262795223635,[4370923]=5.47369864120606,[4370928]=7.4729261226121055,[4370929]=8.703446161967758,[4370933]=2.4742665687524155,[4370934]=-3.1192659116975947,[4370935]=10.897736628886536,[4370939]=2.642771788581838,[4372218]=-23.06122588034744,[4372230]=-17.570131202970302,[4374108]=15.010832303443694,[4374126]=6.221820083277213,[4374138]=5.119164479139589,[4374162]=13.23135390072625,[4374163]=12.886485535977961,[4374167]=23.169435523185786,[4374168]=6.353546812724095,[4374174]=22.798962026367004,[4374175]=17.38228347796445,[4374176]=6.349063414960466,[4374774]=2.444418318867573,[4374775]=-48.05040840055647,[4374776]=-1.6296505226033886,[4374777]=-85.2182847629219,[4374778]=-0.43404884306099983,[4374779]=-128.09230126913522,[4374780]=-29.544653154151973,[4374781]=-6.756243328241049,[4374782]=-149.14661588213895,[4374786]=-102.66678719240491,[4374787]=-106.75814109903281,[4374788]=-18.723290305128653,[4374789]=-316.5113278285598,[4374790]=-23.10108864103104,[4374792]=14.010721532353958,[4374798]=9.539556249325665,[4374804]=7.912348466921979,[4374810]=14.0856341153848,[4374811]=17.500986496506588,[4374812]=8.035214936994446,[4374813]=11.997789276999724,[4374814]=4.050890840100192,[4374815]=10.742981727969793,[4374816]=16.162575769174403,[4374817]=10.803269461263424,[4374818]=8.759801453218772,[4374819]=-19.062364216370774,[4374822]=18.382323919082967,[4374823]=16.59420508870346,[4374824]=15.24119007141223,[4374825]=-30.124356793432888,[4374826]=-61.77543249573109,[4374827]=13.239360514401119,[4374930]=-32.49952845789548,[4375416]=17.924273021353226,[4375422]=4.139362412487876,[4375458]=1.5103060665993988,[4375962]=-25.56808686334152,[4376070]=-41.71720726482055,[4376071]=-48.79150349276242,[4376073]=-113.0369631671278,[4376074]=1.433648602436119,[4376082]=-22.4959672880209,[4376083]=-111.59269669738921,[4376084]=5.8982103514353685,[4376085]=3.3536343374550217,[4376086]=-97.21365940568087,[4376106]=16.885198726313398,[4376107]=-2.856952332034367,[4376109]=-60.13213719865738,[4376111]=-107.72200038611308,[4376118]=-84.96123009152228,[4376119]=20.620787171207397,[4376120]=10.823137829204466,[4405230]=14.047294751285717,[4405242]=14.33529265282663,[4405243]=11.984843026731289,[4405244]=3.451200130759177,[4405266]=7.860773724110638,[4405267]=20.947694454817604,[4405269]=11.001043797121262,[4405278]=18.763042008837655,[4405279]=17.32844837487606,[4405280]=23.96816343624731,[4405281]=19.255751579095143,[4405282]=12.207051166034601,[4405283]=30.20126076315134,[4406526]=3.6731936237838454,[4406528]=4.240268937227896,[4406538]=5.982850440639646,[4406562]=32.17588083250027,[4406563]=12.960277551380635,[4406566]=9.05715628315514,[4406574]=25.25615571403841,[4406575]=13.205832919492604,[4406576]=24.928248528250595,[4406578]=9.647309945175312},{[1137402]=6,[1137404]=6,[1137414]=6,[1137416]=6,[1167858]=6,[1167859]=6,[1167870]=6,[1167871]=6,[1167875]=6,[1259850]=6,[1259886]=6,[1260486]=6,[1260487]=6,[1260491]=6,[1260498]=6,[1260499]=12,[1260501]=6,[1260502]=6,[1260522]=6,[1260523]=6,[1260524]=6,[1260530]=18,[1260536]=6,[1260537]=6,[1260538]=6,[1260572]=6,[1261137]=6,[1261149]=6,[1261170]=6,[1261782]=6,[1261783]=6,[1261784]=6,[1261785]=12,[1261795]=6,[1261796]=6,[1261797]=6,[1261800]=6,[1261805]=6,[1261812]=12,[1261822]=6,[1261832]=12,[1261834]=6,[1264410]=6,[1264411]=6,[1264422]=6,[1264423]=6,[1291028]=6,[1292242]=6,[1292243]=6,[1292248]=6,[1322088]=6,[1322718]=6,[1322738]=6,[1324019]=6,[1353160]=6,[1384905]=6,[1384938]=6,[1384939]=6,[1384940]=6,[1384949]=6,[1384954]=6,[1386198]=6,[1386200]=6,[1386201]=6,[1386212]=6,[1386233]=6,[1386235]=6,[1386239]=6,[1386245]=6,[1386246]=6,[1386247]=6,[1386251]=6,[1390135]=6,[1415399]=6,[1416673]=6,[1416685]=6,[1416691]=6,[1416695]=6,[1416701]=6,[1416705]=6,[1448453]=6,[1508601]=6,[1508613]=6,[1508706]=6,[1508712]=6,[1508779]=6,[1508781]=6,[1508787]=6,[1509248]=6,[1509249]=6,[1509255]=6,[1509318]=6,[1509324]=6,[1509336]=6,[1509354]=12,[1509355]=6,[1509357]=6,[1509359]=6,[1509366]=6,[1509367]=6,[1509368]=12,[1509369]=6,[1509406]=6,[1509407]=6,[1509463]=6,[1509475]=6,[1509908]=6,[1509966]=6,[1510050]=6,[1510074]=6,[1510090]=6,[1510544]=6,[1510547]=6,[1510550]=6,[1510614]=12,[1510617]=6,[1510623]=6,[1510644]=6,[1510650]=12,[1510651]=6,[1510654]=6,[1510655]=6,[1510656]=6,[1510661]=6,[1510662]=6,[1510663]=6,[1510664]=6,[1510665]=6,[1510667]=6,[1510690]=6,[1510739]=6,[1512713]=6,[1513355]=6,[1513361]=6,[1513367]=6,[1514003]=6,[1514646]=6,[1514651]=6,[1539810]=6,[1539811]=6,[1539813]=6,[1539815]=6,[1539817]=6,[1539822]=18,[1539824]=6,[1539827]=6,[1541070]=6,[1541082]=6,[1541106]=12,[1541108]=6,[1541111]=6,[1541120]=6,[1541121]=6,[1570817]=6,[1571455]=6,[1571463]=6,[1571569]=6,[1571573]=6,[1572110]=6,[1572293]=6,[1572829]=6,[1572833]=6,[1572846]=6,[1572869]=6,[1602025]=6,[1602133]=6,[1632998]=6,[1633016]=6,[1633020]=6,[1633026]=6,[1633027]=6,[1633028]=6,[1633088]=6,[1633098]=6,[1633099]=6,[1633100]=6,[1633122]=60,[1633123]=18,[1633124]=12,[1633125]=18,[1633126]=18,[1633127]=12,[1633129]=24,[1633134]=36,[1633135]=30,[1633136]=6,[1633137]=12,[1633138]=12,[1633139]=18,[1633195]=6,[1633230]=6,[1633247]=6,[1633523]=6,[1633628]=6,[1633646]=6,[1633662]=18,[1633663]=6,[1633664]=12,[1633665]=6,[1633666]=6,[1633673]=6,[1633674]=12,[1633676]=18,[1633677]=6,[1633678]=12,[1633700]=6,[1633706]=6,[1633712]=6,[1633734]=102,[1633735]=42,[1633736]=24,[1633737]=30,[1633738]=24,[1633739]=6,[1633740]=6,[1633741]=6,[1633742]=24,[1633743]=12,[1633745]=6,[1633746]=48,[1633747]=96,[1633748]=6,[1633749]=12,[1633750]=36,[1633751]=12,[1633754]=6,[1633766]=6,[1633770]=78,[1633771]=72,[1633772]=36,[1633773]=78,[1633774]=78,[1633775]=18,[1633776]=6,[1633777]=18,[1633778]=6,[1633779]=18,[1633780]=12,[1633781]=6,[1633782]=168,[1633783]=78,[1633784]=54,[1633785]=42,[1633786]=72,[1633787]=12,[1633811]=6,[1633842]=6,[1633876]=6,[1633879]=30,[1633882]=6,[1633883]=24,[1633890]=18,[1633891]=24,[1633892]=6,[1633893]=6,[1633894]=6,[1633895]=24,[1634294]=6,[1634306]=6,[1634312]=6,[1634383]=6,[1634385]=6,[1634395]=6,[1634399]=6,[1634418]=12,[1634421]=6,[1634423]=6,[1634430]=24,[1634431]=12,[1634432]=18,[1634433]=6,[1634434]=18,[1634435]=6,[1634454]=6,[1634460]=6,[1634531]=6,[1634942]=6,[1634959]=12,[1634960]=6,[1634961]=18,[1634970]=6,[1634971]=6,[1634972]=12,[1634973]=36,[1635030]=12,[1635031]=48,[1635032]=30,[1635034]=24,[1635035]=12,[1635036]=6,[1635042]=42,[1635043]=30,[1635044]=12,[1635045]=6,[1635046]=30,[1635047]=6,[1635050]=6,[1635062]=6,[1635066]=54,[1635067]=60,[1635068]=12,[1635069]=12,[1635070]=18,[1635071]=36,[1635072]=6,[1635075]=6,[1635076]=6,[1635078]=72,[1635079]=36,[1635080]=30,[1635081]=36,[1635082]=24,[1635141]=6,[1635147]=6,[1635153]=6,[1635154]=6,[1635160]=6,[1635174]=6,[1635175]=12,[1635176]=18,[1635177]=6,[1635178]=6,[1635186]=6,[1635187]=18,[1635189]=24,[1635190]=6,[1637010]=18,[1637011]=12,[1637012]=6,[1637014]=6,[1637015]=6,[1637022]=12,[1637023]=12,[1637025]=6,[1637026]=6,[1637123]=6,[1637550]=30,[1637562]=6,[1637563]=30,[1637658]=18,[1637659]=18,[1637662]=6,[1637663]=6,[1637670]=6,[1637671]=6,[1637672]=6,[1637673]=6,[1637674]=12,[1637675]=6,[1637771]=18,[1637778]=30,[1637783]=6,[1638310]=6,[1638318]=6,[1638319]=6,[1638322]=6,[1638846]=12,[1638847]=6,[1638852]=6,[1638858]=6,[1638863]=6,[1638954]=12,[1638955]=18,[1638956]=12,[1638958]=12,[1638959]=6,[1638960]=6,[1638966]=12,[1638967]=6,[1638968]=12,[1638969]=6,[1638970]=6,[1638971]=6,[1639066]=12,[1639073]=6,[1639074]=6,[1639075]=12,[1639079]=6,[1664118]=6,[1664121]=6,[1664130]=6,[1664132]=6,[1664133]=6,[1664192]=6,[1664226]=12,[1664227]=24,[1664228]=6,[1664229]=24,[1664231]=6,[1664235]=6,[1664238]=18,[1664239]=12,[1664240]=6,[1664241]=12,[1664243]=6,[1664264]=6,[1664270]=6,[1664298]=6,[1664300]=6,[1664334]=6,[1664335]=6,[1664338]=6,[1664346]=6,[1664347]=12,[1664348]=6,[1665428]=6,[1665453]=6,[1665481]=6,[1665486]=6,[1665487]=12,[1665491]=12,[1665498]=6,[1665499]=12,[1665522]=12,[1665523]=24,[1665525]=6,[1665534]=36,[1665535]=12,[1665536]=12,[1665537]=6,[1665538]=6,[1665539]=6,[1665598]=6,[1665630]=6,[1665642]=6,[1665645]=6,[1665647]=12,[1668118]=6,[1668128]=6,[1668130]=12,[1668131]=6,[1669357]=6,[1669375]=6,[1669415]=12,[1669427]=6,[1695336]=6,[1695337]=18,[1695942]=6,[1695949]=6,[1695953]=6,[1695985]=6,[1695989]=6,[1695994]=6,[1696632]=6,[1697244]=12,[1697245]=6,[1697246]=6,[1697247]=6,[1697279]=6,[1697282]=6,[1697283]=6,[1697284]=12,[1699764]=6,[1699765]=6,[1700609]=6,[1701174]=6,[1757551]=6,[1757645]=6,[1757659]=6,[1757660]=6,[1757839]=6,[1757864]=6,[1757875]=6,[1757877]=6,[1757879]=12,[1758078]=6,[1758080]=6,[1758090]=6,[1758091]=6,[1758092]=6,[1758150]=6,[1758151]=6,[1758153]=6,[1758154]=6,[1758157]=6,[1758162]=12,[1758163]=12,[1758167]=6,[1758168]=6,[1758173]=6,[1758180]=6,[1758185]=6,[1758186]=36,[1758187]=24,[1758188]=24,[1758189]=24,[1758190]=18,[1758191]=6,[1758193]=6,[1758198]=60,[1758199]=24,[1758200]=36,[1758201]=24,[1758202]=30,[1758203]=24,[1758294]=12,[1758295]=18,[1758297]=6,[1758298]=12,[1758299]=12,[1758306]=6,[1758307]=12,[1758308]=6,[1758309]=6,[1758310]=12,[1758311]=12,[1759125]=6,[1759174]=6,[1759341]=6,[1759368]=6,[1759388]=6,[1759446]=6,[1759447]=12,[1759448]=6,[1759449]=6,[1759450]=6,[1759458]=6,[1759459]=6,[1759460]=6,[1759461]=6,[1759463]=12,[1759464]=6,[1759465]=6,[1759469]=6,[1759476]=6,[1759477]=6,[1759481]=6,[1759482]=36,[1759483]=36,[1759484]=18,[1759485]=6,[1759486]=18,[1759487]=6,[1759489]=6,[1759492]=12,[1759494]=30,[1759495]=30,[1759496]=30,[1759497]=12,[1759498]=12,[1759499]=12,[1759572]=12,[1759573]=6,[1759574]=6,[1759577]=6,[1759578]=6,[1759584]=12,[1759589]=6,[1759590]=6,[1759591]=6,[1759594]=6,[1759595]=6,[1759602]=60,[1759603]=18,[1759604]=12,[1759606]=6,[1759607]=12,[1761763]=6,[1761966]=6,[1761967]=6,[1761978]=6,[1762074]=6,[1762075]=6,[1762086]=6,[1762087]=6,[1762088]=6,[1763244]=6,[1763262]=6,[1763263]=6,[1763264]=6,[1763268]=6,[1763274]=6,[1763275]=6,[1763276]=6,[1763303]=6,[1763370]=6,[1763371]=6,[1763382]=12,[1763383]=6,[1788607]=6,[1788610]=6,[1788618]=6,[1788619]=6,[1788642]=6,[1788643]=12,[1788645]=6,[1788646]=6,[1788647]=6,[1788654]=30,[1788655]=12,[1788657]=6,[1788658]=6,[1788659]=12,[1788751]=6,[1788763]=12,[1789885]=6,[1789897]=6,[1789904]=6,[1789905]=6,[1789915]=6,[1789933]=6,[1789938]=12,[1789939]=24,[1789940]=6,[1789941]=12,[1789942]=6,[1789943]=12,[1789950]=18,[1789951]=18,[1789952]=12,[1789953]=12,[1789954]=6,[1789955]=6,[1789974]=6,[1790014]=6,[1790047]=6,[1790049]=6,[1790058]=6,[1790059]=6,[1790063]=6,[1792386]=6,[1792495]=6,[1792531]=6,[1792542]=6,[1792543]=6,[1792544]=6,[1793682]=6,[1793718]=6,[1820401]=6,[1821697]=6,[1825476]=6,[1881959]=6,[1882067]=6,[1882460]=6,[1882566]=6,[1882567]=6,[1882568]=6,[1882572]=6,[1882578]=6,[1882580]=6,[1882582]=6,[1882602]=6,[1882607]=6,[1882614]=6,[1882675]=6,[1882678]=6,[1883862]=18,[1883863]=24,[1883864]=12,[1883866]=6,[1883867]=6,[1883874]=6,[1883875]=12,[1883878]=6,[1883879]=12,[1883880]=6,[1883898]=12,[1883899]=12,[1883900]=6,[1883901]=12,[1883904]=6,[1883909]=6,[1883910]=6,[1883911]=6,[1883912]=6,[1883913]=6,[1883947]=6,[1883974]=6,[1883980]=6,[1884007]=6,[1886494]=6,[1886506]=6,[1887790]=6,[1887798]=6,[1887799]=6,[1887802]=6,[1913035]=6,[1913045]=6,[1913131]=6,[1913143]=12,[1914318]=6,[1914330]=6,[1914355]=6,[1914358]=6,[1914363]=6,[1914365]=6,[1944279]=6,[1944782]=6,[1944797]=6,[1944803]=6,[1944886]=6,[1944892]=6,[1945469]=6,[1946077]=6,[1946078]=6,[1946094]=6,[1946113]=6,[1946188]=6,[1976555]=6,[1976568]=6,[2006334]=12,[2006335]=12,[2006336]=6,[2006337]=6,[2006346]=12,[2006347]=12,[2006348]=6,[2006349]=6,[2006371]=6,[2006375]=6,[2006384]=6,[2006387]=6,[2006406]=6,[2006418]=6,[2006660]=6,[2006874]=6,[2006876]=6,[2006877]=6,[2006886]=6,[2006887]=6,[2006888]=6,[2006912]=6,[2006915]=6,[2006922]=6,[2006924]=12,[2006925]=6,[2006982]=60,[2006983]=42,[2006984]=36,[2006985]=36,[2006986]=36,[2006987]=48,[2006988]=12,[2006990]=12,[2006993]=6,[2006994]=54,[2006995]=42,[2006996]=42,[2006997]=42,[2006998]=18,[2006999]=30,[2007012]=6,[2007017]=6,[2007018]=30,[2007019]=66,[2007020]=30,[2007021]=18,[2007022]=30,[2007023]=6,[2007024]=6,[2007025]=6,[2007026]=6,[2007030]=48,[2007031]=54,[2007032]=42,[2007033]=30,[2007034]=12,[2007035]=60,[2007090]=6,[2007091]=6,[2007092]=6,[2007095]=6,[2007098]=6,[2007102]=12,[2007107]=6,[2007120]=6,[2007127]=6,[2007131]=6,[2007138]=6,[2007139]=12,[2007631]=6,[2007632]=6,[2007643]=12,[2007670]=6,[2007679]=6,[2007681]=6,[2007683]=6,[2008079]=6,[2008188]=6,[2008204]=6,[2008207]=6,[2008208]=6,[2008211]=6,[2008218]=6,[2008219]=6,[2008220]=6,[2008221]=6,[2008262]=6,[2008278]=24,[2008279]=18,[2008280]=6,[2008281]=12,[2008282]=18,[2008283]=12,[2008284]=6,[2008285]=6,[2008286]=6,[2008290]=24,[2008291]=18,[2008292]=18,[2008293]=12,[2008294]=6,[2008295]=6,[2008314]=48,[2008315]=30,[2008316]=30,[2008317]=42,[2008318]=18,[2008319]=18,[2008322]=12,[2008323]=6,[2008325]=6,[2008326]=36,[2008327]=48,[2008328]=18,[2008329]=18,[2008330]=24,[2008331]=24,[2008351]=6,[2008387]=6,[2008388]=6,[2008390]=6,[2008400]=6,[2008434]=6,[2008435]=6,[2010910]=6,[2010923]=6,[2011018]=6,[2011030]=6,[2012206]=6,[2012218]=6,[2037344]=6,[2037345]=6,[2037369]=6,[2037381]=6,[2037438]=18,[2037439]=18,[2037440]=6,[2037441]=12,[2037449]=6,[2037450]=18,[2037451]=18,[2037452]=12,[2037453]=6,[2037454]=6,[2037455]=6,[2037473]=6,[2037474]=30,[2037475]=6,[2037477]=6,[2037479]=6,[2037486]=12,[2037487]=6,[2037490]=12,[2037547]=18,[2037548]=6,[2037550]=6,[2037551]=6,[2037553]=6,[2037563]=6,[2037581]=6,[2037583]=18,[2037586]=6,[2038674]=6,[2038675]=6,[2038676]=6,[2038733]=6,[2038734]=6,[2038735]=6,[2038736]=6,[2038738]=12,[2038739]=6,[2038746]=6,[2038747]=6,[2038748]=6,[2038749]=6,[2038754]=6,[2038756]=6,[2038766]=6,[2038768]=6,[2038770]=12,[2038771]=18,[2038772]=12,[2038773]=6,[2038774]=6,[2038775]=12,[2038778]=6,[2038782]=18,[2038783]=18,[2038784]=12,[2038785]=6,[2038786]=12,[2038825]=6,[2038843]=12,[2038854]=6,[2038855]=6,[2038859]=6,[2038879]=18,[2038882]=6,[2038890]=6,[2038894]=6,[2069196]=6,[2069197]=6,[2069198]=6,[2069200]=6,[2069201]=12,[2069232]=6,[2069233]=6,[2069234]=6,[2069235]=18,[2070529]=6,[2099672]=6,[2100935]=6,[2100953]=6,[2101057]=6,[2131081]=6,[2131086]=6,[2131104]=6,[2131123]=12,[2131235]=6,[2131286]=6,[2131305]=6,[2131326]=6,[2131338]=6,[2131382]=6,[2131392]=6,[2131394]=6,[2131398]=24,[2131399]=18,[2131400]=12,[2131401]=6,[2131403]=12,[2131404]=6,[2131406]=6,[2131407]=6,[2131408]=6,[2131409]=6,[2131410]=24,[2131411]=18,[2131412]=18,[2131413]=6,[2131414]=6,[2131415]=12,[2131421]=6,[2131428]=6,[2131429]=6,[2131433]=6,[2131434]=18,[2131435]=24,[2131436]=12,[2131437]=18,[2131439]=6,[2131441]=6,[2131445]=6,[2131446]=24,[2131447]=24,[2131448]=18,[2131449]=18,[2131450]=18,[2131451]=6,[2131523]=6,[2131536]=6,[2131542]=6,[2131543]=6,[2131546]=6,[2131549]=6,[2131554]=6,[2131555]=6,[2131559]=6,[2132048]=6,[2132310]=6,[2132312]=6,[2132313]=6,[2132371]=6,[2132372]=6,[2132385]=6,[2132406]=12,[2132408]=6,[2132410]=6,[2132411]=6,[2132419]=6,[2132420]=6,[2132422]=6,[2132423]=6,[2132495]=6,[2132512]=6,[2132582]=6,[2132634]=12,[2132635]=6,[2132636]=6,[2132678]=6,[2132690]=6,[2132694]=24,[2132695]=24,[2132696]=12,[2132697]=6,[2132699]=12,[2132706]=24,[2132707]=18,[2132708]=18,[2132709]=12,[2132710]=6,[2132711]=6,[2132712]=6,[2132716]=6,[2132726]=6,[2132730]=36,[2132731]=36,[2132732]=12,[2132733]=12,[2132734]=6,[2132735]=6,[2132737]=6,[2132739]=12,[2132740]=12,[2132742]=42,[2132743]=18,[2132744]=30,[2132745]=18,[2132746]=12,[2132747]=12,[2132833]=6,[2132838]=6,[2132843]=6,[2132844]=6,[2132849]=6,[2132855]=6,[2135326]=6,[2135327]=6,[2135335]=6,[2135338]=6,[2136622]=6,[2136634]=6,[2136712]=6,[2136730]=6,[2161784]=6,[2161785]=6,[2161789]=6,[2161854]=24,[2161855]=24,[2161856]=6,[2161857]=6,[2161859]=6,[2161861]=6,[2161866]=12,[2161867]=6,[2161868]=6,[2161869]=6,[2161871]=12,[2161884]=12,[2161889]=6,[2161890]=48,[2161891]=24,[2161892]=12,[2161893]=6,[2161894]=12,[2161895]=12,[2161897]=6,[2161901]=6,[2161902]=72,[2161903]=18,[2161904]=24,[2161905]=6,[2161906]=12,[2161907]=12,[2161962]=12,[2161963]=18,[2161964]=6,[2161967]=6,[2161974]=6,[2161975]=6,[2161979]=6,[2161992]=6,[2161993]=6,[2161999]=6,[2162011]=6,[2162014]=12,[2163078]=6,[2163079]=6,[2163080]=6,[2163090]=18,[2163091]=18,[2163092]=6,[2163093]=12,[2163135]=6,[2163137]=6,[2163150]=12,[2163151]=12,[2163152]=30,[2163153]=6,[2163155]=6,[2163158]=6,[2163161]=6,[2163162]=18,[2163163]=18,[2163164]=12,[2163165]=30,[2163166]=6,[2163167]=12,[2163168]=6,[2163169]=12,[2163173]=6,[2163180]=12,[2163181]=6,[2163182]=6,[2163184]=6,[2163186]=36,[2163187]=42,[2163188]=30,[2163189]=24,[2163190]=30,[2163191]=24,[2163192]=6,[2163193]=6,[2163194]=6,[2163198]=72,[2163199]=42,[2163200]=30,[2163201]=30,[2163202]=24,[2163203]=24,[2163222]=6,[2163223]=6,[2163227]=6,[2163235]=6,[2163245]=6,[2163253]=6,[2163258]=6,[2163261]=6,[2163263]=6,[2163270]=6,[2163271]=6,[2163272]=6,[2163275]=6,[2163276]=6,[2163277]=6,[2163280]=6,[2163288]=6,[2163289]=6,[2163292]=6,[2163294]=6,[2163295]=12,[2163298]=6,[2163306]=12,[2163307]=6,[2163310]=12,[2163330]=6,[2163337]=6,[2165743]=6,[2165755]=6,[2167051]=6,[2193617]=6,[2193647]=6,[2193648]=6,[2193649]=12,[2193653]=6,[2194911]=6,[2194947]=6,[2194949]=6,[2195057]=6,[2224105]=6,[2224106]=12,[2225407]=6,[2441798]=6,[2441835]=6,[2445716]=6,[2445720]=6,[2445824]=6,[2753489]=6,[2753517]=6,[2753523]=6,[2753530]=6,[2757413]=6,[2818970]=6,[2819617]=6,[2819620]=6,[3126086]=6,[3126728]=12,[3126734]=12,[3126738]=6,[3126740]=12,[3126770]=6,[3126779]=6,[3126836]=6,[3126851]=6,[3126873]=6,[3126884]=6,[3130616]=6,[3130622]=6,[3130627]=6,[3130651]=6,[3130667]=6,[3188186]=6,[3188402]=6,[3188438]=6,[3188834]=6,[3188942]=6,[3189050]=6,[3192073]=6,[3192182]=6,[3192212]=6,[3192216]=6,[3192218]=18,[3192722]=6,[3192830]=6,[3192864]=6,[3192866]=6,[3192868]=6,[3380742]=6,[3380754]=6,[3499336]=6,[3499980]=6,[3500010]=6,[3503256]=6,[3503364]=6,[3503862]=12,[3503863]=6,[3503874]=6,[3503898]=36,[3503899]=6,[3503904]=24,[3503907]=6,[3503910]=24,[3503911]=18,[3505194]=12,[3561534]=6,[3561536]=12,[3561540]=6,[3561542]=6,[3561575]=6,[3561576]=6,[3561577]=6,[3561578]=12,[3562188]=6,[3565566]=6,[3565567]=6,[3565568]=6,[3565572]=6,[3566076]=12,[3566082]=6,[3566108]=12,[3566112]=30,[3566113]=6,[3566116]=6,[3567408]=6,[3628290]=6,[3628291]=6,[3628314]=6,[3628315]=6,[3628316]=6,[3628320]=6,[3628326]=12,[3629574]=6,[3629586]=6,[3629622]=6,[3752706]=6,[3752730]=12,[3752742]=6,[3753990]=24,[3753991]=6,[3753992]=6,[3753996]=6,[3754026]=6,[3754038]=6,[3816204]=6,[3873216]=6,[3873222]=6,[3873223]=6,[3873234]=6,[3873235]=6,[3873258]=6,[3873266]=6,[3873270]=6,[3874518]=6,[3874530]=6,[3874557]=6,[3874566]=6,[3876498]=6,[3876504]=12,[3876505]=6,[3876510]=6,[3876822]=6,[3876828]=6,[3877110]=96,[3877111]=6,[3877112]=54,[3877113]=12,[3877114]=12,[3877115]=6,[3877116]=30,[3877117]=6,[3877120]=6,[3877122]=24,[3877123]=12,[3877124]=36,[3877125]=6,[3877146]=102,[3877147]=18,[3877148]=12,[3877149]=18,[3877150]=6,[3877151]=6,[3877152]=36,[3877157]=12,[3877158]=42,[3877159]=42,[3877160]=12,[3877163]=6,[3877182]=6,[3877185]=6,[3877188]=12,[3877218]=6,[3877219]=6,[3878406]=24,[3878407]=12,[3878408]=18,[3878409]=6,[3878418]=18,[3878419]=6,[3878420]=6,[3878421]=6,[3878422]=6,[3878442]=18,[3878443]=12,[3878444]=12,[3878445]=6,[3878446]=42,[3878448]=6,[3878454]=54,[3878455]=18,[3878457]=6,[3878459]=6,[3878526]=6,[3878527]=6,[3907566]=18,[3907568]=6,[3907578]=6,[3907602]=36,[3907603]=12,[3907607]=6,[3907614]=24,[3907615]=6,[3907710]=6,[3907711]=6,[3908862]=6,[3908864]=6,[3908873]=6,[3908874]=6,[3908875]=6,[3908877]=6,[3908902]=6,[3908903]=6,[3908910]=42,[3908911]=6,[3908914]=12,[3935418]=6,[3935430]=6,[3935431]=6,[3935436]=18,[3935472]=6,[3938706]=18,[3938707]=18,[3938712]=36,[3939318]=24,[3939324]=12,[3939325]=6,[3939327]=18,[3939328]=12,[3939329]=18,[3939354]=24,[3939356]=6,[3939360]=30,[3939361]=18,[3939362]=6,[3939363]=6,[3939365]=6,[3939462]=6,[3939468]=6,[3940620]=6,[3940656]=12,[3969782]=12,[3969814]=6,[3969816]=48,[3969924]=6,[3969925]=6,[3971076]=6,[3971080]=12,[3971106]=6,[3971112]=6,[3997632]=6,[3997638]=6,[3997639]=6,[3997640]=6,[3997641]=18,[3997650]=6,[3997651]=6,[3997652]=6,[3997653]=6,[3997654]=6,[3997655]=30,[3997680]=6,[3998934]=6,[3998935]=6,[3998946]=6,[3998947]=6,[3998982]=6,[4000916]=12,[4000923]=12,[4000930]=6,[4001244]=6,[4001526]=24,[4001527]=24,[4001528]=6,[4001530]=12,[4001532]=6,[4001538]=66,[4001539]=18,[4001540]=36,[4001541]=18,[4001562]=102,[4001563]=18,[4001564]=24,[4001568]=12,[4001569]=12,[4001570]=24,[4001574]=120,[4001575]=18,[4001576]=18,[4001577]=48,[4001578]=18,[4001646]=6,[4001647]=6,[4002822]=12,[4002827]=6,[4002832]=6,[4002834]=24,[4002858]=48,[4002859]=24,[4002860]=6,[4002861]=12,[4002862]=12,[4002864]=6,[4002870]=42,[4002871]=54,[4002872]=12,[4002873]=24,[4002874]=6,[4002875]=12,[4028094]=6,[4028095]=6,[4028096]=6,[4028106]=6,[4028107]=6,[4028108]=6,[4028109]=6,[4029372]=6,[4029384]=6,[4029390]=6,[4029391]=6,[4029402]=6,[4029403]=6,[4029404]=6,[4029405]=6,[4031982]=6,[4031983]=6,[4031984]=12,[4031994]=12,[4031995]=6,[4031997]=18,[4032000]=6,[4032012]=6,[4032018]=24,[4032019]=18,[4032020]=12,[4032021]=6,[4032022]=6,[4032024]=12,[4032030]=30,[4032031]=24,[4032032]=24,[4032033]=18,[4032034]=6,[4032035]=18,[4032090]=6,[4032102]=6,[4032126]=6,[4032138]=6,[4032139]=6,[4032140]=12,[4033278]=12,[4033281]=12,[4033282]=12,[4033290]=18,[4033291]=18,[4033292]=6,[4033294]=6,[4033296]=6,[4033308]=6,[4033314]=24,[4033315]=12,[4033316]=6,[4033317]=18,[4033318]=6,[4033326]=30,[4033327]=30,[4033328]=18,[4033329]=18,[4033330]=6,[4033434]=6,[4122060]=6,[4123350]=6,[4125942]=18,[4125943]=6,[4125944]=6,[4125945]=6,[4125948]=18,[4125949]=12,[4125950]=6,[4125954]=6,[4125984]=6,[4125990]=6,[4127238]=12,[4127239]=6,[4127250]=12,[4127274]=6,[4127276]=6,[4184268]=6,[4184304]=6,[4184305]=6,[4184413]=6,[4184417]=6,[4188084]=6,[4188085]=6,[4188156]=12,[4188192]=6,[4188195]=6,[4188300]=6,[4188301]=6,[4189452]=12,[4189453]=6,[4189488]=6,[4189493]=6,[4245822]=6,[4245823]=6,[4245824]=6,[4245828]=6,[4245829]=6,[4245830]=6,[4245831]=6,[4245834]=6,[4245835]=6,[4246470]=12,[4246471]=12,[4246472]=60,[4246475]=6,[4246476]=42,[4246482]=12,[4246483]=48,[4246485]=6,[4246506]=18,[4246507]=6,[4246508]=6,[4246511]=12,[4246512]=12,[4246514]=12,[4246518]=6,[4246519]=6,[4246520]=6,[4246614]=6,[4246615]=6,[4246620]=6,[4246626]=6,[4247766]=6,[4247767]=12,[4247778]=6,[4247802]=6,[4247814]=6,[4247815]=6,[4249602]=6,[4249710]=6,[4249714]=6,[4249716]=12,[4249717]=6,[4249722]=12,[4249723]=6,[4249728]=6,[4249740]=6,[4249746]=30,[4249750]=6,[4249752]=18,[4249753]=6,[4249758]=24,[4249759]=6,[4249782]=6,[4249788]=6,[4250250]=18,[4250251]=6,[4250254]=6,[4250256]=12,[4250262]=12,[4250264]=6,[4250267]=6,[4250286]=6,[4250287]=6,[4250288]=12,[4250298]=18,[4250340]=6,[4250343]=6,[4250352]=6,[4250353]=6,[4250358]=48,[4250359]=30,[4250360]=36,[4250361]=66,[4250362]=42,[4250363]=18,[4250364]=42,[4250365]=18,[4250366]=42,[4250367]=6,[4250368]=6,[4250370]=72,[4250371]=54,[4250372]=24,[4250373]=12,[4250374]=12,[4250375]=12,[4250376]=6,[4250377]=6,[4250378]=6,[4250382]=12,[4250385]=6,[4250388]=6,[4250391]=6,[4250394]=78,[4250395]=132,[4250396]=156,[4250397]=48,[4250398]=36,[4250399]=12,[4250400]=126,[4250401]=24,[4250402]=36,[4250403]=60,[4250404]=6,[4250405]=6,[4250406]=126,[4250407]=66,[4250408]=54,[4250409]=30,[4250410]=12,[4250411]=30,[4250436]=6,[4250442]=12,[4250446]=6,[4250502]=12,[4250503]=18,[4250504]=12,[4250508]=12,[4250511]=6,[4250514]=6,[4250515]=6,[4250516]=12,[4250517]=6,[4251024]=6,[4251034]=6,[4251036]=6,[4251054]=6,[4251548]=6,[4251654]=42,[4251655]=12,[4251656]=30,[4251657]=24,[4251658]=12,[4251659]=24,[4251660]=6,[4251665]=6,[4251666]=18,[4251667]=24,[4251668]=24,[4251669]=12,[4251670]=12,[4251678]=6,[4251684]=6,[4251690]=72,[4251691]=24,[4251692]=24,[4251693]=18,[4251694]=24,[4251695]=42,[4251696]=18,[4251697]=12,[4251698]=6,[4251702]=54,[4251703]=30,[4251704]=30,[4251705]=6,[4251706]=6,[4251707]=12,[4251798]=12,[4251800]=6,[4251803]=6,[4251804]=12,[4251805]=6,[4280814]=6,[4280850]=6,[4280851]=6,[4280862]=12,[4282111]=6,[4282122]=6,[4282146]=18,[4282158]=12,[4282159]=6,[4308036]=12,[4308037]=6,[4308678]=12,[4308684]=54,[4308686]=6,[4308687]=6,[4308690]=6,[4308720]=6,[4308721]=18,[4308722]=6,[4308723]=30,[4308833]=12,[4311918]=6,[4311924]=12,[4311927]=6,[4311954]=6,[4311956]=6,[4311960]=12,[4311961]=12,[4312464]=18,[4312465]=6,[4312500]=6,[4312501]=6,[4312502]=6,[4312503]=6,[4312504]=6,[4312558]=6,[4312566]=18,[4312571]=12,[4312572]=72,[4312573]=12,[4312574]=6,[4312575]=6,[4312576]=42,[4312590]=6,[4312602]=18,[4312603]=6,[4312604]=12,[4312608]=42,[4312609]=102,[4312610]=72,[4312611]=42,[4312612]=84,[4312613]=6,[4312710]=6,[4312716]=12,[4312717]=6,[4312720]=6,[4313868]=18,[4313869]=6,[4313870]=6,[4313871]=6,[4313872]=6,[4313901]=6,[4313904]=30,[4313905]=6,[4313906]=6,[4314013]=6,[4314014]=6,[4343058]=6,[4343064]=6,[4370238]=6,[4370244]=6,[4370282]=6,[4370290]=6,[4370886]=6,[4370887]=6,[4370888]=6,[4370889]=6,[4370890]=6,[4370892]=6,[4370893]=6,[4370898]=6,[4370899]=6,[4370900]=6,[4370901]=6,[4370922]=12,[4370923]=6,[4370928]=6,[4370929]=12,[4370933]=6,[4370934]=12,[4370935]=6,[4370939]=6,[4372218]=6,[4372230]=6,[4374108]=6,[4374126]=6,[4374138]=6,[4374162]=24,[4374163]=12,[4374167]=6,[4374168]=6,[4374174]=30,[4374175]=30,[4374176]=6,[4374774]=18,[4374775]=18,[4374776]=42,[4374777]=12,[4374778]=12,[4374779]=6,[4374780]=30,[4374781]=24,[4374782]=6,[4374786]=30,[4374787]=30,[4374788]=30,[4374789]=12,[4374790]=18,[4374792]=6,[4374798]=6,[4374804]=6,[4374810]=30,[4374811]=24,[4374812]=24,[4374813]=48,[4374814]=18,[4374815]=12,[4374816]=24,[4374817]=6,[4374818]=12,[4374819]=30,[4374822]=54,[4374823]=48,[4374824]=24,[4374825]=42,[4374826]=36,[4374827]=72,[4374930]=6,[4375416]=6,[4375422]=6,[4375458]=6,[4375962]=6,[4376070]=24,[4376071]=12,[4376073]=6,[4376074]=6,[4376082]=24,[4376083]=12,[4376084]=18,[4376085]=6,[4376086]=6,[4376106]=24,[4376107]=12,[4376109]=6,[4376111]=6,[4376118]=24,[4376119]=6,[4376120]=6,[4405230]=12,[4405242]=24,[4405243]=24,[4405244]=6,[4405266]=30,[4405267]=24,[4405269]=6,[4405278]=24,[4405279]=24,[4405280]=18,[4405281]=6,[4405282]=6,[4405283]=6,[4406526]=6,[4406528]=6,[4406538]=12,[4406562]=24,[4406563]=12,[4406566]=6,[4406574]=24,[4406575]=12,[4406576]=18,[4406578]=6},1843554,0.35,1,0);

context_q_choose=context_q.choose;

// Finish the original credits and result flow using inputs only. An ending
// event alone does not mean session_data.on_gameclear has saved the rankings.
local function make_campaign_finish(expected_event){
    local ending_seen=false,ending_frame=0;
    local function get(object,key){
        if(object==null)return null;
        try{return object[key];}catch(error){return null;}
    }
    return function(n,keys){
        local root=::getroottable(),contents=get(get(root,"scene"),"contents");
        local story=get(contents,"story_event");
        if(!ending_seen && get(story,"event_id")==expected_event){ending_seen=true;ending_frame=n;}
        if(!ending_seen)return keys;
        local title=get(contents,"title"),ending=get(contents,"ending"),result=get(contents,"stage_result");
        local title_state=get(title,"state"),title_update=get(title,"func_update");
        if(title_state==1 || title_state==2){
            foreach(name in ["update_demo0","update_demo1","update_menu","update_menu1"]){
                local callback=get(title,name);
                if(callback!=null && callback==title_update)return ["@TH175REC_STOP"];
            }
        }
        if(n<ending_frame+650)return keys;
        if(get(ending,"state")==1 && n>=ending_frame+780)
            return n%120<60?["ESC"]:(n%29<2?["Z"]:null);
        return n%29<2?["Z"]:null;
    }
}

local options_finish=make_campaign_finish("ending/kanako");
local function before_healthy_tail(n){
    local keys=options_base_frame(78360+n-78360),notes=context_q.drain();
    if(notes.len()>0){keys=keys==null?[]:clone keys;foreach(note in notes)keys.append("@STAGE7 "+note);}
    return options_finish(n,keys);
}

local function before_kanako_air_resource(n){
    local keys=before_healthy_tail(n),root=::getroottable();
    local c=naf_read(naf_read(root,"scene"),"contents"),s=naf_read(c,"story_event"),session=naf_read(naf_read(root,"lib"),"session_data");
    local obj=naf_read(naf_read(c,"battle_stage"),"obj"),p=naf_read(obj,"player"),e=naf_read(obj,"enemy"),w=naf_read(root,"world");
    if(false)
        return ["@STAGE7 CHECKPOINT_REJECT","@TH175REC_STOP"];
    if(naf_read(s,"player_char")=="kanako" && naf_num(session,"stage_number")==7 && naf_num(s,"scene_id")==1){
        keys=native_edge_keys(p,keys,w);
        if(n%12==0){
            keys=keys==null?[]:clone keys;
            keys.append("@STAGE7 K7_TAIL class="+native_attack_class(e)+" edge="+native_arena_edge(p,w)+
                " hp="+naf_num(p,"life")+" enemy="+naf_num(e,"life")+" px="+naf_num(p,"x")+" py="+naf_num(p,"y")+
                " ex="+naf_num(e,"x")+" ey="+naf_num(e,"y")+" em="+naf_read(e,"motion")+" count="+naf_num(e,"count")+
                " left="+naf_num(w,"left")+" right="+naf_num(w,"right"));
        }
    }
    return keys;
}

// Normal key output only. Ground/air Select_Action require check_input.b1==1;
// air dashes additionally require dash_limit < 1 + session_data.air_graze.
local function make_kanako_input_guard(){
    local held=false,since=0,seen=false,was_ground=false;
    local function read(o,k,f=null){if(o==null)return f;try{local v=o[k];return v==null?f:v;}catch(error){return f;}}
    local function num(o,k,f=0){local v=read(o,k);return typeof v=="integer"||typeof v=="float"?v:f;}
    local function abs(v){return v<0?-v:v;}
    return function(n,p,e,plan,air_bonus,danger){
        if(plan!=null && plan.find("@TH175REC_STOP")!=null)return plan;
        local ground=read(p,"ground")==true,landed=seen && ground && !was_ground;
        seen=true;was_ground=ground;
        if(read(p,"enable_input")!=true || num(p,"life")<=0){held=false;return plan;}
        local keys=plan==null?[]:clone plan,wants=keys.find("Z")!=null;
        local cancel=num(p,"enable_cancel").tointeger();
        local legal=(read(p,"state")==null || (num(p,"graze_time")>=1 && (cancel&1)!=0)) &&
            (ground || num(p,"dash_limit")<1+air_bonus);
        local pm=read(p,"motion",""),busy=pm=="flight" || pm=="roll_graze" || pm=="graze_rise";
        local pulse=wants && held && (landed || (legal && !busy && n-since>=4));
        if(pulse){
            keys.remove(keys.find("Z"));
            keys.append("@STAGE7 K_INPUT_GATE release_z landed="+landed+" dash="+num(p,"dash_limit")+
                " cancel="+cancel+" pm="+pm);
        }
        local emitted=wants && !pulse;
        if(emitted && !held)since=n;
        held=emitted;
        // Facing corrections very near an airborne boss can alternate every
        // frame. A quiet dead zone leaves vertical attacks and evasions intact.
        local dx=num(e,"x")-num(p,"x"),dy=num(e,"y")-num(p,"y");
        if(!wants && keys.find("C")==null && abs(dx)<24 && abs(dy)>70 && danger<1.0){
            foreach(k in ["LEFT","RIGHT"]){local at=keys.find(k);if(at!=null)keys.remove(at);}
        }
        return keys;
    };
}

// C below full water starts directional Water_Absorb on ground or in air.
// Its hold consumes graze_time; full water requires a release before Shot_Mode.
local function make_kanako_capture_guard(){
    local held=false,since=0,resting=false;
    local function read(o,k,f=null){if(o==null)return f;try{local v=o[k];return v==null?f:v;}catch(error){return f;}}
    local function num(o,k,f=0){local v=read(o,k);return typeof v=="integer"||typeof v=="float"?v:f;}
    return function(n,p,plan){
        if(plan!=null && plan.find("@TH175REC_STOP")!=null)return plan;
        if(read(p,"enable_input")!=true || num(p,"life")<=0){held=false;return plan;}
        local keys=plan==null?[]:clone plan,wants=keys.find("C")!=null;
        local wet=num(p,"water_pre_charge"),full=num(p,"water_charge_max",1000),graze=num(p,"graze_time");
        local capture=read(p,"water_capture")!=null,cancel=num(p,"enable_cancel").tointeger();
        if(graze>=30)resting=false;
        if(capture && graze<=10 && wet<full)resting=true;
        local legal=num(p,"water_reload")==0 && (read(p,"state")==null || (cancel&4)!=0);
        local reason=capture && wet>=full?"full":resting && wet<full?"recover":
            wants && held && !capture && legal && n-since>=4?"edge":"";
        if(wants && reason!=""){
            keys.remove(keys.find("C"));held=false;
            if(n%12==0 || reason!="recover")keys.append("@STAGE7 K_CAPTURE release="+reason+" wet="+wet+" graze="+graze);
        }else{
            if(wants && !held)since=n;
            held=wants;
        }
        return keys;
    };
}

local air_resource_z=make_kanako_input_guard(),air_resource_c=make_kanako_capture_guard();
local legal_dodge=make_kanako_legal_dodge();
local function before_prefix_tail(n){
    local keys=before_kanako_air_resource(n),root=::getroottable();
    local c=naf_read(naf_read(root,"scene"),"contents"),s=naf_read(c,"story_event"),session=naf_read(naf_read(root,"lib"),"session_data");
    if(naf_read(s,"player_char")!="kanako" || naf_num(session,"stage_number")!=7 || naf_num(s,"scene_id")!=1)return keys;
    local obj=naf_read(naf_read(c,"battle_stage"),"obj"),p=naf_read(obj,"player"),e=naf_read(obj,"enemy");
    scan_projectiles(n,p,e,naf_num(p,"x"),naf_num(p,"y"));
    local danger=risk(n,naf_num(p,"x"),naf_num(p,"y"),[naf_num(p,"vx")*0.35,naf_num(p,"vy")*0.35],naf_num(e,"x"),naf_num(e,"y"));
    keys=air_resource_z(n,p,e,keys,naf_num(session,"air_graze"),danger);
    keys=legal_dodge(n,p,keys,naf_num(session,"air_graze"));
    keys=air_resource_c(n,p,keys);
    if(n%24==0){
        keys=keys==null?[]:clone keys;
        keys.append("@STAGE7 K_AIR_RESOURCE pm="+naf_read(p,"motion")+" capture="+(naf_read(p,"water_capture")!=null)+
            " wet="+naf_num(p,"water_pre_charge")+" graze="+naf_num(p,"graze_time")+" cancel="+naf_num(p,"enable_cancel")+
            " dash="+naf_num(p,"dash_limit")+" hp="+naf_num(p,"life"));
    }
    return keys;
}

local function tail_read(o,k){if(o==null)return null;try{return o[k];}catch(error){return null;}}
local function tail_num(o,k){local v=tail_read(o,k);return typeof v=="integer"||typeof v=="float"?v:0;}
function frame(n){
    local keys=before_prefix_tail(n);
    if(n==78360){
        local root=::getroottable(),c=tail_read(tail_read(root,"scene"),"contents"),s=tail_read(c,"story_event");
        local session=tail_read(tail_read(root,"lib"),"session_data"),obj=tail_read(tail_read(c,"battle_stage"),"obj");
        local p=tail_read(obj,"player"),e=tail_read(obj,"enemy");
        if(tail_read(s,"player_char")!="kanako" || tail_num(session,"stage_number")!=7 ||
           tail_num(s,"scene_id")!=1 || tail_read(p,"enable_input")!=true ||
           tail_num(p,"life")!=50 || tail_num(e,"life_max")!=440 || tail_num(e,"life")!=353)
            return ["@STAGE7 TAIL_CHECKPOINT_REJECT","@TH175REC_STOP"];
    }
    return keys;
}
