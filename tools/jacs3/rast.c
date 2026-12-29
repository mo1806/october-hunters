#include <math.h>
#include <stdint.h>
// flat orthographic z-buffer: V = nf*3*3 (x px, y px, depth); writes face id and barycentrics
void rast(const float*V,int64_t nf,int w,int h,float*zb,int32_t*id,float*bc){
 for(int64_t f=0;f<nf;f++){const float*a=V+f*9,*b=a+3,*c=a+6;
  float d=(b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1]); if(fabsf(d)<1e-9f)continue;
  int x0=(int)floorf(fminf(a[0],fminf(b[0],c[0]))),x1=(int)ceilf(fmaxf(a[0],fmaxf(b[0],c[0])));
  int y0=(int)floorf(fminf(a[1],fminf(b[1],c[1]))),y1=(int)ceilf(fmaxf(a[1],fmaxf(b[1],c[1])));
  if(x0<0)x0=0; if(y0<0)y0=0; if(x1>w-1)x1=w-1; if(y1>h-1)y1=h-1;
  for(int y=y0;y<=y1;y++)for(int x=x0;x<=x1;x++){float px=x+.5f,py=y+.5f;
   float u=((px-a[0])*(c[1]-a[1])-(c[0]-a[0])*(py-a[1]))/d,v=((b[0]-a[0])*(py-a[1])-(px-a[0])*(b[1]-a[1]))/d;
   if(u<-1e-5f||v<-1e-5f||u+v>1.00001f)continue; float z=a[2]+u*(b[2]-a[2])+v*(c[2]-a[2]); int64_t i=(int64_t)y*w+x;
   if(z>zb[i]){zb[i]=z;id[i]=(int32_t)f;bc[i*2]=u;bc[i*2+1]=v;}}}}
