# syslog / router
serverIP:5514
   
# nginx.conf:
log_format proxy_kv 'SRC=$remote_addr HOST=$host METHOD=$request_method URI="$request_uri" STATUS=$status BYTES=$body_bytes_sent UA="$http_user_agent"';

access_log syslog:server=serverIP:5514,facility=local7,tag=nginx_access,severity=info proxy_kv;
error_log  syslog:server=serverIP:5514,facility=local7,tag=nginx_error,severity=warn;
