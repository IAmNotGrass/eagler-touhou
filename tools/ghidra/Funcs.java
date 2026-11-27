//@category TH175
// Memory blocks and every defined function with its body size: Funcs.java <out.txt>
import ghidra.app.script.GhidraScript;
import ghidra.program.model.listing.*;
import ghidra.program.model.mem.*;
import java.io.*;
public class Funcs extends GhidraScript {
 public void run() throws Exception {
  PrintWriter out=new PrintWriter(getScriptArgs()[0]);
  for(MemoryBlock b: currentProgram.getMemory().getBlocks())out.println("BLOCK "+b.getName()+" "+b.getStart()+" size "+b.getSize()+(b.isExecute()?" x":""));
  for(Function f: currentProgram.getFunctionManager().getFunctions(true))out.println("FN "+f.getEntryPoint()+" "+f.getBody().getNumAddresses()+" "+f.getName());
  out.close();
 }
}
