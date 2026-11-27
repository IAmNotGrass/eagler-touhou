//@category TH175
// Memory helpers. Arguments after <out.txt>:
//   0xADDR            references to ADDR
//   bytes:0xADDR      16 bytes at ADDR
//   vt:0xADDR,N       N pointer-sized entries at ADDR
//   f32:0xADDR,N / f64:0xADDR,N   N floats / doubles at ADDR
//   find:HEX          every occurrence of the byte string, with references
//   str:TEXT          every NUL-terminated occurrence of TEXT, with references
//   dis:0xADDR,N      disassemble N instructions from ADDR
//   ins:TEXT          every instruction whose text contains TEXT
//   vftables:TEXT     RTTI vftables whose name contains TEXT, with entries
import ghidra.app.script.GhidraScript;
import ghidra.program.model.address.*;
import ghidra.program.model.listing.*;
import ghidra.program.model.symbol.*;
import ghidra.program.model.mem.*;
import java.io.*;
public class Mem extends GhidraScript {
 PrintWriter out;
 void refs(Address at){for(Reference r:getReferencesTo(at)){Function f=getFunctionContaining(r.getFromAddress());out.println("  from "+r.getFromAddress()+" in "+(f==null?"?":f.getName()+"@"+f.getEntryPoint()));}}
 public void run() throws Exception {
  String[] a=getScriptArgs(); out=new PrintWriter(a[0]); Memory m=currentProgram.getMemory();
  for(int i=1;i<a.length;i++){ String s=a[i];
    if(s.startsWith("bytes:")){Address t=toAddr(s.substring(6));byte[] b=new byte[16];m.getBytes(t,b);StringBuilder sb=new StringBuilder();for(byte x:b)sb.append(String.format("%02x",x&0xff));out.println("BYTES "+t+" "+sb);continue;}
    if(s.startsWith("f32:")||s.startsWith("f64:")){boolean d=s.startsWith("f64:");String[] p=s.substring(4).split(",");Address t=toAddr(p[0]);int n=Integer.parseInt(p[1]);
      for(int k=0;k<n;k++){Address q=t.add(k*(d?8:4));if(d){long v=m.getLong(q);out.println(String.format("F64 %s %016x %s",q,v,Double.toString(Double.longBitsToDouble(v))));}
        else{int v=m.getInt(q);out.println(String.format("F32 %s %08x %s",q,v,Float.toString(Float.intBitsToFloat(v))));}}continue;}
    if(s.startsWith("vt:")){String[] p=s.substring(3).split(",");Address t=toAddr(p[0]);int n=Integer.parseInt(p[1]);for(int k=0;k<n;k++)out.println(String.format("VT %s +0x%x -> %08x",t,k*4,m.getInt(t.add(k*4))));continue;}
    if(s.startsWith("find:")||s.startsWith("str:")){
      byte[] b; boolean whole=s.startsWith("str:");
      if(whole){b=(s.substring(4)+"\0").getBytes("UTF-8");}else{String h=s.substring(5);b=new byte[h.length()/2];for(int k=0;k<b.length;k++)b[k]=(byte)Integer.parseInt(h.substring(2*k,2*k+2),16);}
      Address at=currentProgram.getMinAddress();
      while(true){at=m.findBytes(at,b,null,true,monitor);if(at==null)break;
        boolean ok=true;if(whole){try{if(m.getByte(at.subtract(1))!=0)ok=false;}catch(Exception e){}}
        if(ok){out.println("FOUND "+at);refs(at);} at=at.add(1);}
      continue;}
    if(s.startsWith("dis:")){String[] p=s.substring(4).split(",");Address t=toAddr(p[0]);int n=Integer.parseInt(p[1]);out.println("==== "+t);
      Address at=t;
      for(int k=0;k<n;k++){Instruction ins=getInstructionAt(at);if(ins==null){disassemble(at);ins=getInstructionAt(at);}
        if(ins==null){out.println(at+"  ??");break;}
        out.println(ins.getAddress()+"  "+ins);at=ins.getMaxAddress().add(1);}continue;}
    if(s.startsWith("ins:")){String t=s.substring(4);InstructionIterator it=currentProgram.getListing().getInstructions(true);
      while(it.hasNext()){Instruction ins=it.next();if(ins.toString().contains(t)){Function f=getFunctionContaining(ins.getAddress());out.println(ins.getAddress()+" "+(f==null?"?":f.getName())+"  "+ins);}}continue;}
    if(s.startsWith("vftables:")){String t=s.substring(9);SymbolIterator it=currentProgram.getSymbolTable().getAllSymbols(true);
      while(it.hasNext()){Symbol y=it.next();String n=y.getName(true);if(!n.endsWith("vftable")||!n.contains(t))continue;out.println("VFTABLE "+n+" @ "+y.getAddress());
        for(int k=0;k<64;k++){int v=m.getInt(y.getAddress().add(k*4));Address fa=toAddr(Integer.toUnsignedLong(v));if(!m.contains(fa)||!m.getBlock(fa).isExecute())break;Function f=getFunctionAt(fa);out.println(String.format("  +0x%02x %08x %s",k*4,v,f==null?"":f.getName()));}}continue;}
    Address t=toAddr(s);out.println("REFS to "+t);refs(t);
  }
  out.close();
 }
}
