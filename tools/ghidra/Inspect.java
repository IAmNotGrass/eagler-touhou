//@category TH175
import ghidra.app.script.GhidraScript;
import ghidra.app.decompiler.*;
import ghidra.program.model.address.*;
import ghidra.program.model.listing.*;
import ghidra.program.model.symbol.*;
import java.io.*;

public class Inspect extends GhidraScript {
 public void run() throws Exception {
  PrintWriter out = new PrintWriter(getScriptArgs()[0]);
  DecompInterface dec = new DecompInterface();
  dec.openProgram(currentProgram);
  for (int i=1; i<getScriptArgs().length; i++) {
   String arg = getScriptArgs()[i];
   if (arg.startsWith("symbols:")) {
    SymbolIterator it=currentProgram.getSymbolTable().getAllSymbols(true);
    while(it.hasNext()) {
     Symbol s=it.next();
     if(s.getName(true).contains(arg.substring(8))) out.println(s.getAddress()+" "+s.getName(true));
    }
    continue;
   }
   if(arg.startsWith("table:")) {
    String[] parts=arg.split(":"); Address a=toAddr(parts[1]);
    for(int k=0;k<Integer.parseInt(parts[2]);k++) {
     int v=getInt(a.add(k*4));
     out.printf("%s +%02x %08x %s%n",a,k*4,v,getSymbolAt(toAddr(Integer.toUnsignedLong(v))));
    }
    continue;
   }
   Address a=toAddr(arg);
   Function f=getFunctionAt(a);
   if(f==null)f=getFunctionContaining(a);
   if(f==null) {
    out.println("No function at "+a+" containing="+getFunctionContaining(a));
    disassemble(a); f=createFunction(a,null);
   }
   if(f==null) continue;
   out.println("\nFUNCTION "+f.getName(true)+" "+f.getEntryPoint());
   ReferenceIterator refs=currentProgram.getReferenceManager().getReferencesTo(a);
   while(refs.hasNext()) out.println("REF "+refs.next());
   DecompileResults r=dec.decompileFunction(f,40,monitor);
   if(r.decompileCompleted()) out.println(r.getDecompiledFunction().getC()); else out.println(r.getErrorMessage());
  }
  out.close(); dec.dispose();
 }
}
