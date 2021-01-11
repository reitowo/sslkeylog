// SPDX-FileCopyrightText: 2021 Nicolás Alvarez <nicolas.alvarez@gmail.com>
//
// SPDX-License-Identifier: GPL-2.0-or-later

#include <CydiaSubstrate/CydiaSubstrate.h>
#include <Foundation/Foundation.h>
#include <CoreFoundation/CoreFoundation.h>
#include <Security/SecureTransport.h>

#include <os/log.h>
#include <objc/objc.h>


// SecureTransport {{{

/* The size of of client- and server-generated random numbers in hello messages. */
#define SSL_CLIENT_SRVR_RAND_SIZE		32

/* The size of the pre-master and master secrets. */
#define SSL_RSA_PREMASTER_SECRET_SIZE	48
#define SSL_MASTER_SECRET_SIZE			48

/*
 * For the following three functions, *size is the available
 * buffer size on entry and the actual size of the data returned
 * on return. The above consts are for convenience.
 */
OSStatus SSLInternalMasterSecret(
   SSLContextRef context,
   void *secret,         // mallocd by caller, SSL_MASTER_SECRET_SIZE
   size_t *secretSize);  // in/out

OSStatus SSLInternalServerRandom(
   SSLContextRef context,
   void *randBuf, 			// mallocd by caller, SSL_CLIENT_SRVR_RAND_SIZE
   size_t *randSize);	// in/out

OSStatus SSLInternalClientRandom(
   SSLContextRef context,
   void *randBuf,  		// mallocd by caller, SSL_CLIENT_SRVR_RAND_SIZE
   size_t *randSize);	// in/out


OSStatus (*origSSLHandshake)(SSLContextRef);

static void tohex(const uint8_t* input, size_t len, char* output) {
    for (size_t i=0; i<len; i++) {
		output[i*2]   = "0123456789ABCDEF"[input[i] >> 4];
		output[i*2+1] = "0123456789ABCDEF"[input[i] & 0x0F];
	}
    output[len*2]=0;
}

static OSStatus mySSLHandshake(SSLContextRef context) {
    os_log(OS_LOG_DEFAULT, "Tweak: ST handshaking");
    OSStatus status = origSSLHandshake(context);
    if (status == 0) {
        size_t random_size=SSL_CLIENT_SRVR_RAND_SIZE;
        size_t secret_size=SSL_MASTER_SECRET_SIZE;
        uint8_t random[SSL_CLIENT_SRVR_RAND_SIZE];
        uint8_t secret[SSL_MASTER_SECRET_SIZE];

        OSStatus result_r = SSLInternalClientRandom(context, random, &random_size);
        OSStatus result_s = SSLInternalMasterSecret(context, secret, &secret_size);

        char hexrandom[SSL_CLIENT_SRVR_RAND_SIZE*2+1]={0};
        char hexsecret[SSL_MASTER_SECRET_SIZE*2+1]={0};
        tohex(random, random_size, hexrandom);
        tohex(secret, secret_size, hexsecret);

        os_log(OS_LOG_DEFAULT, "Tweak: ST requesting random returned status %d and size %lu", (int)result_r, random_size);
        os_log(OS_LOG_DEFAULT, "Tweak: ST requesting secret returned status %d and size %lu", (int)result_s, secret_size);
        os_log(OS_LOG_DEFAULT, "Tweak: ST: CLIENT_RANDOM %{public}s %{public}s", hexrandom, hexsecret);
    } else {
        os_log(OS_LOG_DEFAULT, "Tweak: ST handshake returned %d", (int)status);
    }

    return status;
}
// }}}

// BoringSSL {{{

#define SSL_MAX_MASTER_KEY_LENGTH 48

typedef struct _SSL SSL;
typedef struct _SSL_SESSION SSL_SESSION;
typedef struct _SSL_CTX SSL_CTX;
typedef struct _SSL_METHOD SSL_METHOD;

SSL_CTX *SSL_CTX_new(const SSL_METHOD *method);
void SSL_CTX_set_keylog_callback(SSL_CTX *ctx, void (*cb)(const SSL *ssl, const char *line));

SSL_CTX *(*orig_SSL_CTX_new)(const SSL_METHOD *method);

struct boringssl_ctx {
    char padding[0x2a8];
    void (*keylog_callback)(const SSL *ssl, const char *line);
};

static void boringssl_keylog(const SSL *ssl, const char *line) {
    os_log(OS_LOG_DEFAULT, "Tweak: BSSL: %{public}s", line);
}

static SSL_CTX *my_SSL_CTX_new(const SSL_METHOD *method) {
    SSL_CTX* ctx = orig_SSL_CTX_new(method);
    os_log(OS_LOG_DEFAULT, "Tweak: BSSL creating context");

    struct boringssl_ctx* ctx_guts = (struct boringssl_ctx*)ctx;
    ctx_guts->keylog_callback = &boringssl_keylog;

    return ctx;
}

// }}}


MSInitialize {
    os_log(OS_LOG_DEFAULT, "Tweak: loading3");
    // SecureTransport
    MSHookFunction(&SSLHandshake, &mySSLHandshake, &origSSLHandshake);
    // BoringSSL
    MSHookFunction(&SSL_CTX_new, &my_SSL_CTX_new, &orig_SSL_CTX_new);
}
