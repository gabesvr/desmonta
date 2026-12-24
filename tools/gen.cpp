// Gerador + solver de fases. Retirar uma peça nunca atrapalha as outras, então
// basta procurar (BFS) a próxima saída possível, tirar a peça e repetir.
#include <bits/stdc++.h>
#include <thread>
#include <mutex>
using namespace std;
typedef unsigned __int128 B;
typedef vector<pair<int,int>> Shape;
struct Blk{int c,x,y;Shape s;int axis=0,ice=0,in=-1,in2=-1,key=-1;int w,h;};
struct Cel{int x,y,v;};   // caixote: v = saídas até abrir; tapete: v = cor que passa
struct Gate{int side,line,a,len,c,lock=0;};
struct Mv{int b,x,y,g;};
struct Lvl{int W,H;vector<string> m;vector<Blk> b;vector<Gate> g;vector<Cel> crates,mats;vector<Mv> sol;int moves=0;int firstExits=0;int prep=0,deep=0,out=0,room=0;   // room: arrumações possíveis quando travou
  // rearrumar peças é o que dá trabalho; muitas seguidas sem nenhuma saída, mais ainda
  double diff()const{return moves+prep+deep*2.;}};
struct Spec{vector<string> m;int nb;int nc;double fill;int big;int axis,ice,dbl,lock;int target;int hard;int checker;double extra=0;int key=0,tri=0,crate=0,mat=0,nova=0;};
const int DX[4]={0,1,0,-1},DY[4]={-1,0,1,0};
static void dims(Blk&b){b.w=b.h=0;for(auto&p:b.s){b.w=max(b.w,p.first+1);b.h=max(b.h,p.second+1);}}
struct Solver{
  Lvl&L;int W,H;B board=0;vector<B> sh;vector<B> no;vector<char> al;   // no: tapetes que a peça não pisa; al: ainda no tabuleiro
  Solver(Lvl&l):L(l),W(l.W),H(l.H){for(int y=0;y<H;y++)for(int x=0;x<W;x++)if(L.m[y][x]=='.')board|=(B)1<<(y*W+x);
    for(auto&b:L.b){B s=0;for(auto&p:b.s)s|=(B)1<<(p.second*W+p.first);sh.push_back(s);B q=0;for(auto&m:L.mats)if(m.v!=b.c)q|=(B)1<<(m.y*W+m.x);no.push_back(q);}al.assign(L.b.size(),1);}
  B open(int i,int removed){B q=board&~no[i];for(auto&c:L.crates)if(c.v>removed)q&=~((B)1<<(c.y*W+c.x));return q;}
  bool stuck(int i,int removed){auto&b=L.b[i];return b.ice>removed||(b.key>=0&&al[b.key]);}
  bool in(int x,int y){return x>=0&&y>=0&&x<W&&y<H&&L.m[y][x]=='.';}
  int exitGate(int i,int c,int x,int y,B occ,int removed){ // occ sem a peça i
    auto&b=L.b[i];B can=open(i,removed)&~occ;
    for(int g=0;g<(int)L.g.size();g++){auto&G=L.g[g];if(G.c!=c||G.lock>removed)continue;
      if(b.axis==1&&G.side%2==0)continue;if(b.axis==2&&G.side%2==1)continue;
      bool v=G.side%2==0;int lo=v?x:y,hi=lo+(v?b.w:b.h)-1;if(lo<G.a||hi>G.a+G.len-1)continue;
      int lead=G.side==0?y:G.side==2?y+b.h-1:G.side==3?x:x+b.w-1;if(lead!=G.line)continue;
      bool ok=true;for(auto&p:b.s){int cx=x+p.first,cy=y+p.second;
        while(ok&&(v?cy:cx)!=G.line){cx+=DX[G.side];cy+=DY[G.side];if(!in(cx,cy)||!(can>>(cy*W+cx)&1))ok=false;}}
      if(ok)return g;}
    return -1;}
  template<class F> bool reach(int i,int x0,int y0,B occ,int removed,F f){
    auto&b=L.b[i];if(stuck(i,removed))return false;B can=open(i,removed);
    bool seen[128]={0};int q[128],n=0,h=0;q[n++]=y0*W+x0;seen[q[0]]=1;
    while(h<n){int p=q[h++],x=p%W,y=p/W;if(f(x,y))return true;
      for(int d=0;d<4;d++){if(b.axis==1&&d%2==0)continue;if(b.axis==2&&d%2==1)continue;
        int nx=x+DX[d],ny=y+DY[d];if(nx<0||ny<0||nx+b.w>W||ny+b.h>H)continue;int np=ny*W+nx;if(seen[np])continue;
        B s=sh[i]<<np;if((s&~can)||(s&occ))continue;seen[np]=1;q[n++]=np;}}
    return false;}
  bool solve(size_t cap){
    static thread_local vector<uint8_t> st;static thread_local vector<int> par;static thread_local vector<Mv> mv;static thread_local vector<uint64_t> hs,tab;
    size_t ts=1;while(ts<cap*4+1024)ts<<=1;
    int n=L.b.size();vector<uint8_t> cur(n);vector<int>col(n),in2(n),in3(n);al.assign(n,1);auto&alive=al;for(int i=0;i<n;i++){cur[i]=L.b[i].y*W+L.b[i].x;col[i]=L.b[i].c;in2[i]=L.b[i].in;in3[i]=L.b[i].in2;}
    int left=n,removed=0;L.sol.clear();L.firstExits=0;L.prep=0;L.deep=0;L.out=0;
    {B all=0;for(int i=0;i<n;i++)all|=sh[i]<<cur[i];for(int i=0;i<n;i++){B o=all&~(sh[i]<<cur[i]);if(reach(i,cur[i]%W,cur[i]/W,o,0,[&](int x,int y){return exitGate(i,col[i],x,y,o,0)>=0;}))L.firstExits++;}}
    auto mix=[](uint64_t x){x+=0x9e3779b97f4a7c15ull;x=(x^(x>>30))*0xbf58476d1ce4e5b9ull;x=(x^(x>>27))*0x94d049bb133111ebull;return x^(x>>31);};
    while(left){
      vector<uint64_t> cls(n);for(int i=0;i<n;i++)cls[i]=mix((uint64_t)sh[i])^mix((uint64_t)(sh[i]>>64)+77)^mix(col[i]*1000+in2[i]*50+L.b[i].axis*7+(L.b[i].ice>removed?L.b[i].ice*100000:0)+12345)^mix((in3[i]+2)*131+(L.b[i].key>=0&&al[L.b[i].key]?7919:0));
      auto Z=[&](int i,int p){return mix(cls[i]+p*0x1234567ull);};
      tab.assign(ts,0);auto ins=[&](uint64_t h){if(!h)h=1;size_t k=h&(ts-1);while(tab[k]){if(tab[k]==h)return false;k=(k+1)&(ts-1);}tab[k]=h;return true;};
      st.assign(cur.begin(),cur.end());par.assign(1,-1);mv.assign(1,{-1,0,0,-1});uint64_t h0=0;for(int i=0;i<n;i++)if(alive[i])h0+=Z(i,cur[i]);hs.assign(1,h0);ins(h0);
      bool found=false;Mv ex{};int fi=-1;
      for(size_t h=0;h<par.size()&&!found;h++){copy(st.begin()+h*n,st.begin()+(h+1)*n,cur.begin());B all=0;for(int i=0;i<n;i++)if(alive[i])all|=sh[i]<<cur[i];
        for(int i=0;i<n&&!found;i++)if(alive[i]){B o=all&~(sh[i]<<cur[i]);
          if(reach(i,cur[i]%W,cur[i]/W,o,removed,[&](int x,int y){int g=exitGate(i,col[i],x,y,o,removed);if(g>=0){ex={i,x,y,g};return true;}return false;})){found=true;fi=h;}}
        if(found)break;if(par.size()>cap){L.room=par.size();return false;}
        uint64_t hh=hs[h];
        for(int i=0;i<n;i++)if(alive[i]){B o=all&~(sh[i]<<cur[i]);uint64_t base=hh-Z(i,cur[i]);
          reach(i,cur[i]%W,cur[i]/W,o,removed,[&](int x,int y){int p=y*W+x;uint64_t nh=base+Z(i,p);if(par.size()<cap*2&&ins(nh)){size_t q=st.size();st.resize(q+n);copy(cur.begin(),cur.end(),st.begin()+q);st[q+i]=p;par.push_back(h);mv.push_back({i,x,y,-1});hs.push_back(nh);}return false;});}}
      if(!found){L.room=par.size();return false;}
      vector<Mv> path;for(int k=fi;k>0;k=par[k])path.push_back(mv[k]);reverse(path.begin(),path.end());
      L.prep+=path.size();L.deep=max(L.deep,(int)path.size());
      for(auto&m:path)L.sol.push_back(m);L.sol.push_back(ex);
      copy(st.begin()+(size_t)fi*n,st.begin()+(size_t)(fi+1)*n,cur.begin());cur[ex.b]=ex.y*W+ex.x;
      L.out++;if(in2[ex.b]>=0&&col[ex.b]!=in2[ex.b]){col[ex.b]=in2[ex.b];in2[ex.b]=in3[ex.b];in3[ex.b]=-1;}else{alive[ex.b]=0;left--;removed++;}
    }
    L.moves=L.sol.size();return true;}
};
Shape S(vector<string> r){Shape s;for(int y=0;y<(int)r.size();y++)for(int x=0;x<(int)r[y].size();x++)if(r[y][x]=='#')s.push_back({x,y});return s;}
vector<Shape> smallS={S({"#"}),S({"##"}),S({"#","#"}),S({"##"}),S({"#","#"}),S({"###"}),S({"#","#","#"}),S({"##","# "}),S({"##"," #"}),S({"# ","##"}),S({" #","##"})};
vector<Shape> bigS={S({"##","##"}),S({"##","##"}),S({"###","###"}),S({"##","##","##"}),S({"###","#  "}),S({"###","  #"}),S({"# ","# ","##"}),S({" #"," #","##"}),S({"##","# ","# "}),S({"##"," #"," #"}),S({"###"," # "}),S({" # ","###"}),S({"# ","##","# "}),S({" #","##"," #"}),S({" # ","###"," # "}),S({"## "," ##"}),S({" #","##","# "}),S({"####"}),S({"#","#","#","#"})};
// peças grandes que se enganchem umas nas outras (só a partir da fase 41)
vector<Shape> hookS={S({"###","# #"}),S({"# #","###"}),S({"##","# ","##"}),S({"##"," #","##"}),S({"###","#  ","#  "}),S({"###","  #","  #"}),S({"#  ","#  ","###"}),S({"  #","  #","###"})};
// formatos das fases 81 a 200
vector<Shape> novaS={S({"## "," # "," ##"}),S({" ##"," # ","## "}),S({"#  ","## "," ##"}),S({"  #"," ##","## "}),S({"###"," # "," # "}),S({" # "," # ","###"}),S({"#  ","###","#  "}),S({"  #","###","  #"}),
  S({"# #","###","# #"}),S({"###"," # ","###"}),S({"##","##","# "}),S({"##","##"," #"}),S({"###","## "}),S({"###"," ##"}),S({"####"," #  "}),S({"####","  # "}),S({"# ","##","# ","# "}),S({" #","##"," #"," #"}),S({"####","#   "}),S({"####","   #"}),S({"####","#  #"}),S({"##","# ","# ","##"}),S({" ##","## "," # "}),S({"## "," ##"," # "})};
// a peça cabe na porta? A que só anda numa direção precisa já estar na linha dela.
bool lines(const Blk&b,const Gate&g){bool v=g.side%2==0;if((v?b.w:b.h)>g.len||(b.axis==1&&v)||(b.axis==2&&!v))return false;
  if(!b.axis)return true;int lo=v?b.x:b.y;return lo>=g.a&&lo+(v?b.w:b.h)<=g.a+g.len;}
bool make(const Spec&sp,mt19937&r,Lvl&L){
  auto R=[&](int n){return (int)(r()%n);};
  L=Lvl();L.m=sp.m;L.H=sp.m.size();L.W=sp.m[0].size();vector<string> occ=sp.m;int cells=0;for(auto&s:occ)for(char c:s)cells+=c=='.';
  vector<int> pal={0,1,2,3,4,5,6,7};shuffle(pal.begin(),pal.end(),r);
  // cores parecidas não aparecem juntas em fases com poucas cores
  pal.resize(sp.nc);
  auto put=[&](Shape s,int c)->bool{Blk b;b.s=s;b.c=c;dims(b);for(int t=0;t<(sp.extra?200:30);t++){b.x=R(L.W);b.y=R(L.H);bool ok=b.x+b.w<=L.W&&b.y+b.h<=L.H;
      if(ok)for(auto&p:s)if(occ[b.y+p.second][b.x+p.first]!='.'){ok=false;break;}
      if(ok){for(auto&p:s)occ[b.y+p.second][b.x+p.first]='x';L.b.push_back(b);return true;}}return false;};
  if(sp.checker){for(int i=0;i<sp.nb;i++)if(!put(bigS[R(15)],pal[i%sp.nc]))return false;
    for(int y=0;y<L.H;y++)for(int x=0;x<L.W;x++)if(occ[y][x]=='.'){Blk b;b.s=S({"#"});b.c=(x+y)%2?8:9;b.x=x;b.y=y;dims(b);L.b.push_back(b);}
  }else{int used=0;vector<Shape> pick;for(int i=0;i<sp.nb;i++)pick.push_back(sp.nova&&R(100)<sp.nova?novaS[R(novaS.size())]:R(100)<sp.extra?hookS[R(hookS.size())]:R(100)<sp.big?bigS[R(bigS.size())]:smallS[R(smallS.size())]);
    if(sp.extra)stable_sort(pick.begin(),pick.end(),[](const Shape&a,const Shape&b){return a.size()>b.size();});   // grandes primeiro, senão não cabem
    for(int i=0;i<sp.nb;i++){if(!put(pick[i],pal[i%sp.nc]))return false;used+=pick[i].size();}
    double f=(double)used/cells;if(f<sp.fill-.07||f>sp.fill+.07)return false;}
  int n=L.b.size();auto pick=[&](int k,auto f){for(int t=0,c=0;t<60&&c<k;t++){if(f(L.b[R(n)]))c++;}};
  pick(sp.axis,[&](Blk&b){if(b.axis||b.s.size()<2||b.c>7)return false;b.axis=1+R(2);return true;});
  pick(sp.ice,[&](Blk&b){if(b.axis||b.ice||b.s.size()<2||b.c>7)return false;b.ice=1+R(max(2,min(n/2,6)));return true;});
  if(sp.nc>1)pick(sp.dbl,[&](Blk&b){if(b.ice||b.in>=0||b.s.size()<2||b.c>7)return false;do b.in=pal[R(sp.nc)];while(b.in==b.c);return true;});
  for(int t=0,k=0;t<200&&k<sp.tri&&sp.nc>2;t++){auto&b=L.b[R(n)];if(b.ice||b.in2>=0||b.s.size()<2||b.c>7)continue;while(b.in<0||b.in==b.c)b.in=pal[R(sp.nc)];do b.in2=pal[R(sp.nc)];while(b.in2==b.in);k++;}
  vector<int> cols(pal);if(sp.checker){cols.push_back(8);cols.push_back(9);}
  set<pair<int,int>> usedOut;auto inb=[&](int x,int y){return x>=0&&y>=0&&x<L.W&&y<L.H&&L.m[y][x]=='.';};
  for(int c:cols){vector<int> need;for(int i=0;i<n;i++)if(L.b[i].c==c||L.b[i].in==c||L.b[i].in2==c)need.push_back(i);
    for(int tries=0;!need.empty()&&tries<(sp.extra?400:80);tries++){Gate g;g.c=c;g.side=R(4);bool v=g.side%2==0;auto&b=L.b[need[0]];
      if(b.axis==1&&v)continue;if(b.axis==2&&!v)continue;g.len=v?b.w:b.h;if(g.len>4)continue;if(R(3)==0&&g.len<3)g.len++;
      int x=R(L.W),y=R(L.H);if(sp.extra&&b.axis)(v?x:y)=v?b.x:b.y;g.a=v?x:y;g.line=v?y:x;bool ok=true;vector<pair<int,int>> o;
      for(int k=0;k<g.len&&ok;k++){int cx=v?x+k:x,cy=v?y:y+k;int ox=cx+DX[g.side],oy=cy+DY[g.side];if(!inb(cx,cy)||inb(ox,oy)||usedOut.count({ox,oy}))ok=false;
        // a porta precisa de espaço livre do lado de fora
        if(ok&&inb(ox+DX[g.side],oy+DY[g.side]))ok=false;o.push_back({ox,oy});}
      if(!ok)continue;for(auto&p:o)usedOut.insert(p);L.g.push_back(g);
      vector<int> rest;for(int i:need){auto&k=L.b[i];bool fit=sp.extra?lines(k,g):(v?k.w:k.h)<=g.len&&!(k.axis==1&&v)&&!(k.axis==2&&!v);if(!fit)rest.push_back(i);}need=rest;}
    if(!need.empty())return false;}
  if((int)L.g.size()>(sp.nc+(sp.extra?4:sp.checker?3:2)))return false;
  for(int i=0;i<sp.lock;i++)L.g[R(L.g.size())].lock=2+R(max(1,n/2-1));
  return true;}
vector<string> rect(int w,int h){return vector<string>(h,string(w,'.'));}
vector<string> cut(vector<string> m,int x,int y,int w,int h){for(int j=y;j<y+h;j++)for(int i=x;i<x+w;i++)m[j][i]='#';return m;}
vector<string> corners(int w,int h){auto m=rect(w,h);m[0][0]=m[0][w-1]=m[h-1][0]=m[h-1][w-1]='#';return m;}
void show(const Lvl&L,int num,int hard,int time,bool last){
  fprintf(stderr,"fase %d: %dx%d pecas %zu portas %zu movs %d arrumar %d seguidas %d livres %d tempo %d dif %.0f\n",num,L.W,L.H,L.b.size(),L.g.size(),L.moves,L.prep,L.deep,L.firstExits,time,L.diff());
  printf("{\"w\":%d,\"h\":%d,\"hard\":%d,\"time\":%d,\"cells\":[",L.W,L.H,hard,time);
  for(int y=0;y<L.H;y++)printf("%s\"%s\"",y?",":"",L.m[y].c_str());printf("],\"blocks\":[");
  for(size_t i=0;i<L.b.size();i++){auto&b=L.b[i];printf("%s{\"c\":%d,\"x\":%d,\"y\":%d,\"axis\":%d,\"ice\":%d,\"in\":%d,",i?",":"",b.c,b.x,b.y,b.axis,b.ice,b.in);if(b.in2>=0)printf("\"in2\":%d,",b.in2);if(b.key>=0)printf("\"key\":%d,",b.key);printf("\"s\":[");
    for(size_t j=0;j<b.s.size();j++)printf("%s[%d,%d]",j?",":"",b.s[j].first,b.s[j].second);printf("]}");}
  printf("],\"gates\":[");for(size_t i=0;i<L.g.size();i++){auto&g=L.g[i];printf("%s{\"side\":%d,\"line\":%d,\"a\":%d,\"len\":%d,\"c\":%d,\"lock\":%d}",i?",":"",g.side,g.line,g.a,g.len,g.c,g.lock);}
  auto cels=[](const char*t,const vector<Cel>&v){if(v.empty())return;printf("],\"%s\":[",t);for(size_t i=0;i<v.size();i++)printf("%s[%d,%d,%d]",i?",":"",v[i].x,v[i].y,v[i].v);};cels("crates",L.crates);cels("mats",L.mats);
  printf("],\"sol\":[");for(size_t i=0;i<L.sol.size();i++)printf("%s[%d,%d,%d,%d]",i?",":"",L.sol[i].b,L.sol[i].x,L.sol[i].y,L.sol[i].g);
  printf("]}%s\n",last?"":",");fflush(stdout);}
int sorte(){return getenv("SORTE")?atoi(getenv("SORTE")):0;}
// ---------- fases 41 a 80: em vez de só sortear, melhora a fase aos poucos ----------
bool mutate(Lvl&L,mt19937&r){
  auto R=[&](int n){return (int)(r()%n);};int n=L.b.size();
  vector<string> occ=L.m;for(auto&b:L.b)for(auto&p:b.s)occ[b.y+p.second][b.x+p.first]='x';
  auto lift=[&](Blk&b,char c){for(auto&p:b.s)occ[b.y+p.second][b.x+p.first]=c;};
  auto fit=[&](const Blk&b,int x,int y){if(x<0||y<0||x+b.w>L.W||y+b.h>L.H)return false;for(auto&p:b.s)if(occ[y+p.second][x+p.first]!='.')return false;return true;};
  auto inb=[&](int x,int y){return x>=0&&y>=0&&x<L.W&&y<L.H&&L.m[y][x]=='.';};
  int k=R(100);
  if(k<45){auto&b=L.b[R(n)];lift(b,'.');for(int t=0;t<40;t++){int x=R(L.W),y=R(L.H);if((x!=b.x||y!=b.y)&&fit(b,x,y)){b.x=x;b.y=y;return true;}}return false;}
  if(k<60){int i=R(n),j=R(n);if(i==j)return false;auto&a=L.b[i];auto&b=L.b[j];lift(a,'.');lift(b,'.');int ax=a.x,ay=a.y;if(!fit(a,b.x,b.y))return false;int bx=b.x,by=b.y;a.x=bx;a.y=by;lift(a,'x');if(!fit(b,ax,ay))return false;b.x=ax;b.y=ay;return true;}
  if(k<70){int i=R(n),j=R(n);if(L.b[i].c==L.b[j].c||L.b[i].in==L.b[j].c||L.b[j].in==L.b[i].c)return false;swap(L.b[i].c,L.b[j].c);return true;}
  if(k<85){int gi=R(L.g.size());auto g=L.g[gi];set<pair<int,int>> used;for(size_t q=0;q<L.g.size();q++)if((int)q!=gi){auto&o=L.g[q];for(int z=0;z<o.len;z++){bool v=o.side%2==0;used.insert({(v?o.a+z:o.line)+DX[o.side],(v?o.line:o.a+z)+DY[o.side]});}}
    for(int t=0;t<60;t++){g.side=R(4);bool v=g.side%2==0;int x=R(L.W),y=R(L.H);g.a=v?x:y;g.line=v?y:x;bool ok=true;
      for(int z=0;z<g.len&&ok;z++){int cx=v?x+z:x,cy=v?y:y+z,ox=cx+DX[g.side],oy=cy+DY[g.side];if(!inb(cx,cy)||inb(ox,oy)||used.count({ox,oy})||inb(ox+DX[g.side],oy+DY[g.side]))ok=false;}
      if(ok){L.g[gi]=g;return true;}}return false;}
  if(k<90){size_t i=R(L.g.size()),j=R(L.g.size());if(L.g[i].c==L.g[j].c)return false;swap(L.g[i].c,L.g[j].c);return true;}
  if(k<94){for(int t=0;t<20;t++){auto&b=L.b[R(n)];if(b.ice){b.ice=1+R(max(2,n*2/3));return true;}}return false;}
  if(k<97){for(int t=0;t<20;t++){auto&g=L.g[R(L.g.size())];if(g.lock){g.lock=2+R(max(1,n*2/3));return true;}}return false;}
  for(int t=0;t<20;t++){auto&b=L.b[R(n)];if(b.axis){b.axis=3-b.axis;return true;}}return false;}
// toda camada de toda peça tem uma porta onde cabe? (barato, evita procurar solução à toa)
bool sane(const Lvl&L){for(auto&b:L.b)for(int c:{b.c,b.in,b.in2}){if(c<0)continue;bool ok=false;for(auto&g:L.g)if(g.c==c&&lines(b,g))ok=true;if(!ok)return false;}
  return true;}
int pack2(double secs,int only){
  auto U=[](int w,int h,int d){return cut(rect(w,h),w/2-1,0,w%2?3:2,d);};
  typedef vector<string> M;auto hole=[](M m,int x,int y,int w,int h){return cut(m,x,y,w,h);};
  auto two=[&](M m,int x,int y,int w,int h){int W=m[0].size(),H=m.size();return cut(cut(m,x,y,w,h),W-x-w,H-y-h,w,h);};   // recorte e o seu oposto
  auto sym=[&](M m,int x,int y,int w,int h){int W=m[0].size();return cut(cut(m,x,y,w,h),W-x-w,y,w,h);};                 // espelhado
  auto four=[&](M m,int w,int h){int H=m.size();return sym(sym(m,0,0,w,h),0,H-h,w,h);};
  struct P{M m;int nb,nc;double fill;int big,axis,ice,dbl,lock,extra;};
  vector<P> v={ // mapa, peças, cores, ocupação, %grandes, eixo, gelo, dupla, trava, %gancho
   {rect(7,8),11,6,.60,55,2,2,2,1,10},{corners(7,9),12,6,.60,55,2,2,2,1,10},{two(rect(8,8),0,0,2,2),11,6,.60,55,2,2,2,1,15},{hole(rect(7,9),3,4,1,1),12,6,.60,55,2,2,2,1,15},{rect(7,9),13,6,.61,55,3,2,2,1,15},
   {sym(rect(8,8),0,3,1,2),12,6,.60,55,2,2,2,1,15},{four(rect(8,9),1,2),13,6,.61,55,2,3,2,1,15},{hole(rect(8,8),3,3,2,2),12,6,.60,55,2,2,2,1,15},{rect(8,8),13,7,.61,55,3,2,3,1,15},{},
   {two(rect(8,9),0,0,3,2),13,7,.61,55,3,2,3,1,20},{hole(corners(8,9),3,4,2,1),13,7,.61,55,3,3,2,1,20},{sym(rect(9,8),0,0,2,2),13,7,.61,55,3,2,3,1,20},{rect(7,10),14,7,.62,55,3,3,3,1,20},{hole(hole(rect(8,9),2,2,1,1),5,6,1,1),14,7,.61,55,3,3,3,2,20},
   {two(rect(8,10),0,3,2,2),14,7,.61,55,3,3,3,1,20},{four(rect(9,9),2,2),13,7,.62,55,3,3,3,2,20},{corners(8,9),14,7,.63,60,3,3,3,1,20},{hole(rect(9,8),4,2,1,4),14,7,.61,55,3,3,3,2,20},{},
   {sym(rect(8,10),0,4,2,2),14,7,.62,60,3,3,3,2,25},{two(rect(9,9),0,0,3,3),14,7,.62,60,3,3,3,2,25},{hole(rect(8,10),3,4,2,2),15,7,.62,60,3,3,4,2,25},{hole(four(rect(9,9),1,1),4,4,1,1),16,8,.62,60,3,3,3,2,25},{rect(8,9),15,8,.64,60,4,3,4,2,25},
   {four(rect(8,10),2,2),14,7,.63,60,3,4,4,2,25},{hole(hole(rect(9,9),0,4,2,1),7,4,2,1),16,8,.63,60,4,3,4,2,25},{two(rect(9,10),0,0,2,4),15,8,.63,60,4,4,4,2,25},{hole(rect(8,10),3,3,1,4),16,8,.63,60,4,4,4,2,25},{},
   {hole(hole(rect(9,9),2,2,1,1),6,6,1,1),17,8,.64,60,4,4,4,2,30},{four(rect(9,10),2,2),16,8,.64,60,4,4,4,2,30},{sym(rect(9,10),0,4,2,2),17,8,.64,60,4,4,4,2,30},{two(rect(8,11),0,0,2,3),16,8,.64,60,4,4,4,3,30},{hole(rect(9,10),3,4,3,2),17,8,.65,60,4,4,5,2,30},
   {corners(8,11),18,8,.65,60,4,4,5,3,30},{two(rect(9,11),0,4,3,2),18,8,.65,60,4,5,5,3,30},{hole(hole(rect(9,10),4,2,1,2),4,6,1,2),18,8,.65,60,5,5,5,3,30},{hole(four(rect(9,11),1,2),4,5,1,1),19,8,.66,60,5,5,6,3,30},{}};
  vector<Spec> ck={{U(8,9,4),5,5,.4,100,0,1,1,1,0,2,1,15},{hole(four(rect(9,9),1,1),3,3,3,3),5,5,.4,100,0,2,2,1,0,2,1,25},{two(rect(9,10),0,3,3,2),6,6,.4,100,0,2,2,2,0,2,1,35},{hole(corners(9,11),3,4,3,3),7,7,.4,100,1,3,3,2,0,2,1,40}};
  for(int k=0;k<40;k++){if(only&&k+1!=only)continue;int num=41+k;bool chk=k%10==9;P&p=v[k];Lvl best;double bs=-1e9;long tot=0;mutex mu;vector<thread> th;auto t0=chrono::steady_clock::now();
    Spec sp=chk?ck[k/10]:Spec{p.m,p.nb,p.nc,.57+(p.fill-.6)*.3,p.big,p.axis,p.ice,p.dbl,p.lock,0,0,0,(double)p.extra};
    double goal=getenv("MAX")?1000:chk?110+k/10*22:62+k*1.65;   // antes: fases normais perto de 50, a 40 mede 93
    size_t cap=chk?20000:15000+k*600;
    auto left=[&]{return secs-chrono::duration<double>(chrono::steady_clock::now()-t0).count();};
    auto layers=[](const Lvl&L){int n=0;for(auto&b:L.b)n+=1+(b.in>=0);return n;};
    auto score=[&](const Lvl&L){int lone=0;for(auto&b:L.b)lone+=b.s.size()==1&&b.c<8;if((int)L.out<layers(L))return -5000.+L.out*20+log2(1.+L.room);double d=L.diff();return -fabs(d-goal)-max(0,L.firstExits-2)*2.-lone*.7;};
    for(int t=0;t<12;t++)th.emplace_back([&,t]{mt19937 r(77000*num+t+1000003*sorte());
      while(left()>0){Lvl cur;bool ok=false;while(!ok&&left()>0){if(!make(sp,r,cur)||!sane(cur))continue;ok=Solver(cur).solve(chk?20000:1500)||!chk;}if(!ok)break;
        double cs=score(cur);auto keep=[&]{lock_guard<mutex> l(mu);tot++;if(cs>bs){bs=cs;best=cur;}};keep();if(chk)continue;
        long stuck=0;auto s0=left();double span=min(secs/3,s0);
        while(left()>0&&s0-left()<span){double T=cs<-4000?6:4.*(1-(s0-left())/span)+.2;Lvl nx=cur;int m=1+(r()%4==0);bool good=true;while(m--)good&=mutate(nx,r);if(!good||!sane(nx)){if(++stuck>200000)break;continue;}if(!Solver(nx).solve(cs<-4000?1500:cap)&&cs>-4000)continue;
          double ns=score(nx);if(ns>=cs||exp((ns-cs)/T)>(r()%100000)/1e5){cur=nx;cs=ns;keep();}if(bs>-.6)return;}}});
    for(auto&t:th)t.join();
    if(bs<-4000||best.b.empty()){fprintf(stderr,"fase %d SEM SOLUCAO\n",num);return 1;}
    int hard=chk?2:num%5==0||(num>60&&num%3==0)?1:0;if(num>75&&hard==1)hard=2;
    int time=chk?(int)ceil((30+best.moves*2.7+best.prep*2.5)/5)*5:(int)ceil((40+best.moves*4.5+best.prep*3.)/5)*5;
    fprintf(stderr,"[%ld] ",tot);show(best,num,hard,time,k==39||only);}
  return 0;}
// ---------- fases 41 a 130: receita em arquivo (levels/receita.txt), uma linha por fase ----------
// fundo=N: no máximo N arrumações seguidas sem sair peça. É o que torna uma fase impossível para gente; passar disso pesa muito.
// gen SEGUNDOS receita ARQUIVO FASE  (THREADS=n limita os núcleos)
// linha: "81 mapa=......./......./#....../ nb=12 nc=6 ..."; '.' = chão, '#' = fora
bool legal(const Lvl&L){
  int n=L.b.size();vector<int> at(L.W*L.H,-1),used(10,0);
  for(auto&m:L.mats){if(L.m[m.y][m.x]!='.'||at[m.y*L.W+m.x]>=0)return false;at[m.y*L.W+m.x]=m.v;used[m.v]=1;}
  for(auto&c:L.crates){if(L.m[c.y][c.x]!='.'||at[c.y*L.W+c.x]>=0)return false;at[c.y*L.W+c.x]=100;}
  for(int i=0;i<n;i++){auto&b=L.b[i];
    // quem muda de cor nunca usa a cor de um tapete: senão ficaria presa em cima dele
    if(b.in>=0&&(used[b.c]||used[b.in]||(b.in2>=0&&used[b.in2])))return false;
    for(auto&p:b.s){int a=at[(b.y+p.second)*L.W+b.x+p.first];if(a>=0&&a!=b.c)return false;}
    int k=b.key,s=0;while(k>=0){if(k==i||s++>n)return false;k=L.b[k].key;}}
  return true;}
bool spice(const Spec&sp,mt19937&r,Lvl&L){
  auto R=[&](int n){return (int)(r()%n);};int n=L.b.size();
  auto good=[&](auto change,int want){for(int t=0,k=0;k<want;t++){if(t>400)return false;Lvl o=L;if(change()&&legal(L))k++;else L=o;}return true;};
  if(!good([&]{auto&b=L.b[R(n)];int j=R(n);if(b.key>=0||b.ice||b.c>7||L.b[j].c>7)return false;for(auto&o:L.b)if(o.key==j)return false;b.key=j;return true;},sp.key))return false;
  // tapete: tira de 2 a 4 células juntas
  if(!good([&]{int c=L.b[R(n)].c;if(c>7)return false;int x=R(L.W),y=R(L.H),d=R(2),k=2+R(3);for(int i=0;i<k;i++){int cx=x+(d?i:0),cy=y+(d?0:i);if(cx>=L.W||cy>=L.H)return false;L.mats.push_back({cx,cy,c});}return true;},sp.mat))return false;
  vector<string> occ=L.m;for(auto&b:L.b)for(auto&p:b.s)occ[b.y+p.second][b.x+p.first]='x';
  return good([&]{int x=R(L.W),y=R(L.H);if(occ[y][x]!='.')return false;L.crates.push_back({x,y,1+R(max(2,n*2/3))});return true;},sp.crate);}
bool twist(Lvl&L,mt19937&r){   // mexe só nas novidades
  auto R=[&](int n){return (int)(r()%n);};int n=L.b.size();vector<int> op;
  for(auto&b:L.b)if(b.key>=0){op.push_back(0);break;}
  if(L.crates.size())op.push_back(1);if(L.mats.size())op.push_back(2);if(op.empty())return false;
  int o=op[R(op.size())];
  if(o==0){for(int t=0;t<40;t++){int i=R(n);auto&b=L.b[i];if(b.key<0)continue;int j=R(n);if(L.b[j].c>7)return false;for(auto&q:L.b)if(q.key==j)return false;
      if(R(2))b.key=j;else{if(L.b[j].key>=0||L.b[j].ice||j==b.key)return false;L.b[j].key=b.key;b.key=-1;}return true;}return false;}
  if(o==1){auto&c=L.crates[R(L.crates.size())];if(R(3)==0){c.v=1+R(max(2,n*2/3));return true;}c.x=R(L.W);c.y=R(L.H);return true;}
  int c=L.mats[R(L.mats.size())].v;   // move a tira inteira daquela cor ou troca a cor dela
  if(R(4)==0){int q=L.b[R(n)].c;if(q>7)return false;for(auto&m:L.mats)if(m.v==q)return false;for(auto&m:L.mats)if(m.v==c)m.v=q;return true;}
  int dx=R(5)-2,dy=R(5)-2;if(!dx&&!dy)return false;for(auto&m:L.mats)if(m.v==c){m.x+=dx;m.y+=dy;if(m.x<0||m.y<0||m.x>=L.W||m.y>=L.H)return false;}
  return true;}
int pack3(double secs,const char*file,int num){
  ifstream f(file);string line;Spec sp{};double goal=0;int hard=0,maxfree=2,fundo=99;bool got=false;
  while(getline(f,line)){istringstream s(line);int k;if(!(s>>k)||k!=num)continue;got=true;string w;
    sp.nb=12;sp.nc=6;sp.fill=.57;sp.big=55;sp.extra=20;
    while(s>>w){size_t e=w.find('=');if(e==string::npos){fprintf(stderr,"nao entendi: %s\n",w.c_str());return 2;}string a=w.substr(0,e),v=w.substr(e+1);double d=atof(v.c_str());
      if(a=="mapa"){string q;istringstream m(v);while(getline(m,q,'/'))sp.m.push_back(q);}
      else if(a=="nb")sp.nb=d;else if(a=="nc")sp.nc=d;else if(a=="fill")sp.fill=d;else if(a=="big")sp.big=d;else if(a=="hook")sp.extra=max(1.,d);else if(a=="nova")sp.nova=d;
      else if(a=="axis")sp.axis=d;else if(a=="ice")sp.ice=d;else if(a=="dbl")sp.dbl=d;else if(a=="lock")sp.lock=d;else if(a=="key")sp.key=d;else if(a=="tri")sp.tri=d;else if(a=="crate")sp.crate=d;else if(a=="mat")sp.mat=d;
      else if(a=="xadrez")sp.checker=d;else if(a=="goal")goal=d;else if(a=="hard")hard=d;else if(a=="livres")maxfree=d;else if(a=="fundo")fundo=d;else{fprintf(stderr,"nao conheco: %s\n",a.c_str());return 2;}}}
  if(!got||sp.m.empty()){fprintf(stderr,"fase %d nao esta na receita\n",num);return 2;}
  for(auto&q:sp.m)if(q.size()!=sp.m[0].size()){fprintf(stderr,"mapa torto\n");return 2;}
  if(sp.m.size()*sp.m[0].size()>120||sp.nc>8){fprintf(stderr,"mapa ou cores demais\n");return 2;}
  bool chk=sp.checker;if(chk){sp.big=100;if(!sp.extra)sp.extra=20;}
  Lvl best;double bs=-1e9;long tot=0;mutex mu;vector<thread> th;auto t0=chrono::steady_clock::now();size_t cap=chk?20000:15000+(num-41)*200;
  auto left=[&]{return secs-chrono::duration<double>(chrono::steady_clock::now()-t0).count();};
  auto layers=[](const Lvl&L){int n=0;for(auto&b:L.b)n+=1+(b.in>=0)+(b.in2>=0);return n;};
  auto score=[&](const Lvl&L){int lone=0;for(auto&b:L.b)lone+=b.s.size()==1&&b.c<8;if((int)L.out<layers(L))return -5000.+L.out*20+log2(1.+L.room);return -fabs(L.diff()-goal)-max(0,L.firstExits-maxfree)*2.-lone*.7-max(0,L.deep-fundo)*25.-(L.firstExits<1&&fundo<99)*3.;};
  int T=getenv("THREADS")?atoi(getenv("THREADS")):12;
  for(int t=0;t<T;t++)th.emplace_back([&,t]{mt19937 r(77000*num+t+1000003*sorte());
    while(left()>0){Lvl cur;bool ok=false;while(!ok&&left()>0){if(!make(sp,r,cur)||!sane(cur)||!spice(sp,r,cur))continue;ok=Solver(cur).solve(chk?20000:1500)||!chk;}if(!ok)break;
      double cs=score(cur);auto keep=[&]{lock_guard<mutex> l(mu);tot++;if(cs>bs){bs=cs;best=cur;}};keep();if(chk)continue;
      long stuck=0;auto s0=left();double span=min(secs/3,s0);
      while(left()>0&&s0-left()<span){double H=cs<-4000?6:4.*(1-(s0-left())/span)+.2;Lvl nx=cur;int m=1+(r()%4==0);bool good=true;while(m--)good&=r()%5==0?twist(nx,r):mutate(nx,r);
        if(good){vector<string> o=nx.m;for(auto&b:nx.b)for(auto&p:b.s)o[b.y+p.second][b.x+p.first]='x';for(auto&c:nx.crates)if(o[c.y][c.x]!='.')good=false;}
        if(!good||!sane(nx)||!legal(nx)){if(++stuck>200000)break;continue;}if(!Solver(nx).solve(cs<-4000?1500:cap)&&cs>-4000)continue;
        double ns=score(nx);if(ns>=cs||exp((ns-cs)/H)>(r()%100000)/1e5){cur=nx;cs=ns;keep();}if(bs>-.6)return;}}});
  for(auto&t:th)t.join();
  if(bs<-4000||best.b.empty()){fprintf(stderr,"fase %d SEM SOLUCAO\n",num);return 1;}
  int time=chk?(int)ceil((30+best.moves*2.7+best.prep*2.5)/5)*5:(int)ceil((40+best.moves*4.5+best.prep*3.)/5)*5;
  fprintf(stderr,"[%ld] ",tot);show(best,num,hard,time,true);return 0;}
int main(int ac,char**av){
  double secs=ac>1?atof(av[1]):6;
  if(ac>4&&string(av[2])=="receita")return pack3(secs,av[3],atoi(av[4]));
  if(ac>2&&string(av[2])=="41"){printf("[\n");int e=pack2(secs,ac>3?atoi(av[3]):0);printf("]\n");return e;}
  auto U=[&](int w,int h,int d){return cut(rect(w,h),w/2-1+(w%2?0:0),0,w%2?3:2,d);};
  vector<Spec> sp={ // mapa, peças, cores, ocupação, %grandes, eixo, gelo, dupla, trava, alvo, dificuldade, xadrez
   {rect(4,4),2,1,.25,0,0,0,0,0,2,0,0},{rect(4,5),3,2,.35,20,0,0,0,0,4,0,0},{rect(5,5),4,3,.45,40,0,0,0,0,6,0,0},{rect(5,6),6,3,.52,40,0,0,0,0,9,0,0},
   {rect(5,7),7,4,.58,50,0,0,0,0,13,1,0},{corners(6,6),6,4,.5,45,1,0,0,0,9,0,0},{rect(5,7),6,3,.52,50,2,0,0,0,11,0,0},{U(6,7,3),7,4,.52,30,2,0,0,0,12,0,0},
   {corners(6,7),8,4,.56,45,2,0,0,0,14,0,0},{U(8,8,5),3,3,.3,100,0,0,0,0,40,2,1},
   {rect(5,6),5,3,.5,40,0,1,0,0,9,0,0},{rect(6,7),8,4,.52,40,0,2,0,0,12,0,0},{cut(rect(6,7),0,0,2,2),7,4,.52,45,1,2,0,0,13,0,0},{rect(6,7),8,4,.56,50,1,2,0,0,14,0,0},
   {cut(rect(7,7),3,3,1,1),9,5,.55,45,2,1,0,0,17,1,0},{rect(5,6),4,3,.42,40,0,0,1,0,9,0,0},{rect(6,6),6,4,.5,45,0,0,2,0,12,0,0},{corners(6,8),8,4,.53,45,1,0,2,0,14,0,0},
   {cut(cut(rect(6,8),0,5,2,3),4,0,2,3),7,4,.52,40,1,1,1,0,14,0,0},{rect(6,9),4,4,.35,100,0,0,0,0,50,2,1},
   {rect(5,7),6,3,.5,45,0,0,0,1,11,0,0},{rect(6,7),7,4,.52,45,1,0,0,1,14,0,0},{U(7,7,3),8,4,.52,35,0,1,1,1,15,0,0},{corners(7,7),9,5,.54,50,2,1,1,0,17,0,0},
   {rect(6,8),10,5,.58,50,2,1,1,1,21,1,0},{cut(cut(rect(7,8),0,3,1,2),6,3,1,2),9,5,.53,50,1,1,1,1,18,0,0},{cut(rect(7,7),0,4,3,3),8,4,.53,45,2,1,1,0,17,0,0},{rect(6,8),9,5,.57,55,1,2,1,1,20,0,0},
   {cut(rect(7,8),2,3,3,2),9,5,.5,30,1,1,1,1,19,0,0},{U(8,9,6),4,4,.4,100,0,0,0,1,60,2,1},
   {corners(7,8),10,5,.55,50,2,2,1,1,20,0,0},{rect(6,8),10,5,.6,50,2,1,2,0,22,0,0},{cut(cut(rect(7,9),0,0,2,3),5,6,2,3),10,5,.54,45,2,2,1,1,22,0,0},{rect(7,8),11,6,.57,50,2,2,1,1,23,0,0},
   {cut(rect(7,9),3,4,1,1),12,6,.58,50,2,2,2,1,26,1,0},{U(8,8,3),11,6,.53,40,2,2,1,1,22,0,0},{rect(7,8),11,6,.6,55,3,1,2,1,25,0,0},{corners(7,9),12,6,.58,50,2,2,2,1,26,0,0},
   {cut(cut(rect(8,8),0,0,3,3),5,5,3,3),9,5,.55,45,2,1,1,1,24,1,0},{cut(rect(8,9),3,3,2,3),5,5,.4,100,0,0,0,1,64,2,1}};
  printf("[\n");
  for(size_t k=0;k<sp.size();k++){Lvl best;double bs=-1e9;mutex mu;long tot=0;vector<thread> th;auto t0=chrono::steady_clock::now();
    for(int t=0;t<10;t++)th.emplace_back([&,t]{mt19937 r(9100*(k+1)+t);Lvl L;while(chrono::duration<double>(chrono::steady_clock::now()-t0).count()<secs){
      if(!make(sp[k],r,L))continue;Solver s(L);if(!s.solve(6000))continue;
      double sc=-abs(L.moves-sp[k].target)*2.-max(0,L.firstExits-(sp[k].hard?1:2))*1.5-L.g.size()*.1;
      int lone=0;for(auto&b:L.b){lone+=b.s.size()==1&&b.c<8;}sc-=lone*.5;
      lock_guard<mutex> l(mu);tot++;if(sc>bs){bs=sc;best=L;}}});
    for(auto&t:th)t.join();
    if(bs<-1e8){fprintf(stderr,"fase %zu SEM SOLUCAO\n",k+1);return 1;}
    auto&L=best;double per=sp[k].checker?2.6:sp[k].hard?4.:5.;int time=max(45,(int)ceil((25+L.moves*per)/5)*5);if(k==0)time=0;
    show(L,k+1,sp[k].hard,time,k+1==sp.size());}
  printf("]\n");}
