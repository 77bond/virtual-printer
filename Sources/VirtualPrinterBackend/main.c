#include <arpa/inet.h>
#include <errno.h>
#include <fcntl.h>
#include <netinet/in.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <time.h>
#include <unistd.h>

#define RECEIVER_PORT 19791
#define BUFFER_SIZE 65536
#define FALLBACK_DIR "/Users/Shared/Virtual/Inbox"

static int write_all(int fd, const void *buffer, size_t length) {
    const unsigned char *cursor = buffer;
    while (length > 0) {
        ssize_t written = write(fd, cursor, length);
        if (written < 0) {
            if (errno == EINTR) continue;
            return -1;
        }
        cursor += written;
        length -= (size_t)written;
    }
    return 0;
}

static void safe_name(const char *input, char *output, size_t capacity) {
    size_t used = 0;
    if (!input || !*input) input = "Print Job";
    for (const unsigned char *p = (const unsigned char *)input;
         *p && used + 1 < capacity; p++) {
        unsigned char c = *p;
        if (c == '/' || c == ':' || c == '\\' || c < 32) c = '-';
        output[used++] = (char)c;
    }
    while (used > 0 && (output[used - 1] == ' ' || output[used - 1] == '.')) used--;
    output[used] = '\0';
    if (used == 0) snprintf(output, capacity, "Print Job");
}

static int copy_fd(int source, int destination) {
    unsigned char buffer[BUFFER_SIZE];
    for (;;) {
        ssize_t count = read(source, buffer, sizeof(buffer));
        if (count == 0) return 0;
        if (count < 0) {
            if (errno == EINTR) continue;
            return -1;
        }
        if (write_all(destination, buffer, (size_t)count) != 0) return -1;
    }
}

static int send_job(int input, const char *title) {
    int sock = socket(AF_INET, SOCK_STREAM, 0);
    if (sock < 0) return -2;

    struct sockaddr_in address;
    memset(&address, 0, sizeof(address));
    address.sin_family = AF_INET;
    address.sin_port = htons(RECEIVER_PORT);
    address.sin_addr.s_addr = htonl(INADDR_LOOPBACK);

    if (connect(sock, (struct sockaddr *)&address, sizeof(address)) != 0) {
        close(sock);
        return -2;
    }

    const char magic[8] = {'V','I','R','T','P','D','F','1'};
    size_t raw_title_length = strlen(title);
    if (raw_title_length > 4096) raw_title_length = 4096;
    uint32_t title_length = htonl((uint32_t)raw_title_length);

    int result;
    if (write_all(sock, magic, sizeof(magic)) != 0 ||
        write_all(sock, &title_length, sizeof(title_length)) != 0 ||
        write_all(sock, title, raw_title_length) != 0) {
        result = -2;
    } else if (copy_fd(input, sock) != 0) {
        result = -1;
    } else {
        result = 0;
    }

    shutdown(sock, SHUT_WR);
    close(sock);
    return result;
}

static int fallback_job(int source, const char *title) {
    char clean_title[256];
    safe_name(title, clean_title, sizeof(clean_title));

    char destination[1400];
    snprintf(destination, sizeof(destination), "%s/%lld-%ld-%s.pdf",
             FALLBACK_DIR, (long long)time(NULL), (long)getpid(), clean_title);

    int target = open(destination, O_WRONLY | O_CREAT | O_EXCL, 0666);
    if (target < 0) return -1;
    int result = copy_fd(source, target);
    close(target);
    if (result != 0) unlink(destination);
    return result;
}

int main(int argc, char *argv[]) {
    signal(SIGPIPE, SIG_IGN);

    if (argc == 1) {
        puts("direct virtual-pdf \"Virtual PDF Printer\" \"Virtual Printer\" "
             "\"MFG:Virtual;MDL:Virtual PDF Printer;DES:Local virtual PDF printer;"
             "CLS:PRINTER;CMD:PDF;\" \"Local\"");
        return 0;
    }

    if (argc < 6) {
        fputs("ERROR: Expected job-id user title copies options [file]\n", stderr);
        return 1;
    }

    const char *title = argv[3];
    int input = STDIN_FILENO;
    int should_close_input = 0;

    if (argc >= 7) {
        input = open(argv[6], O_RDONLY);
        if (input < 0) {
            fputs("ERROR: Could not open the CUPS print file\n", stderr);
            return 1;
        }
        should_close_input = 1;
    }

    off_t starting_offset = lseek(input, 0, SEEK_CUR);
    int result = send_job(input, title);
    if (result != 0) {
        int can_fallback = result == -2;
        if (!can_fallback && starting_offset >= 0 && lseek(input, starting_offset, SEEK_SET) >= 0) {
            can_fallback = 1;
        }
        result = can_fallback ? fallback_job(input, title) : -1;
        if (result == 0) {
            fputs("INFO: Virtual app is closed; print job queued for import\n", stderr);
        }
    }

    if (should_close_input) close(input);
    if (result != 0) fputs("ERROR: Unable to deliver or queue print job\n", stderr);
    return result == 0 ? 0 : 1;
}
