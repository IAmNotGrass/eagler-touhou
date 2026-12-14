// plang CSV + VM timing rules (probe_plang.hpp) against hand-written scripts; no
// game data. Build: g++ -std=c++17 -O2 -DPROBE_PLANG_NO_SQUIRREL tools/test_plang.cpp
#include "probe_plang.hpp"
#include <cmath>
#include <iostream>
using namespace probe_plang;
static void expect(bool ok, const char *what) { if (!ok) throw std::runtime_error(what); }
static std::vector<char> bytes(const std::string &s) { return std::vector<char>(s.begin(), s.end()); }

struct Fixture {
    std::map<std::string, std::string> files;
    std::vector<CommandHandler> commands;
    std::vector<RowHandler> rows;
    std::unique_ptr<Core> vm; Ext ext; std::vector<std::string> log;
    explicit Fixture(std::map<std::string, std::string> f) : files(std::move(f)) {
        vm.reset(new Core);
        vm->load_file = [this](const std::string &p, std::vector<char> &b) { auto i = files.find(p); if (i == files.end()) return false; b = bytes(i->second); return true; };
        commands.push_back([this](Core &, std::vector<std::string> &a) { return ext_command(ext, a); });
        commands.push_back([this](Core &, std::vector<std::string> &a) { if (a[0] == "Log") { log.push_back(a[1]); return 0; } return 1; });
        commands.push_back(core_command);
        rows.push_back([this](Core &, const char *t, std::vector<std::string> &a) { return ext_row(ext, t, a); });
        vm->commands = &commands; vm->row_handlers = &rows; vm->events[1] = 1;
        ext.core = vm.get(); vm->bound = &ext;
        expect(vm->load("main.pl"), "load");
    }
    int step() { vm->interactive(); return vm->state; }
};

int main() {
    try {
        // CSV: BOM, quoted cells with "" and newlines, text after the closing quote
        // dropped, blank lines and the empty row after the final newline kept.
        Table t = Table::parse(bytes("\xEF\xBB\xBF,A,\"x\"\"y\"z\r\n\r\n\"two\nlines\",B\r\n"));
        expect(t.row_count() == 4, "rows");
        expect(std::string(t.get(1, 0)) == "A" && std::string(t.get(2, 0)) == "x\"y", "quoted cell");
        expect(std::string(t.get(0, 2)) == "two\nlines", "multi-line cell");
        expect(t.maxc == 3 && t.columns() == 4 && t.get(3, 0) == nullptr && std::string(t.get(2, 1)) == "", "column bound");

        // One row per step; comment-only and blank rows still cost a step; a label
        // row sets the routine name; Sleep N waits N steps; "&" runs the next row now.
        Fixture f({{"main.pl", "# header\r\n,Log,a\r\n\r\n:main\r\n,Log,b&\r\n,Log,c\r\n,Sleep,2\r\n,Log,d\r\n,Exit\r\n"}});
        f.step(); expect(f.log.empty(), "comment row costs a step");
        f.step(); expect(f.log.size() == 1, "first command");
        f.step(); expect(f.vm->routine.empty(), "blank row costs a step");
        f.step(); expect(f.vm->routine.size() == 1 && f.vm->routine.back() == "main", "label sets routine");
        f.step(); expect(f.log.size() == 3, "& continues in the same step");
        f.step(); f.step(); f.step(); expect(f.log.size() == 3, "Sleep 2 holds two steps");
        f.step(); expect(f.log.size() == 4 && f.log[3] == "d", "after sleep");
        f.step(); expect(f.vm->state == 2, "Exit");

        // Argument slots from a wider row must not turn an empty cell into
        // an argument or keep the next command asynchronous.
        Fixture chain({{"main.pl", ",Log,first,long,&\n,Log,%%val%%,&\n,Log,\n,Log,after\n"}});
        chain.vm->globals["val"]="second";
        chain.step();
        expect(chain.log == std::vector<std::string>({"first","second",""}), "row reuse and substitution");
        chain.step();
        expect(chain.log.size()==4 && chain.log.back()=="after","short row stops chain");

        // GoSub through a label name binds %%1%%; Return restores; unknown %%X%% is <NULL>.
        Fixture g({{"main.pl", ",GoTo,start\r\n:SAY\r\n,Log,%%1%%-%%X%%\r\n,Return\r\n:start\r\n,SAY,hello\r\n,Log,back\r\n"}});
        for (int i = 0; i < 6; ++i) g.step();
        expect(g.log.size() == 2 && g.log[0] == "hello-<NULL>" && g.log[1] == "back", "gosub args and return");

        // Include replaces its row and resolves ./ against the including file.
        Fixture h({{"main.pl", ",Include,\"lib/a.pl\"\r\n,Log,after\r\n"}, {"lib/a.pl", ",Include,./b.pl\r\n"}, {"lib/b.pl", ",Log,inner\r\n"}});
        // Each included file brings its own trailing empty row, which costs a step.
        for (int i = 0; i < 5; ++i) h.step();
        expect(h.log.size() == 1 && h.log[0] == "inner", "include runs the included rows first");
        h.step();
        expect(h.log.size() == 2 && h.log[1] == "after", "include");

        // Show N: first step on the command frame, N-1 more waiting steps (state 3).
        // A line of text waits at '@' until event 1, then clears.
        Fixture k({{"main.pl", ",Object,o,0,0\r\n,Show,o,3\r\n,Log,shown\r\n\"hi@\"\r\n,Log,read\r\n"}});
        k.step(); k.step(); expect(k.vm->tasks.size() == 1, "show queued");
        k.step(); expect(k.vm->state == 3 && k.log.empty(), "waiting");
        k.step(); expect(k.log.size() == 1, "show done after 3 steps");
        k.step(); expect(k.ext.shown.size() == 1 && k.ext.shown[0] == "hi" && k.vm->events[1] == 0, "text shown, event 1 reset");
        k.step(); k.step(); expect(k.log.size() == 1, "waits for event 1");
        k.vm->events[1] = 1; k.step(); expect(k.log.size() == 2 && k.ext.shown.empty(), "advanced and cleared");
        {   // rendering state (plang.avs 0f8e7430, 0f8e72d0, 0f8e6640, 0f8e6bd0, 0f8e4c30)
            Ext e;
            std::vector<std::string> a(64);
            auto cmd = [&](std::initializer_list<std::string> items) { std::vector<std::string> v(items); v.resize(64); ext_command(e, v); };
            cmd({"Balloon", "C", "BALLOON_TYPE_DYNAMIC", "dyn.png", "tail=\"image:1; align:center; x:0; y:-6;\"", "textbox=\"background-image:paper.png;\"", "style=\"border:9\""});
            const BalloonDef &d = e.balloon_defs.at("C");
            expect(d.type == 1 && d.tail_image == 1 && d.tail_align == 1 && d.tail_y == -6 && d.border == 9 && d.background == "paper.png" && d.width == -1, "dynamic balloon spec");
            cmd({"Balloon", "S", "BALLOON_TYPE_STATIC", "s.png", "anchor=\"x:53; y:133;\"", "textbox=\"left:71; top:56; width:216; height:55; align:center; valign:middle; wordwrap:break;\""});
            const BalloonDef &st = e.balloon_defs.at("S");
            expect(st.type == 0 && st.tail_image == 0 && st.anchor_x == 53 && st.anchor_y == 133 && st.left == 71 && st.top == 56 && st.width == 216 && st.height == 55 && st.align == 1 && st.valign == 1 && st.wordwrap == 2, "static balloon spec");
            cmd({"SetFocusOffset", "0", "0", "-15", "10"}); cmd({"SetFocusBrightness", "100", "60"});
            cmd({"Object", "a", "1", "2", "false"}); cmd({"NewObject", "b", "0", "0", "true"});
            expect(e.objects.front().focus_x == -15 && e.objects.back().flip, "object defaults");
            expect(e.set_focus("a") == 0 && e.objects.back().name == "a" && e.focused == &e.objects.back(), "focus moves the object last");
            expect(e.set_focus("missing") != 0 && e.focused->name == "a", "unknown focus keeps the old one");
            cmd({"DefaultBalloon", "C"});
            e.append_text("one", ""); e.append_text(" two", "");
            expect(e.focused->balloons.size() == 1 && e.focused->balloons.front().text == "one two", "pieces share a balloon");
            e.clear_balloons(); expect(e.focused->balloons.empty(), "cleared");
            e.exists = [](const std::string &f) { return f == "p/01_r.png" || f == "q/01.png"; };
            cmd({"DefineImage", "face", "p/01.png", "-5", "0", "220", "148"});
            e.set_image("b", "face", 0, 0, 0, 0);
            Object &b = *e.find("b");
            expect(b.image_path == "p/01_r.png" && b.mirrored_file && b.def_x == -5 && b.anchor_x == 220, "flipped object prefers _r");
            e.set_image("a", "q/01.png", 1, 2, 3, 4);
            expect(e.find("a")->image_path == "q/01.png" && !e.find("a")->mirrored_file && e.find("a")->anchor_y == 4, "plain image");
            auto copy = prepare(e);
            expect(copy.size() == 2 && e.find("a")->focus_x == -11.25f && e.find("a")->focus_y == 7.5f && e.find("a")->brightness == 1.0f, "focused object eases a quarter of the way");
            expect(e.find("b")->focus_x == -15 && std::fabs(e.find("b")->brightness - 0.8f) < 1e-6f, "unfocused brightness halves toward 0.6");
        }
        std::cout << "PLANG_CHECK ok\n";
        return 0;
    } catch (const std::exception &e) { std::cerr << "PLANG_CHECK failed: " << e.what() << "\n"; return 1; }
}
