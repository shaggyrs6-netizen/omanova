#include "mission.h"
#include <QJsonArray>
#include <cmath>
#include <optional>

namespace {
// Longitude and bearing wrap. Latitude and elevation never do.
QPointF interpolate(QPointF from, QPointF to, double t) {
  return {from.x() + std::remainder(to.x() - from.x(), 360.) * t,
          from.y() + (to.y() - from.y()) * t};
}

std::optional<QPointF> stationAt(const QJsonObject &station, qint64 epoch,
                                 qint64 now, bool sky) {
  auto series = station["motion"].toArray();
  qint64 age = now - epoch;
  if (age < 0 || age > 15000)
    return {};
  auto ms = now - (epoch / 1000) * 1000;
  int k = int(ms / 1000), index = sky ? 2 : 0;
  if (k < 0 || k + 1 >= series.size())
    return {};
  auto a = series[k].toArray(), b = series[k + 1].toArray();
  if (a.size() != 4 || b.size() != 4)
    return {};
  return interpolate({a[index].toDouble(), a[index + 1].toDouble()},
                     {b[index].toDouble(), b[index + 1].toDouble()},
                     (ms % 1000) / 1000.);
}

// Paths are tessellated by Qt Quick. Break at the limb, skyline or seam.
struct Curve {
  QString svg;
  QPointF last;
  void line(QPointF a, QPointF b) {
    auto vertex = [&](QChar op, QPointF p) {
      svg += op;
      svg += QString::number(p.x(), 'f', 3);
      svg += ' ';
      svg += QString::number(p.y(), 'f', 3);
    };
    if (svg.isEmpty() || a != last)
      vertex('M', a);
    vertex('L', b);
    last = b;
  }
};
} // namespace

bool Mission::hasSkyMotion() const {
  if (!overlay || !feedFresh())
    return false;
  for (int i = 0; i < 2; i++)
    if ((overlay == 1 || overlay == 2 + i) && liveStation(i)["clear"].toBool())
      return true;
  return false;
}

QVariantList Mission::tracks() const {
  if (style < 0 || !overlay || !feedFresh() || width() < 1 || height() < 1)
    return {};
  const bool sky = style == 1;
  const qint64 now = QDateTime::currentMSecsSinceEpoch();
  const double seconds = sample ? std::fmod(m_elapsed + 30., 120.) - 30.
                                : (now - frameEpoch) / 1000.;
  const auto profile = frame["chart"].toObject()["horizon"].toArray();
  const auto centre = boundingRect().center();
  const double radius = qMin(width(), height()) * .436;
  auto project = [&](QPointF coord) -> std::optional<QPointF> {
    if (sky) {
      int az = (qRound(coord.x()) % 360 + 360) % 360;
      double limit = profile.size() == 360 ? profile[az].toDouble() : 0.;
      if (coord.y() <= qMax(0., limit))
        return {};
      return QPointF(width() *
                         (.5 + std::remainder(coord.x() - facing, 360.) / 144.),
                     height() * (.663 - coord.y() / 66.));
    }
    double front;
    auto pt = globePoint(coord.x(), coord.y(), centre, radius, 1, &front);
    if (front <= 0)
      return {};
    return pt;
  };
  QVariantList result;
  for (int i = 0; i < 2; ++i) {
    QVariantMap item;
    if (i == 0 && !sky) {
      const auto home = frame["observer"].toObject();
      if (auto h = project({home["lon"].toDouble(), home["lat"].toDouble()}))
        item["home"] = *h;
    }
    auto sat = liveStation(i);
    if (sat.isEmpty() || (overlay > 1 && overlay != 2 + i) ||
        (sky && !sat["clear"].toBool())) {
      result.append(item);
      continue;
    }
    auto arc = sat[sky ? "arc" : "groundTrack"].toArray();
    auto coord = [&](int j) {
      if (sky) {
        auto v = arc[j].toObject();
        return QPointF(v["az"].toDouble(), v["el"].toDouble());
      }
      auto a = arc[j].toArray();
      return QPointF(a[0].toDouble(), a[1].toDouble());
    };
    auto offset = [&](int j) -> double {
      return sky ? arc[j].toObject()["offset"].toDouble()
                 : (j - arc.size() / 2) * 60.;
    };
    std::optional<QPointF> current;
    if (sample) {
      if (!sky)
        current = QPointF(sat["lon"].toDouble(), sat["lat"].toDouble());
      else
        for (int j = 1; j < arc.size(); ++j) {
          double a = offset(j - 1), b = offset(j);
          if (a <= seconds && seconds < b && b - a <= 5.01) {
            current =
                interpolate(coord(j - 1), coord(j), (seconds - a) / (b - a));
            break;
          }
        }
    } else {
      current = stationAt(sat, frameEpoch, now, sky);
      // Blend only small, still-valid corrections for the same observer.
      // Never bridge a dropout, a hidden pass or a stale position.
      if (current && m_wallpaperRate != 0 && now - receivedAt < 600 &&
          (!sky || priorStations[i]["clear"].toBool()) &&
          priorStations[i]["epoch"] == sat["epoch"]) {
        if (auto old = stationAt(priorStations[i], previousEpoch, now, sky)) {
          double t = qBound(0., (now - receivedAt) / 600., 1.);
          if (std::abs(std::remainder(current->x() - old->x(), 360.)) < 1. &&
              std::abs(current->y() - old->y()) < 1.)
            current = interpolate(*old, *current, t * t * (3 - 2 * t));
        }
      }
    }
    if (!current) {
      result.append(item);
      continue;
    }
    if (style == 0 && sat["clear"].toBool()) {
      auto local = sample ? std::optional<QPointF>(
                                {sat["az"].toDouble(), sat["el"].toDouble()})
                          : stationAt(sat, frameEpoch, now, true);
      if (local) {
        int bearing = (qRound(local->x()) % 360 + 360) % 360;
        double limit = profile.size() == 360 ? profile[bearing].toDouble() : 0.;
        if (local->y() > qMax(0., limit))
          item["radar"] =
              skyPoint(local->x(), local->y(), QRectF(-1, -1, 2, 2));
      }
    }
    auto marker = project(*current);
    if (marker && boundingRect().contains(*marker)) {
      item["point"] = *marker;
      if (sky && sample)
        item["opacity"] =
            qBound(0., qMin(seconds + 30., 90. - seconds) / .8, 1.);
    }
    const double play = sample && !sky ? 0. : seconds;
    Curve past, future;
    auto add = [&](Curve &path, std::optional<QPointF> a,
                   std::optional<QPointF> b) {
      if (!a || !b || (sky && std::abs(a->x() - b->x()) > width() * .45))
        return;
      path.line(*a, *b);
    };
    for (int j = 1; j < arc.size(); ++j) {
      double t0 = offset(j - 1), t1 = offset(j);
      if (sky && t1 - t0 > 5.01)
        continue;
      auto a = project(coord(j - 1)), b = project(coord(j));
      if (t0 <= play && play < t1) {
        add(past, a, marker);
        add(future, marker, b);
      } else
        add(t1 <= play ? past : future, a, b);
    }
    item["past"] = past.svg;
    item["future"] = future.svg;
    result.append(item);
  }
  return result;
}

// Runs only in the disposable offline --desktop --qa-motion process.
bool Mission::checkSampleMotion() {
  if (!sample)
    return false;
  const QJsonObject boundary{{"motion", QJsonArray{QJsonArray{179, 3, 359, 7},
                                                   QJsonArray{-179, 5, 1, 9}}}};
  if (stationAt(boundary, 1000, 1500, false) != QPointF(180, 4) ||
      stationAt(boundary, 1000, 1500, true) != QPointF(360, 8) ||
      stationAt(boundary, 1000, 999, true) ||
      stationAt(boundary, 1000, 3000, true))
    return false;
  // The second packet arrives off the second boundary and overlaps the first.
  QJsonArray samples;
  for (int k = 0; k < 17; ++k)
    samples.append(QJsonArray{10. + k * .025, 20. + k * .04, 80. + k * .13,
                              30. + k * .12});
  QJsonObject first{{"motion", samples}};
  for (int k = 0; k < 5; ++k)
    samples.removeFirst();
  QJsonObject next{{"motion", samples}};
  for (bool sky : {false, true}) {
    for (qint64 ms = 6555; ms < 15000; ms += 33) {
      auto a = stationAt(first, 1234, ms, sky),
           b = stationAt(next, 6555, ms, sky);
      if (!a || !b || *a != *b)
        return false;
    }
    if (stationAt(first, 1234, 16235, sky))
      return false;
  }
  overlay = 1;
  facing = 135;
  for (style = 0; style <= 2; style++) {
    setSize(style == 1 ? QSizeF(1600, 900) : QSizeF(900, 900));
    QPointF last[2];
    for (int tick = 0; tick <= 180; tick++) {
      m_elapsed = tick / 30.;
      const auto lanes = tracks();
      for (int i = 0; i < (style == 1 ? 1 : 2); i++) {
        const auto lane = lanes.value(i).toMap();
        if (!lane.contains("point") || lane["past"].toString().isEmpty() ||
            lane["future"].toString().isEmpty())
          return false;
        const auto p = lane["point"].toPointF();
        double step = QLineF(last[i], p).length();
        if (tick && (step < .0001 || step > 1.)) {
          qWarning("Motion discontinuity: style %d station %d tick %d step %f",
                   style, i, tick, step);
          return false;
        }
        last[i] = p;
      }
    }
  }
  style = 1;
  for (double second : {89.999, 90.001}) {
    m_elapsed = second;
    auto lane = tracks().value(0).toMap();
    if (!lane.contains("opacity") || lane["opacity"].toDouble() > .01)
      return false;
  }
  qInfo(
      "Station motion passed: 900 subpixel steps, demo wrap and angular seams");
  return true;
}
