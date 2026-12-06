#pragma once
#include "nova_discovery.hpp"
#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QString>

namespace nova_discovery {
// Read a user-supplied catalog response, not a plugin or a stream manifest.
// No URL, script, credential or executable from this file is acted on.
inline std::vector<xs::Entry> readSnapshot(const QString& path) {
    constexpr qint64 maxBytes=2*1024*1024;
    QFile f(path);
    if(!f.open(QIODevice::ReadOnly)||f.size()>maxBytes)return {};
    const auto bytes=f.read(maxBytes+1);
    if(bytes.size()>maxBytes)return {};
    QJsonParseError error;
    const auto doc=QJsonDocument::fromJson(bytes,&error);
    if(error.error!=QJsonParseError::NoError||!doc.isObject())return {};
    const auto metas=doc.object().value("metas");
    if(!metas.isArray())return {};
    const auto rows=metas.toArray();
    if(rows.size()>2000)return {};
    std::vector<xs::Entry> found;
    for(const auto& value:rows){
        if(!value.isObject())continue;
        const auto o=value.toObject();
        auto id=o.value("id").toString().trimmed();
        auto name=o.value("name").toString().trimmed();
        const auto type=o.value("type").toString();
        if(id.isEmpty()||id.size()>256||name.isEmpty()||name.size()>300||
           (type!="movie"&&type!="series"))continue;
        const auto imdbId=o.value("imdb_id").toString().toStdString();
        const auto raw=id.toStdString();
        xs::Entry e;
        e.kind=xs::EntryKind::ProviderDirectory;
        e.program_type=type=="movie"?"notflix-movie":"notflix-series";
        e.content_id=imdb(imdbId)?imdbId:imdb(raw)?raw:"snapshot:"+raw;
        e.title=name.toStdString();
        e.description=o.value("description").toString().left(1600).toStdString();
        // Intentionally omit arbitrary remote artwork URLs in this first
        // import. Metadata is offline and cannot trigger any network call.
        found.push_back(std::move(e));
    }
    std::vector<xs::Entry> unique;
    append(unique,found);
    return unique;
}
}
