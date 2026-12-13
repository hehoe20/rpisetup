# syslog / router
serverIP:5514
   
# nginx.conf:
log_format proxy_kv 'SRC=$remote_addr HOST=$host METHOD=$request_method URI="$request_uri" STATUS=$status BYTES=$body_bytes_sent UA="$http_user_agent"';

access_log syslog:server=serverIP:5514,facility=local7,tag=nginx_access,severity=info proxy_kv;
error_log  syslog:server=serverIP:5514,facility=local7,tag=nginx_error,severity=warn;

# example query
```
event_type:web_proxy http_status:in(403, 404) _msg:~`(\.env|env\.js|wp-config|config\.(php|js)|\.git|wp-login|xmlrpc)` _time:24h | stats by (src_ip) count() as hits | sort by (hits desc)    
```    
```
event_type:web_proxy http_host:* _time:24h | stats by (http_host) count() as hits, count_uniq(src_ip) as unique_ips | sort by (hits desc)   
```
```   
event_type:web_proxy http_host:* http_status:>=200 http_status:<400 _time:24h | stats by (http_host) count() as hits | sort by (hits desc)   
```   
```
_time:24h _msg:~`Bad password attempt|Login attempt for nonexistent user|Exit before auth|Failed password|Invalid user|TLS Auth Error|TLS Error|AUTH_FAILED|VERIFY ERROR|Authenticate/Decrypt`
| extract_regexp `(?P<ip>\d{1,3}\.\d{1,3}\.\d{1,3}\.\d{1,3})`
| format if (_msg:~`TLS Auth Error|TLS Error|AUTH_FAILED|VERIFY ERROR|Authenticate/Decrypt`) "VPN" as type
| format if (type:"") "SSH" as type
| stats by (ip, type) count() as forsog, max(_time) as seneste
| sort by (forsog desc)
```
```
_time:24h event_type:vpn
| extract_regexp `(?P<ip>\d{1,3}\.\d{1,3}\.\d{1,3}\.\d{1,3})`
| filter ip:* -ip:~`^(192\.|90\.)`
| fields _time, ip, _msg
```
