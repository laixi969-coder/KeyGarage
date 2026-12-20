#include <CommonCrypto/CommonKeyDerivation.h>
#include <stdio.h>
#include <string.h>
#include <sys/file.h>
#include <unistd.h>
#include <fcntl.h>
#include <errno.h>

// Kernel releases the lease when the game closes its pipe, including after a crash.
static int hold(const char *path) {
    int fd = open(path, O_WRONLY | O_CREAT | O_NOFOLLOW, 0600);
    if (fd < 0) return 1;
    if (flock(fd, LOCK_EX | LOCK_NB) < 0) {
        if (errno == EWOULDBLOCK) puts("busy");
        close(fd);
        return 1;
    }
    puts("locked");
    fflush(stdout);
    (void)getchar();
    close(fd);
    return 0;
}

int main(int argc, char **argv) {
    if (argc == 3 && !strcmp(argv[1], "--lease")) return hold(argv[2]);
    if (argc != 1) return 1;
    char salt[66], pin[514];
    unsigned char out[32];
    if (!fgets(salt,sizeof salt,stdin) || !fgets(pin,sizeof pin,stdin)) return 1;
    size_t sn=strcspn(salt,"\n"), pn=strcspn(pin,"\n");
    if (sn!=64 || pn<4 || pn>512) return 2;
    if (CCKeyDerivationPBKDF(kCCPBKDF2,pin,pn,(unsigned char*)salt,sn,kCCPRFHmacAlgSHA256,600000,out,sizeof out)) return 3;
    for(int i=0;i<32;i++) printf("%02x",out[i]);
    puts("");
    return 0;
}
