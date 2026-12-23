import math, random, statistics
exec(open('dft_sim2.py').read().split("class Alg")[0])  # TBL

class Alg:
    def __init__(self):
        self.prev2=0; self.prev=0; self.maxv=0
        self.pk_e=[0]*6; self.pk_b=[0]*6; self.pk_i=[0]*6; self.pk_q=[0]*6
        self.prev_pos=[0]*6; self.prev_qual=[0]*6
        self.s1=0; self.s2=0; self.smooth8=0
        self.count=0
        self.phase=[0]*110; self.phase2=[0]*110; self.re=[0]*110; self.im=[0]*110
        self.ring=[0]*200; self.rp=0; self.rc=0
        self.base=None; self.last_ac=0
        # vendor IIR state
        self.y1p1=self.y1p2=0; self.y2p1=self.y2p2=0
        self.ac_c=self.ac_c2=0      # ST[0xc], ST[0x10]
        self.y1_c=self.y1_c2=0      # ST[0x20], ST[0x24]
        self.hist=[0]*4; self.hist_init=False
    def ppg(self, v):
        self.count += 1
        # debounce hist (count>8) — mimic driver
        if self.hist_init:
            if abs(self.hist[0]-self.hist[1])>20000 or abs(self.hist[0]-v)>20000:
                v=self.hist[0]
        # ac
        if self.count > 9:
            if self.base is None: self.base=v
            ac=v-self.base
            if abs(ac-self.last_ac)>20000: self.base=v-self.last_ac
            ac=v-self.base
            self.last_ac=ac
        else:
            ac=v
        if self.count==9:
            self.ac_c=self.ac_c2=v  # hist[1] approximation (v[n-1])
            self.hist_init=True
        # differencers + IIR (vendor exact)
        d1=ac-self.ac_c2
        self.ac_c2=self.ac_c
        self.ac_c=ac
        y1=d1-((-109*self.y1p1+51*self.y1p2)>>6)
        self.y1p2=self.y1p1; self.y1p1=y1
        d2=y1-self.y1_c2
        self.y1_c2=self.y1_c
        self.y1_c=y1
        y2=d2-((-83*self.y2p1+42*self.y2p2)>>6)
        self.y2p2=self.y2p1; self.y2p1=y2
        self.hist[1]=self.hist[0]; self.hist[0]=v
        # DFT: loop A (count>25) adds new sample with phase P1;
        #      loop B (count>225) subtracts ring slot value with phase P2 (lagged 200 samples)
        def sc(ph):
            idx=ph&0xff; q=ph>>8
            s=TBL[idx]; c=TBL[255-idx]
            if q==1: s,c=c,-s
            elif q==2: s,c=-s,-c
            elif q==3: s,c=-c,s
            return s,c
        if self.count>25:
            x=y2>>3
            for i in range(110):
                ph=(self.phase[i]+i+28)&0xffff
                if ph>0x3ff: ph-=0x400
                self.phase[i]=ph
                s,c=sc(ph)
                self.re[i]+=x*c; self.im[i]+=x*s
        outv=None
        if self.count>225 and self.rc==200:
            outv=self.ring[self.rp]>>3
            for i in range(110):
                ph=(self.phase2[i]+i+28)&0xffff
                if ph>0x3ff: ph-=0x400
                self.phase2[i]=ph
                s,c=sc(ph)
                self.re[i]-=outv*c; self.im[i]-=outv*s
        self.ring[self.rp]=y2; self.rp=(self.rp+1)%200
        if self.rc<200: self.rc+=1
        prev2,prev=self.prev2,self.prev
        for i in range(110):
            er=self.re[i]>>18; ei=self.im[i]>>18
            val=er*er+ei*ei
            pos=((i+27)*750)>>9
            if val<prev and prev>=prev2 and pos>40 and prev>self.pk_e[5]:
                j=5
                while j>0 and self.pk_e[j-1]>prev: j-=1
                for k in range(5,j,-1):
                    self.pk_e[k]=self.pk_e[k-1]; self.pk_b[k]=self.pk_b[k-1]; self.pk_i[k]=self.pk_i[k-1]
                self.pk_e[j]=prev; self.pk_b[j]=pos; self.pk_i[j]=i
            prev2,prev=prev,val
            if val>self.maxv: self.maxv=val
        self.prev2,self.prev=prev2,prev
        nq=[0]*6
        for ii in range(6):
            if self.pk_i[ii]==0 and self.pk_b[ii]==0: nq[ii]=0; continue
            nq[ii]=1
            for jj in range(6):
                if abs(self.pk_b[ii]-self.prev_pos[jj])<=5:
                    nq[ii]=min(self.prev_qual[jj]+1,30); break
        self.prev_pos=[b&0xff for b in self.pk_b]; self.prev_qual=nq; self.pk_q=nq[:]
        w6=self.pk_b[5]; w4=self.pk_b[4]; a6=self.pk_e[5]; a4=self.pk_e[4]; q5=self.pk_q[5]
        if self.count<=640 or (60<=w6<100):
            hr=80 if w6==0 else w6
        else:
            if a6>4000 and q5>5 and a6>2*a4: hr=w6
            else: hr=self.s2
            if q5>20 and a6>2*a4: hr=w6
        if abs(w6-2*w4)<=3 and a6<2*a4 and w4<=54: hr=w4
        self.s2=self.s1; self.s1=hr&0xff
        if self.smooth8==0: self.smooth8=(self.s1<<3)&0xffff
        else: self.smooth8=(3*self.smooth8+(self.s1<<3))>>2
        return (self.smooth8>>3)&0xff

def synth(seconds,bpm,notch,amp,noise,drift=0.0,seed=1):
    rnd=random.Random(seed); n=int(seconds*25); T=60.0/bpm; out=[]
    for k in range(n):
        t=k/25.0; ph=(t%T)/T
        v=math.exp(-((ph-0.22)**2)/(2*0.06**2))+notch*math.exp(-((ph-0.45)**2)/(2*0.07**2))
        # slow baseline drift (e.g. respiration/motion) + multiplicative
        dr=drift*math.sin(2*math.pi*0.11*t) + drift*0.5*math.sin(2*math.pi*0.33*t+1.0)
        out.append(int(10000+amp*v+dr+rnd.gauss(0,noise)))
    return out

if __name__=="__main__":
    print("== matrix ==")
    fails=0
    for bpm in (50,60,72,88,100,115):
        for notch in (0.3,0.6,0.9):
            for amp in (300,800,1500):
                for noise in (5,20):
                    alg=Alg()
                    res=[alg.ppg(v) for v in synth(60,bpm,notch,amp,noise)]
                    hr=statistics.median(res[24*25:])
                    if abs(hr-bpm)>max(4,bpm*0.07):
                        fails+=1; print("FAIL",bpm,notch,amp,noise,"->",hr)
    print("fails:",fails)
    print("== drift test (drift=amp) ==")
    for bpm in (60,72,88,100):
        for notch in (0.6,0.9):
            alg=Alg()
            res=[alg.ppg(v) for v in synth(60,bpm,notch,800,10,drift=800,seed=3)]
            print(bpm, notch, "->", statistics.median(res[24*25:]), "last10", res[-10:])
