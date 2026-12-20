#include <curl/curl.h>

CURLcode ada_curl_setopt_str(CURL *curl, CURLoption option, const char *param) {
    return curl_easy_setopt(curl, option, param);
}

CURLcode ada_curl_setopt_ptr(CURL *curl, CURLoption option, void *param) {
    return curl_easy_setopt(curl, option, param);
}

CURLcode ada_curl_setopt_long(CURL *curl, CURLoption option, long param) {
    return curl_easy_setopt(curl, option, param);
}

CURLcode ada_curl_getinfo_long(CURL *curl, CURLINFO info, long *param) {
    return curl_easy_getinfo(curl, info, param);
}
