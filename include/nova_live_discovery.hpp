#pragma once
#include "nova_discovery_qt.hpp"
#include <QCoreApplication>
#include <QCryptographicHash>
#include <QDir>
#include <QRegularExpression>
#include <QUrl>
#include <QSet>
#include <curl/curl.h>

namespace nova_discovery {
struct LiveResult {
    std::vector<xs::Entry> entries;
    int successfulCatalogs=0;
    int failedRequests=0;
};
struct CatalogRoute { QString type,id; };
inline bool safeManifest(const QUrl& url) {
    return url.isValid() && url.scheme()=="https" && !url.host().isEmpty() &&
        url.userInfo().isEmpty() && !url.hasQuery() && !url.hasFragment() &&
        (url.port()==-1||url.port()==443) && url.path().endsWith("/manifest.json") &&
        url.toEncoded().size()<=2048;
}
inline std::vector<CatalogRoute> routes(const QByteArray& bytes) {
    if(bytes.size()>maxBytes)return {};
    QJsonParseError error;
    const auto doc=QJsonDocument::fromJson(bytes,&error);
    if(error.error!=QJsonParseError::NoError||!doc.isObject())return {};
    std::vector<CatalogRoute> out;
    QSet<QString> seen;
    const QRegularExpression safeId("^[A-Za-z0-9_-][A-Za-z0-9_.:-]{0,127}$");
    for(const auto& value:doc.object().value("catalogs").toArray()){
        const auto item=value.toObject();
        const auto type=item.value("type").toString(),id=item.value("id").toString();
        if((type!="movie"&&type!="series")||!safeId.match(id).hasMatch()||
           !item.value("extraRequired").toArray().isEmpty())continue;
        bool required=false;
        for(const auto& extra:item.value("extra").toArray())
            if(extra.toObject().value("isRequired").toBool())required=true;
        if(required||seen.contains(type+"/"+id))continue;
        seen.insert(type+"/"+id);
        out.push_back({type,id});
        if(out.size()>=4)break;
    }
    return out;
}
inline QUrl catalogUrl(const QUrl& manifest,const CatalogRoute& route) {
    if(!safeManifest(manifest))return {};
    QUrl result=manifest;
    auto path=manifest.path();
    path.chop(QString("/manifest.json").size());
    result.setPath(path+"/catalog/"+route.type+"/"+route.id+".json");
    return result;
}
inline size_t receive(char* ptr,size_t size,size_t count,void* context){
    auto& data=*static_cast<QByteArray*>(context);
    if(size && count>size_t(maxBytes)/size)return 0;
    const auto n=size*count;
    if(n>size_t(maxBytes-data.size()))return 0;
    data.append(ptr,qsizetype(n));
    return n;
}
inline QByteArray getJson(const QUrl& url){
    if(!url.isValid()||url.scheme()!="https"||url.host().isEmpty())return {};
    CURL* c=curl_easy_init();
    if(!c)return {};
    QByteArray body;
    const auto encoded=url.toEncoded();
    curl_easy_setopt(c,CURLOPT_URL,encoded.constData());
    curl_easy_setopt(c,CURLOPT_WRITEFUNCTION,receive);
    curl_easy_setopt(c,CURLOPT_WRITEDATA,&body);
    curl_easy_setopt(c,CURLOPT_CONNECTTIMEOUT_MS,3000L);
    curl_easy_setopt(c,CURLOPT_TIMEOUT_MS,6000L);
    curl_easy_setopt(c,CURLOPT_NOSIGNAL,1L);
    curl_easy_setopt(c,CURLOPT_FOLLOWLOCATION,0L);
    curl_easy_setopt(c,CURLOPT_SSL_VERIFYPEER,1L);
    curl_easy_setopt(c,CURLOPT_SSL_VERIFYHOST,2L);
    curl_easy_setopt(c,CURLOPT_USERAGENT,"Nova/2.0 metadata catalog");
    curl_easy_setopt(c,CURLOPT_PROXY,"");
#if LIBCURL_VERSION_NUM >= 0x075500
    curl_easy_setopt(c,CURLOPT_PROTOCOLS_STR,"https");
#else
    curl_easy_setopt(c,CURLOPT_PROTOCOLS,CURLPROTO_HTTPS);
#endif
    const auto caPath=QDir(QCoreApplication::applicationDirPath()).filePath("cacert.pem");
    const auto caFile=QFile::encodeName(caPath);
    if(QFile::exists(caPath))curl_easy_setopt(c,CURLOPT_CAINFO,caFile.constData());
    const auto status=curl_easy_perform(c);
    long code=0;curl_easy_getinfo(c,CURLINFO_RESPONSE_CODE,&code);
    curl_easy_cleanup(c);
    return status==CURLE_OK&&code==200?body:QByteArray{};
}
// Configuration is local and explicit. No discovered URL can add a provider.
inline std::vector<QUrl> configuredManifests(const QString& path="nova_catalog_sources.json"){
    QFile file(path);
    if(!file.open(QIODevice::ReadOnly)||file.size()>65536)return {};
    QJsonParseError error;
    const auto doc=QJsonDocument::fromJson(file.read(65537),&error);
    if(error.error!=QJsonParseError::NoError||!doc.isObject())return {};
    const auto configured=doc.object().value("manifests").toArray();
    std::vector<QUrl> urls;
    for(const auto& value:configured){
        const QUrl url(value.toString(),QUrl::StrictMode);
        if(!safeManifest(url)||std::find(urls.begin(),urls.end(),url)!=urls.end())continue;
        urls.push_back(url);
        if(urls.size()>=3)break;
    }
    return urls;
}
template<class Fetch>
inline LiveResult loadLive(const std::vector<QUrl>& manifests,Fetch fetch){
    LiveResult result;
    for(const auto& manifest:manifests){
        if(!safeManifest(manifest))continue;
        const auto manifestBody=fetch(manifest);
        const auto available=routes(manifestBody);
        if(available.empty()){++result.failedRequests;continue;}
        const auto ns=QCryptographicHash::hash(manifest.toEncoded(),QCryptographicHash::Sha256).toHex().toStdString();
        for(const auto& route:available){
            const auto body=fetch(catalogUrl(manifest,route));
            auto entries=parseCatalog(body,ns,route.type);
            if(entries.empty()){++result.failedRequests;continue;}
            ++result.successfulCatalogs;
            append(result.entries,entries);
        }
    }
    return result;
}
}
