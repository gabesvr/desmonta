// Confere fases desenhadas à mão: lê o desenho, procura a solução e grava o JSON do jogo. Não sorteia nada.
// conferir ARQUIVO.fase  ->  JSON na saída; explicação na saída de erro; termina com erro se não tiver solução.
#define main gen_main
#include "gen.cpp"
#undef main
const vector<string> CORES={"vermelho","laranja","amarelo","verde","azul","roxo","rosa","ciano","branco","preto"};
[[noreturn]] void erro(string s){fprintf(stderr,"ERRO: %s\n",s.c_str());exit(2);}
int cor(const string&s){for(int i=0;i<10;i++)if(CORES[i]==s)return i;erro("cor desconhecida: "+s);}
int num(const string&s){for(char c:s)if(!isdigit(c))erro("esperava numero: "+s);return s.empty()?0:atoi(s.c_str());}
vector<string> parte(const string&s,char d){vector<string> o;string q;istringstream i(s);while(getline(i,q,d))o.push_back(q);return o;}
int main(int ac,char**av){
  if(ac<2)erro("uso: conferir ARQUIVO.fase");
  ifstream f(av[1]);if(!f)erro("nao abri o arquivo");
  Lvl L;int hard=0,fase=atoi(string(av[1]).substr(string(av[1]).find_last_of('/')+1).c_str());string ln;map<char,int> id;map<char,vector<pair<int,int>>> cel;map<char,char> chave;vector<string> mapa;bool emMapa=false;
  vector<vector<string>> resto;
  while(getline(f,ln)){while(ln.size()&&isspace(ln.back()))ln.pop_back();if(ln.empty()){emMapa=false;continue;}if(ln[0]==';')continue;
    if(ln=="mapa"){emMapa=true;continue;}
    if(emMapa){mapa.push_back(ln);continue;}
    istringstream i(ln);vector<string> w;string q;while(i>>q)w.push_back(q);resto.push_back(w);}
  if(mapa.empty())erro("faltou o mapa");
  L.H=mapa.size();L.W=mapa[0].size();if(L.W*L.H>120||L.W>9||L.H>12)erro("mapa grande demais (ate 9 de largura, 12 de altura, 120 celulas)");
  L.m=mapa;for(int y=0;y<L.H;y++){if((int)mapa[y].size()!=L.W)erro("linha "+to_string(y+1)+" do mapa com largura diferente");
    for(int x=0;x<L.W;x++){char c=mapa[y][x];if(c=='#')continue;L.m[y][x]='.';if(c=='.')continue;if(c>='1'&&c<='9'){L.crates.push_back({x,y,c-'0'});continue;}if(!isalpha(c))erro(string("simbolo desconhecido no mapa: ")+c);cel[c].push_back({x,y});}}
  for(auto&[c,v]:cel){Blk b;int x0=99,y0=99;for(auto&p:v){x0=min(x0,p.first);y0=min(y0,p.second);}b.x=x0;b.y=y0;b.c=-1;for(auto&p:v)b.s.push_back({p.first-x0,p.second-y0});dims(b);
    set<pair<int,int>> todo(v.begin(),v.end());vector<pair<int,int>> q={v[0]};todo.erase(v[0]);while(!q.empty()){auto p=q.back();q.pop_back();for(int d=0;d<4;d++){pair<int,int> k={p.first+DX[d],p.second+DY[d]};if(todo.erase(k))q.push_back(k);}}
    if(!todo.empty())erro(string("a peca ")+c+" esta em pedacos separados: use outra letra");
    id[c]=L.b.size();L.b.push_back(b);}
  for(auto&w:resto){
    if(w[0]=="nome")continue;
    if(w[0]=="dificil"){hard=w.size()>1?num(w[1]):1;continue;}
    if(w[0]=="tapete"){if(w.size()<3)erro("tapete COR x,y x,y ...");int c=cor(w[1]);for(size_t i=2;i<w.size();i++){auto p=parte(w[i],',');if(p.size()!=2)erro("tapete: use coluna,linha");int x=num(p[0])-1,y=num(p[1])-1;if(x<0||y<0||x>=L.W||y>=L.H)erro("tapete fora do mapa");L.mats.push_back({x,y,c});}continue;}
    if(w[0]=="porta"){ // porta cima|direita|baixo|esquerda x,y tamanho cor [tranca=n] ; x,y = primeira célula de dentro
      if(w.size()<5)erro("porta LADO x,y TAMANHO COR [tranca=N]");Gate g;const char*n[]={"cima","direita","baixo","esquerda"};g.side=-1;for(int i=0;i<4;i++)if(w[1]==n[i])g.side=i;if(g.side<0)erro("lado desconhecido: "+w[1]);
      auto p=parte(w[2],',');if(p.size()!=2)erro("porta: use coluna,linha");int x=num(p[0])-1,y=num(p[1])-1;bool v=g.side%2==0;g.a=v?x:y;g.line=v?y:x;g.len=num(w[3]);g.c=cor(w[4]);if(g.len<1||g.len>4)erro("porta de 1 a 4 celulas");
      for(size_t i=5;i<w.size();i++){if(w[i].rfind("tranca=",0)==0)g.lock=num(w[i].substr(7));else erro("nao conheco: "+w[i]);}
      L.g.push_back(g);continue;}
    if(w[0].size()==1&&id.count(w[0][0])){if(w.size()<2)erro("peca sem cor: "+w[0]);auto&b=L.b[id[w[0][0]]];b.c=cor(w[1]);
      for(size_t i=2;i<w.size();i++){auto e=w[i].find('=');string a=w[i].substr(0,e),v=e==string::npos?"":w[i].substr(e+1);
        if(a=="dentro"){auto p=parte(v,',');if(p.empty()||p.size()>2)erro("dentro=cor ou dentro=cor,cor");b.in=cor(p[0]);if(p.size()>1)b.in2=cor(p[1]);if(b.in==b.c||b.in==b.in2)erro("peca "+w[0]+": camadas seguidas da mesma cor");}
        else if(a=="gelo")b.ice=num(v);else if(a=="deita")b.axis=1;else if(a=="levanta")b.axis=2;
        else if(a=="chave"){if(v.size()!=1||!id.count(v[0]))erro("chave=LETRA da peca que carrega a chave");b.key=id[v[0]];}else erro("nao conheco: "+w[i]);}
      continue;}
    erro("linha nao entendida: "+w[0]);}
  auto letra=[&](int i){for(auto&[c,k]:id)if(k==i)return string(1,c);return string("?");};
  for(size_t i=0;i<L.b.size();i++)if(L.b[i].c<0)erro("faltou a cor da peca "+letra(i));
  auto inb=[&](int x,int y){return x>=0&&y>=0&&x<L.W&&y<L.H&&L.m[y][x]=='.';};set<pair<int,int>> fora;
  for(size_t k=0;k<L.g.size();k++){auto&g=L.g[k];bool v=g.side%2==0;for(int z=0;z<g.len;z++){int x=v?g.a+z:g.line,y=v?g.line:g.a+z,ox=x+DX[g.side],oy=y+DY[g.side];string q="porta "+to_string(k+1)+" ("+CORES[g.c]+"): ";
    if(!inb(x,y))erro(q+"encosta em celula que nao existe");if(inb(ox,oy))erro(q+"nao esta na borda");if(inb(ox+DX[g.side],oy+DY[g.side]))erro(q+"sem espaco do lado de fora");if(!fora.insert({ox,oy}).second)erro(q+"em cima de outra porta");}}
  for(auto&b:L.b)if(b.key>=0&&b.ice)erro("peca com gelo e cadeado ao mesmo tempo");
  if(!legal(L))erro("chave em circulo, peca em cima de tapete de outra cor, caixote ou tapete repetido, ou casca dupla/tripla com cor de tapete");
  for(size_t i=0;i<L.b.size();i++)for(int c:{L.b[i].c,L.b[i].in,L.b[i].in2})if(c>=0){bool ok=false;for(auto&g:L.g)if(g.c==c&&lines(L.b[i],g))ok=true;if(!ok)erro("a peca "+letra(i)+" nao cabe em nenhuma porta "+CORES[c]);}
  auto ordem=[&](Lvl&q){string s;for(auto&m:q.sol)if(m.g>=0)s+=letra(m.b)+" ";return s;};
  if(!Solver(L).solve(400000)){fprintf(stderr,"SEM SOLUCAO%s. Saem antes de travar: %s\n",L.room>400000?" ACHADA (busca grande demais: simplifique)":"",ordem(L).c_str());
    // o que sobra e para onde cada peça que falta consegue ir ajuda a corrigir o desenho
    set<int> foi;for(auto&m:L.sol)if(m.g>=0)foi.insert(m.b);fprintf(stderr,"ainda nao sairam nenhuma vez: ");for(size_t i=0;i<L.b.size();i++)if(!foi.count(i))fprintf(stderr,"%s ",letra(i).c_str());fprintf(stderr,"\n");return 1;}
  fprintf(stderr,"TEM SOLUCAO. Ordem de saida: %s\n",ordem(L).c_str());
  auto sem=[&](const char*t,auto tira){Lvl q=L;tira(q);if(Solver(q).solve(100000))fprintf(stderr,"  sem %s a dificuldade seria %.0f (e %.0f)%s\n",t,q.diff(),L.diff(),q.diff()>=L.diff()?"  <- nao muda nada, redesenhe":"");};
  bool k=false,t=false;for(auto&b:L.b){k|=b.key>=0;t|=b.in2>=0;}
  if(k)sem("cadeados",[](Lvl&q){for(auto&b:q.b)b.key=-1;});if(L.mats.size())sem("tapetes",[](Lvl&q){q.mats.clear();});if(L.crates.size())sem("caixotes",[](Lvl&q){q.crates.clear();});if(t)sem("a terceira cor",[](Lvl&q){for(auto&b:q.b)b.in2=-1;});
  int time=(int)ceil((40+L.moves*4.5+L.prep*3.)/5)*5;show(L,fase,hard,time,true);return 0;}
