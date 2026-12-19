// Feed the same 100 ms PCM frames as the Android reader, from standard input.
#include <stdio.h>
#include <stdlib.h>
#include <strings.h>
#include <stdint.h>
#include "tinyasr.h"

static uint8_t *read_blob(const char *file, size_t *len) {
    FILE *f = fopen(file,"rb");
    if (!f || fseek(f,0,SEEK_END)) exit(2);
    long size = ftell(f);
    if (size <= 0 || size > (128 << 20)) exit(2);
    rewind(f);
    *len = (size_t)size;
    uint8_t *data = malloc(*len);
    if (!data || fread(data,1,*len,f) != *len) exit(2);
    fclose(f);
    return data;
}

int main(int argc, char **argv) {
    if (argc != 4) return 2;
    size_t n, m;
    uint8_t *a = read_blob(argv[1], &n);
    uint8_t *b = read_blob(argv[2], &m);
    char err[512] = {0};
    tinyasr_models *model = tinyasr_load(a,n,b,m,err,sizeof err);
    free(a);
    free(b);
    if (!model) { fprintf(stderr,"%s\n",err); return 3; }
    int valid = 0;
    for (uint32_t i=0; i<tinyasr_lang_count(model); i++) {
        const char *code = tinyasr_lang(model, i);
        if (code && strcasecmp(code, argv[3]) == 0) valid = 1;
    }
    if (!valid) { fprintf(stderr, "Model lacks %s\n",argv[3]); return 5; }
    tinyasr_session *s = tinyasr_session_new(model,argv[3],argv[3],NULL,4,0);
    if (!s) return 4;
    int16_t raw[1600];
    float samples[1600];
    size_t count;
    while ((count = fread(raw, sizeof *raw, 1600, stdin))) {
        for (size_t j=0; j<count; j++) samples[j] = raw[j] / 32768.0f;
        puts(tinyasr_session_push(s,samples,count));
    }
    puts(tinyasr_session_finish(s));
    tinyasr_session_free(s);
    tinyasr_free(model);
    return 0;
}
