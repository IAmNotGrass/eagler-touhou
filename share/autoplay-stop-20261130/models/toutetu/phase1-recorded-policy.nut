// The original b1_check returns fresh=1 only for pad ages 1..3. Keep a
// requested release until the native pad has actually acknowledged neutral.
local function pe_read(o,k,f=null){if(o==null)return f;try{local v=o[k];return v==null?f:v;}catch(error){return f;}}
local function pe_num(o,k,f=0){local v=pe_read(o,k,f);return typeof v=="integer"||typeof v=="float"?v:f;}
local function make_toutetu_poll_edges(){
 local releasing=false;
 return function(n,p,keys,bonus,age){
  if(keys!=null&&keys.find("@TH175REC_STOP")!=null)return keys;
  if(pe_read(p,"enable_input")!=true || pe_num(p,"life")<=0){releasing=false;return keys;}
  local wants=keys!=null&&keys.find("Z")!=null;
  if(!wants){releasing=false;return keys;}
  local ground=pe_read(p,"ground")==true,free=pe_read(p,"state")==null;
  local can=free || ((pe_num(p,"enable_cancel").tointeger()&9)!=0 && pe_num(p,"graze_time")>=1);
  can=can&&(ground || pe_num(p,"dash_limit")<=1+bonus);
  local motion=pe_read(p,"motion","");
  local startup=typeof motion=="string" && motion.find("graze")!=null && pe_num(p,"count")<=4;
  if(pe_read(p,"is_graze")==true || startup || !can){releasing=false;return keys;}
  if(releasing && age<=0){
   releasing=false;local out=clone keys;out.append("@STAGE7 T_POLL_EDGE acknowledged-neutral");return out;
  }
  if(releasing || age>3){
   local started=!releasing;releasing=true;local out=clone keys;out.remove(out.find("Z"));
   if(started || n%12==0)out.append("@STAGE7 T_POLL_EDGE release-until-neutral age="+age+" b1="+pe_num(pe_read(p,"check_input"),"b1"));
   return out;
  }
  return keys;
 };
}


local function ts8_read(o,k,f=null){if(o==null)return f;try{local v=o[k];return v==null?f:v;}catch(error){return f;}}
local function ts8_stage(session){
 local raw=ts8_read(session,"stage_number",-1),root=::getroottable();
 local s=ts8_read(ts8_read(ts8_read(root,"scene"),"contents"),"story_event");
 local event=ts8_read(s,"event_id","");
 if(ts8_read(s,"player_char")=="toutetu" && (event=="toutetu_stage8" || event=="toutetu_stage8_win" || event=="ending/toutetu"))return 8;
 return raw;
}
local practice_tail_checkpoint=false;
local later_q_choose=null;
local moving_enemy_vx=0.0,moving_enemy_vy=0.0;

local recovery_current_frame=0;
local function recovery_read(object,key,fallback=null){
    if(object==null)return fallback;
    try{local value=object[key];return value==null?fallback:value;}catch(error){return fallback;}
}
local function recovery_in_hitstun(player){
    local timer=recovery_read(player,"damage_time",0),active=recovery_current_frame>=0;
    if("toutetu"!=null){
        local root=::getroottable(),contents=recovery_read(recovery_read(root,"scene"),"contents");
        local story=recovery_read(contents,"story_event"),session=recovery_read(recovery_read(root,"lib"),"session_data");
        active=active && recovery_read(story,"player_char")=="toutetu" &&
            ts8_stage(session)==8;
    }
    if(!active)return (typeof timer=="integer"||typeof timer=="float") && timer>0;
    local motion=recovery_read(player,"motion");
    if(typeof motion!="string")return true;
    return motion=="damage" || motion.find("damage_")==0 || motion=="dead" || motion=="ko" || motion=="ko2";
}
local qualified_branches=[[100800, 14], [101340, 16], [101880, 13], [102420, 2], [102960, 1], [103500, 16], [104040, 2], [104580, 8], [105120, 17], [105660, 11], [106200, 17], [106740, 15], [107280, 11], [107820, 17], [108360, 3], [108900, 13], [109440, 11], [109980, 1], [110520, 13], [111060, 11], [111600, 5], [112140, 2], [112680, 15], [113220, 17], [113760, 0], [114300, 0], [114840, 0], [115380, 0]];
local toutetu_easy_continued_3_selected=[[85860, 2], [86580, 5], [87300, 3], [88020, 3], [88740, 1], [89460, 2], [90180, 0], [90900, 8], [91620, 12], [92340, 9], [93060, 0], [93780, 0], [94500, 0], [95220, 0], [95940, 0], [96660, 0], [97380, 11], [98100, 7], [98820, 7], [99540, 1], [100260, 8]];
local toutetu_easy_continued_2_selected=[[65700, 7], [66420, 7], [67140, 2], [67860, 12], [68580, 1], [69300, 7], [70020, 2], [70740, 11], [71460, 7], [72180, 0], [72900, 0], [73620, 0], [74340, 0], [75060, 10], [75780, 3], [76500, 3], [77220, 1], [77940, 11], [78660, 0], [79380, 5], [80100, 1], [80820, 1], [81540, 0], [82260, 0], [82980, 0], [83700, 0], [84420, 11], [85140, 12]];
local toutetu_easy_continued_1_selected=[[45540, 2], [46260, 12], [46980, 10], [47700, 1], [48420, 1], [49140, 2], [49860, 0], [50580, 0], [51300, 0], [52020, 1], [52740, 12], [53460, 5], [54180, 2], [54900, 10], [55620, 1], [56340, 1], [57060, 1], [57780, 1], [58500, 8], [59220, 0], [59940, 0], [60660, 0], [61380, 5], [62100, 10], [62820, 12], [63540, 7], [64260, 5], [64980, 5]];
local toutetu_easy_combat_selected=[[28260, 1], [28980, 1], [29700, 6], [30420, 11], [31140, 2], [31860, 0], [32580, 0], [33300, 3], [34020, 2], [34740, 12], [35460, 12], [36180, 8], [36900, 12], [37620, 10], [38340, 2], [39060, 11], [39780, 0], [40500, 0], [41220, 0], [41940, 0], [42660, 0], [43380, 10], [44100, 1], [44820, 12]];
goal_character <- "toutetu"; goal_variant <- 0;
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
    if(choice=="toutetu" && num(enemy,"com_val")==2240 && num(enemy,"life_max")==100 && num(enemy,"x")>=2600){
        local dist=abs(dx),power=num(player,"power_charge");
        local wet=num(player,"water_pre_charge"),full=num(player,"water_charge_max",1000);
        local liquid=::_liquid_hitcount(x-56,y-81,112,122);
        local keys=[],face=num(player,"direction_h");
        if(n%120==0)::print("AUTOPLAY_TOUTETU_POWER "+n+" "+power+" "+wet+" "+x+" "+y+" "+
            liquid+" "+num(enemy,"life")+" "+scalar(read(player,"motion"))+"\n");
        if(dist>77 || dx*face<0)keys.append(direction);
        if(dy< -47)keys.append("UP");
        if(num(player,"water_reload")<=0 && (wet>=full || power<=0 && liquid>=4 && n%62<39 ||
           power>0 && dist<=170 && abs(dy)<95 && n%91<22)){
            keys.append("C");
            return keys;
        }
        if(dist>140 && n%56<31)keys.append("Z");
        else if(dist<122 && abs(dy)<109 && n%23<12)keys.append("X");
        return keys;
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
        if(n>16140 && choice=="toutetu" && num(enemy,"com_val")==960 && tag==2){
            local distance=abs(bx);
            if(distance>57 || (bx>=0&&facing<0) || (bx<0&&facing>0))k.append(toward);
            if(distance<130 && abs(by)<108){
                k.append("DOWN");
                if((n+variant*4)%25<10)k.append("X");
            }
            if(n%120==0)::print("AUTOPLAY_TOUTETU_LESSON "+n+" "+name+" "+tag+" "+x+" "+y+
                 " "+scalar(read(player,"motion"))+" "+num(player,"power_charge")+"\n");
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
    moving_enemy_vx=field(enemy,"vx",0);moving_enemy_vy=field(enemy,"vy",0);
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
        local contact = magnitude(enemy_x+moving_enemy_vx*step-px) + magnitude(enemy_y+moving_enemy_vy*step-py);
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
local guard_seen=-5;
local guard_shots=[];
local guard_positions={};

local function stage7_scan(n,player,enemy,x,y){
    moving_enemy_vx=num(enemy,"vx");moving_enemy_vy=num(enemy,"vy");
    if(n<guard_seen+3)return;
    guard_seen=n;
    guard_shots.clear();
    local positions={};
    local actor=::_gameobject_get_root();
    for(local visited=0;actor!=null&&visited<540;++visited){
        local handle=read(actor,"native_handle");
        if(actor!=player && actor!=enemy && read(actor,"enable_collision")!=false){
            local ax=num(actor,"x",20000),ay=num(actor,"y",20000);
            if(abs(ax-x)<380 && abs(ay-y)<264){
                local kind="";
                try {kind=actor.get_classname();} catch(error) {}
                if(typeof kind=="string" && kind.find("p_")!=0 && kind.find("player_")!=0){
                    local laser=kind.find("laser")!=null || kind.find("beam")!=null;
                    local large=kind.find("toutetu")==0 && kind.find("bubble")!=null;
                    local platform=kind=="toutetu_step_bloodbubble";
                    local active=num(actor,"attack_power")>0;
                    if(active || laser || large && !platform){
                        local width=num(actor,"width",0);
                        local radius=laser?61.0:large?52.0:34.0;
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
                        guard_shots.append([ax,ay,vx,vy,radius,laser,active]);
                    }
                }
            }
        }
        actor=handle==null?null: ::_gameobject_get_nextrecursive(handle);
    }
    guard_positions=positions;
}

local function stage7_path_risk(n,x,y,vx,vy,left,right,ex,ey){
    local score=0.0,age=n-guard_seen;
    foreach(t in [3,6,9,12,16]){
        local point_x=x+vx*t,point_y=y+vy*t;
        if(point_x<left+24 || point_x>right-24)score+=1.35;
        if(point_y>320)point_y=320;
        foreach(hazard in guard_shots){
            local bx=hazard[0]+hazard[2]*(t+age),by=hazard[1]+hazard[3]*(t+age);
            local dx=abs(point_x-bx),dy=abs(point_y-by);
            if(hazard[5] && abs(hazard[3])>2*abs(hazard[2]))dy*=0.74;
            local clearance=dx+dy*1.18;
            if(clearance<hazard[4])score+=(hazard[4]-clearance)/(13+t)*(hazard[6]?1.0:0.42);
        }
        local contact=abs(ex+moving_enemy_vx*t-point_x)+abs(ey+moving_enemy_vy*t-point_y);
        if(contact<49)score+=(49-contact)/(20+t);
    }
    return score;
}



local function toutetu_combat(n, player, enemy, world, variant){
    local x=num(player,"x"),y=num(player,"y"),ex=num(enemy,"x"),ey=num(enemy,"y");
    local dx=ex-x,dy=ey-y,dist=abs(dx);
    local toward=dx<0?"LEFT":"RIGHT",away=dx<0?"RIGHT":"LEFT";
    local min_x=num(world,"left",0),max_x=num(world,"right",960);
    if(min_x>=max_x){min_x=0;max_x=960;}
    stage7_scan(n,player,enemy,x,y);
    local reach=variant==9?74:variant==10?117:variant==11?98:77;
    local grounded=read(player,"ground")==true;
    local moving=dist>reach+21 || dx*num(player,"direction_h")<0;
    local rising=dy< -62 && (grounded || (n+variant*7)%61<23);
    local planned=stage7_path_risk(n,x,y,moving?(dx<0?-4.0:4.0):0.0,rising?-4.7:0.0,min_x,max_x,ex,ey);
    local threshold=variant==9?3.1:variant==10?3.8:variant==11?5.0:2.7;
    if(planned>threshold && read(player,"is_graze")!=true){
        local candidates=[["LEFT",null,-6.8,0.0],["RIGHT",null,6.8,0.0],
            ["LEFT","UP",-4.6,-5.3],["RIGHT","UP",4.6,-5.3]];
        local best=9999.0,pick=null;
        foreach(candidate in candidates){
            local score=stage7_path_risk(n,x,y,candidate[2],candidate[3],min_x,max_x,ex,ey);
            if(candidate[1]!=null)score+=0.4;
            if(score<best){best=score;pick=candidate;}
        }
        if(pick!=null && best+0.8<planned){
            local keys=[pick[0],"Z"];
            if(pick[1]!=null)keys.append(pick[1]);
            return keys;
        }
    }
    local keys=[];
    if(moving)keys.append(toward);
    if(rising)keys.append("UP");
    local wet=num(player,"water_pre_charge"),full=num(player,"water_charge_max",1000);
    local power=num(player,"power_charge"),reload=num(player,"water_reload");
    local red=num(enemy,"weak_time")>0;
    local phase=(n+variant*17)%113;
    if(reload<=0 && planned<2.5){
        if(power>0 && dist<182 && abs(dy)<124 && (red || num(enemy,"baria_life")<=0) && phase<28)
            return [toward,"C"];
        if(power<=0 && (wet>=full || phase>82 && ::_liquid_hitcount(x-55,y-75,110,120)>=4))
            return ["C"];
    }
    if(dist<190 && abs(dy)<138 && (n+variant*3)%21<(variant>=11?12:8)){
        if(grounded && !rising && variant%2==0 && dist<112 && (red || phase>78))keys.append("DOWN");
        keys.append("X");
    }else if(dist>148 && phase<46)keys.append("Z");
    return keys;
}


local function previous_toutetu_final_variant(n,p,e,world,variant){
    local x=num(p,"x"),y=num(p,"y"),ex=num(e,"x"),ey=num(e,"y");
    local left=num(world,"left",0),right=num(world,"right",960);
    if(left>=right){left=0;right=960;}
    local direction=ex<x?"LEFT":"RIGHT",distance=abs(ex-x),dy=ey-y;
    stage7_scan(n,p,e,x,y);
    local vx=num(p,"vx"),vy=num(p,"vy"),ground=read(p,"ground")==true;
    local standing=stage7_path_risk(n,x,y,vx*0.35,vy*0.35,left,right,ex,ey);
    local move=stage7_path_risk(n,x,y,ex<x?-6.0:6.0,dy< -50?-4.8:0.0,left,right,ex,ey);
    local actions=[["LEFT",null,-6.8,0.0],["RIGHT",null,6.8,0.0],
      ["LEFT","UP",-4.4,-5.3],["RIGHT","UP",4.4,-5.3]];
    local best=99999.0,pick=actions[0];
    foreach(a in actions){
        local s=stage7_path_risk(n,x,y,a[2],a[3],left,right,ex,ey);
        if(a[1]!=null)s+=0.22*(variant%3);
        if(s<best){ best=s;pick=a; }
    }
    if(standing>1.85+(variant%4)*0.36 || move>4.0 && distance>92){
        if(pick[1]!=null)return [pick[0],pick[1],"Z"];
        return [pick[0],"Z"];
    }
    local use=num(p,"power_charge"),wet=num(p,"water_pre_charge"),full=num(p,"water_charge_max",1000);
    if(standing<1.8 && num(p,"water_reload")<=0){
        if(use>0 && distance<174 && abs(dy)<110 && (num(e,"weak_time")>0 || num(e,"baria_life")<=0))
            return [direction,"C"];
        if(use<=0 && (wet>=full || (n%82)>59 && ::_liquid_hitcount(x-55,y-83,110,132)>6))return ["C"];
    }
    if(distance<=120+(variant%3)*18 && abs(dy)<126 && (n+variant*7)%22<9){
        if(dy< -28)return [direction,"UP","X"];
        if(ground && variant%3==1 && distance<82)return [direction,"DOWN","X"];
        return [direction,"X"];
    }
    if(move<2.7 && (distance>85 || dy< -65)){
        if(dy< -46)return [direction,"UP"];
        if(distance>160 && n%65<20)return [direction,"Z"];
        return [direction];
    }
    return toutetu_combat(n,p,e,world,variant);
}

// Six distinct input options. The learner selects them; no shared movement
// heuristic replaces the selected direction. Native pad edges are acknowledged
// by the outer poll-edge adapter, and the original game enforces cancel limits.
local function toutetu_final_variant(n,p,e,world,variant){
    if(variant<26 || variant>31)return previous_toutetu_final_variant(n,p,e,world,variant);
    if(read(p,"enable_input")!=true || num(p,"life")<=0)return [];
    if(variant==26)return ["LEFT","Z"];
    if(variant==27)return ["RIGHT","Z"];
    if(variant==28)return ["UP","Z"];
    if(variant==29)return ["DOWN","Z"];
    local dx=num(e,"x")-num(p,"x"),dy=num(e,"y")-num(p,"y");
    local toward=dx<0?"LEFT":"RIGHT",distance=abs(dx);
    if(variant==31){
        local power=num(p,"power_charge"),wet=num(p,"water_pre_charge"),full=num(p,"water_charge_max",1000);
        if(num(p,"water_reload")<=0){
            if(power>0 && distance<182 && abs(dy)<132 && (num(e,"weak_time")>0 || num(e,"baria_life")<=0))
                return [toward,"C"];
            if(power<=0 && (wet>=full || wet>0 && ::_liquid_hitcount(num(p,"x")-55,num(p,"y")-83,110,132)>=6))
                return ["C"];
        }
    }
    if(distance>125 || abs(dy)>132){
        if(dy< -60)return [toward,"UP","Z"];
        return [toward,"Z"];
    }
    if(variant==31 && read(p,"ground")==true)return [toward,"DOWN","X"];
    if(dy< -34)return [toward,"UP","X"];
    return [toward,"X"];
}

// Stateful input macros only: native resources, physics and action legality
// remain owned by the original game. Poll actual pad ages for fresh presses.
{
local before_water_toutetu_final_variant=toutetu_final_variant;
local water_release=false,water_old_power=0,vertical_direction="UP",vertical_release=false;
toutetu_final_variant=function(n,p,e,world,variant){
    if(variant!=32 && variant!=33)return before_water_toutetu_final_variant(n,p,e,world,variant);
    if(read(p,"enable_input")!=true || num(p,"life")<=0)return [];
    local root=::getroottable(),pad=read(root,"_vpad1"),b1=num(pad,"button1"),b3=num(pad,"button3");
    local power=num(p,"power_charge"),toward=num(e,"x")<num(p,"x")?"LEFT":"RIGHT";
    local grounded=read(p,"ground")==true,dx=abs(num(e,"x")-num(p,"x")),dy=num(e,"y")-num(p,"y");
    if(variant==32){
        if(power>0 && water_old_power<=0 && b3>0)water_release=true;
        if(power<=0 && b3>=84)water_release=true;
        water_old_power=power;
        if(water_release){
            if(b3>0)return [];
            water_release=false;
        }
        local out=power>0?[toward,"C"]:["C"];
        if(n%12==0)out.append("@STAGE7 T_WATER wet="+num(p,"water_pre_charge")+" maximum="+num(p,"water_charge_max")+" power="+power+" b3="+b3+" hp="+num(p,"life"));
        return out;
    }
    if(grounded && num(p,"graze_time")<40)return ["C"];
    local desired=vertical_direction;
    if(grounded)desired="UP";
    else if(num(p,"dash_limit")>=2 || dy>40 || num(p,"vy")>1)desired="DOWN";
    else if(dy< -48)desired="UP";
    local can=(num(p,"enable_cancel").tointeger()&9)!=0 || read(p,"state")==null;
    if(desired!=vertical_direction && can && num(p,"count")>=4 && b1>0)vertical_release=true;
    if(vertical_release){
        if(b1>0)return [desired];
        vertical_release=false;
    }
    vertical_direction=desired;
    if(!grounded && num(p,"dash_limit")>=2)return [toward,"DOWN","X"];
    if(dx>115)return [toward,desired,"Z"];
    return [desired,"Z"];
};
}

// Input-only upper / diving attack options. The original player state owns
// startup, cancel windows, chain_count, damage and resource consumption.
{
local before_combo_toutetu_final_variant=toutetu_final_variant;
toutetu_final_variant=function(n,p,e,world,variant){
    if(variant!=34 && variant!=35)return before_combo_toutetu_final_variant(n,p,e,world,variant);
    if(read(p,"enable_input")!=true || num(p,"life")<=0)return [];
    local dx=num(e,"x")-num(p,"x"),dy=num(e,"y")-num(p,"y");
    local toward=dx<0?"LEFT":"RIGHT",away=dx<0?"RIGHT":"LEFT";
    local ground=read(p,"ground")==true,motion=read(p,"motion"),count=num(p,"count");
    local pad=read(::getroottable(),"_vpad1"),age=num(pad,"button2");
    local attack=typeof motion=="string" && motion.find("attack_")==0;
    local left=num(world,"left",0),right=num(world,"right",960);
    if(right<=left){left=0;right=960;}
    if(variant==35 && (!attack || count>=12) && num(e,"weak_time")<=0 && num(p,"graze_time")>30){
        stage7_scan(n,p,e,num(p,"x"),num(p,"y"));
        local danger=stage7_path_risk(n,num(p,"x"),num(p,"y"),num(p,"vx")*0.35,num(p,"vy")*0.35,left,right,num(e,"x"),num(e,"y"));
        if(danger>1.7 && (ground || num(p,"dash_limit")<=1))
            return ground?[away,"UP","Z"]:[away,"Z"];
    }
    // Finish a legitimate full-water upgrade, or spend its spell in a red
    // window. Water collection itself remains a separately learnable option.
    if(num(p,"water_pre_charge")>=num(p,"water_charge_max",1000) ||
       num(p,"power_charge")>0 && num(e,"weak_time")>0)
        return before_combo_toutetu_final_variant(n,p,e,world,32);
    if(!attack && abs(dx)>160){
        if(dy< -65)return [toward,"UP","Z"];
        return [toward,"Z"];
    }
    local vertical=ground?"UP":"DOWN";
    // Hold the native startup through its first eight ticks. Releasing X
    // before that changes the original diving/upper attack variant.
    if(motion=="attack_2c" || motion=="roll_graze")vertical="UP";
    local keys=[toward,vertical];
    if(age<=3 || count<8 && (attack || motion=="roll_graze"))keys.append("X");
    // Once startup is committed, hold neutral until the actual pad reports
    // zero, then send a fresh X; hitstop cannot swallow a one-frame release.
    if(n%12==0)keys.append("@STAGE7 T_COMBO option="+variant+" dir="+vertical+
        " rawB2="+age+" b2="+num(read(p,"check_input"),"b2")+
        " chain="+num(p,"chain_count")+" maximum="+num(p,"chain_max")+
        " cancel="+num(p,"enable_cancel")+" motion="+motion+
        " hp="+num(p,"life")+" enemy="+num(e,"life"));
    return keys;
};
}

local function native_role_policy_frame(n){
    local variant=goal_variant;
    if(n>27540){
        foreach(pick in toutetu_easy_combat_selected){
            if(n<=pick[0]){variant=pick[1];break;}
        }
    }

    if(n>44820){
        foreach(pick in toutetu_easy_continued_1_selected){
            if(n<=pick[0]){variant=pick[1];break;}
        }
    }

    if(n>64980){
        foreach(pick in toutetu_easy_continued_2_selected){
            if(n<=pick[0]){variant=pick[1];break;}
        }
    }

    if(n>85140){
        foreach(pick in toutetu_easy_continued_3_selected){
            if(n<=pick[0]){variant=pick[1];break;}
        }
    }
    if(n>100260){
        foreach(pick in qualified_branches){if(n<=pick[0]){variant=pick[1];break;}}
    }
    if("native_practice_variant" in this)variant=this.native_practice_variant;
    local root=::getroottable(),contents=read(read(root,"scene"),"contents");
    local title=read(contents,"title"),picker=read(contents,"story_select");
    local session=read(read(root,"lib"),"session_data");
    local diff=str(session,"difficulty_name");
    local story=read(contents,"story_event"),arena=read(contents,"battle_stage");
    local objects=read(arena,"obj"),player=read(objects,"player"),enemy=read(objects,"enemy");
    local event=str(story,"event_id"), actual=str(story,"player_char");
    local stage=ts8_stage(session),playerLife=num(player,"life",-1),enemyLife=num(enemy,"life",-1),enemyMax=num(enemy,"life_max",-1);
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

        if(stage>0 && enemyMax<=1 && read(read(contents,"talk"),"state")==2){
            if(n%95<61)return ["C"];
            return n%95<72 ? ["Z"] : null;
        }
        if(read(read(contents,"talk"),"state")==1 || scene!=1 || read(player,"enable_input")!=true)
            return n%21<2 ? ["Z"] : null;
        if(recovery_in_hitstun(player))return null;
        if(stage==0)return tutorial(n,player,enemy,variant);
        if(enemyMax<=0)return ["RIGHT"];

        if(choice=="toutetu" && variant>=9)
            return event=="toutetu_stage8" && variant>=13
                ? toutetu_final_variant(n,player,enemy,read(root,"world"),variant)
                : toutetu_combat(n,player,enemy,read(root,"world"),variant);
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
        if(num(selector,"index")!=8)return tap(n,"DOWN",28);
        return tap(n,"Z",75);
    }
    return null;
}


local role_practice_variants=[13, 35, 32, 13, 26, 27];

local role_practice_phase=0,role_practice_max=-1,role_practice_enemy=-1;
local role_practice_continue=-1,role_practice_entered=false,role_practice_stop=0,role_first_enemy_ready=false,role_first_battle_ready=false;
local function before_recovery_input(n){
    local root=::getroottable(),contents=read(read(root,"scene"),"contents");
    local story=read(contents,"story_event"),event=str(story,"event_id");
    local session=read(read(root,"lib"),"session_data"),stage=ts8_stage(session);
    local objects=read(read(contents,"battle_stage"),"obj"),player=read(objects,"player"),enemy=read(objects,"enemy");
    local current=num(session,"continue_count"),maximum=num(enemy,"life_max"),health=num(enemy,"life");
    if(stage==8 && str(story,"player_char")=="toutetu"){
        role_practice_entered=true;
        if(role_practice_continue!=current){role_practice_continue=current;role_practice_phase=0;role_practice_max=-1;}
        if(num(story,"scene_id")==1 && maximum>1 && num(player,"life")>0){
            if(role_practice_max>1 && (maximum!=role_practice_max || (role_practice_enemy<=0 && health>0)))++role_practice_phase;
            role_practice_max=maximum;role_practice_enemy=health;
        }
        local danger=0.0;
        if(num(story,"scene_id")==1 && maximum>1){
            scan_projectiles(n,player,enemy,num(player,"x"),num(player,"y"));
            danger=risk(n,num(player,"x"),num(player,"y"),[num(player,"vx")*0.3,num(player,"vy")*0.3],num(enemy,"x"),num(enemy,"y"));
        }
        this.native_practice_variant <- later_q_choose(n,player,enemy,story,role_practice_phase,
            role_practice_variants[role_practice_phase%role_practice_variants.len()],danger,0);
    }
    local keys=native_role_policy_frame(n);
    if(!role_first_enemy_ready && stage==8 && maximum>1 && health>0){
        role_first_enemy_ready=true;
        keys=keys==null?[]:clone keys;
        keys.append("@STAGE7 ROLE_ENEMY_READY "+"toutetu"+" "+n);
    }
    if(!role_first_battle_ready && stage==8 && maximum>1 && health>0 &&
       num(story,"scene_id")==1 && read(player,"enable_input")==true){
        role_first_battle_ready=true;
        keys=keys==null?[]:clone keys;
        keys.append("@STAGE7 ROLE_BATTLE_READY "+"toutetu"+" "+n);
    }
    local won=event=="toutetu_stage8_win";
    if("toutetu"=="toutetu" && role_practice_entered && stage>8)won=true;
    if(won && role_practice_stop==0)role_practice_stop=n+120;
    if(false && role_practice_stop>0 && n>=role_practice_stop)return ["@TH175REC_STOP"];
    if(n%12==0 && stage==8 && num(story,"scene_id")==1 && maximum>1){
        local out=keys==null?[]:clone keys;
        out.append("@STAGE7 ROLE "+"toutetu"+" "+stage+" "+role_practice_phase+" "+maximum+" "+health+
            " "+num(player,"life")+" "+num_kos+" "+num(player,"x")+" "+num(player,"y"));
        return out;
    }
    return keys;
}

local function before_quick_flight(n){recovery_current_frame=n;return before_recovery_input(n);}

local quick_release_pending=false;
local function quick_read(o,k){if(o==null)return null;try{return o[k];}catch(error){return null;}}
local function toutetu_later_base(n){
    local keys=before_quick_flight(n),root=::getroottable();
    local contents=quick_read(quick_read(root,"scene"),"contents"),story=quick_read(contents,"story_event");
    local session=quick_read(quick_read(root,"lib"),"session_data");
    local player=quick_read(quick_read(quick_read(contents,"battle_stage"),"obj"),"player");
    if(!("native_practice_variant" in this) || this.native_practice_variant<13 || this.native_practice_variant>=26 || quick_read(story,"player_char")!="toutetu" || ts8_stage(session)!=8 ||
       quick_read(story,"scene_id")!=1 || quick_read(player,"enable_input")!=true || keys==null){
        quick_release_pending=false;return keys;
    }
    local up=keys.find("UP")!=null && keys.find("X")==null && keys.find("C")==null;
    local grounded=quick_read(player,"ground")==true,motion=quick_read(player,"motion");
    if(quick_release_pending && up && grounded && (motion=="sit_graze" || motion=="sit" || motion=="stand" || motion=="walk")){
        keys=clone keys;local z=keys.find("Z");if(z!=null)keys.remove(z);
        quick_release_pending=false;return keys;
    }
    quick_release_pending=false;
    if(up && grounded && (motion=="stand" || motion=="walk")){
        keys=clone keys;if(keys.find("Z")==null)keys.append("Z");
        quick_release_pending=true;
    }
    return keys;
}

// Read-only features for a new Q schema. Existing Q keys are incompatible.
local function naf_read(o,k,f=null){if(o==null)return f;try{return o[k];}catch(error){return f;}}
local function naf_num(o,k){local v=naf_read(o,k);return typeof v=="integer"||typeof v=="float"?v:0.0;}
local function native_attack_class(e){
    if(naf_num(e,"weak_time")>0)return 0;
    local motion=naf_read(e,"motion");if(typeof motion!="string")return 0;
    if(motion=="invisible")return 3;
    if(motion=="attackC1")return 1;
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

local function toutetu_later_signal(p,e){
    local power=naf_num(p,"power_charge"),wet=naf_num(p,"water_pre_charge"),full=naf_num(p,"water_charge_max");
    return native_attack_signal(p,e)*3+(power>0 || naf_num(p,"power_stock")>=1000?2:full>0 && wet>=full*0.5?1:0);
}
// Versioned, bounded option learning. Never reuse v1 Q keys with this schema.
local function make_native_q_v2(palette,seed_values,seed_visits,seed,epsilon,minimum_phase=0,remaining_defeats=1){
    local values=clone seed_values,visits=clone seed_visits,notes=[];
    local pending=false,last_state=0,last_action=0,since=0,reward=0.0;
    local old_hp=0.0,old_enemy=0.0,old_max=0.0,old_shield=0.0,old_phase=0,old_n=-1;
    local old_weak=false,old_hazard=0,old_signal=-1,old_wet=0.0,old_stock=0.0;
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
        state=state*2+(num(p,"life")<90?1:0);
        state=state*3+(hazard==2?2:threat>1.5?1:0);
        return (state*36+toutetu_later_signal(p,e))*3+(read(p,"ground")==true?0:num(p,"dash_limit")<=1?1:2);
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
            local wanted=(key/(93312*palette.len())).tointeger(),priority=2;
            foreach(k,v in values){local same=(k/(93312*palette.len())).tointeger()==wanted?1:0;
                local c=k in visits?visits[k]:0;
                if(same<priority || (same==priority && c<count)){victim=k;count=c;priority=same;}}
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
        local weak=num(e,"weak_time")>0,signal=toutetu_later_signal(p,e);
        local course_frame=n-162053+7440;
        local course_done=phase>=2;
        local course_pass=course_done && hp>=70;
        local active=!course_done && read(p,"enable_input")==true && read(story,"scene_id")==1 && maximum>1 && hp>0 && enemy>0 && phase>=minimum_phase;
        local terminal=course_done || hp<=0 || maximum<=1 || enemy<=0 || phase<old_phase || n<old_n;
        local hit=old_n>=0 && hp<old_hp,opened=weak && !old_weak,wave=hazard==2 && old_hazard!=2;
        if(pending && n>old_n){
            reward-=0.01*(n-old_n);
            reward+=(num(p,"water_pre_charge")-old_wet)*0.05+(num(p,"power_stock")-old_stock)*0.25;
            if(hit){
                local high=max(0.0,old_hp-max(40.0,hp));
                local low=max(0.0,min(40.0,old_hp)-max(0.0,hp));
                reward-=(high+low)*40.0;
            }
            if(maximum==old_max && phase==old_phase){
                if(enemy<old_enemy)reward+=(old_enemy-max(0.0,enemy))*2.0;
                if(shield<old_shield)reward+=(old_shield-shield)*35.0;
                if(enemy<=0 && old_enemy>0 && hp>0)reward+=100.0+hp*8.0;
            }else if(phase>old_phase && hp>0)reward+=100.0+hp*8.0;
            if(hp<=0)reward-=2000.0;
            if(course_done)reward+=course_pass?400.0+hp*4.0:-800.0;
        }
        local state=active?state_id(p,e,phase,threat,hazard):0;
        if(pending && terminal)update(state,true,max(1,n-since),prior,1);
        else if(pending && active && (n-since>=(palette[last_action]==32?84:palette[last_action]==33?36:12) || hit || phase>old_phase || (palette[last_action]!=32 && (opened || wave || signal!=old_signal))))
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
        old_wet=num(p,"water_pre_charge");old_stock=num(p,"power_stock");old_hp=hp;old_enemy=enemy;old_max=maximum;old_shield=shield;old_phase=phase;old_n=n;
        old_weak=weak;old_hazard=hazard;old_signal=signal;
        return selected;
    }
    return {finish=function(n,bonus){if(pending){reward+=bonus;update(0,true,max(1,n-since),0,7);}},choose=choose,drain=function(){local out=notes;notes=[];return out;},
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

local context_q=make_native_q_v2([34, 35, 32, 13, 26, 27],{[10125]=300.7140200631145,[25353]=317.25453057661434,[26001]=260.9120006340575,[41220]=354.11399606662985,[41222]=203.75263626288066,[41223]=444.96908188594614,[41873]=108.43116926418872,[56451]=347.0193032235935,[56452]=137.11069430781194,[57099]=130.36096410669435,[64233]=420.4403804823014,[64881]=374.724298481098,[71988]=90.8917366567297,[71991]=100.33514438689187,[71992]=56.700203663589505,[71993]=56.98474088396799,[71995]=15.541437199932858,[71997]=28.05764256229535,[72006]=226.90046395598253,[72007]=366.2236278028125,[72009]=146.50437748600837,[72312]=94.10399109563987,[72313]=56.03540981722535,[72315]=86.59856835676864,[72318]=-68.40111809558513,[72319]=-89.90312636507912,[72321]=-52.0595918107697,[72333]=441.1631423638932,[72334]=397.5092970243942,[72654]=116.66571086436358,[72657]=302.9893930865399,[72816]=393.4923825330022,[72817]=271.8079875950065,[72818]=227.2058540532059,[72819]=355.1504225501706,[72969]=26.10512246450126,[72978]=329.2339436901833,[72981]=296.59554628153137,[87558]=366.211170793125,[87560]=135.73839244042009,[87561]=376.02979798640035,[88206]=468.3445757992619,[88209]=277.5942843223713,[103107]=204.031760185237,[103109]=171.34574728794803,[104076]=133.3534211604854,[104077]=159.67483444144722,[104079]=-135.74744714913933,[119304]=265.925352386527,[119307]=231.3509393201083,[134214]=142.93073446805667,[134215]=318.6372714900778,[134217]=135.59652887796025,[134544]=-118.72855826618982,[134545]=-156.0863516803239,[134546]=-205.24134301471082,[134547]=-90.33663527144793,[134865]=130.022532629487,[134867]=108.3312159853959,[150414]=429.9236659138188,[150416]=49.94100493310498,[150417]=318.0359894446215,[196587]=250.40311782310675,[196749]=366.21505650703995,[197073]=87.50087228935763,[211994]=235.10113823134756,[227502]=75.12672514550212,[227504]=50.23760992206456,[227505]=101.00933989698288,[227520]=-122.19873504590302,[227844]=413.53535059593753,[227846]=330.1303597074966,[227847]=413.10364114183835,[228169]=55.297688613157014,[228171]=107.95294434640579,[228173]=62.57542784431101,[243075]=268.07776373188693,[250854]=517.3720179366951,[250857]=332.6682960407424,[251505]=249.7848427925971,[258615]=61.99815564269143,[258620]=23.802550874549894,[258795]=184.04048376510224,[258936]=44.87281640151171,[258937]=54.0215981787216,[258939]=37.9197422508322,[258942]=33.996959945370534,[258943]=288.1384966455575,[258945]=216.3163943001613,[258954]=374.0511317146741,[258955]=96.96837490841857,[258957]=366.2927541286199,[258958]=207.4949304746525,[258959]=90.08042160814145,[258963]=302.74631780850876,[258965]=289.21743713700647,[258975]=313.9041871153125,[259269]=19.247387214880295,[259278]=138.54516669493185,[259281]=100.46394240949397,[259282]=73.84123145280475,[259443]=161.99374707761905,[259584]=61.83307664702913,[259585]=80.90980027166182,[259586]=-206.72391369074737,[259587]=-388.91200290659566,[259588]=40.7564597722026,[259589]=51.883725287576816,[259590]=-136.00900550086308,[259593]=-103.44158623878093,[259604]=416.039209543125,[259605]=393.15054034047284,[274185]=147.29205464913883,[274832]=-165.92760726101585,[274833]=286.6664115355809,[274835]=72.05464967031462,[290036]=131.56199550202516,[290037]=110.00898538924663,[290055]=254.77781698978552,[290056]=139.06212186342802,[290057]=170.71534063138617,[290379]=56.10500010337926,[290700]=180.3335441317851,[290703]=155.05178307830587,[305283]=204.7284237936689,[305932]=243.9301595579515,[313062]=319.72001194995534,[313065]=502.86043728177634,[320841]=269.1334970146963,[321151]=416.0267525334375,[321152]=-40.08848356020949,[321162]=303.3420999449048,[321163]=354.26769351404624,[321165]=441.2303197531876,[321168]=-52.35959907368117,[321169]=-68.7587737954441,[321171]=-39.89622628514134,[321800]=-178.86087295097113,[321813]=352.78748928408544,[321815]=245.9147684659353,[336390]=312.76567372934966,[336393]=266.76981945701556,[337038]=421.54620915548986,[337039]=264.27222691644397,[337040]=-170.85345055817652,[337041]=389.1663991419419,[383049]=130.3390759461763,[383211]=105.38151974205194,[383643]=103.61437177503603,[383694]=144.07504330843236,[383695]=249.3339327648546,[383696]=223.77166169735915,[383697]=145.94239155297387,[384020]=20.094371777809172,[414093]=86.28177648884811,[414129]=100.72540454761646,[414131]=50.36884656993061,[414309]=126.512393080803,[414468]=148.26675275840978,[414470]=7.394500234102995,[414471]=180.32604358239817,[414489]=265.63127169814027,[414777]=106.11457989183519,[414778]=66.480689798101,[414792]=126.17260411691878,[414793]=136.79891772213864,[414794]=143.333501365573,[414795]=28.224756901124266,[414796]=52.220941133983956,[414797]=43.11016090837984,[415119]=54.49436177647769,[437478]=376.77113625372607,[437481]=219.27928902406785,[445237]=120.44172433898831,[445239]=50.60609063753586,[445254]=18.971758547680857,[445255]=-102.22780480207571,[445256]=-148.1416232383791,[445257]=32.07317444648379,[445259]=88.58860071138105,[445264]=106.13965969256603,[445398]=164.0157374129635,[445401]=146.9271168075646,[445416]=65.26136218688347,[445417]=41.419103318725874,[445418]=50.42505064726792,[445419]=36.469128159549165,[445422]=148.7971749478193,[445425]=124.55641144776416,[445530]=-9.000718704875023,[445533]=-6.9152882738300185,[445560]=9.796189463984874,[445563]=7.711309634640022,[445566]=78.06458471228598,[445569]=52.255765329703706,[445578]=108.31481003031146,[445579]=133.97978735127384,[445580]=101.48646198707813,[445581]=185.19730425759641,[445582]=113.77330978722212,[445583]=252.702881711558,[445584]=86.55600508800154,[445585]=71.56520003197365,[445586]=-23.012787730633313,[445587]=-44.18808136026654,[445588]=282.927652027475,[445589]=190.3946848860559,[445884]=96.44064557179134,[445885]=118.57272154118031,[445886]=37.47743702357738,[445887]=150.25287092058224,[445889]=89.70767376574464,[445902]=30.861318560464163,[445903]=-50.663411110810614,[445904]=-44.00074002028845,[445905]=84.93503914432476,[445907]=28.982385666934935,[446064]=80.7217565990592,[446065]=97.20943254696547,[446067]=39.0193805621084,[446068]=53.95772849099061,[446209]=45.732781255397406,[446219]=55.0736761589512,[460755]=50.36871599187719,[460806]=-50.307771418715184,[460809]=107.15925920217204,[476298]=71.75828200671249,[476301]=59.60511949828334,[476355]=-40.528456457417064,[476676]=-15.857962793904813,[476677]=137.90142456419292,[476679]=85.12212360211096,[476681]=-1.9764834355078138,[477003]=120.2790552091485,[491904]=-123.34027832126459,[491905]=-129.36044931104573,[491906]=-225.2995483048528,[491907]=11.547501346484426,[491909]=-40.22697835668092,[492555]=44.75278364049363,[507742]=-11.74470611414477,[507777]=93.62869770353495,[507786]=118.9332628877696,[507787]=142.0345386469309,[507789]=137.6889793732464,[508281]=177.4944926078177,[508444]=211.35034714129876,[523014]=-103.87834131362332,[523015]=-119.95455977421986,[523016]=-157.73660225801956,[523017]=-100.63426277293274,[523663]=26.622661537043683,[523665]=35.144231710314074,[523666]=53.58191607895179,[561913]=86.66031530223601,[561916]=35.54102255580351,[561917]=44.054407760935,[561949]=28.12483149468093,[562218]=-36.720678398414364,[562219]=-21.530674593180564,[562220]=-58.22889937297431,[562221]=18.431674281997427,[562222]=-31.771127951516032,[562225]=32.06474792576279,[562236]=5.201739006361096,[562237]=59.65024684305235,[562238]=130.62734254654814,[562239]=113.413706115123,[562241]=93.88102231676146,[562543]=53.222024311479004,[562561]=123.00792499029436,[562563]=4.431272621607596,[562866]=26.453177321353365,[562867]=11.493804943164923,[562869]=-162.28122853946,[562871]=26.255271792104022,[562872]=22.633865285377183,[562873]=19.34019546425645,[562877]=26.9676413657992,[562885]=58.65866728238153,[562886]=63.41007970422237,[562887]=63.82738980425333,[562888]=-17.127921432842044,[562889]=-256.36550853606525,[562891]=28.0330841134844,[562939]=-8.369354640839829,[577446]=-131.22751724923864,[577447]=-75.92855998546024,[577465]=38.00323222052865,[577466]=17.774514398348487,[577469]=10.582511852757369,[578095]=-99.80765516754637,[578113]=156.2199908156466,[578117]=38.678565078384125,[578120]=-367.47746716851117,[592992]=22.77077562735043,[593010]=193.49747762359323,[593011]=150.6971352206798,[593283]=13.69241004241505,[593298]=-88.05199384554017,[593299]=-66.99425738073553,[593300]=-115.75954182554626,[593316]=-86.95696627804871,[593317]=-62.81447695391484,[593318]=-369.34025261957373,[593319]=-60.54481224910583,[593320]=19.42741632036791,[593321]=48.36970060649788,[593334]=79.94917748123672,[593335]=75.5581279587349,[593337]=27.250713348539485,[593338]=83.64968789065988,[593339]=55.14908287853654,[593389]=-10.913963924624774,[593392]=-99.72870167337774,[593641]=63.80225659785118,[593659]=118.2503962613055,[593964]=40.28127336182926,[593965]=33.792676624358464,[593968]=10.548436513084766,[593969]=28.969708271292426,[593982]=70.68939542240373,[593983]=144.73964671006755,[593984]=-140.05229014740232,[608545]=138.0476457516281,[608547]=-188.70126072853745,[608562]=42.92775646332815,[608563]=256.96702771225887,[608564]=30.48069402039858,[609211]=173.91549896289888,[609212]=198.13839108298134,[624103]=20.552710667441637,[624105]=41.5095523148046,[624107]=23.818411265373282,[624120]=-16.036714990065818,[624121]=18.376908875378266,[624122]=21.43362707396053,[624123]=29.158167854808813,[624124]=91.39999386804561,[624125]=148.996208752268,[624156]=19.05523348065884,[624157]=15.722547886264584,[624174]=-22.23628778753572,[624390]=27.404258485287308,[624391]=22.95064509933826,[624408]=-53.701201455942446,[624409]=-22.95645900928876,[624426]=-20.23635053572747,[624427]=-13.952964254880339,[624428]=-72.46692707966392,[624429]=27.763153533156007,[624430]=60.83811676464265,[624431]=21.702788728057108,[624432]=39.486802703587486,[624433]=56.384131341686114,[624434]=159.81357213290394,[624444]=77.43209794860148,[624445]=-123.68162069633905,[624446]=-252.00633029614204,[624447]=-68.47807770920905,[624448]=-68.90943103505938,[624449]=-182.19338514804159,[624450]=41.693034154466304,[624451]=33.063202058585745,[624499]=19.95558120424317,[624501]=24.050589629810197,[624751]=49.33816327363137,[624754]=7.486792564260654,[624758]=134.38236785280446,[624768]=186.71794436564937,[624769]=75.44777585762368,[624770]=-28.014984008726735,[624771]=47.55100590861143,[624772]=-13.160538772660088,[624773]=76.9245423130956,[624807]=9.056632808594689,[624822]=-12.975225848380628,[624826]=-16.974320776652142,[625074]=27.949914978140853,[625075]=28.5104659285231,[625076]=28.88439114774382,[625077]=-72.23730806506912,[625078]=79.05169791871405,[625079]=26.272264825668557,[625080]=103.88500404355175,[625081]=22.116151344979954,[625082]=143.8339049138922,[625092]=-54.24498954861066,[625093]=28.04794277594909,[625094]=-30.014050381153353,[625095]=-42.98314971158297,[625096]=108.74660256887559,[625097]=54.923417806002114,[639655]=63.92881766611441,[639673]=130.48492004740856,[639676]=80.73167173334369,[640320]=166.7018029254695,[640321]=110.41562382821681,[640322]=182.3447642764036,[640324]=53.81986340097397,[640325]=61.494366367933466,[655201]=24.406420755427412,[655218]=106.73368341757987,[655219]=55.48891578622708,[655220]=87.70288933799834,[655223]=-1.6426589646022058,[655525]=-2.932794648871349,[655528]=9.299570754431123,[655543]=-44.88503461678146,[655867]=68.5737470742929,[656173]=-116.86534138499381,[656190]=50.778819233762995,[656191]=15.369395193571531,[656192]=158.68862820137335,[670771]=93.77719856941823,[670772]=-9.995845933897497,[671421]=99.05157980166173,[686328]=83.97716831978255,[686329]=367.94136429585467,[686635]=92.70009118227051,[686640]=4.030832350165699,[686641]=3.103569249980654,[686644]=2.398849293840019,[686652]=-856.3613881474076,[686653]=195.3084344400544,[686656]=113.24003123192058,[687020]=10.960674188584152,[687283]=53.79648848987351,[687287]=-71.4342091421264,[687300]=226.61733261729657,[687301]=107.53555970847985,[687302]=267.81325127156254,[687303]=89.03270900881616,[687305]=39.824942678883865,[702529]=68.73637421634265,[748523]=76.37314879629696,[748537]=43.06924435963859,[748842]=-73.49780342679219,[748843]=44.649092702091835,[748849]=-136.4466780599169,[748860]=-28.797281299070267,[748861]=-141.41828213784228,[748862]=44.595075161390724,[748864]=-650.5614572575934,[748866]=26.200686215216702,[748867]=8.605740682090673,[748915]=-13.666781725737298,[749184]=17.638062815840307,[749185]=91.24904054773899,[749490]=-25.0528753111345,[749491]=19.45249747943575,[749508]=48.84230289547163,[749509]=-8.900377260546513,[749510]=-129.11095644157078,[749511]=-140.7672691000925,[749512]=-127.06192204495392,[749566]=26.583600920509376,[764095]=31.391746262676385,[764719]=49.4974621878522,[764736]=36.809528003794554,[764737]=26.261869719903157,[764738]=-305.67938725745455,[764739]=27.903876537044663,[764740]=-29.939312771452297,[779617]=53.12730361902102,[779621]=44.5728693358526,[779634]=-45.200783667878895,[779635]=90.93261764879671,[779636]=-168.82000679813345,[779637]=139.57489287864362,[779638]=-46.88510313522237,[779639]=-187.02316516424855,[779905]=25.5813493220423,[779940]=-22.5108071038662,[779941]=-43.277953636445886,[779942]=-177.877795986307,[779943]=57.231495706723514,[779944]=68.44291909352798,[779958]=23.643456940421185,[779959]=-49.9095582630173,[779960]=217.70105469948587,[779961]=-38.441173595719036,[779962]=169.86900342160374,[779963]=8.217707521345645,[780013]=-131.123631072701,[780014]=-14.262134034868122,[780016]=-172.43274870338942,[780283]=5.528046545918139,[780588]=48.55363495085808,[780589]=38.112889352078525,[780590]=21.768803574497507,[780591]=-33.753271621071235,[780592]=10.147061049990619,[780593]=40.25015401857464,[780606]=59.302984093366675,[780607]=-46.998224199915995,[780608]=-130.1976812406027,[780609]=23.38768793828774,[780611]=-157.60743608109053,[795170]=-235.07984843044247,[795187]=-97.22309585770573,[795188]=-251.03115438742446,[795191]=91.37446507845885,[795817]=43.37069612542886,[795834]=-3.237386969083373,[795835]=-2.5633450856470246,[795836]=-208.49424428761867,[810726]=99.88570553510593,[810727]=86.15842258897997,[810728]=58.81825931038401,[810730]=15.956952795147956,[810733]=18.994360106253747,[810744]=-62.449091198758694,[810745]=37.08154224051405,[810746]=-68.82966373570113,[810747]=141.62773018265662,[810748]=219.6367820034726,[810749]=157.58043798813665,[811033]=-17.52165090518446,[811050]=46.91969933290002,[811051]=4.627049558464484,[811052]=18.505757206517064,[811053]=40.8409849326344,[811054]=19.669557267907877,[811055]=65.598815886066,[811056]=50.50143789444379,[811057]=13.622341357401687,[811058]=46.124452810680495,[811068]=26.898703351276986,[811069]=24.05387951286699,[811070]=-217.9911894204368,[811071]=-15.13722428472731,[811072]=-91.78727210715348,[811073]=-30.93712211547791,[811074]=5.543528300077824,[811075]=-35.11094963285268,[811077]=-99.541588731401,[811392]=60.55184288543836,[811393]=81.65112790696836,[811394]=113.52569955413261,[811698]=96.23321822388324,[811699]=11.607577897360585,[811700]=95.17543509738181,[811701]=85.20558866289639,[811702]=76.85173747993858,[811703]=28.502598616312877,[811704]=24.623167604003243,[811705]=81.27983108282486,[811707]=97.46447589354437,[811716]=16.08066245907152,[811717]=118.34723821246892,[811718]=-28.868579762728025,[811719]=117.57995862359572,[811720]=8.325816866849822,[811721]=3.085040568334499,[811722]=-251.99847310705036,[811723]=-191.61661217191144,[811724]=0.18099574001665752,[811771]=22.25394737314454,[826278]=20.53466891786201,[826279]=56.33285571892776,[826281]=47.17494535232066,[826297]=-72.07981380493796,[826303]=-279.3576171061935,[826354]=-10.424125140622847,[826926]=122.4727649316354,[826927]=126.00697013481987,[826928]=155.25723079810098,[826929]=49.55466515504624,[826944]=40.86594103895867,[826945]=127.39604317895657,[826946]=44.55956602530657,[826948]=-12.81051961995767,[826949]=34.03438564064281,[827003]=-7.997077164998363,[841807]=-0.7162106693532944,[841824]=41.08573299850184,[841825]=10.848471223571133,[841826]=227.3356554958727,[841827]=143.61820680598572,[841842]=6.086411754921505,[841843]=82.14790210214268,[841844]=5.636861838975342,[842134]=-0.93418705856519,[842148]=46.2284823391394,[842149]=9.270972254692998,[842152]=22.074401339124336,[842166]=-67.53938984949886,[842167]=-51.432867274762806,[842168]=-582.6082224256999,[842491]=10.116863552874777,[842796]=-123.44643891936704,[842797]=-93.89403563684395,[842798]=-226.4245109193735,[842814]=-76.5805314364756,[842815]=90.54957225789194,[842816]=55.1329354572608,[842817]=-1494.872305024219,[857377]=82.32989990923483,[857380]=87.16247429848222,[857394]=203.49516187532492,[857395]=-39.17475495310611,[857989]=71.3847057715165,[858042]=1.7576319653621162,[858043]=64.8851472459355,[872935]=126.97282337463712,[872941]=13.133207034520995,[872945]=15.811504879553663,[872952]=-76.63564064695001,[872953]=56.266074887550616,[872957]=-109.40576674085605,[873259]=31.4218542154306,[873265]=186.5441500001268,[873266]=17.990076637408215,[873268]=1.863262127173137,[873277]=90.34273977734387,[873281]=28.59775509289291,[873282]=58.36435318322165,[873283]=48.83530650575288,[873600]=51.810766851221956,[873601]=41.41458794274259,[873602]=-78.2328047573913,[873906]=90.72017670044644,[873907]=15.114912974986993,[873913]=29.73836415751268,[873925]=75.6870071383851,[873926]=143.5195182778992,[873928]=115.56582193977708,[873929]=59.072282162371344,[873930]=-199.11584565749317,[873931]=-74.69125507064663,[873932]=69.63771299871316,[873934]=-168.50812026734715,[873979]=40.570961004289515,[888505]=31.769267209105873,[888509]=34.64715603436309,[889135]=46.342497430139474,[889138]=38.62969690826762,[889152]=-3.14982582154796,[889153]=106.72026014452463,[889157]=42.057472529507976,[935466]=-45.2928646070509,[935467]=19.997332046697842,[935472]=-83.33106013046667,[935473]=-63.44516812997801,[935474]=-232.57724156292028,[935484]=-48.903293047028285,[935485]=48.09286704052778,[935486]=-66.67751991389106,[935487]=8.815570967758457,[935488]=6.8706528552050425,[935489]=-54.175045863328336,[935490]=-84.35272594552536,[935491]=-64.21100270774294,[935492]=-5.632219076011605,[935494]=-6.722401699983012,[935539]=-9.392830857066263,[935808]=-126.09455463664013,[935809]=-58.38910916469393,[936079]=3.4406624031588233,[936115]=17.203551359598467,[936132]=62.29546148743126,[936133]=54.22580555169065,[936134]=-379.8679714348473,[936136]=-861.9252627165564,[936139]=-110.85499336366013,[936187]=-0.34427433963672804,[950713]=13.389281771482,[951343]=-165.7572999878409,[951361]=47.175495280984265,[951363]=12.359248901430313,[966258]=4.112711292696454,[966259]=21.073250776576543,[966260]=68.57157878597107,[966312]=4.140140336666951,[966313]=3.3407050673978453,[966529]=4.369897273611054,[966564]=9.758522318562747,[966565]=21.96596302818696,[966566]=-99.20992893450246,[966568]=35.14508210184893,[966569]=15.393548888441503,[966582]=-20.37223056173949,[966583]=-17.936607206159323,[966584]=-65.77359587077014,[966585]=-85.86510405852863,[966586]=-39.48464613320757,[966587]=-72.2252931935351,[966618]=28.87525211744096,[966619]=24.14783640725304,[966636]=-16.03408039260087,[966637]=-24.032068190738986,[966641]=-27.53208859124112,[967212]=30.311726501964294,[967213]=-101.60677863788649,[967215]=7.08267848117157,[967216]=-16.389598320877425,[967217]=17.381864893520007,[967230]=-390.4630424953647,[967231]=-74.0356531742122,[967232]=-114.46998102397642,[967235]=-859.4893087558773,[967285]=-23.43357981897039,[981757]=4.194185507313541,[981792]=49.016374884700575,[981793]=18.712493310787046,[981794]=24.163844796730988,[981796]=37.811077983315,[981797]=29.31452091670694,[981810]=-32.17289981021069,[981811]=-303.86070823467196,[981812]=-94.84687135402028,[981814]=-83.89313918502711,[981846]=20.59237149657272,[981847]=17.151987196702038,[981864]=-47.52487986096107,[981865]=-36.19365075245542,[982440]=2.0961916080018823,[982441]=8.080239956249137,[982445]=-126.05029004888408,[982458]=-46.33575181888469,[982459]=36.504440994962614,[997368]=-34.628996430468334,[997369]=-56.3061598048978,[997370]=-393.2438054807746,[997371]=-620.2474106976324,[997372]=-25.361427736489006,[997373]=-377.7500581200524,[997374]=45.783181635126915,[997375]=38.872000096270376,[997376]=54.876841554674975,[997638]=-4.985676240554671,[997674]=-64.95836725802943,[997675]=-20.363393418365185,[997676]=-338.8005234270007,[997677]=3.3973255754961773,[997678]=-29.55523517541863,[997679]=24.04153888106024,[997680]=6.583145414031439,[997681]=17.565292570283795,[997683]=10.121170968999316,[997692]=53.75610718508187,[997693]=40.337999725207055,[997694]=-351.30243847280656,[997695]=16.766554949203222,[997696]=1.1600272168499046,[997697]=47.21456994956167,[997698]=-2.118001643777238,[997699]=21.280003262747712,[997701]=21.974788360062384,[997728]=10.57685723984643,[997729]=9.4727083472071,[997730]=19.52036939867819,[997746]=-88.23914953226183,[997747]=-55.18619452501244,[997748]=-0.43957416661415705,[997749]=0.9137137092052234,[997750]=10.677536127786638,[997752]=15.388480301818392,[997756]=12.711807475663987,[998016]=-165.81554286646724,[998018]=-1.1257113597547477,[998286]=4.854516515373925,[998287]=4.051190315251708,[998288]=5.911524673429475,[998292]=0.7431237264045925,[998293]=-1.7256425402907918,[998322]=29.757366403331595,[998323]=37.7564470340611,[998324]=23.835639647884737,[998325]=27.810441261056656,[998326]=14.847600961618658,[998327]=7.664739456222507,[998328]=-321.6946455526514,[998329]=-109.85482839624379,[998330]=-215.77509162121717,[998340]=33.57273910319901,[998341]=60.90436917931892,[998342]=-75.9166616957487,[998343]=45.71637945283833,[998344]=-6.77457045216018,[998345]=35.337898013134364,[998346]=-80.8647543782441,[998347]=-151.7770242898307,[998348]=-28.688892265526018,[998350]=-16.702250194867826,[998351]=-21.878300179924775,[1012902]=3.9455735227476065,[1012903]=62.579483927007274,[1012905]=24.41269897233238,[1012906]=-14.058785418456747,[1012920]=54.087711322854986,[1012921]=-23.26950267244529,[1012922]=-82.04825578804639,[1012923]=18.06404987745044,[1012975]=-62.434391845836934,[1013515]=5.496228375067813,[1013521]=6.698385645394606,[1013550]=45.6364694727422,[1013551]=16.076542783981473,[1013552]=-226.3034971508871,[1013555]=94.0187798707812,[1013556]=-156.12440195505485,[1013557]=108.06575426082574,[1013558]=127.94209506276573,[1013561]=-107.82478347271787,[1013568]=20.985365224840862,[1013569]=6.460455562591512,[1013570]=-81.38482789852065,[1013571]=2.546340384589718,[1013572]=72.30061869573214,[1013573]=9.519596018309468,[1013576]=10.92637735241124,[1028449]=38.74319856513455,[1028450]=-29.58450725036034,[1028466]=-226.17319275140673,[1028467]=-52.591262788740245,[1028468]=19.19697673580645,[1028470]=-378.71008226569023,[1028521]=5.103385258578585,[1028772]=-16.787784332942447,[1028773]=19.12777973037923,[1028774]=145.8427807544173,[1028777]=-112.07200993909747,[1028790]=-333.6064739414677,[1028791]=17.07943483399881,[1028793]=9.758265018968213,[1028794]=110.07234786515968,[1028795]=40.083530112487196,[1029115]=7.187968308821372,[1029421]=-141.32254114955308,[1029438]=-1.4556014687172043,[1029439]=-188.31470467058924,[1029443]=-47.654812153276495,[1044001]=-5.699279855836911,[1044002]=147.1872925006261,[1044018]=-644.193450243284,[1044019]=10.126787354943252,[1044020]=55.031798692060605,[1044648]=22.073053510654724,[1044649]=18.225064171382265,[1044653]=5.301919187596285,[1044670]=-62.66272319612861,[1059576]=-0.42871038092764024,[1059577]=0.4023986724683617,[1059578]=-90.2079066740193,[1059631]=6.004617237691512,[1059632]=8.952741358561912,[1059846]=27.258672432526534,[1059847]=22.64259518246735,[1059892]=-18.399093250954653,[1059901]=-0.5898276068394388,[1060225]=44.37801390766282,[1060283]=7.34395959044009,[1060530]=-14.254992536073662,[1060531]=-74.1659653971751,[1060535]=99.8757332786309,[1060548]=86.68176981468346,[1060549]=80.6923295047557,[1060555]=-261.8961889465371,[1075075]=38.46917985045936,[1075079]=32.06418413093076,[1075131]=46.01908530258859},{[10125]=12,[25353]=6,[26001]=6,[41220]=6,[41222]=6,[41223]=12,[41873]=6,[56451]=18,[56452]=6,[57099]=6,[64233]=12,[64881]=12,[71988]=36,[71991]=114,[71992]=6,[71993]=12,[71995]=6,[71997]=12,[72006]=6,[72007]=6,[72009]=6,[72312]=48,[72313]=12,[72315]=60,[72318]=6,[72319]=6,[72321]=6,[72333]=24,[72334]=6,[72654]=6,[72657]=54,[72816]=18,[72817]=12,[72818]=6,[72819]=24,[72969]=12,[72978]=6,[72981]=18,[87558]=6,[87560]=6,[87561]=36,[88206]=42,[88209]=12,[103107]=6,[103109]=6,[104076]=6,[104077]=6,[104079]=6,[119304]=12,[119307]=12,[134214]=6,[134215]=6,[134217]=6,[134544]=12,[134545]=12,[134546]=12,[134547]=12,[134865]=6,[134867]=6,[150414]=24,[150416]=6,[150417]=12,[196587]=18,[196749]=24,[197073]=6,[211994]=6,[227502]=6,[227504]=6,[227505]=42,[227520]=6,[227844]=6,[227846]=6,[227847]=18,[228169]=6,[228171]=12,[228173]=6,[243075]=6,[250854]=24,[250857]=12,[251505]=6,[258615]=12,[258620]=6,[258795]=12,[258936]=6,[258937]=6,[258939]=6,[258942]=12,[258943]=6,[258945]=12,[258954]=24,[258955]=6,[258957]=30,[258958]=6,[258959]=6,[258963]=6,[258965]=6,[258975]=6,[259269]=6,[259278]=24,[259281]=12,[259282]=6,[259443]=6,[259584]=24,[259585]=210,[259586]=102,[259587]=18,[259588]=6,[259589]=6,[259590]=6,[259593]=6,[259604]=6,[259605]=12,[274185]=12,[274832]=6,[274833]=36,[274835]=6,[290036]=6,[290037]=6,[290055]=12,[290056]=6,[290057]=6,[290379]=6,[290700]=12,[290703]=12,[305283]=6,[305932]=6,[313062]=6,[313065]=12,[320841]=6,[321151]=6,[321152]=6,[321162]=6,[321163]=6,[321165]=18,[321168]=12,[321169]=12,[321171]=12,[321800]=6,[321813]=6,[321815]=6,[336390]=6,[336393]=12,[337038]=48,[337039]=6,[337040]=6,[337041]=12,[383049]=6,[383211]=6,[383643]=6,[383694]=6,[383695]=12,[383696]=6,[383697]=12,[384020]=6,[414093]=6,[414129]=30,[414131]=6,[414309]=6,[414468]=6,[414470]=12,[414471]=12,[414489]=6,[414777]=36,[414778]=6,[414792]=36,[414793]=48,[414794]=24,[414795]=12,[414796]=6,[414797]=6,[415119]=6,[437478]=12,[437481]=6,[445237]=6,[445239]=12,[445254]=30,[445255]=18,[445256]=18,[445257]=12,[445259]=6,[445264]=6,[445398]=12,[445401]=12,[445416]=6,[445417]=6,[445418]=6,[445419]=12,[445422]=6,[445425]=6,[445530]=6,[445533]=6,[445560]=6,[445563]=6,[445566]=6,[445569]=12,[445578]=24,[445579]=72,[445580]=48,[445581]=30,[445582]=36,[445583]=18,[445584]=42,[445585]=36,[445586]=30,[445587]=18,[445588]=18,[445589]=6,[445884]=12,[445885]=12,[445886]=6,[445887]=18,[445889]=6,[445902]=12,[445903]=36,[445904]=24,[445905]=24,[445907]=6,[446064]=6,[446065]=6,[446067]=12,[446068]=6,[446209]=6,[446219]=6,[460755]=6,[460806]=6,[460809]=12,[476298]=6,[476301]=6,[476355]=24,[476676]=6,[476677]=12,[476679]=24,[476681]=6,[477003]=24,[491904]=12,[491905]=12,[491906]=6,[491907]=48,[491909]=6,[492555]=6,[507742]=6,[507777]=6,[507786]=6,[507787]=6,[507789]=6,[508281]=6,[508444]=6,[523014]=12,[523015]=6,[523016]=6,[523017]=12,[523663]=6,[523665]=6,[523666]=12,[561913]=36,[561916]=6,[561917]=6,[561949]=12,[562218]=60,[562219]=36,[562220]=6,[562221]=6,[562222]=6,[562225]=6,[562236]=24,[562237]=78,[562238]=18,[562239]=36,[562241]=18,[562543]=6,[562561]=48,[562563]=6,[562866]=6,[562867]=54,[562869]=6,[562871]=6,[562872]=6,[562873]=6,[562877]=6,[562885]=114,[562886]=12,[562887]=12,[562888]=6,[562889]=6,[562891]=6,[562939]=6,[577446]=6,[577447]=6,[577465]=6,[577466]=6,[577469]=6,[578095]=6,[578113]=30,[578117]=6,[578120]=6,[592992]=6,[593010]=12,[593011]=24,[593283]=6,[593298]=6,[593299]=6,[593300]=6,[593316]=24,[593317]=18,[593318]=18,[593319]=150,[593320]=6,[593321]=6,[593334]=6,[593335]=204,[593337]=6,[593338]=6,[593339]=12,[593389]=6,[593392]=6,[593641]=6,[593659]=42,[593964]=66,[593965]=18,[593968]=6,[593969]=6,[593982]=156,[593983]=18,[593984]=24,[608545]=12,[608547]=6,[608562]=12,[608563]=18,[608564]=6,[609211]=36,[609212]=6,[624103]=6,[624105]=12,[624107]=6,[624120]=18,[624121]=18,[624122]=102,[624123]=6,[624124]=6,[624125]=6,[624156]=6,[624157]=6,[624174]=6,[624390]=6,[624391]=6,[624408]=12,[624409]=6,[624426]=66,[624427]=24,[624428]=174,[624429]=30,[624430]=12,[624431]=6,[624432]=12,[624433]=12,[624434]=6,[624444]=162,[624445]=132,[624446]=66,[624447]=48,[624448]=48,[624449]=36,[624450]=6,[624451]=6,[624499]=6,[624501]=6,[624751]=18,[624754]=6,[624758]=6,[624768]=108,[624769]=18,[624770]=12,[624771]=6,[624772]=12,[624773]=12,[624807]=6,[624822]=6,[624826]=6,[625074]=6,[625075]=246,[625076]=18,[625077]=6,[625078]=24,[625079]=36,[625080]=6,[625081]=18,[625082]=6,[625092]=36,[625093]=126,[625094]=234,[625095]=12,[625096]=30,[625097]=30,[639655]=12,[639673]=42,[639676]=6,[640320]=30,[640321]=66,[640322]=24,[640324]=6,[640325]=6,[655201]=30,[655218]=18,[655219]=12,[655220]=6,[655223]=6,[655525]=30,[655528]=12,[655543]=12,[655867]=12,[656173]=6,[656190]=12,[656191]=18,[656192]=6,[670771]=6,[670772]=6,[671421]=12,[686328]=6,[686329]=30,[686635]=30,[686640]=6,[686641]=6,[686644]=6,[686652]=6,[686653]=6,[686656]=6,[687020]=6,[687283]=36,[687287]=6,[687300]=6,[687301]=36,[687302]=6,[687303]=6,[687305]=6,[702529]=6,[748523]=6,[748537]=6,[748842]=12,[748843]=18,[748849]=12,[748860]=54,[748861]=24,[748862]=6,[748864]=6,[748866]=6,[748867]=12,[748915]=6,[749184]=6,[749185]=24,[749490]=6,[749491]=12,[749508]=60,[749509]=24,[749510]=18,[749511]=18,[749512]=12,[749566]=6,[764095]=6,[764719]=12,[764736]=6,[764737]=18,[764738]=6,[764739]=6,[764740]=6,[779617]=6,[779621]=6,[779634]=12,[779635]=24,[779636]=6,[779637]=12,[779638]=12,[779639]=12,[779905]=12,[779940]=24,[779941]=48,[779942]=6,[779943]=6,[779944]=6,[779958]=18,[779959]=30,[779960]=24,[779961]=168,[779962]=12,[779963]=18,[780013]=6,[780014]=6,[780016]=6,[780283]=6,[780588]=18,[780589]=12,[780590]=96,[780591]=18,[780592]=6,[780593]=12,[780606]=18,[780607]=24,[780608]=24,[780609]=84,[780611]=12,[795170]=6,[795187]=30,[795188]=6,[795191]=6,[795817]=12,[795834]=12,[795835]=12,[795836]=18,[810726]=12,[810727]=18,[810728]=6,[810730]=6,[810733]=6,[810744]=18,[810745]=30,[810746]=24,[810747]=126,[810748]=24,[810749]=18,[811033]=6,[811050]=30,[811051]=12,[811052]=48,[811053]=132,[811054]=102,[811055]=66,[811056]=12,[811057]=42,[811058]=12,[811068]=240,[811069]=72,[811070]=60,[811071]=24,[811072]=36,[811073]=24,[811074]=6,[811075]=30,[811077]=12,[811392]=18,[811393]=24,[811394]=24,[811698]=72,[811699]=72,[811700]=78,[811701]=6,[811702]=6,[811703]=12,[811704]=6,[811705]=18,[811707]=6,[811716]=306,[811717]=132,[811718]=78,[811719]=24,[811720]=36,[811721]=24,[811722]=12,[811723]=12,[811724]=18,[811771]=6,[826278]=6,[826279]=12,[826281]=6,[826297]=24,[826303]=6,[826354]=6,[826926]=12,[826927]=24,[826928]=6,[826929]=6,[826944]=6,[826945]=90,[826946]=6,[826948]=6,[826949]=6,[827003]=6,[841807]=6,[841824]=42,[841825]=12,[841826]=12,[841827]=6,[841842]=6,[841843]=18,[841844]=18,[842134]=6,[842148]=48,[842149]=12,[842152]=6,[842166]=12,[842167]=12,[842168]=30,[842491]=24,[842796]=6,[842797]=6,[842798]=6,[842814]=6,[842815]=30,[842816]=6,[842817]=6,[857377]=12,[857380]=6,[857394]=6,[857395]=12,[857989]=6,[858042]=6,[858043]=12,[872935]=6,[872941]=6,[872945]=6,[872952]=12,[872953]=42,[872957]=6,[873259]=6,[873265]=12,[873266]=6,[873268]=6,[873277]=24,[873281]=6,[873282]=6,[873283]=6,[873600]=6,[873601]=24,[873602]=12,[873906]=6,[873907]=18,[873913]=6,[873925]=36,[873926]=18,[873928]=18,[873929]=6,[873930]=6,[873931]=6,[873932]=6,[873934]=12,[873979]=6,[888505]=12,[888509]=6,[889135]=6,[889138]=6,[889152]=6,[889153]=18,[889157]=6,[935466]=18,[935467]=12,[935472]=18,[935473]=18,[935474]=6,[935484]=12,[935485]=12,[935486]=36,[935487]=6,[935488]=6,[935489]=6,[935490]=12,[935491]=12,[935492]=6,[935494]=6,[935539]=6,[935808]=6,[935809]=12,[936079]=6,[936115]=12,[936132]=12,[936133]=12,[936134]=66,[936136]=6,[936139]=12,[936187]=12,[950713]=6,[951343]=6,[951361]=18,[951363]=6,[966258]=12,[966259]=18,[966260]=6,[966312]=6,[966313]=6,[966529]=18,[966564]=114,[966565]=12,[966566]=6,[966568]=12,[966569]=6,[966582]=12,[966583]=12,[966584]=42,[966585]=108,[966586]=30,[966587]=30,[966618]=6,[966619]=6,[966636]=6,[966637]=18,[966641]=6,[967212]=12,[967213]=24,[967215]=6,[967216]=18,[967217]=12,[967230]=30,[967231]=24,[967232]=6,[967235]=6,[967285]=6,[981757]=12,[981792]=18,[981793]=18,[981794]=12,[981796]=12,[981797]=6,[981810]=12,[981811]=30,[981812]=6,[981814]=12,[981846]=6,[981847]=6,[981864]=6,[981865]=6,[982440]=6,[982441]=12,[982445]=6,[982458]=48,[982459]=12,[997368]=24,[997369]=36,[997370]=30,[997371]=12,[997372]=12,[997373]=18,[997374]=6,[997375]=6,[997376]=6,[997638]=6,[997674]=48,[997675]=66,[997676]=24,[997677]=24,[997678]=42,[997679]=12,[997680]=12,[997681]=18,[997683]=12,[997692]=90,[997693]=54,[997694]=66,[997695]=24,[997696]=60,[997697]=36,[997698]=6,[997699]=18,[997701]=6,[997728]=6,[997729]=6,[997730]=12,[997746]=12,[997747]=24,[997748]=6,[997749]=6,[997750]=6,[997752]=6,[997756]=6,[998016]=6,[998018]=6,[998286]=6,[998287]=6,[998288]=6,[998292]=12,[998293]=18,[998322]=132,[998323]=42,[998324]=6,[998325]=6,[998326]=6,[998327]=12,[998328]=12,[998329]=18,[998330]=12,[998340]=198,[998341]=54,[998342]=54,[998343]=12,[998344]=18,[998345]=12,[998346]=12,[998347]=18,[998348]=6,[998350]=6,[998351]=6,[1012902]=18,[1012903]=42,[1012905]=6,[1012906]=6,[1012920]=24,[1012921]=24,[1012922]=60,[1012923]=6,[1012975]=6,[1013515]=6,[1013521]=6,[1013550]=12,[1013551]=18,[1013552]=6,[1013555]=12,[1013556]=6,[1013557]=6,[1013558]=6,[1013561]=6,[1013568]=36,[1013569]=18,[1013570]=18,[1013571]=54,[1013572]=24,[1013573]=6,[1013576]=6,[1028449]=18,[1028450]=6,[1028466]=18,[1028467]=72,[1028468]=12,[1028470]=6,[1028521]=6,[1028772]=18,[1028773]=24,[1028774]=12,[1028777]=6,[1028790]=18,[1028791]=36,[1028793]=12,[1028794]=18,[1028795]=12,[1029115]=12,[1029421]=12,[1029438]=30,[1029439]=42,[1029443]=6,[1044001]=6,[1044002]=6,[1044018]=6,[1044019]=12,[1044020]=6,[1044648]=6,[1044649]=6,[1044653]=6,[1044670]=6,[1059576]=18,[1059577]=30,[1059578]=12,[1059631]=6,[1059632]=6,[1059846]=6,[1059847]=6,[1059892]=6,[1059901]=12,[1060225]=6,[1060283]=6,[1060530]=12,[1060531]=18,[1060535]=6,[1060548]=12,[1060549]=18,[1060555]=6,[1075075]=6,[1075079]=6,[1075131]=6},7222773,0.15,0,0);

later_q_choose=context_q.choose;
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

local function mb_read(o,k){if(o==null)return null;try{return o[k];}catch(error){return null;}}
local function mb_num(o,k){local v=mb_read(o,k);return typeof v=="integer"||typeof v=="float"?v:0.0;}
local function mb_abs(x){return x<0?-x:x;}
local function mb_contact(p,e,target_vx){
    local total=0.0,ground=mb_read(p,"ground")==true,enemy_ground=mb_read(e,"ground")==true;
    foreach(t in [3,6,9,12,16]){
        local locked=t<4?t:4,free=t-locked;
        local px=mb_num(p,"x")+mb_num(p,"vx")*locked+target_vx*free;
        local py=mb_num(p,"y")+(ground?0:mb_num(p,"vy")*t+mb_num(p,"g")*t*t*0.5);
        local ex=mb_num(e,"x")+mb_num(e,"vx")*t;
        local ey=mb_num(e,"y")+(enemy_ground?0:mb_num(e,"vy")*t+mb_num(e,"g")*t*t*0.5);
        local distance=mb_abs(px-ex)+mb_abs(py-ey);
        if(distance<60)total+=(60-distance)/(13+t);
    }
    return total;
}
local function moving_boss_keys(p,e,planned,left,right,projectile_cost=null){
    if(mb_read(p,"enable_input")!=true || mb_num(p,"life")<=0 || mb_num(e,"life")<=0 ||
       (mb_abs(mb_num(e,"vx"))<2.0 && mb_abs(mb_num(e,"vy"))<2.0))return planned;
    if(planned!=null && planned.find("@TH175REC_STOP")!=null)return planned;
    // Keep a vertical graze already chosen by the contact-aware expert. This
    // residual compares horizontal alternatives and cannot replace that path.
    if(planned!=null && planned.find("Z")!=null &&
       (planned.find("UP")!=null || planned.find("DOWN")!=null))return planned;
    local direction=planned==null?0:(planned.find("RIGHT")!=null?1:0)-(planned.find("LEFT")!=null?1:0);
    local planned_speed=direction*(planned!=null && planned.find("Z")!=null?7.0:2.5);
    local current=mb_contact(p,e,direction==0?mb_num(p,"vx"):planned_speed);
    if(current<1.2)return planned;
    if(projectile_cost!=null)current+=projectile_cost(direction==0?mb_num(p,"vx"):planned_speed);
    local best=current,chosen=null;
    foreach(option in [[-6.8,"LEFT"],[6.8,"RIGHT"]]){
        local end=mb_num(p,"x")+option[0]*16;
        local score=mb_contact(p,e,option[0]);
        if(projectile_cost!=null)score+=projectile_cost(option[0]);
        if(end<left+28 || end>right-28)score+=3.0;
        if(score+0.45<best){best=score;chosen=option[1];}
    }
    if(chosen==null)return planned;
    local keys=[chosen,"Z"];
    if(planned!=null)foreach(key in planned)
        if(typeof key=="string" && key.find("@STAGE7 ")==0)keys.append(key);
    keys.append("@STAGE7 MOVING_BOSS risk="+current+" selected="+best+" vx="+mb_num(e,"vx"));
    return keys;
}

local toutetu_later_finish=make_campaign_finish("ending/toutetu");
local function before_prefix_tail(n){
    local keys=toutetu_later_base(n),notes=context_q.drain();
    if(notes.len()>0){keys=keys==null?[]:clone keys;foreach(note in notes)keys.append("@STAGE7 "+note);}
    local root=::getroottable(),c=naf_read(naf_read(root,"scene"),"contents"),s=naf_read(c,"story_event");
    local session=naf_read(naf_read(root,"lib"),"session_data"),obj=naf_read(naf_read(c,"battle_stage"),"obj");
    local p=naf_read(obj,"player"),e=naf_read(obj,"enemy"),w=naf_read(root,"world");
    if(naf_read(s,"player_char")=="toutetu" && ts8_stage(session)==8 && naf_num(s,"scene_id")==1){
        scan_projectiles(n,p,e,naf_num(p,"x"),naf_num(p,"y"));
        local projectiles=function(vx){return risk_components(n,naf_num(p,"x"),naf_num(p,"y"),[vx,naf_num(p,"vy")],naf_num(e,"x"),naf_num(e,"y"))[0];};
        local adjusted=("native_practice_variant" in this && this.native_practice_variant>=26)?keys:moving_boss_keys(p,e,keys,naf_num(w,"left"),naf_num(w,"right"),projectiles);
        if(adjusted!=keys && n%12!=0)adjusted.pop();keys=adjusted;
        if(n%12==0){
            keys=keys==null?[]:clone keys;
            keys.append("@STAGE7 T_LATER stage=8 class="+native_attack_class(e)+" edge="+native_arena_edge(p,w)+
                " hp="+naf_num(p,"life")+" enemy="+naf_num(e,"life")+" pm="+naf_read(p,"motion")+" em="+naf_read(e,"motion")+
                " count="+naf_num(e,"count")+" power="+naf_num(p,"power_charge")+" wet="+naf_num(p,"water_pre_charge")+
                " px="+naf_num(p,"x")+" py="+naf_num(p,"y")+" ex="+naf_num(e,"x")+" ey="+naf_num(e,"y"));
        }
    }
    return toutetu_later_finish(n,keys);
}

local function tail_read(o,k){if(o==null)return null;try{return o[k];}catch(error){return null;}}
local function tail_num(o,k){local v=tail_read(o,k);return typeof v=="integer"||typeof v=="float"?v:0;}
local function before_stage8_control(n){
    local keys=before_prefix_tail(n);
    if(practice_tail_checkpoint && n==162053){
        local root=::getroottable(),c=tail_read(tail_read(root,"scene"),"contents"),s=tail_read(c,"story_event");
        local session=tail_read(tail_read(root,"lib"),"session_data"),obj=tail_read(tail_read(c,"battle_stage"),"obj");
        local p=tail_read(obj,"player"),e=tail_read(obj,"enemy");
        if(tail_read(s,"player_char")!="toutetu" || ts8_stage(session)!=8 ||
           tail_num(s,"scene_id")!=1 || tail_read(p,"enable_input")!=true ||
           tail_num(p,"life")!=100 || tail_num(e,"life_max")!=200 || tail_num(e,"life")!=16)
            return ["@STAGE7 TAIL_CHECKPOINT_REJECT","@TH175REC_STOP"];
    }
    return keys;
}

local function ctrl_read(o,k,f=null){if(o==null)return f;try{local v=o[k];return v==null?f:v;}catch(error){return f;}}
local function ctrl_num(o,k,f=0){local v=ctrl_read(o,k,f);return typeof v=="integer"||typeof v=="float"?v:f;}
local function before_toutetu_poll_edge(n){
 local keys=before_stage8_control(n),root=::getroottable();
 local c=ctrl_read(ctrl_read(root,"scene"),"contents"),s=ctrl_read(c,"story_event");
 local session=ctrl_read(ctrl_read(root,"lib"),"session_data"),obj=ctrl_read(ctrl_read(c,"battle_stage"),"obj");
 local p=ctrl_read(obj,"player"),e=ctrl_read(obj,"enemy"),input=ctrl_read(p,"check_input");
 if(ctrl_read(s,"player_char")!="toutetu" || ts8_stage(session)!=8 || ctrl_num(s,"scene_id")!=1 || p==null)return keys;
 if(n>=162053+120 && n%12!=0)return keys;
 local mask=0;
 if(keys!=null)foreach(i,key in ["LEFT","RIGHT","UP","DOWN","Z","X","C"])if(keys.find(key)!=null)mask=mask|(1<<i);
 local out=keys==null?[]:clone keys;
 out.append("@STAGE7 T_CONTROL intent="+mask+" b1="+ctrl_num(input,"b1")+" b2="+ctrl_num(input,"b2")+" b3="+ctrl_num(input,"b3")+
  " free="+(ctrl_read(p,"state")==null)+" ground="+ctrl_read(p,"ground")+" cancel="+ctrl_num(p,"enable_cancel")+
  " graze="+ctrl_read(p,"is_graze")+" grazeTime="+ctrl_num(p,"graze_time")+" dash="+ctrl_num(p,"dash_limit")+" bonus="+ctrl_num(session,"air_graze")+
  " enabled="+ctrl_read(p,"enable_input")+" invincible="+ctrl_num(p,"invincible_time")+" motion="+ctrl_read(p,"motion")+
  " hp="+ctrl_num(p,"life")+" enemy="+ctrl_num(e,"life")+" wet="+ctrl_num(p,"water_pre_charge")+" power="+ctrl_num(p,"power_charge"));
 return out;
}

local native_poll_edges=make_toutetu_poll_edges();
local function course71_base(n){
 local keys=before_toutetu_poll_edge(n),root=::getroottable();
 local c=pe_read(pe_read(root,"scene"),"contents"),s=pe_read(c,"story_event"),session=pe_read(pe_read(root,"lib"),"session_data");
 local obj=pe_read(pe_read(c,"battle_stage"),"obj");
 if(pe_read(s,"player_char")!="toutetu" || ts8_stage(session)!=8 || pe_num(s,"scene_id")!=1)return keys;
 return native_poll_edges(n,pe_read(obj,"player"),keys,pe_num(session,"air_graze"),pe_num(pe_read(root,"_vpad1"),"button1"));
}

local course71_keys=[[37,90],[37,90],[37,90],[37,90],[37,90],[37,90],[37,90],[37,90],[37,90],[37,90],[37,90],[37,90],[37,90]];

local course71_stopped=false,course71_started=false;
function frame(n){
 if(course71_stopped)return ["@TH175REC_STOP"];
 if(n<7320)return ["@STAGE7 COURSE71_EARLY","@TH175REC_STOP"];
 if(n<7333)return clone course71_keys[n-7320];
 local root=::getroottable(),c=naf_read(naf_read(root,"scene"),"contents"),story=naf_read(c,"story_event");
 local objects=naf_read(naf_read(c,"battle_stage"),"obj"),p=naf_read(objects,"player"),e=naf_read(objects,"enemy");
 local session=naf_read(naf_read(root,"lib"),"session_data");
 if(!course71_started){
  if(n!=7333 || naf_read(story,"event_id")!="toutetu_stage8" || naf_read(story,"player_char")!="toutetu" ||
     naf_num(p,"life")!=80 || naf_num(e,"life")!=11 || naf_num(e,"life_max")!=200 ||
     naf_num(p,"water_pre_charge")!=470 || naf_num(p,"power_stock")!=0 || naf_num(p,"power_charge")!=0 ||
     naf_read(session,"difficulty_name")!="easy")return ["@STAGE7 COURSE71_CHECKPOINT_REJECT","@TH175REC_STOP"];
  course71_started=true;
 }
 local keys=course71_base(162413+n-7333);
 keys=keys==null?[]:clone keys;
 if(n==7333)keys.append("@STAGE7 COURSE71_BEGIN hp=80 enemy=11 wet=470 stock=0 virtual=162413");
 if(role_practice_phase>=2 && naf_num(p,"life")>0){
  local out=[];foreach(k in keys)if(typeof k=="string" && k.find("@STAGE7 ")==0)out.append(k);
  out.append("@STAGE7 COURSE71_END phase="+role_practice_phase+" hp="+naf_num(p,"life")+" enemy="+naf_num(e,"life")+
   " stock="+naf_num(p,"power_stock")+" chain="+naf_num(p,"chain_max"));
  out.append("@TH175REC_STOP");course71_stopped=true;return out;
 }
 return keys;
}
