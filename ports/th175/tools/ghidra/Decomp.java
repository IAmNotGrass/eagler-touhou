//@category TH175
// Decompile the functions containing the given addresses.
// analyzeHeadless <proj-dir> <proj> -process <prog> -noanalysis -readOnly -scriptPath tools/ghidra -postScript Decomp.java <out.txt> 0xADDR...
import ghidra.app.script.GhidraScript;
import ghidra.app.decompiler.*;
import ghidra.program.model.address.*;
import ghidra.program.model.listing.*;
import java.io.*;
public class Decomp extends GhidraScript {
 public void run() throws Exception {
  String[] a=getScriptArgs(); PrintWriter out=new PrintWriter(a[0]);
  DecompInterface dec=new DecompInterface(); dec.openProgram(currentProgram);
  for(int i=1;i<a.length;i++){
    Address t=toAddr(a[i]); Function f=getFunctionContaining(t);
    if(f==null){disassemble(t); f=createFunction(t,null);}
    if(f==null){out.println("no function at "+t); continue;}
    out.println("\n==== FUNCTION "+f.getName()+" "+f.getEntryPoint()+" (for "+t+")");
    DecompileResults r=dec.decompileFunction(f,90,monitor);
    out.println(r.decompileCompleted()?r.getDecompiledFunction().getC():r.getErrorMessage());
  }
  out.close(); dec.dispose();
 }
}
