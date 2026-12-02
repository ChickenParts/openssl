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
    -DOPENSSL_CHICAGO_BOOTSTRAP \
    -march=i386 -mno-sse -mno-sse2 -fno-stack-protector
ruby "$OPENSSL_SRC/util/chicago/gen-ninja.rb"
ninja libssl.a libcrypto.a
```

This configuration uses the Win95 ANSI CryptoAPI provider and
`CryptGenRandom` for OS entropy. The Chicago guest must include the
kernel-backed CryptoAPI implementation and a trusted entropy device.
A TLS integration test must verify a trusted CA chain and hostname using
an explicit certificate bundle.

For an i386 Chicago link with LLD and the pinned MSVCRT import library,
pass `@"$OPENSSL_SRC/util/chicago/legacy-msvcrt.rsp"`. It binds MinGW's
32-bit `_stat32` import to the Win9x `_stat` export with the same
36-byte layout. The bootstrap uses OpenSSL's IPv4 Winsock resolver,
Win95 critical sections and interlocked exchange, and ANSI file paths.
Fatal diagnostics go to stderr.
