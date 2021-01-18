# SSLKeyLog

This is a MobileSubstrate tweak that dumps TLS session keys,
so that you can decrypt TLS network traffic
captured with Wireshark or similar.
It supports iOS 12 and later
and works with both SecureTransport and BoringSSL.

I find this much more convenient than using mitmproxy,
adding the proxy's CA to the system trust store,
and trying to bypass the 100 different ways
in which apps do certificate pinning.

(There are blog posts explaining how to use Frida to do the same
[(1)](https://andydavies.me/blog/2019/12/12/capturing-and-decrypting-https-traffic-from-ios-apps/)
[(2)](https://hugotunius.se/2020/08/07/stealing-tls-sessions-keys-from-ios-apps.html),
but it only works on BoringSSL and on less iOS versions,
and well, it needs Frida.)

## Usage

Currently, this tweak sends the keys to the syslog,
which I admit is quite inconvenient.
To use it, install the .deb package,
connect the device to a computer,
and run a command like this:
```
idevicesyslog | sed -n -u 's/.*Tweak: \(BSSL\|ST\): \([A-Z].*\)/\2/p' | tee ~/ssl.log
```

After installing you also need to restart
the process you want to capture the traffic of,
so that the tweak is loaded.

The key log file can then be [loaded in Wireshark](https://wiki.wireshark.org/TLS#TLS_Decryption)
to decrypt captured TLS packets.
This even works in real time;
Wireshark will read new keys from the log
when new traffic arrives.

## Future plans

* A more convenient way to access the keys rather than syslog.
* An installation script to use when dpkg is not available.
  For example if you jailbreak an unactivated device with checkra1n,
  Cydia is not yet installed
  and you need to access the home screen to install it,
  but you may want to capture the traffic of the activation itself
  before you get to the home screen.
