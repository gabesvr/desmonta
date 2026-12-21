// Sintetiza os efeitos: madeira, plástico e kalimba, tudo macio.
#include <bits/stdc++.h>
using namespace std;typedef vector<double> V;const int SR=44100;mt19937 R(5);
double rnd(){return uniform_real_distribution<>(-1,1)(R);}
void put(V&v,double t,double f,double d,double a,bool wood=false){int s=t*SR,n=d*5*SR;if((int)v.size()<s+n)v.resize(s+n);
 for(int i=0;i<n;i++){double x=i/(double)SR,e=exp(-x/d)*min(1.,x/.002);v[s+i]+=a*e*(sin(6.28318*f*x)+(wood?.35*exp(-x/(d*.3))*sin(6.28318*f*2.76*x):.22*exp(-x/(d*.35))*sin(6.28318*f*3.01*x)));}}
void noise(V&v,double t,double d,double a,double fc,double q=.7){int s=t*SR,n=d*5*SR;if((int)v.size()<s+n)v.resize(s+n);double lo=0,b=0,k=2*sin(3.14159*fc/SR);for(int i=0;i<n;i++){double x=i/(double)SR;lo+=k*b;double hi=rnd()-lo-q*b;b+=k*hi;v[s+i]+=a*b*exp(-x/d)*min(1.,x/.002);}}
void save(string n,V v,double peak){double c=.7,y=0,m=0;for(auto&x:v){y+=c*(x-y);x=y;m=max(m,fabs(x));}int L=v.size();while(L>1000&&fabs(v[L-1])<m*.002)L--;for(int i=0;i<400;i++)v[L-1-i]*=i/400.;
 ofstream f("assets/sfx/"+n+".wav",ios::binary);auto w=[&](unsigned x,int b){f.write((char*)&x,b);};f<<"RIFF";w(36+L*2,4);f<<"WAVEfmt ";w(16,4);w(1,2);w(1,2);w(SR,4);w(SR*2,4);w(2,2);w(16,2);f<<"data";w(L*2,4);for(int i=0;i<L;i++){short s=v[i]/m*peak*32000;f.write((char*)&s,2);}}
int main(){V v;auto go=[&](string n,double p){save(n,v,p);v.clear();};
 put(v,0,520,.03,1,1);noise(v,0,.006,.6,2500);v.clear();
 put(v,0,300,.045,1,1);put(v,.012,420,.03,.5,1);noise(v,0,.008,.7,1500);v.clear();
 for(int i=0;i<34;i++){double t=i*.013+fabs(rnd())*.01,a=1-i/40.;put(v,t,260+fabs(rnd())*900,.012,a*.6,1);noise(v,t,.009,a*.9,1200+fabs(rnd())*2200,.5);}put(v,0,90,.12,.8);v.clear();
 put(v,0,660,.05,1);put(v,.035,990,.07,.7);go("pop",.45);
 for(int i=0;i<9;i++)put(v,i*.018+fabs(rnd())*.02,1500+fabs(rnd())*1800,.06,.5);noise(v,0,.03,.8,3500);v.clear();
 put(v,0,170,.06,1,1);put(v,.09,150,.06,.8,1);go("locked",.6);
 double p[]={293.66,369.99,440,587.33,739.99,880};for(int i=0;i<6;i++){put(v,i*.085,p[i],.35,.8);}put(v,.52,1174.66,.5,.5);put(v,.52,587.33,.5,.6);go("win",.6);
 put(v,0,440,.25,.8);put(v,.17,369.99,.25,.8);put(v,.34,293.66,.4,.9);go("lose",.5);
 put(v,0,1174.66,.06,.7);put(v,.06,1567.98,.12,.8);go("coin",.35);
 put(v,0,400,.035,1,1);noise(v,0,.004,.4,2000);v.clear();
 put(v,0,880,.025,1,1);go("tick",.35);
 put(v,0,110,.1,1.2,1);noise(v,0,.03,1.4,900);put(v,0,240,.05,.8,1);go("hit",.8);
 for(int i=0;i<7;i++)put(v,i*.045,2093-i*170,.12,.5);noise(v,0,.15,.25,5000);go("freeze",.4);
 put(v,0,739.99,.2,.8);put(v,.05,1108.7,.25,.6);go("star",.5);
 noise(v,0,.05,.9,800);put(v,.08,440,.08,.8,1);put(v,.13,660,.1,.8);v.clear();}
