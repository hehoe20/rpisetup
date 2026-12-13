# syslog / router
serverIP:5514
   
# nginx.conf:
log_format proxy_kv 'SRC=$remote_addr HOST=$host METHOD=$request_method URI="$request_uri" STATUS=$status BYTES=$body_bytes_sent UA="$http_user_agent"';

access_log syslog:server=serverIP:5514,facility=local7,tag=nginx_access,severity=info proxy_kv;
error_log  syslog:server=serverIP:5514,facility=local7,tag=nginx_error,severity=warn;

# example query

event_type:web_proxy http_status:in(403, 404) _msg:~`(\.env|env\.js|wp-config|config\.(php|js)|\.git|wp-login|xmlrpc)` _time:24h | stats by (src_ip) count() as hits | sort by (hits desc)    
    
event_type:web_proxy http_host:* _time:24h | stats by (http_host) count() as hits, count_uniq(src_ip) as unique_ips | sort by (hits desc)   
   
event_type:web_proxy http_host:* http_status:>=200 http_status:<400 _time:24h | stats by (http_host) count() as hits | sort by (hits desc)
