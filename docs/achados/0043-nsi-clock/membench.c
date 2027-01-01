/* Memory latency (random pointer chase) and bandwidth (NEON read, write, copy) on one CPU. */
typedef unsigned long ul;
static ul now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1000000000UL+t.tv_nsec;}
#define SZ (128UL<<20)
int main(void){
 char *a=mmap(0,2*SZ,3,MAP_PRIVATE|MAP_ANONYMOUS,-1,0),*b=a+SZ; ul i,n=SZ/64,s=88172645463325252UL;
 if(a==MAP_FAILED){printf("mmap failed\n");return 1;}
 syscall(__NR_madvise,a,2*SZ,14);
 for(i=0;i<2*SZ;i+=8)*(volatile ul*)(a+i)=i;
 ul best[3]={~0UL,~0UL,~0UL};
 for(int r=0;r<5;r++){ char *p,*q,*e; ul t;
  t=now(); for(p=a,e=a+SZ;p<e;p+=64) asm volatile("ldp q0,q1,[%0]\nldp q2,q3,[%0,#32]"::"r"(p):"v0","v1","v2","v3"); t=now()-t; if(t<best[0])best[0]=t;
  t=now(); for(p=b,e=b+SZ;p<e;p+=64) asm volatile("stp q0,q1,[%0]\nstp q0,q1,[%0,#32]"::"r"(p):"memory"); asm volatile("dsb sy"); t=now()-t; if(t<best[1])best[1]=t;
  t=now(); for(p=a,q=b,e=a+SZ;p<e;p+=64,q+=64) asm volatile("ldp q0,q1,[%0]\nldp q2,q3,[%0,#32]\nstp q0,q1,[%1]\nstp q2,q3,[%1,#32]"::"r"(p),"r"(q):"v0","v1","v2","v3","memory"); asm volatile("dsb sy"); t=now()-t; if(t<best[2])best[2]=t;
 }
 for(i=0;i<n;i++)*(ul*)(a+i*64)=i;
 for(i=n-1;i>0;i--){s^=s<<13;s^=s>>7;s^=s<<17;ul j=s%i,t=*(ul*)(a+i*64);*(ul*)(a+i*64)=*(ul*)(a+j*64);*(ul*)(a+j*64)=t;}
 ul x=0,k=3000000,t=now(); for(i=0;i<k;i++)x=*(volatile ul*)(a+x*64); t=now()-t;
 printf("read %lu write %lu copy %lu MB/s latency_ps %lu %s\n",SZ*1000/best[0],SZ*1000/best[1],SZ*1000/best[2],t*1000/k,x==~0UL?"x":"");
 return 0;}
