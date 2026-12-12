#include "LabDSP.h"
#include <math.h>
#include <string.h>
#define PI 3.14159265358979323846
#define N 512
#define W 200

void sl_window(const float *in, int n, double rate, float *out) {
    if (rate == 8000 && n >= W) { memcpy(out,in,W*sizeof(float)); return; }
    double ratio = rate / 8000, cutoff = fmin(1,1/ratio);
    int radius = (int)ceil(6/cutoff);
    for (int i=0;i<W;i++) {
        double t=i*ratio, value=0, weight=0;
        for(int j=(int)fmax(0,ceil(t-radius));j<n && j<=t+radius;j++) {
            double d=t-j, a=PI*d*cutoff;
            double h=(fabs(a)<1e-9 ? 1 : sin(a)/a)*(.5+.5*cos(PI*d/radius));
            value+=h*in[j]; weight+=h;
        }
        out[i]=fabs(weight)>1e-8 ? (float)(value/weight) : 0;
    }
}

void sl_spectrum(const float *x,float *db,float *pitch,float *rms,float *centroid) {
    double re[N]={0}, im[N]={0}, sum=0, power=0,mean=0;
    for(int i=0;i<W;i++) mean+=x[i]/(double)W;
    for(int i=0;i<W;i++) {
        double v=x[i]-mean, h=.5-.5*cos(2*PI*i/(W-1));
        re[i]=h*v; sum+=h; power+=v*v;
    }
    *rms=sqrt(power/W);
    for(int i=1,j=0;i<N;i++) {
        int k=N>>1;
        for(; j&k;k>>=1) j^=k;
        j^=k;
        if(i<j){double temp=re[i];re[i]=re[j];re[j]=temp;}
    }
    for(int size=2;size<=N;size*=2) {
        double c=cos(-2*PI/size),s=sin(-2*PI/size);
        for(int start=0;start<N;start+=size) {
            double u=1,v=0;
            for(int k=0;k<size/2;k++){
                int a=start+k,b=a+size/2;
                double tr=re[b]*u-im[b]*v, ti=re[b]*v+im[b]*u;
                re[b]=re[a]-tr; im[b]=im[a]-ti; re[a]+=tr; im[a]+=ti;
                double next=u*c-v*s;v=u*s+v*c;u=next;
            }
        }
    }
    double energy=0,moment=0;
    for(int k=0;k<=N/2;k++) {
        double m=hypot(re[k],im[k])/sum*(k==0||k==N/2?1:2);
        db[k]=20*log10(fmax(0.0001,m)); energy+=m*m;moment+=m*m*k*8000/N;
    }
    *centroid=energy>1e-10 ? moment/energy : 0;
    *pitch=0;
    if(*rms<.002) return;
    double corr[102]={0},best=0;
    for(int lag=7;lag<=101;lag++){
        double cross=0,a=0,b=0;
        for(int i=lag;i<W;i++){
            double l=x[i]-mean,r=x[i-lag]-mean;
            cross+=l*r;a+=l*l;b+=r*r;
        }
        corr[lag]=cross/sqrt(fmax(1e-18,a*b));best=fmax(best,corr[lag]);
    }
    for(int lag=8;lag<=100;lag++){
        if(corr[lag]<fmax(.72,.94*best)||corr[lag]<=corr[lag-1]||corr[lag]<corr[lag+1])continue;
        double den=corr[lag-1]-2*corr[lag]+corr[lag+1];
        double shift=fabs(den)>1e-9?.5*(corr[lag-1]-corr[lag+1])/den:0;
        *pitch=8000/(lag+shift);break;
    }
}

#define MEL_BANDS 24

void sl_mel(const float *db, float *mel, float *mfcc) {
    double centers[MEL_BANDS+2], power[N/2+1];
    const double top = log1p(4000.0/700);
    for (int k=0; k<=N/2; k++) power[k] = pow(10,db[k]/10.0);
    for (int j=0; j<MEL_BANDS+2; j++)
        centers[j] = 700*expm1(top*j/(MEL_BANDS+1))*N/8000;
    for (int j=0; j<MEL_BANDS; j++) {
        double left=centers[j], center=centers[j+1], right=centers[j+2];
        double total=0, weights=0;
        for (int k=(int)ceil(left); k<right && k<=N/2; k++) {
            double w=k<center ? (k-left)/(center-left) : (right-k)/(right-center);
            total+=power[k]*w;
            weights+=w;
        }
        mel[j]=10*log10(fmax(1e-8,total/fmax(1e-9,weights)));
    }
    for (int i=1; i<=12; i++) {
        double sum=0;
        for (int j=0; j<MEL_BANDS; j++)
            sum+=mel[j]*cos(PI*i*(j+.5)/MEL_BANDS);
        mfcc[i-1]=sum*sqrt(2.0/MEL_BANDS);
    }
}

// Autocorrelation LPC at 8 kHz. Estimate local maxima of the all-pole
// envelope; decline poorly separated and shallow maxima instead of filling gaps.
#define ORDER 10
void sl_formants(const float *frame, float *hz) {
    memset(hz,0,sizeof(float)*3);
    double x[W], r[ORDER+1]={0}, a[ORDER+1]={1};
    x[0]=0;
    for (int i=1; i<W; i++)
        x[i]=(frame[i]-.96*frame[i-1])*(.54-.46*cos(2*PI*i/(W-1)));
    for (int lag=0; lag<=ORDER; lag++)
        for (int i=lag; i<W; i++) r[lag]+=x[i]*x[i-lag];
    if (r[0]<1e-6) return;
    double error=r[0]*1.00001;
    for (int i=1; i<=ORDER; i++) {
        double residual=r[i], prev[ORDER+1];
        for (int j=1; j<i; j++) residual+=a[j]*r[i-j];
        double reflection=-residual/error;
        if (fabs(reflection)>=.9999) return;
        memcpy(prev,a,sizeof(a));
        a[i]=reflection;
        for (int j=1; j<i; j++) a[j]+=reflection*prev[i-j];
        error*=1-reflection*reflection;
        if (error<1e-12) return;
    }
    double envelope[201];
    for (int k=0; k<=200; k++) {
        double c=cos(PI*k/200), s=sin(PI*k/200), real=0, imag=0;
        for (int j=ORDER; j>=0; j--) {
            double next=real*c-imag*s+a[j];
            imag=imag*c+real*s;
            real=next;
        }
        envelope[k]=-10*log10(fmax(1e-14,real*real+imag*imag));
    }
    const int lower[3]={180,550,1550}, upper[3]={1150,3100,3800};
    int found=0;
    for (int k=9; k<=190 && found<3; k++) {
        double peak=envelope[k];
        if (peak<=envelope[k-1] || peak<envelope[k+1]) continue;
        double left=peak, right=peak;
        for (int j=1; j<=9; j++) {
            left=fmin(left,envelope[k-j]);
            right=fmin(right,envelope[k+j]);
        }
        if (peak-fmax(left,right)<2.0) continue;
        if (k*20>upper[found]) break;
        if (k*20<lower[found] || (found && k*20-hz[found-1]<230)) continue;
        hz[found++]=k*20;
    }
}
