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
    auto xuper=meta;xuper.content_id="snapshot:xupertv-verified-item";
    auto remote=xuper;remote.content_id="remote:xupertv-verified-item";
    bad.content_id=xuper.content_id;
    if(!nova_discovery::xuperSnapshot(xuper)||nova_discovery::xuperSnapshot(remote)||
       nova_discovery::xuperSnapshot(bad))return 2;
    // Exhaustively exercise loading, reachable, saved and fallback availability.
    for(int state=0;state<16;++state)
        if(nova_discovery::useXuperFallback(state&1,state&2,state&4,state&8)!=(state==8))return 3;
    std::cout<<"Discovery merge and backup policy passed\n";
}
