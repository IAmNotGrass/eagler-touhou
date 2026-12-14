local context_q_choose=null;
local function native_world_value(world,key){
    if(world==null)return null;
    try{local v=world[key];return typeof v=="integer"||typeof v=="float"?v:null;}catch(error){return null;}
}
local function native_world_current(){
    try{return ::getroottable().world;}catch(error){return null;}
}
local function native_world_side(x,world,preferred){
    local left=native_world_value(world,"left"),right=native_world_value(world,"right");
    if(left==null || right==null || right<=left)return preferred;
    local margin=(right-left)*0.20;if(margin>40)margin=40;
    if(x<left+margin)return "RIGHT";
    if(x>right-margin)return "LEFT";
    return preferred;
}


local recovery_current_frame=0;
local function recovery_read(object,key,fallback=null){
    if(object==null)return fallback;
    try{local value=object[key];return value==null?fallback:value;}catch(error){return fallback;}
}
local function recovery_in_hitstun(player){
    local timer=recovery_read(player,"damage_time",0),active=recovery_current_frame>=0;
    if("yorigami_js"!=null){
        local root=::getroottable(),contents=recovery_read(recovery_read(root,"scene"),"contents");
        local story=recovery_read(contents,"story_event"),session=recovery_read(recovery_read(root,"lib"),"session_data");
        active=active && recovery_read(story,"player_char")=="yorigami_js" &&
            recovery_read(session,"stage_number")==7;
    }
    if(!active)return (typeof timer=="integer"||typeof timer=="float") && timer>0;
    local motion=recovery_read(player,"motion");
    if(typeof motion!="string")return true;
    return motion=="damage" || motion.find("damage_")==0 || motion=="dead" || motion=="ko" || motion=="ko2";
}
local trained_yorigami_stage7_gate=[[78280, 0], [79120, 29], [79960, 28], [80800, 29], [81640, 26], [82480, 29], [83320, 0], [84160, 25], [85000, 0]];
local trained_yorigami_stage5_followup=[[64900, 1], [65560, 5], [66220, 8], [66880, 8], [67540, 5], [68200, 5], [68860, 0], [69520, 0], [70180, 0], [70840, 0], [71500, 4], [72160, 8], [72820, 7], [73480, 23], [74140, 7], [74800, 19], [75460, 21], [76120, 7], [76780, 17], [77440, 0]];
local trained_yorigami_stage4_followup=[[54340, 4], [55000, 1], [55660, 19], [56320, 1], [56980, 1], [57640, 8], [58300, 0], [58960, 0], [59620, 0], [60280, 0], [60940, 0], [61600, 0], [62260, 0], [62920, 0], [63580, 8], [64240, 7]];
local trained_yorigami_stage3_followup=[[43780, 19], [44440, 19], [45100, 16], [45760, 20], [46420, 21], [47080, 23], [47740, 19], [48400, 16], [49060, 16], [49720, 16], [50380, 16], [51040, 16], [51700, 21], [52360, 19], [53020, 17], [53680, 18]];
local trained_yorigami_stage3_safe_combat=[[36520, 16], [37120, 23], [37720, 16], [38320, 16], [38920, 17], [39520, 21], [40120, 16], [40720, 18], [41320, 17], [41920, 21], [42520, 17], [43120, 17]];
local trained_yorigami_campaign_stage2=[[22060, 1], [22720, 8], [23380, 8], [24040, 8], [24700, 5], [25360, 5], [26020, 5], [26680, 13], [27340, 4], [28000, 10], [28660, 12], [29320, 4], [29980, 4], [30640, 10], [31300, 0], [31960, 0], [32620, 0], [33280, 14], [33940, 12], [34600, 4], [35260, 11], [35920, 9]];
local trained_yorigami_campaign_a=[[11200, 4], [11800, 8], [12400, 8], [13000, 1], [13600, 0], [14200, 1], [14800, 7], [15400, 5], [16000, 3], [16600, 0], [17200, 0], [17800, 0], [18400, 0], [19000, 7], [19600, 8], [20200, 6], [20800, 8], [21400, 0]];
goal_character <- "yorigami_js"; goal_variant <- 0;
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
local names=["tutorial_move","tutorial_shion_move","tutorial_fire","tutorial_start","tutorial_graze_move","tutorial_graze_jump","tutorial_attack","tutorial_pole","tutorial_pole_graze","tutorial_flight","tutorial_spell","tutorial_end","tutorial_1","tutorial_2","tutorial_3","tutorial_4","tutorial_5","tutorial_6","tutorial_7","tutorial_8"];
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
    local shion=read(player,"shion");
    if (num(enemy,"com_val")==1920 && read(enemy,"notice")==null && num(enemy,"com_count")<60) return [];
    if (num(enemy,"com_val")==1920 && read(enemy,"notice")!=null) {
        local flags=num(enemy,"com_flag"), step=num(enemy,"com_count");
        if(n%60==0)::print("AUTOPLAY_YORI_LESSON "+n+" "+num(enemy,"com_val")+" "+step+" "+flags+" "+x+" "+y+" "+scalar(read(shion,"mode"))+" "+scalar(read(shion,"motion"))+" "+scalar(read(shion,"water_pre_charge"))+"\n");
        local pulse=step%150;
        if((flags&1)==0) return pulse<64 ? ["C"] : [];
        if((flags&2)==0) {
            if(pulse<35)return ["RIGHT","X"];
            if(pulse<76)return ["RIGHT","UP","Z"];
            if(pulse<125)return ["RIGHT","C"];
            return ["RIGHT"];
        }
        if(x>2750) {
            local gy=num(player,"vy");
            if(n%12==0)::print("AUTOPLAY_YORI_GATE "+n+" "+x+" "+y+" "+scalar(read(player,"motion"))+" "+gy+" "+scalar(read(player,"ground"))+"\n");
            if(x>3120 || y<94 || (y<=97 && x>=2877))return ["RIGHT"];
            if(y<202 && x<2976) {
                if(x>2862)return ["LEFT"];
                if(x<2831)return ["RIGHT"];
                if(ground || gy<0)return ["UP","Z"];
                return [];
            }
            if(y<194 && x>=2976)return ["LEFT","Z"];
            if(x<3026)return ["RIGHT"];
            if(ground || gy<0)return ["RIGHT","UP","Z"];
            return ["RIGHT"];
        }
        return pulse<70 ? ["RIGHT","UP","Z"] : ["RIGHT"];
    }
    local task=find_dummy(x);
    if(task!=null && x>=900){
        local target_x=task[1], target_y=task[2], tag=task[0];
        local bx=target_x-x, by=target_y-y;
        if(n%210==0)::print("AUTOPLAY_TARGET "+n+" "+tag+" "+target_x+" "+target_y+"\n");
        local k=[],facing=num(player,"direction_h"),toward=bx>=0 ? "RIGHT":"LEFT";

        if(tag>36) {
            local goal=variant%3==0 ? 82 : variant%3==1 ? 130 : 56;
            local pulse=(n+variant*13)%127;
            local keys=[];
            if(abs(bx)>goal+12 || (bx<0&&facing>0)||(bx>=0&&facing<0))keys.append(toward);
            if(by < -58 && pulse<78)keys.append("UP");
            if(choice=="yorigami_js" && pulse<31){
                keys.append("C");
                return keys;
            }
            if(choice=="flandre" && abs(bx)<210 && abs(by)<145 && (pulse<36 || num(player,"water")>450)){
                keys.append("C");
                return keys;
            }
            if(choice=="toutetu" && pulse>=79 && num(player,"power_charge")<=0){
                keys.append("C");
                return keys;
            }
            if(abs(bx)<215 && abs(by)<149 && n%19<10)keys.append("X");
            if(pulse>=46&&pulse<66 && (choice=="yorigami_js"||variant%2==1))keys.append("Z");
            return keys;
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
local function shion_battle(n, player, enemy, variant) {
    local x=num(player,"x"), y=num(player,"y"), ex=num(enemy,"x"), ey=num(enemy,"y");
    local dx=ex-x, dy=ey-y, distance=abs(dx);
    local toward=dx<0 ? "LEFT" : "RIGHT", away=dx<0 ? "RIGHT" : "LEFT";
    local ground=read(player,"ground")==true;
    local facing=num(player,"direction_h"), graze=num(player,"graze_time");
    local shion=read(player,"shion");
    local mode=num(shion,"mode"), charge=num(shion,"water_pre_charge");
    local max_charge=num(shion,"water_charge_max",1000);
    if(max_charge<=0)max_charge=1000;
    if(n%120==0)::print("AUTOPLAY_SHION "+n+" "+mode+" "+charge+" "+scalar(read(enemy,"char_name"))+" "+scalar(read(enemy,"motion"))+" "+num(player,"attack_cooltime")+"\n");

    scan_projectiles(n,player,enemy,x,y);
    local pressure=risk_components(n,x,y,[num(player,"vx")*0.4,num(player,"vy")*0.4],ex,ey);
    local space=variant==9 ? 84 : variant==10 ? 142 : variant==11 ? 108 : variant==12 ? 178 : variant==13 ? 58 : 114;
    local tolerance=variant%2==0 ? 1.3 : 3.1;
    local pulse=(n+variant*19)%46;
    local attacks=num(player,"attack_cooltime")<=0;
    local defense=mode>=3 && mode<100;
    local dodge_ready=graze>2 && (ground || num(player,"dash_limit")<1);
    local threat=pressure[0]+pressure[1]*0.45;
    local imminent=num(enemy,"attack_power")>0 && distance<90 && abs(dy)<78;
    if(dodge_ready && (threat>tolerance*(defense ? 1.8 : 1.0) || imminent&&variant!=13)) {
        local left=risk_components(n,x,y,[-3.8,ground ? -4.8 : 0],ex,ey);
        local right=risk_components(n,x,y,[3.8,ground ? -4.8 : 0],ex,ey);
        local move=(left[0]+left[1]*0.6 < right[0]+right[1]*0.6) ? "LEFT" : "RIGHT";
        move=native_world_side(x,native_world_current(),move);
        if(mode<3 && pulse>10)return [move,"UP","Z"];
        return [move,"Z"];
    }

    local keys=[];
    if(distance>space+26 || dx*facing<0)keys.append(toward);
    else if(distance<space-29 && variant!=13)keys.append(away);
    if(mode==0 && num(player,"water_reload")<=0 && pulse<18 &&
       (variant==9 || variant==12 || variant==14 || threat>1.0 || distance<190 || charge>=max_charge*0.70)) {
       if(distance>50 && keys.find(toward)==null && dx*facing<0)keys.append(toward);
       keys.append("C");
       if(variant==13 && attacks && distance<154 && abs(dy)<95 && pulse%6<2)keys.append("X");
       return keys;
    }
    if(dy< -34 && (ground || num(player,"vy")<1.5))keys.append("UP");
    if(attacks && distance<space+92 && abs(dy)<118 && pulse%6<2) {
        if(variant==11 && ground && dy> -36 && distance<115)keys.append("DOWN");
        if(variant==12 && defense && charge<max_charge*0.5 && threat>0.7)return keys;
        keys.append("X");
    } else if(variant==15 && dodge_ready && mode<3 && distance>164 && pulse>30) {
        keys.append("Z");
    }
    return keys;
}

local function terrain_safe_battle(n, player, enemy, variant) {
    local x=num(player,"x"), y=num(player,"y"), ex=num(enemy,"x"), ey=num(enemy,"y");
    local dx=ex-x, dy=ey-y, distance=abs(dx);
    local direction=dx>=0 ? "RIGHT" : "LEFT";
    local ground=read(player,"ground")==true;
    local motion=str(player,"motion");
    local speed=num(player,"vy");
    local rhythm=(n+variant*9)%52;
    local shion=read(player,"shion");
    local mode=num(shion,"mode");
    scan_projectiles(n,player,enemy,x,y);
    local threat=risk_components(n,x,y,[num(player,"vx")*0.3,speed*0.3],ex,ey);
    local gap=variant%4==0 ? 105 : variant%4==1 ? 62 : variant%4==2 ? 145 : 85;
    if(threat[0]>(variant%2==0 ? 2.2 : 4.1) && num(player,"graze_time")>2 && num(player,"dash_limit")<1) {
        local left=risk(n,x,y,[-4,ground ? -4 : 0],ex,ey);
        local right=risk(n,x,y,[4,ground ? -4 : 0],ex,ey);
        return [native_world_side(x,native_world_current(),left<right ? "LEFT" : "RIGHT"),"Z"];
    }
    if(mode==0 && rhythm<12 && num(player,"water_reload")<=0 &&
       (variant>=20 || threat[0]>1.4 || distance<140)) return [direction,"C"];
    local same_side=dx*num(player,"direction_h")>=0;
    local ready=motion=="stand" || motion=="walk" || (variant%2==1 && motion=="jump_fall");
    if(ready && same_side && distance<gap+45 && abs(dy)<(variant>=20 ? 102 : 64) &&
       num(player,"attack_cooltime")<=0 && rhythm%8==0) return ["X"];
    if(dy< -60 && ground && rhythm<15)return [direction,"UP","Z"];
    if(distance>gap+8 || !same_side)return [direction];
    if(distance<gap-35 && variant%2==0)return [dx>0 ? "LEFT" : "RIGHT"];
    return [];
}

local function yorigami_blood_battle(n, player, enemy, world, variant) {
    local x=num(player,"x"), y=num(player,"y"), ex=num(enemy,"x"), ey=num(enemy,"y");
    local dx=ex-x, dy=ey-y, distance=abs(dx);
    local toward=dx<0 ? "LEFT" : "RIGHT";
    local away=dx<0 ? "RIGHT" : "LEFT";
    local ground=read(player,"ground")==true;
    local vx=num(player,"vx"), vy=num(player,"vy");
    local facing=num(player,"direction_h");
    local mode=num(read(player,"shion"),"mode");
    local enemy_life=num(enemy,"life"), enemy_shield=num(enemy,"baria_life");
    local left_edge=num(world,"left",0)+32, right_edge=num(world,"right",1280)-32;
    local floor=num(world,"bottom",360)-16;
    local attack_ready=num(player,"attack_cooltime")<=0;
    local can_graze=(ground||num(player,"dash_limit")<1)&&num(player,"graze_time")>1;
    local pulse=(n+variant*7)%64;
    scan_projectiles(n,player,enemy,x,y);
    local expected_x=x+vx*7.0, expected_y=y+vy*7.0;
    local risk_now=risk_components(n,x,y,[vx*0.4,vy*0.4],ex,ey);
    local projectile_risk=risk_now[0]+risk_now[1]*0.55;
    local safety=(variant%2==0 ? 1.5 : 3.2);
    local range=variant%4==0 ? 74 : variant%4==1 ? 112 : variant%4==2 ? 142 : 91;
    if(enemy_life<=24 && enemy_shield<=2)range=72;
    local wall_risk=expected_x<left_edge||expected_x>right_edge;
    if(mode==0 && num(player,"water_reload")<=0 && pulse<11 &&
       !wall_risk && (variant>=28 || projectile_risk>0.9 || distance<150)) {
        return [toward,"C"];
    }
    if (can_graze && (wall_risk || projectile_risk>safety)) {
        local choices=[[-6.0,vy*0.1,["LEFT","Z"]],[6.0,vy*0.1,["RIGHT","Z"]],
                      [-3.0,-4.5,["LEFT","UP","Z"]],[3.0,-4.5,["RIGHT","UP","Z"]],
                      [0.0,-6.0,["UP","Z"]]];
        local best_move=null,best_score=100000.0;
        foreach(option in choices){
            local px=x+option[0]*12.0, py=y+option[1]*12.0;
            local pressure=risk_components(n,x,y,[option[0],option[1]],ex,ey);
            local edge=px<left_edge ? left_edge-px : px>right_edge ? px-right_edge : 0;
            local drop=py>floor ? py-floor : 0;
            local gap=abs(ex-px)+abs(ey-py)*0.5;
            local score=pressure[0]+pressure[1]*0.55+edge*0.12+drop*0.07+gap*0.013;
            if(score<best_score){best_score=score;best_move=option[2];}
        }
        return best_move;
    }
    local keys=[];
    if(wall_risk)keys.append(expected_x<left_edge?"RIGHT":"LEFT");
    else if(distance>range+21 || dx*facing<0)keys.append(toward);
    else if(distance<range-26 && enemy_shield>0 && variant%2==0)keys.append(away);
    if(dy< -43 && expected_y>86 && (ground || vy<1.0 || pulse<17))keys.append("UP");
    if(attack_ready && distance<range+97 && abs(dy)<124 && pulse%7<2){
        if(ground && dy> -35 && variant==30 && distance<95)keys.append("DOWN");
        keys.append("X");
    }
    return keys;
}

local function native_role_policy_frame(n){
    local variant=goal_variant;
    if(n>10600){
        foreach(segment in trained_yorigami_campaign_a){
            if(n<=segment[0]){variant=segment[1];break;}
        }
    }
    if(n>21400){
        foreach(segment in trained_yorigami_campaign_stage2){
            if(n<=segment[0]){variant=segment[1];break;}
        }
    }
    if(n>35920){
        foreach(segment in trained_yorigami_stage3_safe_combat){
            if(n<=segment[0]){variant=segment[1];break;}
        }
    }
    if(n>43120){
        foreach(segment in trained_yorigami_stage3_followup){
            if(n<=segment[0]){variant=segment[1];break;}
        }
    }
    if(n>53680){
        foreach(segment in trained_yorigami_stage4_followup){
            if(n<=segment[0]){variant=segment[1];break;}
        }
    }
    if(n>64240){
        foreach(segment in trained_yorigami_stage5_followup){
            if(n<=segment[0]){variant=segment[1];break;}
        }
    }
    if(n>77440){
        foreach(segment in trained_yorigami_stage7_gate){
            if(n<=segment[0]){variant=segment[1];break;}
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
            entered=true;
            ::print("AUTOPLAY_GOAL_BEGIN "+n+" "+actual+" "+diff+" "+stage+"\n");
        }
        if(n%12==0)::print("AUTOPLAY_METRIC "+n+" "+event+" "+stage+" "+phase+" "+clear+" "+enemyLife+" "+enemyMax+" "+playerLife+" "+num(enemy,"baria_life")+" "+continued+" "+num_kos+" "+num(player,"x")+" "+num(enemy,"com_val")+" "+num(player,"y")+
            " "+num(player,"water_pre_charge")+" "+num(player,"water_reload")+" "+num(player,"water_charge_max")+"\n");

        if(stage==7 && enemyMax<=1 && n>77440) {
            local talk=read(contents,"talk"), talk_state=num(talk,"state",-1);
            if(n%120==0) {
                local routine="-", program_state="-", program=read(talk,"plvm");
                try {routine=scalar(program.getroutinename());program_state=scalar(program.getstate());}catch(error){}
                ::print("AUTOPLAY_YORI_GATE "+n+" scene="+scene+
                    " enable="+scalar(read(player,"enable_input"))+" talk="+talk_state+
                    " talkframe="+scalar(read(talk,"frame"))+" skip="+scalar(read(talk,"enable_skip"))+
                    " fader="+scalar(read(read(contents,"fader"),"state"))+
                    " help="+scalar(read(read(contents,"help"),"state"))+
                    " plang="+routine+"/"+program_state+"\n");
            }
            if(variant>=24 && talk_state==2) {
                local key_tick=n%(variant%2==0 ? 107:83);
                if(key_tick<62)return ["C"];
                if(key_tick<68 && variant!=25)return ["X"];
                if(key_tick<76)return ["Z"];
                return null;
            }
            if(variant>=28 && scene!=1 && talk_state!=2) {
                if(n%100<48)return ["C"];
                if(n%23<3)return ["Z"];
                return null;
            }
        }
        if(stage>0 && enemyMax<=1 && read(read(contents,"talk"),"state")==2){
            if(n%95<61)return ["C"];
            return n%95<72 ? ["Z"] : null;
        }
        if(read(read(contents,"talk"),"state")==1 || scene!=1 || read(player,"enable_input")!=true)
            return n%21<2 ? ["Z"] : null;
        if(recovery_in_hitstun(player))return null;
        if(stage==0)return tutorial(n,player,enemy,variant);
        if(enemyMax<=0)return ["RIGHT"];

        if(stage==7 && variant>=24)return yorigami_blood_battle(n,player,enemy,read(root,"world"),variant);
        if(variant>=16)return terrain_safe_battle(n,player,enemy,variant);
        if(variant>=9)return shion_battle(n,player,enemy,variant);
        if(variant==4)return evade_and_press(n,contents,story,arena,player,enemy);
        if(variant>=5){
            local x=num(player,"x"),y=num(player,"y"),ex=num(enemy,"x"),ey=num(enemy,"y");
            local dx=ex-x,dy=ey-y, dist=abs(dx), face=num(player,"direction_h");
            local ground=read(player,"ground")==true;
            local toward=dx>=0 ? "RIGHT":"LEFT";
            local away=dx<0 ? "RIGHT":"LEFT";
            local span=variant==5 ? 90 : variant==6 ? 138 : 67;
            local beat=(n+variant*17)%131, meter=num(player,"water_pre_charge");
            local limit=num(player,"water_charge_max",1000), reload=num(player,"water_reload");
            scan_projectiles(n,player,enemy,x,y);
            local density=risk(n,x,y,[num(player,"vx")*0.25,num(player,"vy")*0.25],ex,ey);
            if(density>(variant==6 ? 1.35:2.45) && !field(player,"is_graze",false)){
                local left=risk(n,x,y,[-6.0,0],ex,ey), right=risk(n,x,y,[6.0,0],ex,ey);
                local up=risk(n,x,y,[dx>=0 ? 3.5 : -3.5,-5.8],ex,ey);
                if(up<left && up<right)return ["UP",toward,"Z"];
                return [left<right ? "LEFT":"RIGHT","Z"];
            }
            local k=[];
            if(dist>span+28 || (dx<0&&face>0)||(dx>=0&&face<0))k.append(toward);
            else if(dist<span-46 && num(enemy,"baria_life")>0)k.append(away);
            if(dy< -47 && (ground||beat<62))k.append("UP");
            if(choice=="flandre" && reload<=0 && dist<185 && abs(dy)<136 && beat<35){
                k.append("C");return k;
            }
            if(choice=="yorigami_js" && reload<=0 && dist<210 && abs(dy)<135 && beat>=64 && beat<90){
                local shion=read(player,"shion");
                if(num(shion,"mode",0)==0 || variant%2==0){k.append("C");return k;}
            }
            if(choice=="toutetu" && reload<=0){
                if(num(player,"power_charge")>0 && dist<216 && abs(dy)<125 && beat<41){
                    k.append("C");return k;
                }
                if(beat>=96 && (meter>=limit ||
                    (num(player,"power_charge")<=0 && density<1.1 && ::_liquid_hitcount(x-58,y-72,116,125)>4))){
                    k.append("C");return k;
                }
            }
            if(dist<230&&abs(dy)<153&&n%23<(variant%2==0?11:7)){
                if(variant==8 && dist<121 && ground&&dy> -53&&beat<75)k.append("DOWN");
                k.append("X");
            } else if(dist>185 && beat<31 && variant!=6)k.append("Z");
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


local role_practice_variants=[29, 28, 26, 25, 19, 0];

local role_practice_phase=0,role_practice_max=-1,role_practice_enemy=-1;
local role_practice_continue=-1,role_practice_entered=false,role_practice_stop=0,role_first_enemy_ready=false,role_first_battle_ready=false;
local function before_recovery_input(n){
    local root=::getroottable(),contents=read(read(root,"scene"),"contents");
    local story=read(contents,"story_event"),event=str(story,"event_id");
    local session=read(read(root,"lib"),"session_data"),stage=num(session,"stage_number",-1);
    local objects=read(read(contents,"battle_stage"),"obj"),player=read(objects,"player"),enemy=read(objects,"enemy");
    local current=num(session,"continue_count"),maximum=num(enemy,"life_max"),health=num(enemy,"life");
    if(stage==7 && str(story,"player_char")=="yorigami_js"){
        role_practice_entered=true;
        if(role_practice_continue!=current){role_practice_continue=current;role_practice_phase=0;role_practice_max=-1;}
        if(num(story,"scene_id")==1 && maximum>1 && num(player,"life")>0){
            if(role_practice_max>1 && (maximum!=role_practice_max || (role_practice_enemy<=0 && health>0)))++role_practice_phase;
            role_practice_max=maximum;role_practice_enemy=health;
        }
        local threat=0.0;
        if(num(story,"scene_id")==1 && maximum>1){
            scan_projectiles(n,player,enemy,num(player,"x"),num(player,"y"));
            threat=risk(n,num(player,"x"),num(player,"y"),[num(player,"vx")*0.3,num(player,"vy")*0.3],num(enemy,"x"),num(enemy,"y"));
        }
        this.native_practice_variant <- context_q_choose(n,player,enemy,story,role_practice_phase,
            role_practice_variants[role_practice_phase%role_practice_variants.len()],threat,0);
    }
    local keys=native_role_policy_frame(n);
    if(!role_first_enemy_ready && stage==7 && maximum>1 && health>0){
        role_first_enemy_ready=true;
        keys=keys==null?[]:clone keys;
        keys.append("@STAGE7 ROLE_ENEMY_READY "+"yorigami_js"+" "+n);
    }
    if(!role_first_battle_ready && stage==7 && maximum>1 && health>0 &&
       num(story,"scene_id")==1 && read(player,"enable_input")==true){
        role_first_battle_ready=true;
        keys=keys==null?[]:clone keys;
        keys.append("@STAGE7 ROLE_BATTLE_READY "+"yorigami_js"+" "+n);
    }
    local won=event=="yorigami_js_stage7_win";
    if("yorigami_js"=="toutetu" && role_practice_entered && stage>7)won=true;
    if(won && role_practice_stop==0)role_practice_stop=n+120;
    if(false && role_practice_stop>0 && n>=role_practice_stop)return ["@TH175REC_STOP"];
    if(n%12==0 && stage==7 && num(story,"scene_id")==1 && maximum>1){
        local out=keys==null?[]:clone keys;
        out.append("@STAGE7 ROLE "+"yorigami_js"+" "+stage+" "+role_practice_phase+" "+maximum+" "+health+
            " "+num(player,"life")+" "+num_kos+" "+num(player,"x")+" "+num(player,"y"));
        return out;
    }
    return keys;
}

local function options_base_frame(n){recovery_current_frame=n;return before_recovery_input(n);}

// Versioned, bounded option learning. Never reuse v1 Q keys with this schema.
local function make_native_q_v2(palette,seed_values,seed_visits,seed,epsilon,minimum_phase=0,remaining_defeats=1){
    local values=clone seed_values,visits=clone seed_visits,notes=[];
    local pending=false,last_state=0,last_action=0,since=0,reward=0.0;
    local old_hp=0.0,old_enemy=0.0,old_max=0.0,old_shield=0.0,old_phase=0,old_n=-1;
    local old_weak=false,old_hazard=0;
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
        return state;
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
        local weak=num(e,"weak_time")>0;
        local active=read(story,"scene_id")==1 && maximum>1 && hp>0 && enemy>0 && phase>=minimum_phase;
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
        else if(pending && active && (n-since>=30 || hit || opened || wave || phase>old_phase))
            update(state,false,max(1,n-since),prior,hit?2:opened?3:wave?4:phase>old_phase?5:0);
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
        old_weak=weak;old_hazard=hazard;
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

local context_q=make_native_q_v2([0, 29, 28, 26, 25, 19],{[1]=294.98771167769763,[73]=237.3880167432309,[79]=250.14563693027938,[109]=271.4313794493933,[289]=319.5147526690493,[325]=287.41861933655815,[361]=236.46153115437255,[362]=199.56335276792595,[365]=243.38894021030916,[397]=232.60320141967034,[400]=215.5399726413865,[401]=228.63611012032277,[505]=310.0800446402053,[511]=325.79204782082513,[541]=291.57264762519094,[544]=241.6648073444549,[616]=254.31812658065212,[648]=258.08103722259773,[649]=282.8528787712868,[650]=309.5065733405838,[652]=273.3404651491622,[653]=276.2706895261434,[654]=231.41494519475424,[684]=288.2795897630608,[685]=290.5914505599706,[686]=209.81070756477507,[687]=236.41609806259774,[689]=245.29783467344348,[690]=252.8562099181687,[691]=95.20272017138244,[792]=294.93628769499554,[793]=366.82916087882415,[796]=375.3567039469882,[797]=322.8589322188217,[829]=370.38190050538697,[830]=257.00301766925855,[831]=339.27671511355845,[832]=368.7578545119162,[868]=297.4403165762091,[901]=260.53971576953046,[903]=308.2172990401093,[904]=332.19315840547904,[936]=267.56344278645753,[937]=274.36131880023373,[938]=283.92518439231895,[939]=254.8125103960001,[940]=274.84539700356504,[941]=282.02928120357376,[943]=231.31154226135158,[945]=219.7897215302369,[972]=265.43565267979744,[973]=264.9058739615559,[974]=260.4340944194732,[975]=275.3195398257062,[976]=273.29160844807404,[977]=279.12915028504955,[979]=304.64901287363847,[982]=266.85148612931886,[1081]=286.18275901030603,[1082]=259.735532190137,[1084]=351.6456001625844,[1116]=340.155390295778,[1117]=347.45559559786943,[1119]=342.6500713700853,[1121]=305.0917024575148,[1123]=85.37820727105715,[1225]=232.88657649683134,[1233]=196.87728452205891,[1260]=261.67279778831073,[1261]=140.4182696900348,[1262]=276.4028618072985,[1263]=268.9901187100773,[1264]=254.03363588874197,[1265]=268.422759004661,[1266]=269.82540011368064,[1267]=213.23609121871687,[1270]=294.02625421142506,[1408]=287.33844061624757,[1411]=325.98427494113935,[1801]=220.9193448163518,[1803]=163.83588095716706,[1837]=270.9385356640281,[1838]=205.96012508232084,[1839]=186.00196902970035,[2053]=237.58503011194932,[2055]=216.43448300748966,[2089]=272.4443451713767,[2090]=198.63770514927924,[2092]=235.67613292664507,[2093]=251.09364004113453,[2125]=211.04273094339493,[2127]=146.78053855170583,[2128]=208.25341214515757,[2129]=286.2468492084655,[2269]=335.69636105404305,[2341]=262.8574046151405,[2377]=263.8182493015658,[2378]=287.4493491467761,[2379]=178.3872133927143,[2380]=310.6248988316836,[2383]=226.39139390047137,[2413]=272.6249191627766,[2415]=283.616877410686,[2416]=267.6880757873213,[2417]=304.1287227609025,[2419]=153.03088995595309,[2423]=258.23825178490574,[2521]=349.65943215092057,[2525]=311.6379852662028,[2557]=319.8123654686292,[2592]=285.25425652763465,[2593]=310.1496874428654,[2631]=300.789025107402,[2632]=258.54099051317576,[2633]=267.7569877619362,[2664]=244.93086758601473,[2665]=304.629107253476,[2666]=240.82124586867045,[2667]=252.31560795289528,[2668]=290.9194164279628,[2669]=188.42473525927107,[2671]=217.38268750780333,[2700]=267.31725861295246,[2701]=280.62985089781773,[2702]=293.3694501599369,[2703]=264.2998083189245,[2704]=298.27342304583925,[2705]=263.8396537363554,[2708]=280.7788351949959,[2808]=309.39865471349617,[2809]=370.34578386183193,[2810]=382.2734527359907,[2811]=335.2772630064724,[2812]=372.9165232496101,[2813]=302.341730008629,[2844]=324.32185291425395,[2845]=366.8305329721535,[2848]=274.2386405569525,[2849]=339.3118395951121,[2917]=266.3337290320592,[2952]=260.18724010326815,[2953]=277.4012594047537,[2954]=151.01207249031918,[2955]=244.83168057868437,[2956]=281.5646039848893,[2959]=164.84232807441234,[2988]=276.9199380308476,[2989]=268.94936852679723,[2991]=263.5037785278464,[2992]=250.9657828641576,[2993]=306.2044428285474,[2997]=293.58793639843225,[2999]=264.74113601705386,[3097]=323.8934518532092,[3100]=336.63797338762566,[3103]=328.7381368043978,[3104]=297.3786475052927,[3132]=353.9764173882494,[3133]=324.31251742159685,[3137]=255.37352330371905,[3143]=301.76795344694096,[3567]=245.54946525820063,[3853]=275.39718322825576,[4105]=239.10927310256088,[4111]=290.648092146534,[4140]=276.6270406944043,[4141]=277.697205409615,[4142]=286.8850896762144,[4143]=179.74003175684018,[4144]=270.6181417754116,[4147]=160.96478680642497,[4249]=328.29989686158996,[4392]=235.79210820902568,[4393]=246.83245674089386,[4394]=216.55661138082039,[4395]=248.5308094658077,[4396]=226.0097467117189,[4397]=227.9972521464049,[4399]=326.3267268906324,[4428]=200.95850918819735,[4429]=239.89747479755803,[4430]=238.68465950599108,[4431]=250.73217908868696,[4432]=216.72081597326928,[4433]=257.7052550492849,[4435]=218.6825114167312,[4537]=368.3517545474782,[4681]=256.26613098114,[4683]=257.4759749996578,[4718]=247.2628653473037,[5222]=291.1009733810102,[5224]=158.8266873844267,[5228]=153.06218294132003,[5230]=181.0159836115139,[5240]=243.31950217866273,[5257]=35.73583912339479,[5258]=68.4398069224144,[5259]=108.00955119325783,[5260]=41.84892618494348,[5264]=66.81689574902606,[5266]=83.52838361836564,[5267]=42.82636960727953,[5274]=37.398888694505615,[5276]=128.51668113206512,[5281]=-124.63829605790865,[5282]=60.94544037381535,[5292]=69.97426888419263,[5293]=84.12119623916315,[5294]=51.58768702240295,[5296]=56.69369395300475,[5297]=18.58748367975649,[5298]=16.841337178143938,[5299]=96.59770026847536,[5300]=53.134874913907666,[5302]=58.470703446744416,[5303]=72.7491916611898,[5311]=139.3967076541342,[5312]=49.08087534969453,[5313]=71.13113792252032,[5316]=138.34360504730338,[5317]=126.58588852798638,[5318]=105.0047672460954,[5319]=-107.66252372115025,[5321]=61.80117670779798,[5401]=129.64188433770286,[5402]=102.48356273242949,[5404]=193.8692603870265,[5406]=158.2877981793043,[5408]=156.50380449553606,[5411]=211.80875355897945,[5426]=215.74275011989727,[5439]=129.9669677594539,[5444]=141.34656291478498,[5462]=135.65267627605553,[5474]=276.9250112759933,[5508]=274.34531791317175,[5510]=269.8368524960252,[5513]=292.8279592636169,[5528]=239.41362565874533,[5544]=61.224118855898716,[5545]=45.88589165424071,[5546]=49.186543946443656,[5547]=83.0491281838627,[5549]=50.7880283749312,[5552]=86.06786407431187,[5553]=73.27323159738567,[5554]=112.95037042615891,[5555]=47.17274600678364,[5562]=179.64423878527285,[5564]=18.192847728351044,[5567]=28.234231373008697,[5570]=-80.30785882450498,[5580]=69.33124692167272,[5581]=52.337753097626646,[5582]=85.19322448191183,[5583]=42.51527096079707,[5584]=67.83459977593046,[5585]=71.30402248895753,[5587]=126.52758408540764,[5588]=68.81564612243002,[5589]=104.68094602129509,[5590]=74.78537453779128,[5599]=234.74804306790904,[5600]=181.42454281541097,[5601]=223.4504007778795,[5603]=0.35060661140344496,[5604]=153.33088161807603,[5606]=170.65028534895853,[5609]=148.18979532069244,[5688]=168.642232114854,[5689]=140.59866135843427,[5690]=76.77088230563886,[5693]=49.56365923848759,[5696]=122.88348563744792,[5708]=201.81399288767358,[5724]=199.44353746978672,[5726]=94.08874914343868,[5728]=63.68483087859901,[5729]=151.03295998177106,[5731]=25.51148574178352,[5732]=194.7966379818242,[5734]=45.38285509292403,[5762]=311.3796377995818,[5764]=228.21515421598627,[5797]=280.10910471556554,[5798]=290.46234779608056,[5800]=267.04406057877935,[5801]=148.69967754247597,[5820]=216.77526093038375,[5822]=235.9636065586324,[5832]=110.9458967225105,[5834]=88.34376543405764,[5835]=76.88472077131992,[5837]=88.10051373610602,[5838]=-1.3848830024644223,[5839]=11.68483270115175,[5840]=18.527792712055714,[5842]=69.00676650054456,[5843]=64.80835459597932,[5859]=113.93157847313145,[5868]=55.0303266281969,[5869]=94.85150665044948,[5870]=99.2737511759737,[5871]=120.42251178533272,[5872]=60.59921051109248,[5873]=54.45692998033631,[5874]=115.4558682046054,[5875]=13.41050665310534,[5876]=100.48200285624651,[5877]=31.56641696188355,[5878]=67.62314325343861,[5879]=42.055024245628864,[5886]=45.38544519319596,[5888]=98.32932043381717,[5892]=57.898900905805576,[5893]=123.16754178553026,[5894]=26.844266152231356,[5895]=109.52311341646597,[5896]=128.94312526060168,[5897]=49.6529874061625,[5977]=65.51421234677925,[5978]=129.05269600433087,[6015]=215.9228681889566,[6020]=160.1922840155523,[6034]=169.7203670463491,[6035]=172.22603058276977,[6038]=92.17917679839506,[6048]=151.12947158241718,[6050]=217.3598055318452,[6052]=180.6350211564497,[6070]=196.3011198273654,[6084]=275.20507227773373,[6085]=277.46634279341845,[6086]=304.2567043483009,[6087]=219.41888292188003,[6092]=238.7627912749086,[6095]=267.6781987234265,[6102]=149.40241075763478,[6104]=239.52738098410472,[6120]=94.08592992249869,[6121]=111.66229211207622,[6122]=138.8727052895991,[6123]=86.04360805960809,[6124]=128.99189403645752,[6127]=75.40510022877051,[6131]=92.26067195151757,[6140]=52.18190585267539,[6156]=90.39841197568666,[6157]=105.69069688562168,[6158]=102.24367560630132,[6159]=86.59669949603077,[6160]=92.4247740238672,[6161]=-15.33356917945967,[6162]=79.05239646944106,[6163]=111.33780672182682,[6164]=30.228783813526192,[6165]=86.21119856340748,[6167]=-7.068060007011756,[6174]=-131.2980332985615,[6176]=-58.87143712230215,[6182]=118.16030623070621,[6302]=223.83824770629747,[6308]=235.13338760148247,[6326]=103.33712386265624,[6374]=297.63988937618126,[6377]=327.1515161684793,[6410]=101.50377178246437,[6413]=80.13583952223625,[6446]=115.3784328373444,[6450]=81.19649612894248,[6452]=110.84769908818063,[6470]=220.07002649474046,[6589]=156.03255470536052,[6614]=-71.64526822058855,[6950]=241.53486492776443,[6952]=293.01876052334694,[6956]=258.5541372141951,[6984]=76.49851718759652,[6986]=105.24909039724618,[6988]=69.01378415946019,[6990]=120.20673296463087,[6991]=105.16486277772822,[6992]=73.32223418355254,[6993]=94.9638262561175,[7008]=127.1064796426368,[7020]=72.67148307212256,[7021]=84.94748694730715,[7022]=136.12751171186798,[7024]=110.05082732418828,[7025]=67.77378082986844,[7026]=116.62657093802105,[7027]=134.15336911321882,[7028]=97.22973077597813,[7030]=74.35585353455417,[7031]=-28.355802408508595,[7038]=24.65203944706603,[7039]=192.65498121100114,[7040]=30.404791151373885,[7046]=141.5837231028629,[7129]=74.98920483466894,[7138]=68.04514438497178,[7154]=-29.19001023198765,[7164]=222.5221694588218,[7165]=231.6956864729173,[7166]=181.22125345302263,[7167]=201.68220518453182,[7169]=218.94244918762087,[7172]=149.74175934771534,[7173]=204.66119718062563,[7174]=250.50393605459354,[7175]=176.4583094126158,[7184]=159.92384205372062,[7188]=196.25718530137263,[7190]=153.36377315197097,[7236]=265.79290205189153,[7237]=238.1112109708615,[7238]=259.0921857868314,[7239]=230.18677925725586,[7240]=248.8023890823551,[7241]=232.4287534509618,[7257]=105.04582492169395,[7272]=40.30124730482102,[7273]=71.85789049986157,[7274]=84.59265905304416,[7275]=16.31753449768204,[7276]=67.61036619255546,[7280]=56.324662033424886,[7281]=125.32386778225828,[7283]=68.39803209152925,[7290]=48.739959563101664,[7291]=53.153794260346025,[7292]=14.86778170157902,[7293]=58.96147149356227,[7298]=65.14426885069167,[7308]=111.69921086419043,[7309]=49.40392001091795,[7310]=52.52838241249572,[7311]=91.81970127616526,[7312]=34.78169801780919,[7313]=63.20380994147289,[7315]=83.13279688648242,[7316]=-17.643546042272078,[7318]=111.47036221650842,[7319]=78.3811895175938,[7326]=61.162673386859495,[7327]=143.12222027187877,[7328]=89.0970745731496,[7334]=177.88904412480704,[7335]=136.91573692475166,[7337]=121.21846495739655,[7418]=170.0195494977924,[7452]=117.32596401775885,[7454]=123.02691023685428,[7455]=159.92948340231717,[7460]=142.423042275642,[7478]=172.49475421566862,[7526]=287.95949213707934,[7530]=290.43524663363695,[7532]=259.0515527749998,[7547]=119.01004261200877,[7562]=99.93448379156378,[7563]=92.98332239617008,[7564]=131.84428206997654,[7565]=59.2588782537389,[7568]=105.4248282779635,[7569]=71.05991405886685,[7580]=73.58655480752562,[7585]=104.6091378828404,[7587]=204.2295896753923,[7596]=111.44750922238558,[7597]=151.83166054042195,[7598]=131.25205757665614,[7599]=119.4431477486898,[7600]=93.9391362030797,[7601]=129.93636568285126,[7602]=80.11904066151385,[7604]=42.23250681591286,[7605]=129.38046804902444,[7606]=151.29336835879786,[7607]=-14.566217815830983,[7616]=162.64220009571443,[7621]=130.19912368430045,[7622]=135.69929922019278,[7623]=75.34827414187713,[7706]=157.38028026539155,[7712]=74.17958390890462,[7724]=6.24293803513243,[7740]=86.08764067746955,[7742]=214.40165587023517,[7748]=205.58537666895694,[7750]=190.46455357417628,[7762]=221.26039234762263,[7768]=117.78601563122879,[7812]=302.0713170478425,[7814]=321.3979863214792,[7816]=256.31286805334463,[7820]=372.4846757629922,[7848]=56.68791050589053,[7849]=130.8011038896488,[7850]=137.50082423067357,[7851]=126.72393806002468,[7852]=125.28262430451488,[7853]=92.37668935690533,[7854]=-52.50132902534858,[7856]=49.98423345279407,[7868]=12.857436457943624,[7874]=-31.275487799987538,[7884]=113.04739311302633,[7885]=51.0077406214211,[7886]=128.40617746090018,[7887]=109.75767943646984,[7888]=146.7015204799943,[7889]=97.51841460548596,[7890]=200.63265904469233,[7891]=229.9703127700181,[7892]=148.56069478768427,[7893]=166.21212442790318,[7895]=132.6582615093692,[7906]=14.9175553425388,[8000]=144.59308285046154,[8028]=174.43074745246588,[8036]=252.9338846808558,[8048]=227.88023162846125,[8054]=274.41872134832107,[8100]=257.890336145889,[8101]=257.70356164322675,[8102]=291.4221374983339,[8108]=379.73817617868326,[8123]=141.25771383164698,[8136]=77.51520352377747,[8138]=103.8322488367093,[8172]=80.36417964138603,[8174]=168.90517613015848,[8175]=38.40360048927512,[8177]=177.19497238292342,[8180]=208.52535975875762,[8282]=132.36453904713937,[8288]=122.97918580379263,[8318]=169.30470538422213,[8322]=264.0299727392047,[8324]=97.19285844888205,[8342]=101.64371636051794,[8712]=49.32123656824285,[8749]=41.39217155989209,[8752]=228.21083992178367,[8756]=261.7515928034988,[8758]=17.440857582590283,[8966]=255.7365019720972,[9001]=63.13411665739297,[9002]=109.2362143873747,[9004]=68.39235153299003,[9011]=49.72072995731507,[9038]=79.22602695342665,[9039]=155.03146157269424,[9040]=97.6235026253385,[9041]=67.58337648276179,[9044]=256.243062126927,[9255]=292.38309756713835,[9289]=71.20847236798956,[9290]=121.62305799201961,[9307]=139.9755402052433,[9324]=37.64953955326086,[9325]=128.89637521770737,[9326]=125.88339643999512,[9328]=98.10801205415987,[9329]=30.63704849018236,[9330]=165.07435266288897,[9331]=86.69206047877927,[9332]=209.31237834540298,[9496]=246.66469925781192,[9540]=311.5554133513817,[9541]=302.03140147095905,[9542]=278.7041499635452,[9544]=276.60037963643435,[9576]=83.04801086512113,[9577]=63.7604567691944,[9578]=102.40226036649808,[9579]=125.01369627869492,[9581]=45.31749361372524,[9583]=56.17634054959292,[9584]=1.2485360019037384,[9612]=78.79100144035353,[9613]=150.22032155825818,[9614]=125.44310494867078,[9615]=69.89466724005852,[9616]=82.96954224568988,[9619]=219.88567654778043,[9620]=199.35576366215935,[9638]=120.27198004189557,[9830]=271.5326822265221,[9834]=286.81722737731485,[9835]=304.0691536823987,[9836]=257.1722787980133,[9866]=103.92638526993467,[9872]=90.78733900997217,[9875]=60.97849147833231,[9900]=197.30429076591392,[9902]=97.24386131237227,[9903]=166.4955579014417,[9905]=96.43353413516061,[9906]=140.9079362187074,[9907]=222.66079237082258,[9908]=185.41072996846674,[9920]=142.35555707983644,[11018]=241.10635129751566,[11019]=295.0300102376496,[11055]=267.8946191948267,[11073]=93.80018923308148,[11307]=259.18009067350215,[11309]=236.42121352503273,[11325]=77.10891572031287,[11361]=102.44011357699685,[11649]=101.6553344370364,[12747]=268.8272209083907,[12765]=107.87449414752258,[12783]=222.5454674216104,[12801]=95.13527785490899,[13035]=242.16528022790598,[13036]=243.3926806145259,[13037]=268.86480204643965,[13053]=86.05425737341416,[13068]=182.05958686807548,[13071]=288.6060979609023,[13086]=71.3988995093874,[13087]=115.08561131773658,[13089]=94.66004774615305,[13359]=325.1421881723434,[13377]=80.12137153545277,[14475]=253.29317572913732,[14476]=254.12986482123483,[14511]=256.32639963215775,[14529]=85.73277409159412,[14763]=258.9526502054647,[14781]=78.11442768638594,[14783]=79.23261157006321,[14796]=284.71564337774385,[14799]=249.59193088244766,[14817]=78.64767469045955,[15049]=272.0844658987485,[15087]=273.08988866278656,[15106]=92.31122605579364,[15652]=-240.5365920068067,[15664]=-176.024303233921,[15669]=-104.14217980642465,[15688]=-248.02264058435588,[15918]=-135.71229421173584,[15922]=-9.92826107787173,[15936]=-357.7663878212424,[15937]=-251.94768156052703,[15938]=-330.6632278487962,[15940]=-122.2720386504627,[15954]=-159.71091106515385,[15958]=-216.2475966265652,[15972]=-336.06903531784116,[15974]=-74.8557577937835,[15976]=-311.2110778491362,[16201]=22.90134605306233,[16202]=40.30533958792125,[16206]=82.9710079368923,[16210]=-12.555825735159024,[16218]=-88.61674408526694,[16219]=-67.53077100220683,[16220]=-130.13083261617516,[16221]=-126.63395202424243,[16222]=-156.48487999673034,[16223]=-516.4910569422184,[16224]=-221.31853009860032,[16225]=-1066.235940716139,[16226]=-579.0648490180903,[16227]=-164.03174589692333,[16228]=-235.39339992218729,[16229]=-183.09171600223144,[16236]=40.707748024925635,[16238]=39.48231541391793,[16240]=43.57885312753074,[16246]=-111.99557645835577,[16254]=-111.26200345678417,[16255]=-153.83110611198546,[16256]=-110.33269874904775,[16258]=-296.6802777316502,[16259]=-242.39312870396284,[16260]=-74.9612714486147,[16261]=-150.99148690089467,[16262]=-176.96665123091614,[16263]=-1055.7780882366524,[16264]=-384.51646130397927,[16365]=27.226033363795807,[16370]=-37.60695788231987,[16489]=0.7994211384278549,[16492]=65.81320920159047,[16493]=27.645157569114676,[16496]=10.296963193211958,[16498]=52.21265732362793,[16499]=-170.6834558426964,[16506]=-109.57082812966404,[16507]=-106.01892692229754,[16508]=-154.66818714539522,[16509]=-121.69111592386655,[16510]=-93.66708295544402,[16511]=-141.9228694892604,[16512]=-275.9996505754298,[16513]=-362.390951755896,[16514]=-257.6870852244216,[16515]=-147.9746799620968,[16516]=-202.20443429684738,[16517]=-340.48544219834423,[16525]=49.71828808563577,[16526]=64.77186878584536,[16528]=44.73269150212122,[16530]=-33.6557420895382,[16534]=-53.51546667129857,[16542]=-100.58623703040743,[16543]=-72.40874615596688,[16544]=-51.39429917932844,[16545]=-152.40239328086153,[16546]=-110.85005925104151,[16547]=-187.55352395082076,[16548]=-98.92898421201582,[16549]=-1429.0216298759071,[16550]=-223.54495539420742,[16551]=-270.1762700030058,[16552]=-118.22431726097363,[16553]=-548.6120057339793,[16780]=12.865714500204824,[16794]=-564.1773106098551,[16798]=-51.28895256215399,[16799]=-119.98731982796879,[16803]=-140.58523945740558,[16804]=-261.8666833026375,[16816]=47.25669229101346,[16822]=-98.6844367464098,[16830]=-111.41827884809615,[16831]=-88.21856719064,[16832]=-184.78891186286353,[16833]=28.560760608304953,[16834]=-246.12652418809822,[16836]=-218.5073424482974,[16840]=-61.319736055738794,[16942]=75.40875839028496,[16978]=33.632418045401174,[17358]=-56.29694516841142,[17362]=-12.689940790543941,[17374]=-242.08311480628853,[17376]=-123.53930691753413,[17377]=-565.1710415061705,[17378]=-180.81720676761225,[17379]=-41.95997098741719,[17380]=-311.039476278951,[17381]=-896.9296115193748,[17394]=-18.887377467764825,[17410]=-331.46089344934563,[17412]=-141.11849625833713,[17413]=-215.97245215616135,[17414]=-135.91022687685012,[17415]=-12.763813976069935,[17416]=-125.65285583281177,[17417]=-156.34631933408596,[17648]=-43.04300580085182,[17664]=-218.77372765729675,[17665]=-167.7509398008831,[17666]=-200.88691053781292,[17668]=-830.3240893997397,[17700]=-83.61652286943318,[17701]=-806.9159897589309,[17702]=-84.77895716344172,[17704]=-100.02360747180836,[17931]=-51.882099901851674,[17932]=5.970103751492561,[17934]=-16.134073092632864,[17935]=-3.6571603527269367,[17936]=-78.26324466244222,[17938]=-49.78627652279069,[17946]=-166.37448355548898,[17947]=-271.82099017927015,[17948]=-115.0473908393889,[17949]=-158.4522945094271,[17950]=-169.7682662301707,[17951]=-72.90854624323075,[17952]=-120.81638121369811,[17953]=-184.52271723617957,[17954]=-254.14994645047898,[17955]=-332.5223766628893,[17956]=-148.49863758516807,[17957]=-527.6382251754554,[17966]=47.64188198819479,[17967]=100.3345676552165,[17968]=-54.81074374689505,[17973]=-44.16814229616655,[17974]=-35.941137955787816,[17982]=-1385.5379025852944,[17983]=-187.88869739165918,[17984]=-176.99771351293944,[17985]=-718.3128409816031,[17986]=-231.40388320329998,[17987]=-216.61599875455414,[17988]=-120.37348003621554,[17989]=-86.27585593141337,[17990]=-207.27798070948194,[17992]=-156.87874877225457,[17993]=-123.2984350380025,[18099]=18.092501095131514,[18130]=45.7651132937168,[18133]=-19.942754284303888,[18216]=17.850213665194115,[18217]=38.34886638105303,[18218]=54.74547828584413,[18220]=24.028300227020637,[18221]=10.537092402770046,[18222]=-98.70584143309206,[18223]=-47.23370003763197,[18224]=-32.966838892064544,[18226]=-3.073372052830516,[18234]=-151.8964515094211,[18235]=-128.1245341935179,[18236]=-103.86606538512007,[18237]=-233.1339442568983,[18238]=-236.68393215676076,[18239]=-265.39563372180163,[18240]=-122.03245580440607,[18241]=-553.2888820369466,[18242]=-170.68267577613628,[18243]=-177.85440591158041,[18244]=-150.76315889704787,[18245]=-335.64640140156786,[18252]=38.341959900184726,[18253]=47.64834402226269,[18255]=9.713841550060401,[18256]=55.223898148009326,[18258]=-7.161148528544786,[18259]=-43.711122995563144,[18260]=-38.95793570540106,[18261]=-34.488797408684555,[18262]=-54.24201712029563,[18263]=83.8127612269923,[18270]=-125.52423516257267,[18271]=-146.69333819856396,[18272]=-168.38031961827065,[18273]=-112.93692194818234,[18274]=-140.41719941785075,[18275]=-186.63154681524213,[18276]=-194.54042227465828,[18277]=-254.36196519598334,[18278]=-400.307534615882,[18279]=-135.96575606179903,[18280]=-264.5954232943668,[18281]=-245.28841486648008,[18367]=117.04398952399207,[18369]=138.3060255728008,[18382]=37.90637425492456,[18388]=19.706391265157503,[18418]=17.965997725933217,[18420]=43.619761977405894,[18421]=55.05139629606698,[18422]=30.35422276068091,[18424]=40.374530793147976,[18425]=51.93670031033791,[18504]=0.8428880587060247,[18505]=-11.457559733015565,[18507]=-30.77394083077536,[18508]=33.69329920672506,[18522]=-171.42508351799495,[18523]=-116.90191442132253,[18524]=-222.53375018225535,[18525]=-117.53062447238494,[18526]=-148.52610955646674,[18527]=-260.2491904563559,[18528]=-362.769478262191,[18529]=-92.75103159350392,[18530]=-94.90708132467563,[18531]=-87.76234112782859,[18532]=-379.7005682410634,[18533]=-1326.977004170649,[18540]=-121.00002263558017,[18541]=-75.33621545612542,[18542]=19.514426560189182,[18543]=-51.69598777910575,[18544]=-22.605267828208532,[18545]=26.87462973477417,[18546]=-53.266803842182895,[18547]=-47.46376366769306,[18548]=114.71372856709206,[18550]=-33.756500718963984,[18558]=-179.38318488080623,[18559]=-418.5412404351648,[18560]=-183.03451089266994,[18561]=-207.48297498370846,[18562]=-197.53973395829343,[18563]=-247.57216422534245,[18564]=-190.80419201396728,[18565]=-255.3194088419431,[18566]=-303.5214798164272,[18567]=-234.63089350013863,[18568]=-476.9784241930399,[18569]=-207.45443337592098,[18652]=134.84794699691287,[18658]=125.82690963659493,[18670]=28.18429913080969,[18676]=69.42304901716989,[18688]=79.29277779071471,[18694]=145.0961909775678,[18705]=36.27194642053471,[18706]=-245.69731189612912,[18708]=2.9780694150098572,[18710]=38.40815864145,[18712]=-84.8532007159352,[18713]=58.3802275940871,[19084]=-52.43466344296189,[19090]=60.92252718056674,[19098]=-263.68078284819074,[19102]=-648.8659345617928,[19104]=-324.75666205111014,[19105]=-86.90670664120135,[19107]=-264.5209740171161,[19108]=-93.89322784103905,[19116]=-15.59457072910296,[19120]=-14.638312952559604,[19122]=1.1014986378299898,[19123]=24.569671092788177,[19126]=-242.95386780315621,[19134]=-853.384216285572,[19135]=-95.45331855853081,[19136]=-183.89671623418636,[19138]=-260.44497999536924,[19139]=-175.6161109244469,[19140]=-318.696851346464,[19141]=-233.50058292976811,[19142]=-308.1481767210136,[19143]=-258.49328948465717,[19144]=-244.63711933530863,[19145]=-94.13052553512202,[19368]=-79.7484199009969,[19369]=-34.67003077783026,[19372]=-104.15793398151148,[19378]=-13.536061794444976,[19386]=-228.6885822485802,[19388]=-320.51390805154057,[19389]=-147.29224782500782,[19390]=-238.33128887378467,[19391]=-361.65786301971457,[19392]=-346.86133138845156,[19393]=-182.72573521606583,[19394]=-245.53833968935143,[19396]=-192.56044042024106,[19404]=-16.94179152989097,[19405]=-54.5976106791597,[19406]=-93.94953953684657,[19407]=-59.737393416315236,[19408]=-11.394164192610814,[19409]=-40.03719936196354,[19410]=-75.08194974475548,[19411]=-110.04747193401646,[19412]=-117.11183132474984,[19413]=-116.33894705463368,[19414]=-90.52717743979593,[19415]=-145.6073869740134,[19422]=-378.6732253182616,[19423]=-440.1200953460674,[19424]=-314.25533700767033,[19425]=-325.5122991996708,[19426]=-317.2653798950216,[19427]=-517.6813032448039,[19428]=-279.4196730016156,[19429]=-301.7560323304588,[19430]=-216.06709421847648,[19431]=-518.4676631442684,[19432]=-642.7301533473352,[19433]=-346.8449041810328,[19656]=-38.3647492925696,[19657]=-105.5417915633447,[19659]=-4.29974774496827,[19660]=-20.56254993514308,[19661]=-21.166712897961087,[19662]=23.265464074122246,[19665]=-84.18654258306636,[19666]=-14.664235866918965,[19674]=-428.3125293789255,[19675]=-285.6090390651808,[19676]=-565.9255225617068,[19677]=-223.79041611805673,[19678]=-263.713378008094,[19679]=-268.9997405993216,[19680]=-83.86150806892667,[19681]=-143.398016652101,[19682]=-232.06931557326658,[19683]=-173.21054550980537,[19684]=-143.40995400342894,[19685]=-168.75605856983523,[19694]=-32.401528087091506,[19695]=6.5901552843607885,[19696]=-37.12549300912109,[19697]=-136.64718939616142,[19698]=-105.62152862110499,[19699]=-59.72516336679607,[19700]=-20.818101330850173,[19701]=-109.99485774949083,[19702]=3.6647126471224727,[19710]=-429.47664620956004,[19711]=-319.9050379409596,[19712]=-262.5245382452056,[19713]=-259.44019819078386,[19714]=-341.38359880654656,[19715]=-191.6420158355432,[19716]=-344.0336280398727,[19717]=-202.53060106599082,[19718]=-270.140955854703,[19719]=-445.8851192009606,[19720]=-217.02514774701734,[19721]=-253.33291774231,[19858]=29.38495691521922,[19859]=-147.55315118062097,[19860]=-155.4740218790547,[19862]=24.947651501073338,[19864]=-19.18638003681249,[19865]=-207.26925376260044,[19944]=14.64923739984361,[19945]=11.504465810831888,[19946]=17.768763651983072,[19947]=-0.9190852036388479,[19948]=4.087515807373292,[19949]=9.690518087784156,[19950]=-59.2151929115053,[19951]=-94.299948630073,[19952]=-112.50367725387297,[19953]=80.57327054453526,[19954]=-2.7503110808312865,[19955]=-58.113929287770624,[19962]=-157.00330273959636,[19963]=-245.1488986379334,[19964]=-251.90339085764043,[19965]=-173.45308017361458,[19966]=-240.9182744725123,[19967]=-201.02476146966424,[19968]=-1429.0613246455232,[19969]=-444.8564430505545,[19970]=-283.18501952862,[19971]=-224.66422862549587,[19972]=-309.36428509747174,[19973]=-463.69357789703,[19980]=-15.126197133035811,[19981]=-58.254776101015786,[19982]=4.435332285233979,[19983]=13.905955522638616,[19984]=-36.266968750797936,[19985]=27.173568311374886,[19986]=-67.32846140506308,[19987]=-96.8205887996965,[19988]=-135.77017958977692,[19989]=-126.1463917764917,[19990]=-121.53474790077627,[19991]=-153.27312338083397,[19998]=-193.90154950875115,[19999]=-201.75479604745803,[20000]=-190.07816333783666,[20001]=-246.374873785013,[20002]=-377.2994906143237,[20003]=-321.6107442765817,[20004]=-343.53087227030045,[20005]=-473.9628822414348,[20006]=-299.59501688781535,[20007]=-318.4325840427527,[20008]=-381.74252667566225,[20009]=-398.3269293626439,[20107]=-5.422985969699321,[20116]=61.100974098804315,[20146]=-193.76213288929327,[20148]=-1411.0314472766422,[20149]=-210.18552992572126,[20150]=-599.4934542869122,[20151]=44.701416846067175,[20152]=-807.5662983984221,[20153]=-1268.1512403821685,[20232]=7.513847970286426,[20233]=20.61393233778831,[20234]=2.064163461096081,[20235]=-4.100978216799668,[20236]=11.612460654813455,[20237]=-1.2883826093050372,[20242]=21.32677924287092,[20250]=-262.35188920611944,[20251]=-120.27735667874991,[20252]=-122.7833049440203,[20253]=-257.9477123093629,[20254]=-446.76299840361605,[20255]=-230.11709380505374,[20256]=-129.6847438262067,[20260]=-307.81201712066496,[20261]=-253.74461692046322,[20268]=-79.4457674250043,[20269]=14.247260352165018,[20271]=66.44291410021066,[20272]=34.570776246534344,[20274]=-56.0808417947071,[20275]=48.19825487231641,[20276]=-62.32184598215759,[20278]=-182.97645699411981,[20286]=-387.7632305189615,[20287]=-256.19184040485055,[20288]=-213.8852690510305,[20289]=-148.99006441888363,[20290]=-184.9136507502875,[20291]=-338.74922481255896,[20292]=-171.87368167443793,[20293]=-138.8879292030631,[20294]=-137.94161111947238,[20295]=-175.02619261536555,[20296]=-143.15313157838688,[20297]=-157.5805271966704,[20405]=19.98436615039588,[20412]=66.85556502741738,[20417]=133.06102121577868,[20422]=129.80005347253686,[20430]=-53.068307966645975,[20431]=0.9477369995792273,[20432]=-90.19386393618022,[20434]=9.421695129256975,[20440]=24.426397934884942,[20441]=-250.69095029354517},{[1]=30,[73]=36,[79]=24,[109]=24,[289]=108,[325]=42,[361]=150,[362]=12,[365]=30,[397]=168,[400]=18,[401]=30,[505]=60,[511]=18,[541]=24,[544]=12,[616]=24,[648]=312,[649]=474,[650]=288,[652]=12,[653]=78,[654]=24,[684]=150,[685]=642,[686]=36,[687]=138,[689]=36,[690]=120,[691]=30,[792]=24,[793]=42,[796]=36,[797]=30,[829]=30,[830]=12,[831]=42,[832]=30,[868]=72,[901]=24,[903]=18,[904]=42,[936]=492,[937]=534,[938]=642,[939]=282,[940]=114,[941]=1002,[943]=60,[945]=24,[972]=1428,[973]=1536,[974]=90,[975]=114,[976]=210,[977]=750,[979]=66,[982]=18,[1081]=18,[1082]=18,[1084]=174,[1116]=54,[1117]=354,[1119]=36,[1121]=78,[1123]=6,[1225]=90,[1233]=12,[1260]=48,[1261]=24,[1262]=12,[1263]=162,[1264]=30,[1265]=12,[1266]=96,[1267]=84,[1270]=18,[1408]=30,[1411]=30,[1801]=54,[1803]=6,[1837]=96,[1838]=12,[1839]=24,[2053]=18,[2055]=18,[2089]=132,[2090]=60,[2092]=18,[2093]=18,[2125]=108,[2127]=12,[2128]=12,[2129]=180,[2269]=30,[2341]=42,[2377]=24,[2378]=198,[2379]=12,[2380]=18,[2383]=84,[2413]=438,[2415]=30,[2416]=54,[2417]=36,[2419]=24,[2423]=24,[2521]=84,[2525]=18,[2557]=60,[2592]=18,[2593]=18,[2631]=18,[2632]=24,[2633]=48,[2664]=264,[2665]=600,[2666]=132,[2667]=30,[2668]=84,[2669]=66,[2671]=24,[2700]=198,[2701]=246,[2702]=888,[2703]=180,[2704]=216,[2705]=342,[2708]=18,[2808]=30,[2809]=96,[2810]=30,[2811]=24,[2812]=60,[2813]=12,[2844]=24,[2845]=258,[2848]=12,[2849]=18,[2917]=18,[2952]=30,[2953]=138,[2954]=12,[2955]=18,[2956]=78,[2959]=12,[2988]=378,[2989]=84,[2991]=48,[2992]=24,[2993]=30,[2997]=78,[2999]=18,[3097]=24,[3100]=24,[3103]=24,[3104]=18,[3132]=18,[3133]=18,[3137]=18,[3143]=18,[3567]=12,[3853]=12,[4105]=60,[4111]=24,[4140]=78,[4141]=54,[4142]=24,[4143]=30,[4144]=30,[4147]=12,[4249]=24,[4392]=486,[4393]=186,[4394]=42,[4395]=90,[4396]=30,[4397]=90,[4399]=48,[4428]=84,[4429]=264,[4430]=30,[4431]=30,[4432]=30,[4433]=42,[4435]=78,[4537]=30,[4681]=138,[4683]=24,[4718]=12,[5222]=60,[5224]=12,[5228]=6,[5230]=6,[5240]=24,[5257]=24,[5258]=198,[5259]=96,[5260]=6,[5264]=228,[5266]=42,[5267]=18,[5274]=42,[5276]=66,[5281]=30,[5282]=42,[5292]=48,[5293]=516,[5294]=192,[5296]=78,[5297]=12,[5298]=54,[5299]=246,[5300]=204,[5302]=60,[5303]=348,[5311]=42,[5312]=66,[5313]=42,[5316]=30,[5317]=72,[5318]=90,[5319]=30,[5321]=42,[5401]=24,[5402]=24,[5404]=18,[5406]=30,[5408]=30,[5411]=30,[5426]=84,[5439]=120,[5444]=216,[5462]=54,[5474]=30,[5508]=162,[5510]=12,[5513]=30,[5528]=42,[5544]=96,[5545]=6,[5546]=204,[5547]=72,[5549]=156,[5552]=30,[5553]=126,[5554]=18,[5555]=24,[5562]=30,[5564]=30,[5567]=12,[5570]=30,[5580]=366,[5581]=60,[5582]=216,[5583]=30,[5584]=48,[5585]=438,[5587]=96,[5588]=96,[5589]=114,[5590]=30,[5599]=24,[5600]=126,[5601]=18,[5603]=18,[5604]=54,[5606]=48,[5609]=30,[5688]=42,[5689]=24,[5690]=30,[5693]=18,[5696]=18,[5708]=36,[5724]=90,[5726]=60,[5728]=24,[5729]=12,[5731]=48,[5732]=78,[5734]=6,[5762]=30,[5764]=30,[5797]=12,[5798]=186,[5800]=24,[5801]=6,[5820]=30,[5822]=24,[5832]=270,[5834]=84,[5835]=36,[5837]=72,[5838]=72,[5839]=18,[5840]=60,[5842]=66,[5843]=24,[5859]=18,[5868]=96,[5869]=24,[5870]=798,[5871]=18,[5872]=24,[5873]=108,[5874]=402,[5875]=102,[5876]=234,[5877]=54,[5878]=162,[5879]=42,[5886]=24,[5888]=60,[5892]=36,[5893]=18,[5894]=60,[5895]=18,[5896]=18,[5897]=24,[5977]=18,[5978]=24,[6015]=114,[6020]=90,[6034]=18,[6035]=24,[6038]=6,[6048]=12,[6050]=12,[6052]=48,[6070]=12,[6084]=30,[6085]=24,[6086]=306,[6087]=24,[6092]=12,[6095]=12,[6102]=6,[6104]=30,[6120]=42,[6121]=78,[6122]=642,[6123]=66,[6124]=168,[6127]=108,[6131]=48,[6140]=12,[6156]=402,[6157]=96,[6158]=540,[6159]=156,[6160]=222,[6161]=24,[6162]=90,[6163]=372,[6164]=174,[6165]=54,[6167]=24,[6174]=12,[6176]=12,[6182]=18,[6302]=36,[6308]=12,[6326]=6,[6374]=78,[6377]=24,[6410]=120,[6413]=30,[6446]=120,[6450]=36,[6452]=36,[6470]=36,[6589]=24,[6614]=6,[6950]=30,[6952]=78,[6956]=30,[6984]=84,[6986]=96,[6988]=18,[6990]=84,[6991]=150,[6992]=60,[6993]=90,[7008]=18,[7020]=42,[7021]=60,[7022]=444,[7024]=30,[7025]=6,[7026]=168,[7027]=144,[7028]=144,[7030]=42,[7031]=30,[7038]=54,[7039]=60,[7040]=24,[7046]=144,[7129]=18,[7138]=18,[7154]=6,[7164]=12,[7165]=24,[7166]=30,[7167]=24,[7169]=60,[7172]=132,[7173]=54,[7174]=12,[7175]=24,[7184]=12,[7188]=24,[7190]=60,[7236]=24,[7237]=24,[7238]=198,[7239]=48,[7240]=18,[7241]=18,[7257]=6,[7272]=60,[7273]=66,[7274]=534,[7275]=54,[7276]=48,[7280]=30,[7281]=30,[7283]=126,[7290]=24,[7291]=24,[7292]=42,[7293]=24,[7298]=12,[7308]=606,[7309]=162,[7310]=156,[7311]=150,[7312]=84,[7313]=18,[7315]=258,[7316]=84,[7318]=90,[7319]=36,[7326]=42,[7327]=18,[7328]=60,[7334]=42,[7335]=12,[7337]=18,[7418]=30,[7452]=66,[7454]=48,[7455]=24,[7460]=24,[7478]=42,[7526]=144,[7530]=12,[7532]=12,[7547]=6,[7562]=258,[7563]=72,[7564]=36,[7565]=6,[7568]=84,[7569]=54,[7580]=12,[7585]=18,[7587]=30,[7596]=126,[7597]=36,[7598]=300,[7599]=120,[7600]=24,[7601]=48,[7602]=276,[7604]=84,[7605]=78,[7606]=72,[7607]=30,[7616]=36,[7621]=12,[7622]=42,[7623]=12,[7706]=54,[7712]=6,[7724]=6,[7740]=30,[7742]=132,[7748]=78,[7750]=30,[7762]=54,[7768]=6,[7812]=54,[7814]=30,[7816]=132,[7820]=24,[7848]=72,[7849]=30,[7850]=624,[7851]=84,[7852]=60,[7853]=54,[7854]=24,[7856]=54,[7868]=12,[7874]=12,[7884]=84,[7885]=24,[7886]=624,[7887]=216,[7888]=42,[7889]=36,[7890]=18,[7891]=12,[7892]=78,[7893]=24,[7895]=24,[7906]=12,[8000]=30,[8028]=6,[8036]=12,[8048]=24,[8054]=48,[8100]=12,[8101]=24,[8102]=30,[8108]=24,[8123]=6,[8136]=6,[8138]=138,[8172]=12,[8174]=192,[8175]=30,[8177]=24,[8180]=102,[8282]=30,[8288]=30,[8318]=60,[8322]=90,[8324]=24,[8342]=30,[8712]=12,[8749]=6,[8752]=60,[8756]=48,[8758]=6,[8966]=30,[9001]=18,[9002]=72,[9004]=24,[9011]=6,[9038]=6,[9039]=90,[9040]=18,[9041]=30,[9044]=30,[9255]=42,[9289]=24,[9290]=78,[9307]=18,[9324]=30,[9325]=42,[9326]=132,[9328]=18,[9329]=6,[9330]=60,[9331]=24,[9332]=246,[9496]=24,[9540]=132,[9541]=36,[9542]=60,[9544]=12,[9576]=48,[9577]=42,[9578]=84,[9579]=144,[9581]=24,[9583]=12,[9584]=12,[9612]=30,[9613]=30,[9614]=372,[9615]=6,[9616]=36,[9619]=18,[9620]=60,[9638]=6,[9830]=30,[9834]=42,[9835]=42,[9836]=30,[9866]=6,[9872]=12,[9875]=12,[9900]=42,[9902]=102,[9903]=30,[9905]=60,[9906]=24,[9907]=108,[9908]=30,[9920]=6,[11018]=12,[11019]=72,[11055]=24,[11073]=24,[11307]=66,[11309]=30,[11325]=30,[11361]=60,[11649]=6,[12747]=42,[12765]=18,[12783]=12,[12801]=54,[13035]=96,[13036]=24,[13037]=108,[13053]=72,[13068]=6,[13071]=102,[13086]=18,[13087]=54,[13089]=24,[13359]=36,[13377]=30,[14475]=72,[14476]=42,[14511]=24,[14529]=36,[14763]=24,[14781]=30,[14783]=30,[14796]=30,[14799]=24,[14817]=78,[15049]=48,[15087]=60,[15106]=30,[15652]=18,[15664]=30,[15669]=30,[15688]=30,[15918]=12,[15922]=18,[15936]=12,[15937]=6,[15938]=6,[15940]=18,[15954]=6,[15958]=30,[15972]=24,[15974]=30,[15976]=24,[16201]=24,[16202]=132,[16206]=18,[16210]=24,[16218]=72,[16219]=42,[16220]=42,[16221]=12,[16222]=60,[16223]=54,[16224]=126,[16225]=30,[16226]=54,[16227]=72,[16228]=42,[16229]=18,[16236]=24,[16238]=42,[16240]=54,[16246]=78,[16254]=30,[16255]=18,[16256]=18,[16258]=78,[16259]=24,[16260]=18,[16261]=24,[16262]=24,[16263]=24,[16264]=30,[16365]=24,[16370]=12,[16489]=30,[16492]=552,[16493]=42,[16496]=30,[16498]=24,[16499]=12,[16506]=576,[16507]=66,[16508]=114,[16509]=66,[16510]=240,[16511]=78,[16512]=102,[16513]=78,[16514]=30,[16515]=84,[16516]=60,[16517]=198,[16525]=54,[16526]=60,[16528]=300,[16530]=24,[16534]=48,[16542]=120,[16543]=30,[16544]=276,[16545]=48,[16546]=246,[16547]=18,[16548]=132,[16549]=30,[16550]=36,[16551]=48,[16552]=84,[16553]=24,[16780]=24,[16794]=12,[16798]=42,[16799]=30,[16803]=18,[16804]=12,[16816]=72,[16822]=24,[16830]=24,[16831]=6,[16832]=30,[16833]=6,[16834]=30,[16836]=12,[16840]=12,[16942]=30,[16978]=6,[17358]=12,[17362]=18,[17374]=24,[17376]=24,[17377]=54,[17378]=12,[17379]=6,[17380]=24,[17381]=6,[17394]=18,[17410]=18,[17412]=48,[17413]=24,[17414]=18,[17415]=6,[17416]=60,[17417]=30,[17648]=12,[17664]=48,[17665]=36,[17666]=12,[17668]=24,[17700]=36,[17701]=24,[17702]=24,[17704]=24,[17931]=24,[17932]=138,[17934]=24,[17935]=24,[17936]=12,[17938]=48,[17946]=54,[17947]=174,[17948]=24,[17949]=54,[17950]=72,[17951]=60,[17952]=30,[17953]=18,[17954]=18,[17955]=12,[17956]=54,[17957]=30,[17966]=6,[17967]=12,[17968]=168,[17973]=24,[17974]=42,[17982]=24,[17983]=48,[17984]=78,[17985]=30,[17986]=84,[17987]=42,[17988]=36,[17989]=12,[17990]=60,[17992]=138,[17993]=18,[18099]=18,[18130]=24,[18133]=30,[18216]=6,[18217]=126,[18218]=12,[18220]=240,[18221]=6,[18222]=78,[18223]=12,[18224]=18,[18226]=24,[18234]=72,[18235]=36,[18236]=84,[18237]=384,[18238]=24,[18239]=54,[18240]=168,[18241]=114,[18242]=78,[18243]=66,[18244]=192,[18245]=126,[18252]=66,[18253]=24,[18255]=84,[18256]=312,[18258]=48,[18259]=24,[18260]=18,[18261]=30,[18262]=60,[18263]=24,[18270]=354,[18271]=66,[18272]=54,[18273]=90,[18274]=180,[18275]=126,[18276]=312,[18277]=54,[18278]=36,[18279]=66,[18280]=204,[18281]=48,[18367]=24,[18369]=30,[18382]=84,[18388]=204,[18418]=60,[18420]=36,[18421]=12,[18422]=24,[18424]=30,[18425]=48,[18504]=24,[18505]=30,[18507]=12,[18508]=132,[18522]=114,[18523]=54,[18524]=42,[18525]=30,[18526]=54,[18527]=36,[18528]=24,[18529]=18,[18530]=6,[18531]=24,[18532]=60,[18533]=18,[18540]=30,[18541]=66,[18542]=198,[18543]=120,[18544]=84,[18545]=6,[18546]=60,[18547]=48,[18548]=12,[18550]=30,[18558]=48,[18559]=246,[18560]=36,[18561]=108,[18562]=216,[18563]=24,[18564]=36,[18565]=18,[18566]=18,[18567]=42,[18568]=30,[18569]=30,[18652]=24,[18658]=24,[18670]=72,[18676]=24,[18688]=6,[18694]=60,[18705]=12,[18706]=36,[18708]=42,[18710]=18,[18712]=48,[18713]=12,[19084]=6,[19090]=30,[19098]=12,[19102]=24,[19104]=12,[19105]=24,[19107]=12,[19108]=48,[19116]=6,[19120]=18,[19122]=12,[19123]=6,[19126]=30,[19134]=24,[19135]=18,[19136]=30,[19138]=72,[19139]=18,[19140]=48,[19141]=36,[19142]=24,[19143]=18,[19144]=36,[19145]=6,[19368]=24,[19369]=78,[19372]=24,[19378]=60,[19386]=36,[19388]=12,[19389]=24,[19390]=24,[19391]=30,[19392]=72,[19393]=42,[19394]=24,[19396]=30,[19404]=30,[19405]=30,[19406]=24,[19407]=12,[19408]=54,[19409]=6,[19410]=24,[19411]=6,[19412]=6,[19413]=60,[19414]=24,[19415]=6,[19422]=48,[19423]=48,[19424]=78,[19425]=54,[19426]=66,[19427]=30,[19428]=168,[19429]=120,[19430]=66,[19431]=42,[19432]=66,[19433]=54,[19656]=78,[19657]=24,[19659]=78,[19660]=126,[19661]=48,[19662]=6,[19665]=24,[19666]=78,[19674]=96,[19675]=114,[19676]=84,[19677]=222,[19678]=138,[19679]=66,[19680]=24,[19681]=78,[19682]=78,[19683]=102,[19684]=54,[19685]=12,[19694]=12,[19695]=360,[19696]=72,[19697]=36,[19698]=24,[19699]=48,[19700]=6,[19701]=54,[19702]=126,[19710]=486,[19711]=72,[19712]=120,[19713]=144,[19714]=234,[19715]=246,[19716]=240,[19717]=174,[19718]=144,[19719]=108,[19720]=228,[19721]=930,[19858]=42,[19859]=24,[19860]=12,[19862]=6,[19864]=288,[19865]=24,[19944]=402,[19945]=174,[19946]=168,[19947]=108,[19948]=732,[19949]=60,[19950]=24,[19951]=30,[19952]=24,[19953]=18,[19954]=30,[19955]=30,[19962]=216,[19963]=222,[19964]=342,[19965]=348,[19966]=258,[19967]=960,[19968]=30,[19969]=144,[19970]=72,[19971]=72,[19972]=132,[19973]=66,[19980]=168,[19981]=90,[19982]=156,[19983]=822,[19984]=180,[19985]=84,[19986]=96,[19987]=36,[19988]=30,[19989]=12,[19990]=96,[19991]=12,[19998]=534,[19999]=486,[20000]=414,[20001]=102,[20002]=624,[20003]=642,[20004]=342,[20005]=384,[20006]=444,[20007]=108,[20008]=114,[20009]=78,[20107]=42,[20116]=30,[20146]=24,[20148]=24,[20149]=12,[20150]=36,[20151]=12,[20152]=24,[20153]=36,[20232]=138,[20233]=30,[20234]=96,[20235]=12,[20236]=54,[20237]=12,[20242]=6,[20250]=48,[20251]=30,[20252]=72,[20253]=132,[20254]=180,[20255]=66,[20256]=12,[20260]=24,[20261]=24,[20268]=30,[20269]=186,[20271]=6,[20272]=84,[20274]=18,[20275]=6,[20276]=24,[20278]=30,[20286]=306,[20287]=246,[20288]=198,[20289]=120,[20290]=672,[20291]=282,[20292]=96,[20293]=72,[20294]=24,[20295]=36,[20296]=150,[20297]=24,[20405]=30,[20412]=6,[20417]=54,[20422]=30,[20430]=54,[20431]=162,[20432]=6,[20434]=198,[20440]=30,[20441]=24},1803329,0.2,0,0);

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

local later_finish=make_campaign_finish("ending/yorigami_js");
function frame(n){
    local keys=options_base_frame(n),notes=context_q.drain();
    if(notes.len()>0){keys=keys==null?[]:clone keys;foreach(note in notes)keys.append("@STAGE7 "+note);}
    if(n%12==0){
        local root=::getroottable(),c=read(read(root,"scene"),"contents"),obj=read(read(c,"battle_stage"),"obj");
        local p=read(obj,"player"),e=read(obj,"enemy"),w=read(root,"world");
        local out=keys==null?[]:clone keys;
        out.append("@STAGE7 Y_GEOMETRY left="+num(w,"left")+" right="+num(w,"right")+
            " px="+num(p,"x")+" py="+num(p,"y")+" ex="+num(e,"x")+" ey="+num(e,"y")+
            " pm="+scalar(read(p,"motion"))+" em="+scalar(read(e,"motion"))+
            " shion="+num(read(p,"shion"),"mode")+" shield="+num(e,"baria_life")+" weak="+num(e,"weak_time"));
        keys=out;
    }
    return later_finish(n,keys);
}
