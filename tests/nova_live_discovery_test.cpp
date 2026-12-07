#include "nova_live_discovery.hpp"
#include <iostream>
#include <QTemporaryDir>
int main(){
    using namespace nova_discovery;
    const QUrl manifest("https://example.invalid/base/manifest.json");
    if(!safeManifest(manifest)||safeManifest(QUrl("http://example.invalid/manifest.json"))||
       safeManifest(QUrl("https://user:pass@example.invalid/manifest.json"))||
       safeManifest(QUrl("https://example.invalid/manifest.json?key=x")))return 1;
    const auto r=routes(R"({"catalogs":[{"type":"movie","id":"top"},{"type":"series","id":"top"},{"type":"movie","id":"top"},{"type":"movie","id":"../other"},{"type":"series","id":"search","extra":[{"name":"search","isRequired":true}]}]})");
    if(r.size()!=2||catalogUrl(manifest,r[0]).toString()!="https://example.invalid/base/catalog/movie/top.json")return 2;
    const auto rows=parseCatalog(R"({"metas":[{"type":"movie","id":"tt1234567","name":"Fixture","poster":"file:///secret","streams":[{"url":"https://example.invalid/video"}]},{"type":"series","id":"same","name":"Wrong type"}]})","fixture","movie");
    if(rows.size()!=1||!metadata(rows[0])||!rows[0].source.empty()||!rows[0].artwork.empty())return 3;
    QTemporaryDir fixture;
    if(!fixture.isValid())return 4;
    const auto path=fixture.filePath("nova_catalog_sources.json");
    if(!configuredManifests(path).empty())return 5;
    QFile config(path);
    if(!config.open(QIODevice::WriteOnly))return 6;
    config.write(R"({"manifests":["http://example.invalid/manifest.json","https://example.invalid/base/manifest.json","https://example.invalid/base/manifest.json"]})");
    config.close();
    const auto sources=configuredManifests(path);
    if(sources.size()!=1 || sources.front()!=manifest)return 7;
    std::vector<QUrl> requested;
    const auto live=loadLive(sources,[&](const QUrl& url)->QByteArray{
        requested.push_back(url);
        if(url==manifest)return R"({"catalogs":[{"type":"movie","id":"top"}]})";
        return R"({"metas":[{"type":"movie","id":"tt1234567","name":"Original"},{"type":"movie","id":"opaque","imdb_id":"tt1234567","name":"Alias"},{"type":"movie","id":"tt9876543","imdb_id":"tt1234567","name":"Conflicting IDs"}]})";
    });
    if(requested!=std::vector<QUrl>{manifest,catalogUrl(manifest,r[0])} ||
       live.successfulCatalogs!=1 || live.entries.size()!=1 || live.entries[0].title!="Original")return 8;
    std::cout<<"Metadata adapter offline checks passed\n";
}
