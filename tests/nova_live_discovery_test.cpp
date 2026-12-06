#include "nova_live_discovery.hpp"
#include <iostream>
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
    std::cout<<"Metadata adapter offline checks passed\n";
}
