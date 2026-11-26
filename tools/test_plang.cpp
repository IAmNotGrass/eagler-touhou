// plang CSV + VM timing rules (probe_plang.hpp) against hand-written scripts; no
// game data. Build: g++ -std=c++17 -O2 -DPROBE_PLANG_NO_SQUIRREL tools/test_plang.cpp
#include "probe_plang.hpp"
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
        std::cout << "PLANG_CHECK ok\n";
        return 0;
    } catch (const std::exception &e) { std::cerr << "PLANG_CHECK failed: " << e.what() << "\n"; return 1; }
}
