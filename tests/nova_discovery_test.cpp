#include "nova_discovery.hpp"
#include <iostream>
int main(){
    xs::Entry movie; movie.kind=xs::EntryKind::Asset;movie.program_type="1";movie.content_id="tt1234567";movie.title="Original";
    xs::Entry meta;meta.kind=xs::EntryKind::ProviderDirectory;meta.program_type="notflix-movie";meta.content_id="tt1234567";meta.title="Different title";
    auto series=meta;series.program_type="notflix-series";
    auto unknown=meta;unknown.content_id="snapshot:abc";unknown.title="Original";
    auto bad=meta;bad.kind=xs::EntryKind::Media;
    std::vector<xs::Entry> merged{movie};
    nova_discovery::append(merged,{meta,series,unknown,unknown,bad});
    if(merged.size()!=3||merged[0].title!="Original"||merged[1].program_type!="notflix-series"||
       merged[2].content_id!="snapshot:abc"||!nova_discovery::imdb("tt1234567")||
       nova_discovery::imdb("tt123456x")||nova_discovery::imdb("tt1"))return 1;
    std::cout<<"Discovery merge passed\n";
}
