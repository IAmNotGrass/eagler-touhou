//@category TH175
// Functions calling an external (imported) symbol: ExtRefs.java <out.txt> NAME...
import ghidra.app.script.GhidraScript;
import ghidra.program.model.listing.*;
import ghidra.program.model.symbol.*;
import java.io.*;
public class ExtRefs extends GhidraScript {
 public void run() throws Exception {
  String[] a=getScriptArgs(); PrintWriter out=new PrintWriter(a[0]);
  SymbolTable t=currentProgram.getSymbolTable();
  for(int i=1;i<a.length;i++){
   for(Symbol s: t.getSymbols(a[i])){
    out.println("SYMBOL "+s.getName(true)+" @ "+s.getAddress());
    for(Reference r: getReferencesTo(s.getAddress())){
      out.println("  ref "+r.getFromAddress()+" "+r.getReferenceType());
      for(Reference r2: getReferencesTo(r.getFromAddress())){Function f=getFunctionContaining(r2.getFromAddress());out.println("    from "+r2.getFromAddress()+" in "+(f==null?"?":f.getName()+"@"+f.getEntryPoint()));}
      Function f=getFunctionContaining(r.getFromAddress()); if(f!=null)out.println("    in "+f.getName()+"@"+f.getEntryPoint());
    }
   }
  }
  out.close();
 }
}
