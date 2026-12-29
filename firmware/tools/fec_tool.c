/*
 * 极简 AOSP avbtool FEC 工具替代（--print-fec-size / --encode），
 * 基于 AOSP external/fec 的 libfec_rs（init_rs_char/encode_rs_char）。
 * 构建示例：
 *   git clone --depth 1 https://android.googlesource.com/platform/external/fec /tmp/fec-src
 *   (cd /tmp/fec-src && ./configure --quiet && make libfec.a)
 *   gcc -O2 -I/tmp/fec-src firmware/tools/fec_tool.c /tmp/fec-src/libfec.a -lcrypto -o /tmp/fec
 *   PATH=/tmp:$PATH bash firmware/tools/make_vendor_510.sh
 */
#include <stdio.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <fec.h>
#include <openssl/sha.h>

#define FEC_BLOCKSIZE 4096
#define FEC_RSM 255
#define FEC_MAGIC 0xFECFECFE
#define FEC_VERSION 0
#define FEC_PARAMS(roots) 8, 0x11d, 0, 1, (roots), 0
struct fec_header {
    uint32_t magic, version, size, roots, fec_size;
    uint64_t inp_size;
    uint8_t hash[SHA256_DIGEST_LENGTH];
} __attribute__((packed));

static uint64_t ceil_div(uint64_t a, uint64_t b){ return a/b + (a%b?1:0); }
static uint64_t ecc_size(uint64_t size, int roots){
    uint64_t blocks = ceil_div(size, FEC_BLOCKSIZE);
    uint64_t rounds = ceil_div(blocks, FEC_RSM - roots);
    return rounds * roots * FEC_BLOCKSIZE + FEC_BLOCKSIZE;
}

int main(int argc, char **argv){
    int roots = 2; long long psize = -1; const char *in=NULL,*out=NULL; int encode=0;
    for(int i=1;i<argc;i++){
        if(!strcmp(argv[i],"--print-fec-size") && i+1<argc) psize = strtoll(argv[++i],0,0);
        else if(!strcmp(argv[i],"--roots") && i+1<argc) roots = atoi(argv[++i]);
        else if(!strcmp(argv[i],"--encode")) encode = 1;
        else if(argv[i][0] != '-') { if(!in) in=argv[i]; else if(!out) out=argv[i]; }
    }
    if(psize >= 0){ printf("%llu\n", (unsigned long long)ecc_size(psize, roots)); return 0; }
    if(!encode || !in || !out){ fprintf(stderr,"usage: fec --print-fec-size N --roots R | --encode --roots R in out\n"); return 1; }
    if(roots <= 0 || roots >= FEC_RSM) return 1;
    FILE *f=fopen(in,"rb"); if(!f){perror("open in");return 1;}
    fseek(f,0,SEEK_END); uint64_t size=ftell(f); fseek(f,0,SEEK_SET);
    if(size % FEC_BLOCKSIZE){ fprintf(stderr,"size not multiple of 4096\n"); return 1; }
    uint8_t *data=malloc(size?size:1); if(size && fread(data,1,size,f)!=size){fprintf(stderr,"read fail\n");return 1;} fclose(f);
    int rs_n = FEC_RSM - roots;
    uint64_t blocks = size / FEC_BLOCKSIZE;
    uint64_t rounds = ceil_div(blocks, rs_n);
    uint64_t fec_bytes = rounds * roots * FEC_BLOCKSIZE;
    uint8_t *fec = calloc(1, fec_bytes);
    void *rs = init_rs_char(FEC_PARAMS(roots));
    if(!fec || !rs){ fprintf(stderr,"alloc/rs fail\n"); return 1; }
    uint8_t code[255];
    uint64_t nwords = rounds * FEC_BLOCKSIZE;
    for(uint64_t idx=0; idx<nwords; idx++){
        for(int j=0;j<rs_n;j++){
            uint64_t off = idx + (uint64_t)j * rounds * FEC_BLOCKSIZE;
            code[j] = off < size ? data[off] : 0;
        }
        encode_rs_char(rs, code, &fec[idx*roots]);
    }
    uint8_t hdrblk[FEC_BLOCKSIZE]; memset(hdrblk,0,sizeof(hdrblk));
    struct fec_header h; memset(&h,0,sizeof(h));
    h.magic=FEC_MAGIC; h.version=FEC_VERSION; h.size=sizeof(h); h.roots=roots; h.fec_size=(uint32_t)fec_bytes; h.inp_size=size;
    SHA256(fec, fec_bytes, h.hash);
    memcpy(hdrblk,&h,sizeof(h));
    memcpy(&hdrblk[FEC_BLOCKSIZE-sizeof(h)],&h,sizeof(h));
    FILE *o=fopen(out,"wb"); if(!o){perror("open out");return 1;}
    fwrite(fec,1,fec_bytes,o); fwrite(hdrblk,1,FEC_BLOCKSIZE,o); fclose(o);
    free_rs_char(rs); free(fec); free(data);
    return 0;
}
