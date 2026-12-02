# Chicago MinGW build probe

This builds the OpenSSL static libraries as i386 COFF archives on a
host with a MinGW cross compiler. Use a separate build directory.
The SDK probe selects the Windows compatibility code for pre-Vista
threading and keeps the core TLS, certificate and socket code.

```sh
CC=i686-w64-mingw32-gcc AR=i686-w64-mingw32-ar RANLIB=i686-w64-mingw32-ranlib \
  perl "$OPENSSL_SRC/Configure" mingw no-asm no-shared no-tests no-module \
    no-async no-quic no-dtls no-capieng no-winstore no-dso no-ui-console \
    --with-rand-seed=os -D_WIN32_WINNT=0x0501 -D__USE_MINGW_ANSI_STDIO=0 \
    -march=i386 -mno-sse -mno-sse2 -fno-stack-protector
ruby "$OPENSSL_SRC/util/chicago/gen-ninja.rb"
ninja libssl.a libcrypto.a
```

This is a compile and SDK link diagnostic. A Chicago guest build needs
a qualified kernel-backed entropy source before any use of TLS or
OpenSSL's random APIs. Chicago's existing CryptoAPI generator is an
LFSR and cannot be used for entropy. A TLS integration test must verify a
trusted CA chain and hostname using an explicit certificate bundle.
