//@category TH175
// List exported entry points: Exports.java <out.txt>
import ghidra.app.script.GhidraScript;
import ghidra.program.model.symbol.*;
import java.io.*;
public class Exports extends GhidraScript {
 public void run() throws Exception {
  PrintWriter out=new PrintWriter(getScriptArgs()[0]);
  SymbolTable t=currentProgram.getSymbolTable();
  AddressIterator: for(ghidra.program.model.address.Address a: t.getExternalEntryPointIterator()){
    Symbol s=t.getPrimarySymbol(a); out.println(a+" "+(s==null?"?":s.getName()));
  }
  out.close();
 }
}
