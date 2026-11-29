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
local prefix_tail_first=true;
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


local role_practice_variants=[34, 35, 34, 13, 26, 27];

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
        if(role_practice_continue!=current){role_practice_continue=current;role_practice_phase=0;prefix_tail_first=false;role_practice_max=-1;}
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
        state=state*2+(num(p,"life")<70?1:0);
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
        local course_frame=n-163973+9360;
        local course_done=phase>=3;
        local course_pass=course_done && hp>=60;
        local cleared_target=3>0 && old_n>=0 && ((phase==old_phase && phase+1>=3 && enemy<=0 && old_enemy>0) || (old_phase<3 && phase>=3));
        local active=!course_done && (3<=0 || phase<3) && read(p,"enable_input")==true && read(story,"scene_id")==1 && maximum>1 && hp>0 && enemy>0 && phase>=minimum_phase;
        local terminal=course_done || cleared_target || hp<=0 || maximum<=1 || enemy<=0 || phase<old_phase || n<old_n;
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
                if(enemy<=0 && old_enemy>0 && hp>0){reward+=100.0+hp*8.0;if(3>0 && phase+1>=3)reward+=(hp>=60 && num(p,"power_stock")>=1000?400.0+hp*4.0:-800.0);}
            }else if(phase>old_phase && hp>0){reward+=100.0+hp*8.0;if(3>0 && old_phase<3 && phase>=3)reward+=(hp>=60 && num(p,"power_stock")>=1000?400.0+hp*4.0:-800.0);}
            if(hp<=0)reward-=2000.0;
            if(course_done && 60>0 && hp<60 && !cleared_target)reward-=800.0;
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

local context_q=make_native_q_v2([34, 35, 32, 13, 26, 27],{[1127616]=-47.616069936641644,[1127617]=-11.53502302941785,[1127618]=-69.86395418792331,[1127620]=-28.908732698842265,[1127621]=-57.494973049544,[1127780]=-78.04309882227412,[1127940]=-136.23278635779891,[1127941]=-59.61689450413691,[1127948]=-429.93374735376176,[1127950]=-304.532567920051,[1129562]=-187.69142320457706,[1129565]=-28.957569807141333,[1129568]=-1134.8388347534712,[1129722]=-0.40545139086377174,[1129884]=-105.06392365988184,[1129885]=-51.74721099451004,[1129886]=-274.25687789421943,[1129887]=-199.01816001789152,[1129889]=-79.95151297065385,[1129890]=-157.37172518338167,[1130370]=-72.64232190853727,[1130374]=-157.50934380898852,[1130532]=-1135.718943592352,[1130533]=-168.4560089889569,[1130534]=-700.0345630825547,[1130535]=-178.21531008947125,[1130536]=-423.6279156621471,[1143823]=-19.520916640410828,[1158714]=-57.09523425866592,[1158715]=-53.16702392681991,[1158716]=-85.92365519058067,[1158717]=-44.9767720251523,[1158718]=-42.02275938242569,[1158719]=-44.795026127789285,[1158876]=-109.11214046847982,[1158877]=-141.5234030060111,[1158878]=-89.85936788359008,[1158879]=-154.82026708578255,[1158880]=-118.72594755136025,[1158881]=-88.21431373446632,[1159038]=-169.945615471981,[1159039]=-314.16047959374487,[1159040]=-288.78747583346177,[1159041]=-197.73868515971122,[1159042]=-264.0130904424428,[1159043]=-172.35932523413106,[1159686]=-125.54631406165053,[1159687]=-117.17490468079151,[1159688]=-222.7373074387415,[1159689]=-420.95150208637466,[1159690]=-105.91788421818472,[1159691]=-255.3588398103685,[1160658]=-26.89146347000277,[1160659]=-1.6397789681452664,[1160660]=-95.11691958987647,[1160661]=-29.775757050189966,[1160662]=-176.02579805565608,[1160663]=-103.41741922427393,[1160820]=-15.860735562937881,[1160821]=-12.157090016976449,[1160822]=-351.61977369707205,[1160823]=-147.72760760073342,[1160824]=-343.5357729421414,[1160982]=-221.3638985851328,[1160983]=-152.90759189954875,[1160984]=-560.0742413340416,[1160985]=-164.1545038367633,[1160986]=-271.238952852264,[1160987]=-256.85183151761737,[1161306]=-55.04274558020555,[1161307]=-573.576023332736,[1161308]=-865.3829341550083,[1161309]=-276.56637293827157,[1161310]=-28.23809036800698,[1161311]=-321.4477524109789,[1161468]=-119.78184335295627,[1161469]=-145.82791687419873,[1161471]=-0.2271724940877166,[1161630]=-163.19138869991073,[1161631]=-168.05668662622438,[1161632]=-170.71604243754126,[1161633]=-119.8434849476471,[1161634]=-35.200065516071334,[1161635]=-207.65617055997666,[1174266]=-108.30870254436618,[1174267]=-240.03693257117837,[1174268]=-778.0173273337773,[1174269]=-212.5237006498595,[1174270]=-259.4698362084065,[1174271]=-378.63899963460943,[1174916]=-24.05235999153651,[1174918]=-46.65592664107974,[1174919]=-61.25394164728432,[1176210]=-394.79542195217704,[1176211]=-225.718810245584,[1176212]=-334.99846877108314,[1176213]=-436.125998104019,[1176214]=-134.51625924483204,[1176215]=-275.9424568912251,[1176858]=-107.29753919310077,[1176859]=-208.4840185538913,[1176860]=-198.09903923013252,[1176862]=-81.65969221757993,[1189824]=-156.76882461589014,[1189825]=-29.883677287248766,[1189826]=-74.59365607387106,[1189827]=-37.777216098913804,[1189828]=-38.813241257525036,[1189829]=-54.01664243011545,[1189830]=-75.3391330805075,[1189833]=-54.87654963244475,[1189986]=-74.55815817729761,[1189987]=-83.41068678895691,[1189988]=-284.30210605249624,[1189989]=-114.29722475880621,[1189990]=-146.03856863536095,[1189991]=-84.10339989511773,[1189992]=-203.0130595400842,[1189993]=-266.9870112512376,[1189994]=-351.16326350275517,[1189995]=-196.30399240003877,[1189996]=-111.0440617463684,[1189997]=-190.21168757931142,[1190148]=-307.5909504092576,[1190149]=-189.900858972351,[1190150]=-105.45604240643614,[1190151]=-92.08794514152267,[1190152]=-338.3454995727573,[1190153]=-99.76699395262584,[1190154]=-133.653193701173,[1190155]=-249.50896325223653,[1190156]=-123.45883415118043,[1190157]=-76.58610470285947,[1190158]=-451.133548898575,[1190159]=-138.4116395032048,[1190472]=-127.79523196563824,[1190473]=-15.102329884197674,[1190474]=-144.26056906855155,[1190475]=-146.4093894128926,[1190476]=-246.90259609382252,[1190477]=-18.41957774038592,[1190796]=-235.48311204716916,[1190797]=-196.7801916902495,[1190798]=-404.42275560056055,[1190799]=-179.6038915944663,[1190800]=-228.76551679783842,[1190801]=-209.31104641365204,[1190802]=-36.21864725323238,[1190803]=-170.21531806661503,[1190804]=-219.51589948950144,[1190805]=-429.7362754294942,[1190806]=-286.99542277953543,[1190807]=-27.629102901600273,[1191768]=-36.9772515939721,[1191769]=-17.51707692163317,[1191770]=-57.97070638331844,[1191771]=-116.64151340018532,[1191772]=8.76365731395115,[1191773]=-49.13266560944006,[1191774]=-44.422744103219955,[1191775]=-3.3997350873588115,[1191776]=-38.78698246362639,[1191779]=-73.16797280636344,[1191930]=-169.384223955243,[1191931]=-96.75631299481344,[1191932]=-188.3777407649037,[1192092]=-117.6194725244685,[1192093]=-128.0721632588045,[1192094]=-294.28795879039325,[1192095]=-134.9981468715591,[1192096]=-128.88526943186764,[1192097]=-161.01036868892984,[1192098]=20.187825918691562,[1192099]=-42.39408412659306,[1192100]=-55.67138636971328,[1192101]=-221.23674337883415,[1192102]=-47.39723705528876,[1192103]=-110.02469345662087,[1192416]=-889.618721168328,[1192417]=-782.1631708474454,[1192418]=-1029.9446325363128,[1192419]=-141.7326699592725,[1192420]=-35.53164749476456,[1192421]=-33.72656611426085,[1192422]=-66.74443309058643,[1192425]=-1029.412822425737,[1192578]=-178.5694292401502,[1192579]=-56.37363269697385,[1192580]=-1495.0965311985938,[1192581]=-69.31753874296754,[1192586]=-132.2207451348226,[1192740]=-101.13191337974686,[1192741]=-138.34151978605766,[1192742]=-285.33166895570645,[1192743]=-183.11381777114826,[1192744]=-176.70262485409916,[1192745]=-195.61203410550962,[1192746]=-450.58122379855445,[1192747]=-310.64777380706914,[1192748]=-91.19362469921764,[1192749]=-69.96422798394553,[1192750]=-81.44996559636208,[1192751]=-94.85601635092264,[1205376]=-249.24920135503893,[1205377]=-28.03645237698827,[1205378]=-152.38991988140359,[1205379]=-156.3474606086822,[1205380]=-326.9305837544415,[1205381]=-90.44203762690438,[1205382]=-198.8558756914251,[1205386]=-151.20520758360806,[1206024]=-28.742287609420362,[1206025]=-377.2506938516591,[1206026]=-376.6708182319422,[1206027]=-133.59216705884603,[1206028]=-311.2595289210073,[1206029]=-54.8309248882539,[1206032]=-24.913391334855618,[1207320]=-200.57057777249727,[1207321]=-365.13107565003446,[1207322]=-181.69463930958193,[1207323]=-344.67552715792056,[1207324]=-414.5583660124972,[1207325]=-156.8145614898185,[1207326]=-11.761220667664336,[1207328]=-55.662540810748006,[1207968]=-374.95498949789277,[1207969]=-300.15383425358925,[1207970]=-656.5313453425935,[1207971]=-412.71778866636777,[1207972]=-105.0916106309118,[1207973]=-338.9465030067185,[1207974]=-9.013269765549895,[1221246]=-91.53774194776244,[1221247]=-158.13343502339572,[1221248]=-207.2982839440463,[1221249]=-47.45347796164301,[1221250]=-96.00332384908468,[1222866]=-5.298698825759437,[1222867]=-111.62433510957781,[1222868]=-144.03594571296347,[1222869]=-233.68892184819987,[1222870]=-77.32833602785473,[1222871]=12.994228260148162,[1223190]=-270.5819169843188,[1223191]=-85.84572486584993,[1223192]=-324.83588244466216,[1223193]=-172.9347613309611,[1223194]=-172.3444680253159,[1223195]=-232.25059813909598,[1223518]=-9.136918681843268,[1223676]=-317.6945614433057,[1223838]=-137.06779279664264,[1223839]=-47.42306374711056,[1223840]=-55.07320920701141,[1223841]=-206.65113626252773,[1223842]=-177.85726963482165,[1223843]=-104.28508495627175,[1238418]=-220.537827894012,[1238419]=-63.271867084861434,[1238420]=-136.66777086843516,[1238421]=-48.686531007380104,[1239066]=-237.05800577182347,[1239067]=-34.29769882401622,[1239068]=-9.323777130698035,[1239071]=-180.27764681740922,[1252032]=-28.083729607893574,[1252033]=-21.00256197591628,[1252034]=-51.521331417666914,[1252035]=-21.995462273291995,[1252036]=-7.439044363089204,[1252037]=-16.28305225154525,[1252038]=-43.866172022648946,[1252039]=-30.971281457611774,[1252040]=-35.16347759257838,[1252041]=-31.58320628243189,[1252194]=-80.11133374901466,[1252195]=-83.80233015385282,[1252196]=-60.76846425518965,[1252197]=-78.17706915996676,[1252198]=-25.57613712360469,[1252199]=-47.146725162279296,[1252205]=-101.49452461124518,[1252356]=-150.7113060846899,[1252357]=-80.40024323645139,[1252358]=-95.67974565411973,[1252359]=-143.74701437086895,[1252360]=-133.80161802872362,[1252361]=-144.0399002146935,[1252362]=-133.48805931228807,[1252366]=-117.09729965519492,[1252367]=-108.48640042309113,[1253004]=-138.28773713668105,[1253005]=-170.30878037625374,[1253006]=-159.27623640596593,[1253007]=-352.2504730605221,[1253008]=-343.8065393170239,[1253009]=-291.67345332403727,[1253013]=-75.17824354879284,[1253015]=-67.83527015908966,[1253976]=-17.065971710004398,[1253977]=5.3729505223025065,[1253978]=-657.0248910571019,[1253979]=-476.44819872229175,[1253980]=-782.6124449296078,[1253981]=5.949580458576685,[1253982]=-37.58384717778392,[1254138]=-59.233427636213534,[1254139]=-104.50883380646329,[1254140]=-323.461876852602,[1254300]=-77.60292086375676,[1254301]=-137.93556415209272,[1254302]=-373.1148323241029,[1254303]=-139.3963346087159,[1254304]=-396.08338652428523,[1254305]=-206.80858040574174,[1254306]=34.95492914520774,[1254307]=-29.9838649503229,[1254308]=-103.46212060708987,[1254309]=-242.37801010116206,[1254311]=59.83237405182834,[1254624]=-1029.3356241838794,[1254625]=4.5450828076018865,[1254786]=-857.0721732888575,[1254787]=-1127.6281989878062,[1254788]=-295.58513314210865,[1254789]=-224.71944324612755,[1254790]=-170.86151892518197,[1254948]=-291.7258313304908,[1254949]=-181.11047483130116,[1254950]=-659.349854869982,[1254951]=-365.16251681659753,[1254952]=-1029.39566726088,[1254953]=-95.7408749033508,[1267586]=-510.04159568644684,[1267588]=-114.99069982166714,[1268242]=-261.55412320171064,[1269528]=-37.294428242218295,[1269529]=-64.25427579869367,[1269530]=-107.01419518338524,[1269532]=-406.6412149983138,[1269533]=-546.0796747465874,[1269538]=-782.4566760327039,[1270176]=-37.06025009343323,[1270177]=-9.796580635672543,[1270179]=-27.57148163516323,[1270180]=-20.809446188015542,[1270182]=-21.36156505021534,[1270183]=-28.008977621171503,[1270186]=-16.30953149628866,[1270187]=-1029.412822425737,[1314520]=-47.783395047951004,[1314566]=-76.27851480689057,[1314567]=-88.70070164236355,[1316184]=-76.80113888204552,[1316185]=-89.21403894026936,[1316347]=-20.733953386571343,[1316454]=-170.64698420608767,[1316508]=-69.2486556566615,[1316514]=-601.9312227405462,[1316518]=-457.5706602719587,[1316778]=-10.328523897337718,[1316994]=-23.58198327103801,[1317102]=-480.045391312989,[1317105]=-156.2040663262754,[1317107]=-337.7148068995252,[1317156]=-885.9206572399552,[1317159]=-139.19942425836277,[1345338]=-18.229368489062132,[1345339]=-9.251001584938123,[1345340]=-20.484572111204855,[1345341]=-21.088837005665514,[1345342]=-12.345652831381237,[1345343]=-21.829310191463208,[1345446]=-167.13666060241286,[1345448]=-178.0318222344784,[1345500]=-72.83290451819995,[1345501]=-65.56931221779188,[1345502]=-118.15984707160521,[1345503]=-87.9114283978572,[1345504]=-64.94807829129122,[1345505]=-132.47464661196344,[1345609]=-62.15988832440099,[1345612]=-89.70763778772758,[1345662]=-65.2872583465643,[1345663]=-126.6916329666731,[1345664]=-478.8038578381705,[1345665]=-83.74855422398592,[1345666]=-128.95388516092,[1345667]=-204.18469482420602,[1346256]=-76.68607322840124,[1346257]=-229.08046330305717,[1346258]=-301.32331742754235,[1346259]=-117.90092999813675,[1346261]=-154.99736711709613,[1346310]=-277.9322331733242,[1346311]=-190.92600253892869,[1346312]=-258.22664375108303,[1346313]=-86.8683439773927,[1346314]=-155.9450982839361,[1346315]=-75.57352339610348,[1347228]=-1.1898233683158241,[1347282]=-14.066420501474528,[1347283]=-86.903351463458,[1347284]=-94.93678225220039,[1347285]=-221.68478632126067,[1347286]=-64.87480633716831,[1347336]=-38.40796696886546,[1347444]=-221.5056730392459,[1347552]=-511.7967146709669,[1347555]=-288.82424403337916,[1347556]=-452.07019407738693,[1347606]=-246.21844145793844,[1347607]=-520.2783430656439,[1347608]=-444.12943545102917,[1347609]=-501.82600770126226,[1347610]=-175.314010030571,[1347611]=-116.15608371124189,[1347930]=0.2789192162584211,[1347931]=-4.837038899213464,[1347932]=-1134.6495640354324,[1348092]=-6.0093839667581594,[1348093]=-7.771648654755922,[1348200]=-337.7326087712214,[1348201]=-86.50976163386346,[1348202]=-1022.9385829354155,[1348203]=-498.0502400935772,[1348204]=-407.98173548516496,[1348205]=-270.2543860857541,[1348254]=-122.34313255956886,[1348255]=-118.4314039577896,[1348256]=-51.259994212919935,[1348257]=-111.61714201098287,[1348259]=-95.06568521557173,[1360890]=-37.29009033016425,[1360893]=-41.47353292267011,[1360894]=-34.40823125385668,[1362781]=-55.92014047138194,[1362784]=-0.6315933074535176,[1362834]=-161.06409230011445,[1362835]=-428.9350611935726,[1362836]=-188.96072820426465,[1362837]=-30.23077386803939,[1362838]=-114.72521306305927,[1362839]=-200.0781640283971,[1363428]=-83.35091548355469,[1363432]=-636.9379053692285,[1363482]=-207.7681417537791,[1363483]=-274.53494663115805,[1363484]=-178.28372635353912,[1363485]=-78.02627025309158,[1363486]=-158.01749384362887,[1363487]=-246.16580701602533,[1376394]=-53.674132342370605,[1376395]=-40.867082638326664,[1376396]=-70.5255135319021,[1376399]=-11.368529772983006,[1376448]=-49.02721558454797,[1376449]=-25.48515369679951,[1376450]=-58.14192157361783,[1376451]=-21.779129536141454,[1376452]=-23.809622721040373,[1376453]=-58.810012792210685,[1376556]=-301.90855201467565,[1376557]=-345.43423178411746,[1376558]=-405.658919746155,[1376559]=-158.193105524192,[1376560]=-233.30435022135666,[1376561]=-256.70016949455504,[1376562]=-115.35766046791188,[1376563]=-121.3928333820848,[1376564]=-157.0787234578928,[1376565]=-177.11312595732758,[1376566]=-87.78538438643638,[1376610]=-87.92762607348813,[1376611]=-94.48813471451166,[1376612]=-113.36909655866205,[1376613]=-103.41732904821568,[1376614]=-104.16609527627713,[1376615]=-70.29501391502657,[1376616]=-77.21058076267136,[1376617]=-44.993878839605216,[1376618]=-232.23968768864847,[1376620]=-112.6754417278183,[1376621]=-58.75478343775523,[1376718]=-403.68088572127243,[1376719]=-152.71484968655216,[1376720]=-454.1567138672437,[1376721]=-306.9004041373108,[1376722]=-325.5372278910597,[1376723]=-106.43513158789261,[1376724]=-232.95343737374517,[1376728]=-76.43078929023753,[1376772]=-156.30119553602285,[1376773]=-112.28547279481833,[1376774]=-384.31178105147325,[1376775]=-152.85221408744718,[1376776]=-207.71245573275348,[1376777]=-99.2241731397082,[1376778]=-84.48613033098195,[1376779]=-115.27477328683972,[1376780]=-165.38457840805842,[1376781]=-340.8131060432635,[1376782]=-88.96179232599583,[1376783]=-200.27515677182186,[1377096]=-187.12086264919404,[1377366]=-193.82244200312937,[1377367]=-131.2502033441967,[1377368]=-386.70190555720836,[1377369]=-181.1869227849146,[1377370]=-81.69534059452513,[1377371]=-92.81048872485489,[1377372]=-45.78841773210349,[1377373]=-248.0746672394838,[1377376]=-327.6739636918373,[1377420]=-124.07069095373105,[1377421]=-125.76485594528116,[1377422]=-326.6044263620149,[1377423]=-126.89015759141097,[1377424]=-256.0847704011734,[1377425]=-344.04483367485125,[1377426]=-59.931901873817914,[1377427]=-57.538808770182314,[1377428]=-78.15801547795044,[1378339]=-2.5663586685772537,[1378340]=-57.366313528223294,[1378348]=-3.2413522097810445,[1378392]=-721.0237127408067,[1378393]=-4.671276309581479,[1378394]=-166.7110448412821,[1378395]=-116.1846784394942,[1378396]=-196.94655179839341,[1378397]=-17.26905009184127,[1378398]=-101.2767073488622,[1378399]=-9.33374181961712,[1378400]=-35.64132709009321,[1378401]=-75.03756875236795,[1378450]=22.937467704366888,[1378554]=-39.310479044698454,[1378555]=-137.01642534518302,[1378556]=-383.2654553617484,[1378557]=-138.57186470546543,[1378558]=-188.0071999428601,[1378559]=-14.4090709902868,[1378662]=-1.1550082214933848,[1378663]=-1.428423247407294,[1378664]=-1.3843121478285865,[1378666]=-0.980737237478632,[1378716]=-520.2913013539226,[1378717]=-778.937485630272,[1378718]=-281.6608425211571,[1378719]=-168.5147597850819,[1378720]=-186.8406646270335,[1378721]=-197.5554237147788,[1378722]=-410.63535694325225,[1378723]=-95.95285953514576,[1378724]=-393.3794451280112,[1378725]=-766.511927701416,[1378726]=-386.82627378168394,[1378727]=-229.36142704425322,[1378770]=-49.42970496196843,[1378986]=-4.563341601381783,[1378989]=-12.488046392629208,[1379040]=-1028.3592937315443,[1379041]=-24.37986725250598,[1379042]=-233.50081096019213,[1379043]=-29.205548400337882,[1379044]=-563.5872845264256,[1379045]=-129.23487484576847,[1379046]=-5.57232781590369,[1379047]=-4.337900129230464,[1379148]=-97.34094123183645,[1379149]=-127.98184101804138,[1379202]=-142.18314878994218,[1379203]=-74.04039698398708,[1379310]=-210.52889872942163,[1379311]=-181.83329572979756,[1379312]=-767.9604920200225,[1379313]=-54.052836841844325,[1379314]=-164.9609346691701,[1379315]=-740.518901990132,[1379316]=-118.00429766531775,[1379317]=-260.89135454276544,[1379318]=-342.57834793709196,[1379319]=-44.71994073094983,[1379320]=-151.57536668394255,[1379321]=-108.34715827579325,[1379364]=-304.06865102016644,[1379365]=-212.25144111476945,[1379366]=-925.8055954171712,[1379367]=-135.8146816376191,[1379368]=-163.6825037303007,[1379369]=-238.3486686368391,[1379370]=-75.69369283903173,[1379371]=-1135.6810894487442,[1379372]=-22.393519086386444,[1379373]=-77.17779772495079,[1379418]=-94.54079961788956,[1392000]=-24.061859540817835,[1392001]=-147.94161573142898,[1392002]=-104.08361241294449,[1392003]=-0.6058187393820033,[1392005]=13.468804997007771,[1392595]=-203.5434035121335,[1392596]=-431.46988021129187,[1392599]=-267.31215291029076,[1392648]=-46.46407639247039,[1392653]=-308.3430049675449,[1393900]=-63.42143782562657,[1393944]=-240.22931392504452,[1393945]=-471.3353285556857,[1393946]=-348.82033145015953,[1393947]=-219.16052958650198,[1393948]=-117.6765650323621,[1393949]=-413.6766728174256,[1393950]=-85.00755621955885,[1393951]=-124.72963752250044,[1393952]=-1099.2850849583597,[1393953]=-65.11592560347354,[1393955]=-5.3376106388816185,[1394538]=-170.96604962534335,[1394539]=-863.0375129677251,[1394540]=-163.75668524398222,[1394541]=-100.58838302494351,[1394542]=-333.44718366786793,[1394543]=-1135.6526988410383,[1394544]=-31.233402247213963,[1394545]=-23.81212776600761,[1394546]=-40.99823709090653,[1394548]=-48.2750348056012,[1394592]=-82.69749530859661,[1394593]=-54.53574152653833,[1394594]=-100.13808214543825,[1394595]=5.581808050817662,[1394596]=-186.5093185646374,[1394597]=-85.85871544185215,[1394598]=-66.95200506145662,[1394599]=-115.60049605360764,[1394600]=-325.10572744664404,[1394601]=-83.06891748070781,[1394602]=-122.70983155567858,[1407546]=-11.035569289242575,[1407547]=0.8473000236536072,[1407548]=-18.92118359976684,[1407549]=0.22466632227164918,[1407550]=-4.732247469093832,[1407551]=-17.12148110106727,[1407870]=-91.66220109746688,[1407871]=-71.76983502116133,[1409436]=-3.542881675175155,[1409490]=-22.073627431749824,[1409491]=-5.328322498022748,[1409495]=-75.6956347807352,[1409652]=12.20244603785031,[1409706]=-45.214927975499265,[1409814]=-183.23236015300634,[1409815]=-152.57779638344283,[1409816]=-327.0514258670512,[1409817]=-74.9490195142177,[1409818]=-92.53771244417149,[1409819]=-80.725501403208,[1409868]=-59.468740080221075,[1410084]=-2.1779144778811697,[1410085]=-2.767332131258118,[1410138]=-53.98494203078295,[1410139]=-14.060853760791332,[1410300]=-81.08115483168285,[1410356]=-747.844119579375,[1410408]=-1.3847757610429139,[1410409]=-1.7237285564709388,[1410462]=-124.97284978914152,[1410463]=-62.951442785226064,[1425042]=-234.69600102606063,[1425043]=-90.23520565681285,[1425045]=-186.84994249327897,[1425046]=-67.8465164775847,[1425690]=85.02627499652743,[1438656]=-40.47965197849389,[1438657]=-30.0367888504541,[1438658]=-58.2145651603876,[1438659]=-64.16581699203563,[1438660]=-33.98062729347541,[1438661]=-40.76991587022067,[1438662]=-39.74109858290513,[1438663]=-52.155483676001936,[1438664]=-82.59477404482095,[1438818]=-229.98357954965905,[1438819]=-124.68228011867001,[1438820]=-139.55484785872184,[1438821]=-285.6854133157323,[1438822]=-114.53968106637808,[1438823]=-168.7690736101202,[1438824]=-102.09694916192846,[1438825]=-121.3255564166291,[1438826]=-120.39100224765704,[1438827]=-203.46216695804608,[1438828]=-78.33993103435718,[1438980]=-211.55200948067497,[1438981]=-331.0993182661184,[1438982]=-445.0835760069968,[1438983]=-139.02347115934785,[1438984]=-168.05733953103797,[1438985]=-186.027843444087,[1438986]=-68.56920495244572,[1438987]=-302.1551303989873,[1438988]=-301.79513423747613,[1438990]=-63.952843189629625,[1438991]=-243.81469954597452,[1439574]=-79.29110662039466,[1439578]=-60.79305114207551,[1439579]=-109.16913240113554,[1439583]=-457.5795227021659,[1439628]=-264.40264255807534,[1439629]=-141.97916045743,[1439630]=-145.84018045425705,[1439631]=-122.66792896193694,[1439632]=-460.7872961704073,[1439633]=-113.10115936501766,[1439637]=-347.7888278613518,[1439639]=-185.83098176551619,[1440546]=-5.90605203060103,[1440547]=-2.272254731599904,[1440552]=-3.3400070622536795,[1440553]=-2.855170261152646,[1440601]=10.567365983785827,[1440602]=-49.50201111134412,[1440603]=-41.86329568585649,[1440604]=-21.88671767146098,[1440606]=-55.68240139096122,[1440607]=-23.861265244049413,[1440608]=-31.246977385823794,[1440654]=-266.0957799708681,[1440655]=-22.301786468453123,[1440656]=-29.246111066221214,[1440762]=-30.109566742548953,[1440763]=-185.24505454170117,[1440764]=-243.6451480047055,[1440765]=-23.415080834912782,[1440871]=-1.7440687608732033,[1440876]=-453.4743621623266,[1440877]=-595.9770421733566,[1440880]=-345.3867649146598,[1440924]=-130.33191836378944,[1440925]=-80.20484971564002,[1440926]=-486.50490213189676,[1440927]=-137.1481653457347,[1440928]=-236.036907007036,[1440929]=-178.8842899898735,[1440930]=-78.94136955134485,[1440931]=-47.98751527659701,[1440932]=-783.5031410889977,[1440933]=-26.301805524857492,[1440934]=-80.27889959366179,[1440935]=-176.6975505368543,[1440978]=-202.26393530207855,[1441202]=-3.4417286479292377,[1441248]=-267.3944296812494,[1441249]=-29.82651384984118,[1441250]=-39.33681162104942,[1441255]=-7.196574772052672,[1441464]=-19.292675625302515,[1441465]=-25.286754693654625,[1441466]=-33.1737008362232,[1441518]=-154.6723743555436,[1441519]=-34.953086847002055,[1441522]=-200.43138120932045,[1441523]=-20.320448985128383,[1441524]=-263.025751445717,[1441526]=-136.52552600059406,[1441527]=-103.87296219127481,[1441528]=-199.0236791237933,[1441572]=-147.4468261111324,[1441573]=-106.73093370115141,[1441574]=-271.0167777041232,[1441575]=-46.960356017663855,[1441576]=-705.4484795817218,[1441577]=-309.2930651280552,[1441578]=-48.24068121079537,[1441579]=-91.49686250603412,[1441580]=-36.383475202450725,[1441581]=-140.19740851268028,[1441582]=-184.32085010770652,[1454208]=-42.12892361616598,[1454209]=-36.72595742082216,[1454210]=-309.6951838770558,[1454213]=-32.84130957175531,[1454858]=19.721283555935983,[1456152]=-468.52200937324756,[1456153]=-123.86365357853711,[1456155]=-1135.6432353051364,[1456157]=-190.0978159306673,[1456158]=-88.3498224930204,[1456159]=-116.15142162486238,[1456163]=-863.8625975272467,[1456756]=-36.763768510381915,[1456800]=-19.828973470010606,[1456801]=-32.078403270098214,[1456803]=-210.5387273968871,[1456811]=-1135.8892872385868,[1501188]=-90.0682822530516,[1501189]=-89.65221548930393,[1501190]=-25.48699136220509,[1501196]=-16.76395103539152,[1502764]=-8.859003968052024,[1502808]=-72.73129524543144,[1502810]=-49.38608798540601,[1502811]=-27.744706947723625,[1502816]=-95.56363717932604,[1503078]=-99.65947851928169,[1503084]=-79.01996748936902,[1503088]=-103.87529662005792,[1503133]=-61.547651011205986,[1503138]=-41.29315711286681,[1503139]=-31.45754146390377,[1518361]=-173.09558989425486,[1518363]=-227.6219196119884,[1518366]=-82.48254024055095,[1518371]=-49.95065760060554,[1519013]=-219.67483631186417,[1531964]=-262.19402922602785,[1531967]=-352.631685812596,[1532073]=-135.4071158873473,[1532074]=-103.01233906352758,[1532124]=-159.425736043997,[1532125]=-97.17817310889954,[1532126]=-266.7226075617566,[1532127]=-212.97422791534544,[1532128]=-10.060164172307466,[1532129]=-35.18821245072729,[1532286]=-138.1318778786574,[1532287]=-178.68410353028835,[1532288]=-157.18968934720147,[1532289]=-297.3536381625692,[1532290]=-137.77643016301224,[1532291]=-81.54962412892681,[1532340]=-82.37011455205327,[1532341]=-107.68197952826011,[1532342]=-52.93645581083052,[1532345]=-64.11706549197909,[1532937]=-105.30934451210368,[1532938]=-91.3294393052098,[1532988]=-256.3619674465086,[1532989]=-337.18294270705906,[1532990]=-443.5263312077834,[1533854]=-50.884253411665355,[1533856]=-11.521148656458376,[1533906]=-274.8445240691962,[1533907]=-185.49389822596527,[1533908]=-119.51280545284413,[1533909]=-104.73334293160055,[1533910]=-176.53194641455264,[1533911]=-322.2045190132631,[1533960]=-299.36509807921897,[1533961]=-393.7660093290465,[1533962]=-61.94525718313664,[1533964]=-107.69638884742801,[1534014]=-71.79644707147578,[1534015]=-94.37066449125102,[1534016]=-124.07358214885002,[1534017]=-15.080402078234087,[1534018]=-19.70719880143477,[1534068]=-287.8226216172773,[1534069]=-167.87349182761508,[1534070]=-295.81448278784325,[1534071]=-82.626932504473,[1534073]=-28.71654105810819,[1534176]=-172.5982679001122,[1534177]=-90.60473587955546,[1534180]=-131.27761459322895,[1534230]=-458.0193700623032,[1534231]=-236.26612639141123,[1534232]=-311.71033115388786,[1534233]=-492.8967618305687,[1534234]=-206.57759046310062,[1534235]=-539.6988664208208,[1534289]=-151.090710454644,[1534500]=-12.22151197811164,[1534501]=-15.982591999982418,[1534502]=-20.931381502443973,[1534554]=-130.6438485509392,[1534555]=-170.91789326269426,[1534556]=-37.93395778436897,[1534608]=-188.079595540983,[1534611]=-737.9423804365604,[1534613]=-261.3151450213543,[1534883]=-125.40350317717194,[1534932]=-108.76158674309055,[1534933]=-143.00900616442834,[1534935]=-198.6681308756584,[1547514]=-108.22243278632585,[1547515]=-140.6401138527246,[1547516]=-333.94612551287025,[1547517]=-151.8258885958374,[1547518]=-76.4021822003209,[1547519]=-270.9913858035212,[1547568]=-188.09435349084012,[1547569]=-283.6453975951762,[1547570]=-353.3184343600364,[1547573]=-204.68055183985638,[1548162]=-17.167526826653766,[1548163]=-320.2485918986741,[1548164]=-423.56138145765226,[1548165]=-228.04841233968844,[1548166]=-30.50756924283305,[1548167]=-45.60709550262807,[1549404]=-116.49900264570093,[1549405]=-197.28102681269993,[1549406]=-257.1087081944804,[1549407]=-20.787412235330322,[1549408]=-25.272137276571108,[1549409]=-31.173091278203724,[1549458]=-264.40588053209797,[1549459]=-288.30646131857634,[1549460]=-209.41129959464774,[1549461]=-150.9958184013483,[1549462]=-117.7144103403857,[1549463]=-123.26505520768627,[1549512]=-238.98234056987957,[1549513]=-195.32019744283463,[1549514]=-80.69059839412382,[1549516]=-166.10791357931475,[1550106]=-322.71860422195897,[1550107]=-151.9704803479789,[1550108]=-577.7872864557494,[1550109]=-190.04984710148213,[1550110]=-95.63180593502938,[1550111]=-182.7513040584617,[1550160]=-162.42548533764426,[1550161]=-123.54629984575331,[1550162]=-369.461824467447,[1550163]=-37.366133035380045,[1563021]=-14.823156294525457,[1563024]=-25.349719102549543,[1563027]=-19.36871750708131,[1563072]=-35.91086848369768,[1563073]=-24.123396942815933,[1563074]=-242.1053305647406,[1563075]=-27.11474222842452,[1563076]=-32.883290551076435,[1563077]=-20.361177883740847,[1563081]=-33.21945804395511,[1563186]=-66.83045456451498,[1563190]=-50.904707899854714,[1563234]=-145.34827215087805,[1563235]=-131.77919250807025,[1563236]=-100.02315370304254,[1563237]=-96.73379786984545,[1563238]=-85.3567804168731,[1563239]=-61.39174892482307,[1563240]=-95.82503278603814,[1563241]=-61.51210706938432,[1563242]=-78.89165670656973,[1563243]=-106.90607157950119,[1563244]=-126.39615104222972,[1563245]=-70.7804666084302,[1563294]=-27.081809441113503,[1563295]=-85.19117959063726,[1563297]=-126.34177521413885,[1563299]=-35.12584492210658,[1563352]=-38.70650507569348,[1563396]=-199.496764202617,[1563397]=-196.29565289117804,[1563398]=-299.70829958416294,[1563399]=-162.9295871433873,[1563400]=-155.29155540999363,[1563401]=-177.73750449623705,[1563402]=-180.2529396836951,[1563403]=-98.29070222605912,[1563404]=-198.47347664955365,[1563405]=-182.01843194173938,[1563406]=-376.5489374589347,[1563407]=-131.802025219656,[1563450]=-90.70823859685908,[1563451]=-101.71072224168199,[1563452]=-186.31590100232467,[1563453]=-185.35657883258853,[1563454]=-330.60391271757993,[1563455]=-175.43306596512826,[1563456]=-263.39708524661273,[1563457]=-257.3943311155803,[1563458]=-78.99647766614729,[1563459]=-156.64701168080833,[1563460]=-176.66558157888022,[1563461]=-127.12191195684512,[1564044]=-107.7999868167294,[1564045]=-251.37633667462717,[1564046]=-172.36516857964233,[1564047]=-171.43775257712812,[1564048]=-214.15879563877138,[1564049]=-269.54010659326804,[1564051]=-414.0381706047842,[1564052]=-93.31278722946824,[1564105]=-314.6861648244933,[1564962]=-49.72320186082353,[1564963]=-34.89957362983815,[1564964]=-522.9713556472861,[1564965]=-27.626722826325977,[1564968]=-16.143858602641284,[1564969]=-11.330713960224577,[1564970]=-64.64681457541865,[1564971]=-32.283761115674864,[1564972]=-4.129501606101823,[1564973]=-13.710278877475043,[1565016]=-36.393425019303045,[1565017]=-84.29120332391626,[1565018]=-239.22073413192683,[1565019]=-1034.1607296226261,[1565020]=-148.18018535055106,[1565021]=-47.27694497818171,[1565022]=-26.874490890181267,[1565023]=-31.04202070538986,[1565024]=-30.862461742832373,[1565026]=-45.6321254357801,[1565027]=-45.79217737427825,[1565070]=-20.76939011432072,[1565071]=-1029.3527793487367,[1565072]=-16.253675716395335,[1565073]=-17.107278417959424,[1565075]=-10.062322555106203,[1565076]=30.93164496097956,[1565077]=26.97451166157947,[1565081]=-1.8397156562554926,[1565124]=-75.2203828315514,[1565125]=-44.345447863237524,[1565126]=-76.46171974090146,[1565127]=-58.21383799222877,[1565128]=-25.79508922669883,[1565130]=-63.6504315587876,[1565131]=-18.654215592796632,[1565178]=-79.79121047886939,[1565179]=-64.71050799221013,[1565180]=-85.76718887866392,[1565181]=-183.2853815498821,[1565182]=-72.11808182282398,[1565183]=-68.65673703304358,[1565184]=-39.34068637232133,[1565185]=-62.00810909215945,[1565187]=-55.47891611282685,[1565188]=-24.52862971461728,[1565189]=-41.96192179841842,[1565286]=-150.1586103938207,[1565287]=-197.4416834272066,[1565288]=-281.22360536311214,[1565291]=-164.44681562933957,[1565292]=-863.216805837298,[1565293]=-113.14096665220085,[1565294]=-363.83975134416687,[1565295]=-656.1583348671697,[1565296]=-266.35612352875256,[1565297]=-113.37538669128492,[1565340]=-297.47493329698193,[1565341]=-171.6276753551974,[1565342]=-218.54834073329772,[1565343]=-540.3290733660099,[1565344]=-168.19189791175316,[1565345]=-649.6329376955724,[1565346]=-508.95070251518126,[1565347]=-446.80128276859796,[1565348]=-521.9898365089175,[1565349]=-417.83529040110136,[1565350]=-312.1791457320469,[1565351]=-277.8602786779644,[1565394]=-67.76995771220452,[1565395]=-89.07265217642042,[1565396]=-139.4221413058422,[1565398]=-64.94074066295188,[1565402]=-123.49524368418545,[1565616]=-6.414529348804484,[1565617]=-18.104616052552366,[1565664]=-237.75394775230384,[1565665]=-1246.4274562613152,[1565666]=-222.94636613814703,[1565667]=-165.95134681152183,[1565668]=-199.11648761353143,[1565669]=-27.335133313250445,[1565670]=-33.33572654793216,[1565671]=-23.592391995957062,[1565672]=-1135.2457667972546,[1565674]=-30.94427623398956,[1565675]=-36.68196259433582,[1565718]=-782.4110432941834,[1565719]=-343.70028162132985,[1565720]=-116.61758233975534,[1565722]=-471.67894654550497,[1565723]=-452.10177714761335,[1565826]=-863.8180227277333,[1565827]=-1136.5043166705373,[1565828]=-1495.3020718584373,[1565934]=-1564.6800418233488,[1565935]=-2058.654093202901,[1565936]=-26.973956274895833,[1565940]=-15.830384621568022,[1565941]=-20.321338580599374,[1565944]=-1135.6621623769404,[1565988]=-176.6886593457076,[1565989]=-140.3225619186437,[1565990]=-159.6425448814221,[1565991]=-144.87190270718332,[1565992]=-735.9161466981635,[1565993]=-190.6123157897325,[1565996]=-50.34709036789721,[1565997]=-1135.6621623769404,[1566042]=-132.01142191518056,[1566043]=-173.56380385004852,[1566044]=-228.2379906064538,[1578624]=-107.67897485928252,[1578625]=-368.2031402074517,[1578626]=-281.0963524041803,[1578627]=-53.69528096175573,[1578628]=-164.27125683076721,[1578629]=-225.61493169919504,[1578630]=-290.37640275939236,[1578633]=-381.9387786450641,[1578678]=-145.3027408594646,[1578684]=-48.09477412983539,[1578685]=-144.5112749605566,[1578686]=-109.01316393063215,[1578687]=-393.7805616300607,[1578688]=-322.4031286261642,[1578689]=-379.71536856120645,[1579272]=-240.29989331774803,[1579273]=-369.400546540136,[1579274]=-358.1646254698579,[1579275]=-259.679567173172,[1579276]=-66.37001299395563,[1579277]=-239.65589693389867,[1579283]=-359.8957049168313,[1579326]=-427.9362471083109,[1579327]=-293.8732976268595,[1579331]=-325.33447879146,[1579332]=-114.86475744286692,[1579333]=-59.12752962734915,[1579334]=-111.14516580516371,[1579335]=-89.26544390678063,[1579336]=-70.60454957208985,[1579337]=-82.95293557642411,[1580514]=-52.267175505208805,[1580515]=-66.83204870997413,[1580516]=-151.94901606910923,[1580517]=-31.092009427308504,[1580518]=-10.906916429845424,[1580519]=-17.676841883745844,[1580568]=-82.10021968460848,[1580569]=-95.82074456177136,[1580570]=-205.29221257230805,[1580571]=-97.61285669934503,[1580572]=-90.71261708862698,[1580573]=-68.72311267906134,[1580574]=-127.43240920294862,[1580575]=-263.11873737952794,[1580576]=-539.3724464012669,[1580577]=-78.21451684089011,[1580578]=-79.4548187678423,[1580579]=-295.07452373345865,[1580622]=-53.67947476151544,[1580623]=-280.8939175844034,[1580624]=-70.53254303077689,[1580625]=-221.04819413780277,[1580626]=-102.58470709251051,[1580627]=-152.02340696291463,[1581166]=-14.252861015421608,[1581216]=-72.29776908026636,[1581217]=-143.4116211040658,[1581218]=-391.703662441847,[1581219]=-139.4156125752759,[1581220]=-209.07489365789752,[1581221]=-110.86350801124739,[1581222]=-110.04471672048675,[1581223]=-44.92133926410397,[1581224]=-86.25192447767577,[1581226]=-145.06626494745254,[1581227]=-137.23981339156916,[1581270]=-146.72116486946322,[1581271]=-240.28743288012967,[1581272]=-114.47725906595528,[1581273]=-50.57593981970386,[1581274]=-52.9436104244261,[1581275]=-111.6110162899357,[1594170]=-344.91838535432794,[1594171]=-453.74163591605657,[1594172]=-202.15647853137182,[1594173]=-596.9301234972784,[1594332]=-78.96382398610987,[1594333]=-85.37514429709849,[1594334]=-101.54587353584698,[1594335]=-105.135113397322,[1594336]=-76.40945789401023,[1594337]=-63.745176867348505,[1594494]=-215.232898950816,[1594495]=-191.9644276914344,[1594496]=-137.252577434885,[1594497]=-283.06574731798986,[1594498]=-218.37430670144832,[1594499]=-249.35048624462334,[1596062]=-102.48784016908546,[1596114]=-73.86454855646366,[1596115]=-20.509980745896105,[1596116]=-1140.6939891604131,[1596117]=-139.56747458542367,[1596118]=-106.76148843921828,[1596119]=-57.869179936774835,[1596168]=-5.993156048722183,[1596169]=-7.750296131024373,[1596173]=-4.657729586172518,[1596224]=-138.70104707533042,[1596276]=-84.96002205584212,[1596277]=-111.65406719302432,[1596278]=-128.47499577096272,[1596279]=-146.77781079457978,[1596384]=-318.7803407835064,[1596385]=-419.31238130837204,[1596386]=-243.90491195165814,[1596387]=-551.5913819989846,[1596438]=-294.5133694163257,[1596439]=-101.83630298555414,[1596440]=-80.99503821533742,[1596441]=-140.64418526050093,[1596442]=-478.45787210832884,[1596443]=-61.046439241525896,[1596492]=-51.480319841068955,[1596762]=-15.245790392543388,[1596816]=-152.75577441543533,[1596817]=-200.8960952069872,[1596818]=-264.2386225642924,[1596870]=-687.4543146602036,[1596871]=-904.4097153566578,[1596872]=-1189.8773478519925,[1596924]=-20.002882708733075,[1596929]=-26.22123769816852,[1597086]=-95.44513523658517,[1597087]=-119.50534616108772,[1597140]=-68.86822830198216,[1597141]=-90.51774505770679,[1611666]=-152.27870538149614,[1611667]=-200.2172933561484,[1611668]=-397.1713615348901,[1611669]=-108.50873345012532,[1611670]=-68.17759461163277,[1611671]=-115.8453785207604,[1625280]=-13.58745328514947,[1625282]=-48.95212489803343,[1625286]=-17.779883193453248,[1625287]=-23.29623833595822,[1625288]=-30.554600365570032,[1625442]=-57.083527105275834,[1625443]=-56.38487708531522,[1625444]=-125.82975555672185,[1625445]=-63.3633974290413,[1625446]=-45.412975472057724,[1625447]=-55.58971975488891,[1625448]=-65.67569079864674,[1625449]=-87.56637150811329,[1625450]=-73.06283430334577,[1625451]=-60.27206783060417,[1625452]=-59.938413952793375,[1625453]=-50.21031682820936,[1625502]=-100.31242801215794,[1625503]=-49.71353200473318,[1625504]=-80.07383430080291,[1625505]=-73.85952966372778,[1625604]=-192.76917847671288,[1625605]=-321.93657965744757,[1625606]=-167.79282699858098,[1625607]=-178.096050537812,[1625608]=-260.0557512098398,[1625609]=-166.39470912944452,[1625610]=-167.18605332665416,[1625611]=-299.63090694465205,[1625612]=-115.8458230116503,[1625613]=-410.6388190580327,[1625614]=-484.47596068498285,[1625615]=-282.2693173875826,[1625659]=-118.89211267467412,[1625664]=-31.46558240717022,[1625665]=-41.266646602666526,[1625666]=-196.86411297946552,[1625667]=-152.56184007901587,[1625668]=-276.9500615541574,[1625669]=-235.03322214278862,[1626252]=-24.953703005633162,[1626253]=-129.6874404685597,[1626254]=-663.376498480767,[1626255]=-183.23504376865887,[1626257]=-53.00720647840011,[1626258]=-252.6337263711856,[1626259]=-420.62354504135607,[1626260]=-332.277362344792,[1626261]=-351.76742299513666,[1626263]=-319.826907729846,[1627170]=-69.25636605523532,[1627171]=-90.1448899788734,[1627224]=-48.02093522576023,[1627225]=-10.739986310064461,[1627226]=-61.63321605258382,[1627227]=-71.59822115075875,[1627228]=-5.3431814190044955,[1627229]=-223.5599181058884,[1627230]=-18.24812401630089,[1627231]=-13.982136683212008,[1627278]=-36.744660662008286,[1627283]=-28.457752213701873,[1627284]=-2.8714631498660874,[1627289]=-2.285242983041886,[1627386]=-241.02954021149793,[1627387]=-317.00869634520296,[1627388]=-416.9812702053413,[1627390]=-20.6286300448204,[1627392]=-40.63404916067406,[1627394]=-53.162624317704356,[1627440]=-35.60525896087543,[1627441]=-27.13473886839033,[1627449]=-61.415707996148605,[1627450]=-46.750680135197946,[1627548]=-404.6653564026177,[1627549]=-318.34840932252666,[1627550]=-406.11863349350256,[1627551]=-740.0497068556062,[1627552]=-1145.896218307984,[1627553]=-172.75976666949882,[1627554]=-624.1008460890869,[1627555]=-428.97699644392674,[1627556]=-828.9956846156927,[1627557]=-782.989858556468,[1627558]=-184.65530152993256,[1627559]=-209.76157286898638,[1627608]=-80.3184180335837,[1627872]=-29.97653159297967,[1627873]=9.535838771241357,[1627874]=-48.50927765396471,[1627878]=-25.4380831655721,[1628142]=-19.639295507534655,[1628143]=-27.5048550471038,[1628145]=-9.978997227061441,[1628147]=-16.01835029750715,[1628148]=-12.417259612704196,[1628196]=-88.31178612698969,[1628197]=-650.4029924891361,[1628198]=-198.84674322443266,[1628199]=-35.79548937583817,[1628200]=-385.3315867725992,[1628201]=-44.01599381549232,[1628202]=-46.691328457441195,[1628203]=-183.82970959069377,[1628204]=-271.31996323694904,[1628205]=-85.57616035227281,[1628206]=-1029.3527793487367,[1628207]=-35.60449393650393,[1640834]=-424.9364222463326,[1640835]=-48.225283371969944,[1640838]=-208.07562903821082,[1640839]=-273.6342981676151,[1640843]=-158.25104049986356,[1641484]=-548.5941484574431,[1641485]=-69.73387229276075,[1641486]=-120.38435321071964,[1641488]=-420.80230600656415,[1641491]=-91.60567087097027,[1641540]=-92.76528760913973,[1642776]=-60.836154923498256,[1642777]=-1135.2259439998463,[1642778]=-4.403371492100235,[1642779]=-141.0222413033579,[1642780]=-343.6888349487442,[1642781]=-656.2293946655503,[1642782]=-1461.7652901297229,[1642783]=-237.72489301326937,[1642784]=-494.22684846081654,[1642785]=-594.7155062462801,[1642787]=-345.2090248272051,[1643424]=-237.9107036354244,[1643427]=14.254199638173734,[1643429]=-428.2274489201727,[1643430]=-863.5625942354931,[1643433]=-1029.3184690190221,[1643435]=-656.3823136770998},{[1127616]=24,[1127617]=6,[1127618]=24,[1127620]=12,[1127621]=18,[1127780]=6,[1127940]=6,[1127941]=12,[1127948]=18,[1127950]=18,[1129562]=18,[1129565]=12,[1129568]=18,[1129722]=6,[1129884]=12,[1129885]=12,[1129886]=24,[1129887]=18,[1129889]=12,[1129890]=6,[1130370]=12,[1130374]=6,[1130532]=18,[1130533]=18,[1130534]=18,[1130535]=24,[1130536]=12,[1143823]=18,[1158714]=318,[1158715]=354,[1158716]=54,[1158717]=234,[1158718]=66,[1158719]=66,[1158876]=144,[1158877]=438,[1158878]=138,[1158879]=60,[1158880]=168,[1158881]=234,[1159038]=576,[1159039]=468,[1159040]=294,[1159041]=330,[1159042]=324,[1159043]=3630,[1159686]=12,[1159687]=36,[1159688]=60,[1159689]=42,[1159690]=30,[1159691]=150,[1160658]=144,[1160659]=12,[1160660]=24,[1160661]=24,[1160662]=36,[1160663]=48,[1160820]=12,[1160821]=12,[1160822]=18,[1160823]=12,[1160824]=48,[1160982]=102,[1160983]=246,[1160984]=24,[1160985]=834,[1160986]=144,[1160987]=54,[1161306]=12,[1161307]=24,[1161308]=24,[1161309]=12,[1161310]=18,[1161311]=72,[1161468]=6,[1161469]=6,[1161471]=6,[1161630]=42,[1161631]=90,[1161632]=18,[1161633]=54,[1161634]=24,[1161635]=24,[1174266]=12,[1174267]=36,[1174268]=18,[1174269]=24,[1174270]=60,[1174271]=12,[1174916]=12,[1174918]=12,[1174919]=12,[1176210]=72,[1176211]=96,[1176212]=54,[1176213]=174,[1176214]=132,[1176215]=42,[1176858]=18,[1176859]=6,[1176860]=12,[1176862]=18,[1189824]=1248,[1189825]=2736,[1189826]=294,[1189827]=270,[1189828]=438,[1189829]=210,[1189830]=24,[1189833]=12,[1189986]=180,[1189987]=720,[1189988]=102,[1189989]=690,[1189990]=594,[1189991]=186,[1189992]=12,[1189993]=12,[1189994]=12,[1189995]=42,[1189996]=24,[1189997]=60,[1190148]=2118,[1190149]=1884,[1190150]=492,[1190151]=630,[1190152]=666,[1190153]=720,[1190154]=66,[1190155]=42,[1190156]=18,[1190157]=114,[1190158]=36,[1190159]=18,[1190472]=114,[1190473]=18,[1190474]=18,[1190475]=72,[1190476]=30,[1190477]=30,[1190796]=768,[1190797]=336,[1190798]=186,[1190799]=216,[1190800]=300,[1190801]=906,[1190802]=12,[1190803]=18,[1190804]=18,[1190805]=12,[1190806]=12,[1190807]=12,[1191768]=24,[1191769]=366,[1191770]=66,[1191771]=90,[1191772]=114,[1191773]=192,[1191774]=30,[1191775]=12,[1191776]=6,[1191779]=6,[1191930]=30,[1191931]=18,[1191932]=18,[1192092]=498,[1192093]=348,[1192094]=300,[1192095]=354,[1192096]=180,[1192097]=2136,[1192098]=18,[1192099]=30,[1192100]=12,[1192101]=60,[1192102]=84,[1192103]=54,[1192416]=24,[1192417]=12,[1192418]=12,[1192419]=102,[1192420]=24,[1192421]=30,[1192422]=12,[1192425]=12,[1192578]=42,[1192579]=12,[1192580]=6,[1192581]=6,[1192586]=12,[1192740]=720,[1192741]=882,[1192742]=174,[1192743]=360,[1192744]=270,[1192745]=126,[1192746]=30,[1192747]=24,[1192748]=18,[1192749]=42,[1192750]=18,[1192751]=18,[1205376]=42,[1205377]=36,[1205378]=24,[1205379]=30,[1205380]=36,[1205381]=18,[1205382]=6,[1205386]=6,[1206024]=12,[1206025]=42,[1206026]=72,[1206027]=18,[1206028]=42,[1206029]=6,[1206032]=18,[1207320]=198,[1207321]=72,[1207322]=60,[1207323]=174,[1207324]=54,[1207325]=24,[1207326]=6,[1207328]=12,[1207968]=18,[1207969]=54,[1207970]=18,[1207971]=96,[1207972]=246,[1207973]=30,[1207974]=6,[1221246]=18,[1221247]=18,[1221248]=18,[1221249]=18,[1221250]=36,[1222866]=78,[1222867]=48,[1222868]=42,[1222869]=60,[1222870]=60,[1222871]=66,[1223190]=78,[1223191]=168,[1223192]=198,[1223193]=390,[1223194]=150,[1223195]=174,[1223518]=6,[1223676]=18,[1223838]=18,[1223839]=12,[1223840]=12,[1223841]=18,[1223842]=6,[1223843]=18,[1238418]=12,[1238419]=24,[1238420]=12,[1238421]=12,[1239066]=18,[1239067]=18,[1239068]=6,[1239071]=18,[1252032]=120,[1252033]=66,[1252034]=30,[1252035]=30,[1252036]=84,[1252037]=12,[1252038]=48,[1252039]=18,[1252040]=12,[1252041]=6,[1252194]=18,[1252195]=24,[1252196]=12,[1252197]=24,[1252198]=6,[1252199]=18,[1252205]=6,[1252356]=114,[1252357]=180,[1252358]=48,[1252359]=144,[1252360]=30,[1252361]=60,[1252362]=6,[1252366]=18,[1252367]=12,[1253004]=108,[1253005]=30,[1253006]=54,[1253007]=12,[1253008]=36,[1253009]=36,[1253013]=48,[1253015]=18,[1253976]=30,[1253977]=18,[1253978]=6,[1253979]=60,[1253980]=12,[1253981]=6,[1253982]=6,[1254138]=12,[1254139]=24,[1254140]=6,[1254300]=90,[1254301]=126,[1254302]=36,[1254303]=48,[1254304]=36,[1254305]=90,[1254306]=30,[1254307]=18,[1254308]=6,[1254309]=18,[1254311]=6,[1254624]=12,[1254625]=12,[1254786]=6,[1254787]=6,[1254788]=6,[1254789]=6,[1254790]=6,[1254948]=60,[1254949]=102,[1254950]=24,[1254951]=36,[1254952]=12,[1254953]=78,[1267586]=18,[1267588]=6,[1268242]=6,[1269528]=12,[1269529]=12,[1269530]=18,[1269532]=12,[1269533]=30,[1269538]=12,[1270176]=18,[1270177]=18,[1270179]=6,[1270180]=6,[1270182]=6,[1270183]=6,[1270186]=6,[1270187]=12,[1314520]=6,[1314566]=12,[1314567]=18,[1316184]=6,[1316185]=24,[1316347]=12,[1316454]=12,[1316508]=6,[1316514]=12,[1316518]=12,[1316778]=6,[1316994]=6,[1317102]=12,[1317105]=6,[1317107]=6,[1317156]=6,[1317159]=6,[1345338]=354,[1345339]=1572,[1345340]=246,[1345341]=240,[1345342]=294,[1345343]=246,[1345446]=12,[1345448]=12,[1345500]=114,[1345501]=144,[1345502]=72,[1345503]=192,[1345504]=144,[1345505]=42,[1345609]=6,[1345612]=12,[1345662]=234,[1345663]=216,[1345664]=72,[1345665]=234,[1345666]=84,[1345667]=444,[1346256]=12,[1346257]=6,[1346258]=6,[1346259]=12,[1346261]=12,[1346310]=18,[1346311]=12,[1346312]=30,[1346313]=12,[1346314]=18,[1346315]=12,[1347228]=6,[1347282]=54,[1347283]=18,[1347284]=48,[1347285]=96,[1347286]=6,[1347336]=6,[1347444]=6,[1347552]=6,[1347555]=12,[1347556]=12,[1347606]=42,[1347607]=48,[1347608]=138,[1347609]=72,[1347610]=42,[1347611]=12,[1347930]=36,[1347931]=6,[1347932]=18,[1348092]=12,[1348093]=12,[1348200]=24,[1348201]=6,[1348202]=24,[1348203]=12,[1348204]=36,[1348205]=60,[1348254]=18,[1348255]=12,[1348256]=12,[1348257]=18,[1348259]=36,[1360890]=6,[1360893]=66,[1360894]=12,[1362781]=6,[1362784]=12,[1362834]=144,[1362835]=24,[1362836]=66,[1362837]=54,[1362838]=132,[1362839]=90,[1363428]=6,[1363432]=36,[1363482]=30,[1363483]=42,[1363484]=24,[1363485]=12,[1363486]=30,[1363487]=24,[1376394]=6,[1376395]=6,[1376396]=6,[1376399]=12,[1376448]=144,[1376449]=468,[1376450]=186,[1376451]=744,[1376452]=210,[1376453]=72,[1376556]=24,[1376557]=24,[1376558]=12,[1376559]=60,[1376560]=12,[1376561]=24,[1376562]=18,[1376563]=6,[1376564]=36,[1376565]=6,[1376566]=18,[1376610]=192,[1376611]=78,[1376612]=204,[1376613]=420,[1376614]=132,[1376615]=546,[1376616]=6,[1376617]=6,[1376618]=18,[1376620]=24,[1376621]=6,[1376718]=12,[1376719]=18,[1376720]=24,[1376721]=12,[1376722]=12,[1376723]=12,[1376724]=6,[1376728]=12,[1376772]=240,[1376773]=678,[1376774]=198,[1376775]=246,[1376776]=1164,[1376777]=156,[1376778]=24,[1376779]=54,[1376780]=48,[1376781]=36,[1376782]=30,[1376783]=30,[1377096]=6,[1377366]=30,[1377367]=72,[1377368]=24,[1377369]=36,[1377370]=156,[1377371]=48,[1377372]=12,[1377373]=24,[1377376]=12,[1377420]=120,[1377421]=96,[1377422]=30,[1377423]=30,[1377424]=234,[1377425]=30,[1377426]=12,[1377427]=12,[1377428]=12,[1378339]=12,[1378340]=18,[1378348]=12,[1378392]=18,[1378393]=96,[1378394]=48,[1378395]=60,[1378396]=252,[1378397]=66,[1378398]=24,[1378399]=12,[1378400]=30,[1378401]=6,[1378450]=6,[1378554]=36,[1378555]=12,[1378556]=6,[1378557]=12,[1378558]=84,[1378559]=12,[1378662]=12,[1378663]=12,[1378664]=12,[1378666]=12,[1378716]=102,[1378717]=180,[1378718]=96,[1378719]=84,[1378720]=678,[1378721]=126,[1378722]=42,[1378723]=126,[1378724]=48,[1378725]=30,[1378726]=36,[1378727]=42,[1378770]=6,[1378986]=6,[1378989]=12,[1379040]=54,[1379041]=108,[1379042]=18,[1379043]=18,[1379044]=18,[1379045]=126,[1379046]=12,[1379047]=12,[1379148]=6,[1379149]=6,[1379202]=30,[1379203]=12,[1379310]=42,[1379311]=66,[1379312]=30,[1379313]=18,[1379314]=18,[1379315]=36,[1379316]=24,[1379317]=12,[1379318]=12,[1379319]=12,[1379320]=12,[1379321]=12,[1379364]=252,[1379365]=156,[1379366]=54,[1379367]=54,[1379368]=150,[1379369]=96,[1379370]=12,[1379371]=18,[1379372]=6,[1379373]=12,[1379418]=6,[1392000]=60,[1392001]=66,[1392002]=24,[1392003]=30,[1392005]=12,[1392595]=6,[1392596]=12,[1392599]=6,[1392648]=30,[1392653]=42,[1393900]=6,[1393944]=192,[1393945]=42,[1393946]=36,[1393947]=84,[1393948]=324,[1393949]=96,[1393950]=24,[1393951]=24,[1393952]=18,[1393953]=18,[1393955]=6,[1394538]=30,[1394539]=18,[1394540]=30,[1394541]=6,[1394542]=18,[1394543]=18,[1394544]=6,[1394545]=6,[1394546]=6,[1394548]=6,[1394592]=132,[1394593]=126,[1394594]=48,[1394595]=30,[1394596]=30,[1394597]=36,[1394598]=12,[1394599]=12,[1394600]=12,[1394601]=24,[1394602]=6,[1407546]=480,[1407547]=66,[1407548]=198,[1407549]=114,[1407550]=96,[1407551]=192,[1407870]=18,[1407871]=18,[1409436]=6,[1409490]=30,[1409491]=54,[1409495]=36,[1409652]=12,[1409706]=6,[1409814]=24,[1409815]=30,[1409816]=18,[1409817]=78,[1409818]=288,[1409819]=42,[1409868]=6,[1410084]=6,[1410085]=6,[1410138]=18,[1410139]=18,[1410300]=12,[1410356]=6,[1410408]=6,[1410409]=6,[1410462]=12,[1410463]=6,[1425042]=24,[1425043]=30,[1425045]=36,[1425046]=66,[1425690]=12,[1438656]=48,[1438657]=42,[1438658]=96,[1438659]=12,[1438660]=66,[1438661]=96,[1438662]=12,[1438663]=12,[1438664]=30,[1438818]=54,[1438819]=42,[1438820]=12,[1438821]=18,[1438822]=42,[1438823]=42,[1438824]=12,[1438825]=24,[1438826]=12,[1438827]=18,[1438828]=12,[1438980]=96,[1438981]=66,[1438982]=90,[1438983]=90,[1438984]=48,[1438985]=78,[1438986]=12,[1438987]=6,[1438988]=30,[1438990]=6,[1438991]=12,[1439574]=12,[1439578]=12,[1439579]=6,[1439583]=18,[1439628]=42,[1439629]=30,[1439630]=18,[1439631]=18,[1439632]=18,[1439633]=24,[1439637]=18,[1439639]=12,[1440546]=6,[1440547]=12,[1440552]=12,[1440553]=12,[1440601]=6,[1440602]=6,[1440603]=60,[1440604]=12,[1440606]=6,[1440607]=18,[1440608]=18,[1440654]=6,[1440655]=6,[1440656]=6,[1440762]=12,[1440763]=6,[1440764]=6,[1440765]=12,[1440871]=12,[1440876]=12,[1440877]=12,[1440880]=12,[1440924]=48,[1440925]=102,[1440926]=18,[1440927]=42,[1440928]=48,[1440929]=168,[1440930]=12,[1440931]=12,[1440932]=12,[1440933]=24,[1440934]=36,[1440935]=18,[1440978]=6,[1441202]=12,[1441248]=18,[1441249]=6,[1441250]=6,[1441255]=12,[1441464]=6,[1441465]=6,[1441466]=6,[1441518]=18,[1441519]=6,[1441522]=12,[1441523]=6,[1441524]=12,[1441526]=18,[1441527]=18,[1441528]=12,[1441572]=24,[1441573]=96,[1441574]=42,[1441575]=48,[1441576]=36,[1441577]=42,[1441578]=18,[1441579]=12,[1441580]=6,[1441581]=18,[1441582]=18,[1454208]=18,[1454209]=6,[1454210]=6,[1454213]=18,[1454858]=12,[1456152]=24,[1456153]=78,[1456155]=18,[1456157]=36,[1456158]=6,[1456159]=6,[1456163]=18,[1456756]=6,[1456800]=18,[1456801]=6,[1456803]=42,[1456811]=18,[1501188]=6,[1501189]=12,[1501190]=6,[1501196]=6,[1502764]=12,[1502808]=12,[1502810]=12,[1502811]=18,[1502816]=12,[1503078]=12,[1503084]=6,[1503088]=6,[1503133]=6,[1503138]=6,[1503139]=6,[1518361]=12,[1518363]=12,[1518366]=12,[1518371]=6,[1519013]=6,[1531964]=6,[1531967]=12,[1532073]=12,[1532074]=12,[1532124]=6,[1532125]=18,[1532126]=18,[1532127]=30,[1532128]=12,[1532129]=48,[1532286]=120,[1532287]=42,[1532288]=252,[1532289]=72,[1532290]=300,[1532291]=198,[1532340]=12,[1532341]=12,[1532342]=6,[1532345]=18,[1532937]=12,[1532938]=6,[1532988]=12,[1532989]=12,[1532990]=12,[1533854]=6,[1533856]=12,[1533906]=24,[1533907]=36,[1533908]=24,[1533909]=42,[1533910]=30,[1533911]=12,[1533960]=12,[1533961]=12,[1533962]=12,[1533964]=24,[1534014]=6,[1534015]=6,[1534016]=6,[1534017]=12,[1534018]=12,[1534068]=12,[1534069]=18,[1534070]=18,[1534071]=18,[1534073]=6,[1534176]=12,[1534177]=6,[1534180]=12,[1534230]=72,[1534231]=192,[1534232]=42,[1534233]=30,[1534234]=42,[1534235]=72,[1534289]=12,[1534500]=6,[1534501]=6,[1534502]=6,[1534554]=12,[1534555]=12,[1534556]=12,[1534608]=6,[1534611]=36,[1534613]=12,[1534883]=6,[1534932]=6,[1534933]=6,[1534935]=12,[1547514]=36,[1547515]=48,[1547516]=54,[1547517]=66,[1547518]=72,[1547519]=84,[1547568]=12,[1547569]=24,[1547570]=36,[1547573]=24,[1548162]=12,[1548163]=18,[1548164]=12,[1548165]=6,[1548166]=24,[1548167]=12,[1549404]=6,[1549405]=6,[1549406]=6,[1549407]=6,[1549408]=6,[1549409]=6,[1549458]=36,[1549459]=48,[1549460]=24,[1549461]=18,[1549462]=66,[1549463]=96,[1549512]=12,[1549513]=12,[1549514]=6,[1549516]=6,[1550106]=18,[1550107]=12,[1550108]=24,[1550109]=12,[1550110]=48,[1550111]=18,[1550160]=12,[1550161]=12,[1550162]=12,[1550163]=6,[1563021]=12,[1563024]=12,[1563027]=12,[1563072]=30,[1563073]=30,[1563074]=24,[1563075]=90,[1563076]=36,[1563077]=30,[1563081]=12,[1563186]=18,[1563190]=18,[1563234]=72,[1563235]=54,[1563236]=54,[1563237]=36,[1563238]=30,[1563239]=252,[1563240]=24,[1563241]=90,[1563242]=24,[1563243]=48,[1563244]=18,[1563245]=42,[1563294]=6,[1563295]=12,[1563297]=12,[1563299]=6,[1563352]=18,[1563396]=48,[1563397]=90,[1563398]=114,[1563399]=372,[1563400]=108,[1563401]=606,[1563402]=36,[1563403]=246,[1563404]=30,[1563405]=252,[1563406]=24,[1563407]=126,[1563450]=42,[1563451]=30,[1563452]=12,[1563453]=42,[1563454]=24,[1563455]=60,[1563456]=24,[1563457]=36,[1563458]=18,[1563459]=24,[1563460]=12,[1563461]=24,[1564044]=54,[1564045]=42,[1564046]=24,[1564047]=60,[1564048]=48,[1564049]=78,[1564051]=12,[1564052]=12,[1564105]=12,[1564962]=12,[1564963]=18,[1564964]=12,[1564965]=18,[1564968]=18,[1564969]=18,[1564970]=12,[1564971]=24,[1564972]=12,[1564973]=12,[1565016]=180,[1565017]=54,[1565018]=60,[1565019]=30,[1565020]=120,[1565021]=78,[1565022]=18,[1565023]=24,[1565024]=18,[1565026]=30,[1565027]=18,[1565070]=24,[1565071]=12,[1565072]=6,[1565073]=12,[1565075]=12,[1565076]=18,[1565077]=6,[1565081]=12,[1565124]=18,[1565125]=12,[1565126]=12,[1565127]=12,[1565128]=12,[1565130]=12,[1565131]=6,[1565178]=12,[1565179]=24,[1565180]=18,[1565181]=12,[1565182]=60,[1565183]=42,[1565184]=12,[1565185]=12,[1565187]=6,[1565188]=6,[1565189]=12,[1565286]=12,[1565287]=12,[1565288]=6,[1565291]=12,[1565292]=18,[1565293]=12,[1565294]=6,[1565295]=18,[1565296]=24,[1565297]=6,[1565340]=108,[1565341]=360,[1565342]=48,[1565343]=132,[1565344]=48,[1565345]=90,[1565346]=54,[1565347]=18,[1565348]=132,[1565349]=66,[1565350]=90,[1565351]=42,[1565394]=6,[1565395]=6,[1565396]=12,[1565398]=6,[1565402]=6,[1565616]=6,[1565617]=6,[1565664]=66,[1565665]=54,[1565666]=78,[1565667]=84,[1565668]=126,[1565669]=138,[1565670]=12,[1565671]=6,[1565672]=18,[1565674]=6,[1565675]=12,[1565718]=12,[1565719]=12,[1565720]=6,[1565722]=18,[1565723]=12,[1565826]=6,[1565827]=6,[1565828]=6,[1565934]=12,[1565935]=12,[1565936]=6,[1565940]=6,[1565941]=6,[1565944]=18,[1565988]=78,[1565989]=60,[1565990]=24,[1565991]=42,[1565992]=18,[1565993]=30,[1565996]=6,[1565997]=18,[1566042]=12,[1566043]=12,[1566044]=12,[1578624]=36,[1578625]=24,[1578626]=36,[1578627]=66,[1578628]=36,[1578629]=120,[1578630]=12,[1578633]=12,[1578678]=12,[1578684]=12,[1578685]=24,[1578686]=12,[1578687]=12,[1578688]=6,[1578689]=12,[1579272]=66,[1579273]=54,[1579274]=60,[1579275]=60,[1579276]=54,[1579277]=48,[1579283]=18,[1579326]=12,[1579327]=24,[1579331]=12,[1579332]=12,[1579333]=12,[1579334]=6,[1579335]=6,[1579336]=12,[1579337]=12,[1580514]=12,[1580515]=12,[1580516]=6,[1580517]=12,[1580518]=6,[1580519]=6,[1580568]=72,[1580569]=84,[1580570]=36,[1580571]=90,[1580572]=198,[1580573]=30,[1580574]=42,[1580575]=66,[1580576]=36,[1580577]=18,[1580578]=18,[1580579]=36,[1580622]=6,[1580623]=12,[1580624]=6,[1580625]=18,[1580626]=24,[1580627]=18,[1581166]=6,[1581216]=138,[1581217]=198,[1581218]=60,[1581219]=108,[1581220]=18,[1581221]=42,[1581222]=60,[1581223]=12,[1581224]=6,[1581226]=24,[1581227]=24,[1581270]=12,[1581271]=24,[1581272]=12,[1581273]=12,[1581274]=6,[1581275]=12,[1594170]=6,[1594171]=6,[1594172]=18,[1594173]=6,[1594332]=30,[1594333]=18,[1594334]=18,[1594335]=24,[1594336]=24,[1594337]=18,[1594494]=12,[1594495]=36,[1594496]=12,[1594497]=12,[1594498]=36,[1594499]=36,[1596062]=12,[1596114]=12,[1596115]=12,[1596116]=18,[1596117]=30,[1596118]=18,[1596119]=24,[1596168]=12,[1596169]=12,[1596173]=12,[1596224]=12,[1596276]=12,[1596277]=12,[1596278]=6,[1596279]=12,[1596384]=12,[1596385]=12,[1596386]=24,[1596387]=12,[1596438]=24,[1596439]=24,[1596440]=12,[1596441]=30,[1596442]=6,[1596443]=198,[1596492]=6,[1596762]=6,[1596816]=6,[1596817]=6,[1596818]=6,[1596870]=12,[1596871]=12,[1596872]=12,[1596924]=6,[1596929]=6,[1597086]=18,[1597087]=18,[1597140]=6,[1597141]=6,[1611666]=18,[1611667]=18,[1611668]=24,[1611669]=18,[1611670]=12,[1611671]=18,[1625280]=6,[1625282]=18,[1625286]=6,[1625287]=6,[1625288]=6,[1625442]=18,[1625443]=12,[1625444]=18,[1625445]=42,[1625446]=12,[1625447]=42,[1625448]=30,[1625449]=18,[1625450]=18,[1625451]=24,[1625452]=108,[1625453]=60,[1625502]=30,[1625503]=12,[1625504]=6,[1625505]=12,[1625604]=60,[1625605]=24,[1625606]=18,[1625607]=54,[1625608]=78,[1625609]=42,[1625610]=54,[1625611]=36,[1625612]=24,[1625613]=30,[1625614]=72,[1625615]=126,[1625659]=12,[1625664]=12,[1625665]=12,[1625666]=12,[1625667]=12,[1625668]=24,[1625669]=24,[1626252]=12,[1626253]=36,[1626254]=12,[1626255]=12,[1626257]=18,[1626258]=12,[1626259]=12,[1626260]=12,[1626261]=12,[1626263]=12,[1627170]=12,[1627171]=12,[1627224]=12,[1627225]=18,[1627226]=12,[1627227]=6,[1627228]=6,[1627229]=18,[1627230]=18,[1627231]=18,[1627278]=12,[1627283]=12,[1627284]=12,[1627289]=12,[1627386]=12,[1627387]=12,[1627388]=12,[1627390]=6,[1627392]=6,[1627394]=6,[1627440]=6,[1627441]=6,[1627449]=6,[1627450]=6,[1627548]=12,[1627549]=18,[1627550]=120,[1627551]=54,[1627552]=30,[1627553]=18,[1627554]=30,[1627555]=18,[1627556]=24,[1627557]=12,[1627558]=12,[1627559]=18,[1627608]=6,[1627872]=12,[1627873]=12,[1627874]=6,[1627878]=12,[1628142]=12,[1628143]=6,[1628145]=6,[1628147]=6,[1628148]=6,[1628196]=18,[1628197]=18,[1628198]=18,[1628199]=12,[1628200]=12,[1628201]=42,[1628202]=30,[1628203]=42,[1628204]=42,[1628205]=48,[1628206]=12,[1628207]=30,[1640834]=24,[1640835]=6,[1640838]=18,[1640839]=18,[1640843]=18,[1641484]=12,[1641485]=18,[1641486]=18,[1641488]=12,[1641491]=18,[1641540]=12,[1642776]=12,[1642777]=30,[1642778]=6,[1642779]=18,[1642780]=12,[1642781]=18,[1642782]=24,[1642783]=18,[1642784]=24,[1642785]=12,[1642787]=18,[1643424]=24,[1643427]=18,[1643429]=36,[1643430]=6,[1643433]=12,[1643435]=6},7721985,0.15,0,0);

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
    if(practice_tail_checkpoint && n==163973){
        local root=::getroottable(),c=tail_read(tail_read(root,"scene"),"contents"),s=tail_read(c,"story_event");
        local session=tail_read(tail_read(root,"lib"),"session_data"),obj=tail_read(tail_read(c,"battle_stage"),"obj");
        local p=tail_read(obj,"player"),e=tail_read(obj,"enemy");
        if(tail_read(s,"player_char")!="toutetu" || ts8_stage(session)!=8 ||
           tail_num(s,"scene_id")!=1 || tail_read(p,"enable_input")!=true ||
           tail_num(p,"life")!=80 || tail_num(e,"life_max")!=200 || tail_num(e,"life")!=200)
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
 if(n>=163973+120 && n%12!=0)return keys;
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
local function course76_base(n){
 local keys=before_toutetu_poll_edge(n),root=::getroottable();
 local c=pe_read(pe_read(root,"scene"),"contents"),s=pe_read(c,"story_event"),session=pe_read(pe_read(root,"lib"),"session_data");
 local obj=pe_read(pe_read(c,"battle_stage"),"obj");
 if(pe_read(s,"player_char")!="toutetu" || ts8_stage(session)!=8 || pe_num(s,"scene_id")!=1)return keys;
 return native_poll_edges(n,pe_read(obj,"player"),keys,pe_num(session,"air_graze"),pe_num(pe_read(root,"_vpad1"),"button1"));
}

local course76_keys=[[],[],[],[],[],[],[],[],[],[],[],[],[]];

local course76_stopped=false,course76_started=false;
function frame(n){
 if(course76_stopped)return ["@TH175REC_STOP"];
 if(n<9720)return ["@STAGE7 COURSE76_EARLY","@TH175REC_STOP"];
 if(n<9733)return clone course76_keys[n-9720];
 local root=::getroottable(),c=naf_read(naf_read(root,"scene"),"contents"),story=naf_read(c,"story_event");
 local objects=naf_read(naf_read(c,"battle_stage"),"obj"),p=naf_read(objects,"player"),e=naf_read(objects,"enemy");
 local session=naf_read(naf_read(root,"lib"),"session_data");
 if(!course76_started){
  if(n!=9733 || naf_read(story,"event_id")!="toutetu_stage8" || naf_read(story,"player_char")!="toutetu" ||
     naf_num(p,"life")!=70 || naf_num(e,"life")!=200 || naf_num(e,"life_max")!=200 ||
     naf_num(p,"water_pre_charge")!=670 || naf_num(p,"power_stock")!=1000 || naf_num(p,"power_charge")!=0 ||
     naf_read(session,"difficulty_name")!="easy")return ["@STAGE7 COURSE76_CHECKPOINT_REJECT","@TH175REC_STOP"];
  role_practice_phase=2;role_practice_continue=naf_num(session,"continue_count");role_practice_max=-1;role_practice_enemy=-1;
  course76_started=true;
 }
 local keys=course76_base(164813+n-9733);
 keys=keys==null?[]:clone keys;
 if(n==9733)keys.append("@STAGE7 COURSE76_BEGIN hp=70 enemy=200 wet=670 stock=1000 virtual=164813");
 if(role_practice_phase>=3 && naf_num(p,"life")>0){
  local out=[];foreach(k in keys)if(typeof k=="string" && k.find("@STAGE7 ")==0)out.append(k);
  out.append("@STAGE7 COURSE76_END phase="+role_practice_phase+" hp="+naf_num(p,"life")+" enemy="+naf_num(e,"life")+
   " stock="+naf_num(p,"power_stock")+" chain="+naf_num(p,"chain_max"));
  out.append("@TH175REC_STOP");course76_stopped=true;return out;
 }
 return keys;
}
