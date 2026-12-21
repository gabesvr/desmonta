// Gerador + solver de fases. Retirar uma peça nunca atrapalha as outras, então
// basta procurar (BFS) a próxima saída possível, tirar a peça e repetir.
#include <bits/stdc++.h>
#include <thread>
#include <mutex>
using namespace std;
typedef unsigned __int128 B;
typedef vector<pair<int,int>> Shape;
struct Blk{int c,x,y;Shape s;int axis=0,ice=0,in=-1;int w,h;};
struct Gate{int side,line,a,len,c,lock=0;};
struct Mv{int b,x,y,g;};
struct Lvl{int W,H;vector<string> m;vector<Blk> b;vector<Gate> g;vector<Mv> sol;int moves=0;int firstExits=0;};
struct Spec{vector<string> m;int nb;int nc;double fill;int big;int axis,ice,dbl,lock;int target;int hard;int checker;};
const int DX[4]={0,1,0,-1},DY[4]={-1,0,1,0};
static void dims(Blk&b){b.w=b.h=0;for(auto&p:b.s){b.w=max(b.w,p.first+1);b.h=max(b.h,p.second+1);}}
struct Solver{
  Lvl&L;int W,H;B board=0;vector<B> sh;
  Solver(Lvl&l):L(l),W(l.W),H(l.H){for(int y=0;y<H;y++)for(int x=0;x<W;x++)if(L.m[y][x]=='.')board|=(B)1<<(y*W+x);
    for(auto&b:L.b){B s=0;for(auto&p:b.s)s|=(B)1<<(p.second*W+p.first);sh.push_back(s);}}
  bool in(int x,int y){return x>=0&&y>=0&&x<W&&y<H&&L.m[y][x]=='.';}
  int exitGate(int i,int c,int x,int y,B occ,int removed){ // occ sem a peça i
    auto&b=L.b[i];
    for(int g=0;g<(int)L.g.size();g++){auto&G=L.g[g];if(G.c!=c||G.lock>removed)continue;
      if(b.axis==1&&G.side%2==0)continue;if(b.axis==2&&G.side%2==1)continue;
      bool v=G.side%2==0;int lo=v?x:y,hi=lo+(v?b.w:b.h)-1;if(lo<G.a||hi>G.a+G.len-1)continue;
      int lead=G.side==0?y:G.side==2?y+b.h-1:G.side==3?x:x+b.w-1;if(lead!=G.line)continue;
      bool ok=true;for(auto&p:b.s){int cx=x+p.first,cy=y+p.second;
        while(ok&&(v?cy:cx)!=G.line){cx+=DX[G.side];cy+=DY[G.side];if(!in(cx,cy)||(occ>>(cy*W+cx)&1))ok=false;}}
      if(ok)return g;}
    return -1;}
  template<class F> bool reach(int i,int x0,int y0,B occ,int removed,F f){
    auto&b=L.b[i];if(b.ice>removed)return false;
    bool seen[128]={0};int q[128],n=0,h=0;q[n++]=y0*W+x0;seen[q[0]]=1;
    while(h<n){int p=q[h++],x=p%W,y=p/W;if(f(x,y))return true;
      for(int d=0;d<4;d++){if(b.axis==1&&d%2==0)continue;if(b.axis==2&&d%2==1)continue;
        int nx=x+DX[d],ny=y+DY[d];if(nx<0||ny<0||nx+b.w>W||ny+b.h>H)continue;int np=ny*W+nx;if(seen[np])continue;
        B s=sh[i]<<np;if((s&~board)||(s&occ))continue;seen[np]=1;q[n++]=np;}}
    return false;}
  bool solve(size_t cap){
    int n=L.b.size();string st(n,0);vector<int>col(n);vector<char>alive(n,1);for(int i=0;i<n;i++){st[i]=L.b[i].y*W+L.b[i].x;col[i]=L.b[i].c;}
    int left=n,removed=0;L.sol.clear();L.firstExits=0;
    {B all=0;for(int i=0;i<n;i++)all|=sh[i]<<st[i];for(int i=0;i<n;i++){B o=all&~(sh[i]<<st[i]);if(reach(i,st[i]%W,st[i]/W,o,0,[&](int x,int y){return exitGate(i,col[i],x,y,o,0)>=0;}))L.firstExits++;}}
    while(left){
      struct N{string s;int par;Mv m;};vector<N> q;unordered_set<string> seen;q.push_back({st,-1,{-1,0,0,-1}});seen.insert(st);
      bool found=false;Mv ex{};int fi=-1;
      for(size_t h=0;h<q.size()&&!found;h++){string cur=q[h].s;B all=0;for(int i=0;i<n;i++)if(alive[i])all|=sh[i]<<cur[i];
        for(int i=0;i<n&&!found;i++)if(alive[i]){B o=all&~(sh[i]<<cur[i]);
          if(reach(i,cur[i]%W,cur[i]/W,o,removed,[&](int x,int y){int g=exitGate(i,col[i],x,y,o,removed);if(g>=0){ex={i,x,y,g};return true;}return false;})){found=true;fi=h;}}
        if(found)break;if(q.size()>cap)return false;
        for(int i=0;i<n;i++)if(alive[i]){B o=all&~(sh[i]<<cur[i]);
          reach(i,cur[i]%W,cur[i]/W,o,removed,[&](int x,int y){string t=cur;t[i]=y*W+x;if(seen.insert(t).second)q.push_back({t,(int)h,{i,x,y,-1}});return false;});}}
      if(!found)return false;
      vector<Mv> path;for(int k=fi;k>0;k=q[k].par)path.push_back(q[k].m);reverse(path.begin(),path.end());
      for(auto&m:path)L.sol.push_back(m);L.sol.push_back(ex);
      st=q[fi].s;st[ex.b]=ex.y*W+ex.x;
      if(L.b[ex.b].in>=0&&col[ex.b]!=L.b[ex.b].in)col[ex.b]=L.b[ex.b].in;else{alive[ex.b]=0;left--;removed++;}
    }
    L.moves=L.sol.size();return true;}
};
Shape S(vector<string> r){Shape s;for(int y=0;y<(int)r.size();y++)for(int x=0;x<(int)r[y].size();x++)if(r[y][x]=='#')s.push_back({x,y});return s;}
vector<Shape> smallS={S({"#"}),S({"##"}),S({"#","#"}),S({"##"}),S({"#","#"}),S({"###"}),S({"#","#","#"}),S({"##","# "}),S({"##"," #"}),S({"# ","##"}),S({" #","##"})};
vector<Shape> bigS={S({"##","##"}),S({"##","##"}),S({"###","###"}),S({"##","##","##"}),S({"###","#  "}),S({"###","  #"}),S({"# ","# ","##"}),S({" #"," #","##"}),S({"##","# ","# "}),S({"##"," #"," #"}),S({"###"," # "}),S({" # ","###"}),S({"# ","##","# "}),S({" #","##"," #"}),S({" # ","###"," # "}),S({"## "," ##"}),S({" #","##","# "}),S({"####"}),S({"#","#","#","#"})};
bool make(const Spec&sp,mt19937&r,Lvl&L){
  auto R=[&](int n){return (int)(r()%n);};
  L=Lvl();L.m=sp.m;L.H=sp.m.size();L.W=sp.m[0].size();vector<string> occ=sp.m;int cells=0;for(auto&s:occ)for(char c:s)cells+=c=='.';
  vector<int> pal={0,1,2,3,4,5,6,7};shuffle(pal.begin(),pal.end(),r);
  // cores parecidas não aparecem juntas em fases com poucas cores
  pal.resize(sp.nc);
  auto put=[&](Shape s,int c)->bool{Blk b;b.s=s;b.c=c;dims(b);for(int t=0;t<30;t++){b.x=R(L.W);b.y=R(L.H);bool ok=b.x+b.w<=L.W&&b.y+b.h<=L.H;
      if(ok)for(auto&p:s)if(occ[b.y+p.second][b.x+p.first]!='.'){ok=false;break;}
      if(ok){for(auto&p:s)occ[b.y+p.second][b.x+p.first]='x';L.b.push_back(b);return true;}}return false;};
  if(sp.checker){for(int i=0;i<sp.nb;i++)if(!put(bigS[R(15)],pal[i%sp.nc]))return false;
    for(int y=0;y<L.H;y++)for(int x=0;x<L.W;x++)if(occ[y][x]=='.'){Blk b;b.s=S({"#"});b.c=(x+y)%2?8:9;b.x=x;b.y=y;dims(b);L.b.push_back(b);}
  }else{int used=0;for(int i=0;i<sp.nb;i++){Shape s=R(100)<sp.big?bigS[R(bigS.size())]:smallS[R(smallS.size())];if(!put(s,pal[i%sp.nc]))return false;used+=s.size();}
    double f=(double)used/cells;if(f<sp.fill-.07||f>sp.fill+.07)return false;}
  int n=L.b.size();auto pick=[&](int k,auto f){for(int t=0,c=0;t<60&&c<k;t++){if(f(L.b[R(n)]))c++;}};
  pick(sp.axis,[&](Blk&b){if(b.axis||b.s.size()<2||b.c>7)return false;b.axis=1+R(2);return true;});
  pick(sp.ice,[&](Blk&b){if(b.axis||b.ice||b.s.size()<2||b.c>7)return false;b.ice=1+R(max(2,min(n/2,6)));return true;});
  if(sp.nc>1)pick(sp.dbl,[&](Blk&b){if(b.ice||b.in>=0||b.s.size()<2||b.c>7)return false;do b.in=pal[R(sp.nc)];while(b.in==b.c);return true;});
  vector<int> cols(pal);if(sp.checker){cols.push_back(8);cols.push_back(9);}
  set<pair<int,int>> usedOut;auto inb=[&](int x,int y){return x>=0&&y>=0&&x<L.W&&y<L.H&&L.m[y][x]=='.';};
  for(int c:cols){vector<int> need;for(int i=0;i<n;i++)if(L.b[i].c==c||L.b[i].in==c)need.push_back(i);
    for(int tries=0;!need.empty()&&tries<80;tries++){Gate g;g.c=c;g.side=R(4);bool v=g.side%2==0;auto&b=L.b[need[0]];
      if(b.axis==1&&v)continue;if(b.axis==2&&!v)continue;g.len=v?b.w:b.h;if(R(3)==0&&g.len<3)g.len++;
      int x=R(L.W),y=R(L.H);g.a=v?x:y;g.line=v?y:x;bool ok=true;vector<pair<int,int>> o;
      for(int k=0;k<g.len&&ok;k++){int cx=v?x+k:x,cy=v?y:y+k;int ox=cx+DX[g.side],oy=cy+DY[g.side];if(!inb(cx,cy)||inb(ox,oy)||usedOut.count({ox,oy}))ok=false;
        // a porta precisa de espaço livre do lado de fora
        if(ok&&inb(ox+DX[g.side],oy+DY[g.side]))ok=false;o.push_back({ox,oy});}
      if(!ok)continue;for(auto&p:o)usedOut.insert(p);L.g.push_back(g);
      vector<int> rest;for(int i:need){auto&k=L.b[i];bool fit=(v?k.w:k.h)<=g.len&&!(k.axis==1&&v)&&!(k.axis==2&&!v);if(!fit)rest.push_back(i);}need=rest;}
    if(!need.empty())return false;}
  if((int)L.g.size()>(sp.checker?sp.nc+3:sp.nc+2))return false;
  for(int i=0;i<sp.lock;i++)L.g[R(L.g.size())].lock=2+R(max(1,n/2-1));
  return true;}
vector<string> rect(int w,int h){return vector<string>(h,string(w,'.'));}
vector<string> cut(vector<string> m,int x,int y,int w,int h){for(int j=y;j<y+h;j++)for(int i=x;i<x+w;i++)m[j][i]='#';return m;}
vector<string> corners(int w,int h){auto m=rect(w,h);m[0][0]=m[0][w-1]=m[h-1][0]=m[h-1][w-1]='#';return m;}
int main(int ac,char**av){
  double secs=ac>1?atof(av[1]):6;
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
    fprintf(stderr,"fase %zu: %dx%d pecas %zu portas %zu movs %d (alvo %d) livres %d tempo %d [%ld]\n",k+1,L.W,L.H,L.b.size(),L.g.size(),L.moves,sp[k].target,L.firstExits,time,tot);
    printf("{\"w\":%d,\"h\":%d,\"hard\":%d,\"time\":%d,\"cells\":[",L.W,L.H,sp[k].hard,time);
    for(int y=0;y<L.H;y++)printf("%s\"%s\"",y?",":"",L.m[y].c_str());printf("],\"blocks\":[");
    for(size_t i=0;i<L.b.size();i++){auto&b=L.b[i];printf("%s{\"c\":%d,\"x\":%d,\"y\":%d,\"axis\":%d,\"ice\":%d,\"in\":%d,\"s\":[",i?",":"",b.c,b.x,b.y,b.axis,b.ice,b.in);
      for(size_t j=0;j<b.s.size();j++)printf("%s[%d,%d]",j?",":"",b.s[j].first,b.s[j].second);printf("]}");}
    printf("],\"gates\":[");for(size_t i=0;i<L.g.size();i++){auto&g=L.g[i];printf("%s{\"side\":%d,\"line\":%d,\"a\":%d,\"len\":%d,\"c\":%d,\"lock\":%d}",i?",":"",g.side,g.line,g.a,g.len,g.c,g.lock);}
    printf("],\"sol\":[");for(size_t i=0;i<L.sol.size();i++)printf("%s[%d,%d,%d,%d]",i?",":"",L.sol[i].b,L.sol[i].x,L.sol[i].y,L.sol[i].g);
    printf("]}%s\n",k+1<sp.size()?",":"");fflush(stdout);}
  printf("]\n");}
