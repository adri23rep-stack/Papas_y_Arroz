#pragma once
#include "catalog.hpp"
#include <algorithm>
#include <string>
#include <unordered_set>
#include <vector>

namespace nova_discovery {
inline bool imdb(const std::string& s) {
    return s.size()>=9 && s.size()<=18 && s.compare(0,2,"tt")==0 &&
        std::all_of(s.begin()+2,s.end(),[](char c){return c>='0'&&c<='9';});
}
inline bool metadata(const xs::Entry& e) {
    return e.kind==xs::EntryKind::ProviderDirectory &&
        (e.program_type=="notflix-movie"||e.program_type=="notflix-series");
}
// Retain the primary source while it is loading, reachable, or has saved content.
inline bool useXuperFallback(bool primaryLoading,bool primaryAvailable,
        bool hasSavedPrimary,bool hasLocalSnapshot) {
    return !primaryLoading&&!primaryAvailable&&!hasSavedPrimary&&hasLocalSnapshot;
}
inline bool xuperSnapshot(const xs::Entry& e) {
    return metadata(e)&&e.content_id.rfind("snapshot:xupertv-",0)==0;
}
inline std::string key(const xs::Entry& e) {
    if(metadata(e)) return e.program_type+":"+e.content_id;
    if(e.kind!=xs::EntryKind::Asset || !imdb(e.content_id))return {};
    if(e.program_type=="0")return "notflix-series:"+e.content_id;
    if(e.program_type=="1")return "notflix-movie:"+e.content_id;
    return {};
}
// Preserve original playable entries and their routing. Unknown provider IDs
// must never be deduplicated against another provider by title alone.
inline void append(std::vector<xs::Entry>& original,const std::vector<xs::Entry>& incoming) {
    std::unordered_set<std::string> known;
    for(const auto& e:original){auto k=key(e);if(!k.empty())known.insert(k);}
    for(const auto& e:incoming){
        if(!metadata(e)||e.content_id.empty())continue;
        if(known.insert(key(e)).second)original.push_back(e);
    }
}
}
