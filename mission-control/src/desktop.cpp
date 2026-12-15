#include "mission.h"
#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QPainter>
#include <QPainterPath>
#include <QRandomGenerator>
#include <QtMath>

namespace {
const QColor gold("#ffbc76");
QColor fade(QColor c, double a) {
  c.setAlphaF(qBound(0., a, 1.));
  return c;
}
void tag(QPainter *p, QPointF at, QString value, QColor c, int px = 14) {
  QFont f("DejaVu Sans");
  f.setPixelSize(px);
  f.setWeight(QFont::DemiBold);
  p->setFont(f);
  auto bounds = QFontMetricsF(f).boundingRect(value).translated(at).adjusted(
      -6, -4, 6, 4);
  p->setPen(Qt::NoPen);
  p->setBrush(QColor(1, 10, 23, 80));
  p->drawRoundedRect(bounds, 4, 4);
  p->setPen(c);
  p->drawText(at, value);
}
void station(QPainter *p, QPointF pt, int index, QColor ink, double scale) {
  p->save();
  p->translate(pt);
  p->rotate(index ? 12 : -14);
  p->scale(scale, scale);
  QRadialGradient glow(0, 0, 32);
  glow.setColorAt(0, fade(ink, .65));
  glow.setColorAt(1, Qt::transparent);
  p->setPen(Qt::NoPen);
  p->setBrush(glow);
  p->drawEllipse(QPointF(), 32, 32);
  p->setBrush(Qt::white);
  p->setPen(QPen(QColor("#061524"), 1));
  p->drawRect(QRectF(-15, -1.7, 30, 3.4));
  p->drawRoundedRect(QRectF(-3, -6, 6, 12), 2, 2);
  for (int side : {-1, 1})
    for (int j = 0; j < (index ? 1 : 2); ++j)
      p->drawRect(QRectF(side * (7 + 6 * j) - 2.7, -9, 5.4, 18));
  p->setPen(QPen(ink, .7));
  for (int side : {-1, 1})
    for (int j = 0; j < (index ? 1 : 2); ++j) {
      const double x = side * (7 + 6 * j);
      p->drawLine(QPointF(x, -8), QPointF(x, 8));
      for (int y : {-6, -3, 3, 6})
        p->drawLine(QPointF(x - 2, y), QPointF(x + 2, y));
    }
  p->restore();
}
} // namespace
void Mission::loadSample() {
  QFile f(":/assets/nashville.json");
  if (!f.open(QIODevice::ReadOnly))
    return;
  frame = QJsonDocument::fromJson(f.readAll()).object();
  QFile extra(":/assets/demo-axis.json");
  if (extra.open(QIODevice::ReadOnly)) {
    auto fields = QJsonDocument::fromJson(extra.readAll()).object();
    frame["axis"] = fields["axis"];
    frame["zoneShort"] = "CST";
    auto layer = frame["satellites"].toObject();
    auto sats = layer["objects"].toArray();
    for (int i = 0; i < sats.size(); i++) {
      auto sat = sats[i].toObject();
      if (sat["id"].toInt() == 25544) {
        sat["arc"] = fields["arc"];
        sats[i] = sat;
      }
    }
    layer["objects"] = sats;
    frame["satellites"] = layer;
  }
  sample = true;
  m_centreLongitude = -78;
  syncAnimationTimer();
  emit briefingChanged();
  update();
}
QVariantMap Mission::briefing() const {
  if (!feedFresh())
    return {};
  auto d = frame.toVariantMap();
  QVariantList objects;
  for (int i = 0; i < 2; ++i) {
    auto s = liveStation(i);
    if (!s.isEmpty())
      objects << s.toVariantMap();
  }
  d["stations"] = objects;
  d.remove("satellites");
  return d;
}

// Light the equirectangular map once per minute. Rotation moves the camera,
// never the Sun relative to the ground. ITRS axes are Greenwich, 90 E, north.
void Mission::shadeEarth() {
  auto sun = frame["sunlight"].toArray();
  if (!feedFresh() || sun.size() != 3) {
    if (!daylight.isNull() && sunMinute != -1) {
      texture = daylight;
      paintedLongitude = NAN;
      sunMinute = -1;
    }
    return;
  }
  auto minute =
      QDateTime::fromString(frame["generated"].toString(), Qt::ISODate)
          .toSecsSinceEpoch() /
      60;
  if (minute == sunMinute)
    return;
  if (daylight.isNull()) {
    // Use the larger night map and keep a power-of-two longitude seam.
    texture = texture.scaled(4096, 2048, Qt::IgnoreAspectRatio,
                             Qt::SmoothTransformation);
    daylight = texture;
    globeProjection.clear();
    prepareGlobe();
    night = QImage(":/assets/night-3600.jpg")
                .scaled(texture.size(), Qt::IgnoreAspectRatio,
                        Qt::SmoothTransformation)
                .convertToFormat(QImage::Format_RGB32);
  }
  if (night.isNull() || daylight.isNull())
    return;
  texture.detach();
  sunMinute = minute;
  paintedLongitude = NAN;
  QVector<double> equator(texture.width());
  for (int x = 0; x < equator.size(); ++x) {
    double lon = 2 * M_PI * ((x + .5) / texture.width() - .5);
    equator[x] = cos(lon) * sun[0].toDouble() + sin(lon) * sun[1].toDouble();
  }
  for (int y = 0; y < texture.height(); ++y) {
    double lat = M_PI * (.5 - (y + .5) / texture.height()), a = cos(lat),
           b = sin(lat) * sun[2].toDouble();
    auto out = reinterpret_cast<QRgb *>(texture.scanLine(y));
    auto day = reinterpret_cast<const QRgb *>(daylight.constScanLine(y));
    auto dark = reinterpret_cast<const QRgb *>(night.constScanLine(y));
    for (int x = 0; x < texture.width(); ++x) {
      double z = a * equator[x] + b, t = qBound(0., (z + .105) / .21, 1.);
      t = t * t * (3 - 2 * t);
      double l = t * (.68 + .47 * sqrt(qMax(0., z))), n = (1 - t) * 1.18;
      // A faint blue cast on the dark hemisphere preserves historical cloud
      // detail.
      double cloud =
          qMax(0, qMin(qRed(day[x]), qGreen(day[x])) - 97) * (1 - t) * .18;
      auto mix = [&](int d, int v, double tint) {
        return qMin(255, int(d * l + v * n + (tint + cloud) * (1 - t)));
      };
      out[x] = qRgb(mix(qRed(day[x]), qRed(dark[x]) * 1.44, 2),
                    mix(qGreen(day[x]), qGreen(dark[x]), 7),
                    mix(qBlue(day[x]), qBlue(dark[x]) * .79, 13));
    }
  }
}
bool Mission::shaderAvailable() const {
  return QFile::exists(":/earth.frag.qsb");
}

void Mission::desktopEarth(QPainter *p) {
  double r = qMin(width(), height()) * .436;
  QPointF center(width() / 2, height() / 2);
  if (!accelerated) {
    QRadialGradient halo(center, 1.14 * r);
    halo.setColorAt(.83, Qt::transparent);
    halo.setColorAt(.865, QColor(100, 205, 255, 210));
    halo.setColorAt(.878, QColor(34, 154, 255, 170));
    halo.setColorAt(.90, QColor(20, 113, 255, 56));
    halo.setColorAt(1, Qt::transparent);
    p->fillRect(boundingRect(), halo);
    shadeEarth();
    bakeGlobe();
    QRectF disc(center - QPointF(r, r), QSizeF(r * 2, r * 2));
    p->drawImage(disc, globe);
    QRadialGradient limb(center, r);
    limb.setColorAt(.67, Qt::transparent);
    limb.setColorAt(.95, QColor(18, 79, 142, 49));
    limb.setColorAt(1, QColor(79, 184, 255, 149));
    p->setBrush(limb);
    p->setPen(QPen(QColor(136, 224, 255, 180), 1.6));
    p->drawEllipse(disc);
    if (atmosphere && feedFresh()) {
      auto sun = frame["sunlight"].toArray();
      if (sun.size() == 3) {
        double az = atan2(sun[1].toDouble(), sun[0].toDouble()) * 180 / M_PI;
        double el = asin(qBound(-1., sun[2].toDouble(), 1.)) * 180 / M_PI;
        double face;
        auto q = globePoint(az, el, center, r, 1, &face) - center;
        // A stylised limb light on the projected solar side, never an observing
        // target.
        double angle = sample ? -2.40 : atan2(q.y(), q.x());
        auto light = center + QPointF(cos(angle), sin(angle)) * r;
        double k = sample ? 1. : qBound(0., 1.25 - abs(face), 1.);
        auto spot = [&](double rad, double strength) {
          QRadialGradient glow(light, rad);
          glow.setColorAt(0, fade(QColor("#fffef4"), k * strength));
          glow.setColorAt(.13, fade(QColor("#ffe1ac"), k * strength * .85));
          glow.setColorAt(.4, fade(QColor("#ff9b46"), k * strength * .38));
          glow.setColorAt(1, Qt::transparent);
          p->fillRect(
              QRectF(light.x() - rad, light.y() - rad, 2 * rad, 2 * rad), glow);
        };
        spot(r * .36, .6);
        spot(r * .115, 1.);
        spot(r * .047, 1.);
        p->save();
        p->translate(light);
        p->setPen(Qt::NoPen);
        for (int j = 0; j < 24; j++) {
          p->rotate(15);
          double len = r * (.12 + .059 * sin(j * 29));
          QLinearGradient shine(0, 0, len, 0);
          shine.setColorAt(0, fade(QColor("#fff3c0"), .74 * k));
          shine.setColorAt(1, Qt::transparent);
          p->setBrush(shine);
          p->drawPolygon(
              QPolygonF{QPointF(0, -1.3), QPointF(len, 0), QPointF(0, 1.3)});
        }
        p->restore();
        p->save();
        p->translate(light);
        p->rotate(angle * 180 / M_PI + 90);
        QLinearGradient ray(-r * .21, 0, r * .21, 0);
        ray.setColorAt(0, Qt::transparent);
        ray.setColorAt(.5, fade(Qt::white, k));
        ray.setColorAt(1, Qt::transparent);
        p->fillRect(QRectF(-r * .21, -1, r * .42, 2), ray);
        p->restore();
      }
    }
  }
  if (!feedFresh() || !overlay)
    return;
  double z;
  auto home = frame["observer"].toObject();
  auto h = globePoint(home["lon"].toDouble(), home["lat"].toDouble(), center, r,
                      1, &z);
  if (z > 0) {
    p->setBrush(Qt::white);
    p->setPen(QPen(QColor("#04203b"), 1));
    p->drawEllipse(h, 4, 4);
    p->setBrush(Qt::NoBrush);
    p->setPen(accent);
    p->drawEllipse(h, 9, 9);
  }
  for (int i = 1; i >= 0; --i) {
    auto sat = liveStation(i);
    if (sat.isEmpty() || (overlay > 1 && overlay != 2 + i))
      continue;
    QColor ink = i ? gold : accent;
    QPainterPath trail[2];
    auto points = sat["groundTrack"].toArray();
    for (int j = 1; j < points.size(); ++j) {
      auto project = [&](int k, double &front) {
        auto a = points[k].toArray();
        return globePoint(a[0].toDouble(), a[1].toDouble(), center, r, 1,
                          &front);
      };
      double z1, z2;
      auto from = project(j - 1, z1), to = project(j, z2);
      if (z1 < 0 || z2 < 0)
        continue;
      auto &part = trail[j > points.size() / 2];
      if (part.isEmpty() || QLineF(part.currentPosition(), from).length() > 1)
        part.moveTo(from);
      part.lineTo(to);
    }
    p->setBrush(Qt::NoBrush);
    for (int j = 0; j < 2; j++) {
      QPen pen(ink, qBound(1., r * .0035, 2.7),
               j ? Qt::DashLine : Qt::SolidLine);
      p->setPen(pen);
      p->drawPath(trail[j]);
    }
    auto pt = globePoint(sat["lon"].toDouble(), sat["lat"].toDouble(), center,
                         r, 1, &z);
    if (z <= 0)
      continue;
    station(p, pt, i, ink, qBound(.65, r / 310., 1.4));
    tag(p, {qBound(10., pt.x() + 18, width() - 104), pt.y() - 18},
        i ? "TIANGONG" : "ISS", ink);
  }
}

void Mission::horizon(QPainter *p) {
  double w = width(), h = height(), base = h * .663, scale = w / 144.;
  if (!feedFresh())
    return;
  auto chart = frame["chart"].toObject();
  double sun = chart["sunAltitude"].toDouble(-90);
  double day = qBound(0., (sun + 7) / 17., 1.),
         dusk = qBound(0., 1 - abs(sun + 6) / 16., 1.);
  auto point = [&](double az, double alt) {
    return QPointF(w / 2 + std::remainder(az - facing, 360.) * scale,
                   base - alt * h / 66.);
  };
  auto at = [&](QJsonObject o) {
    return point(o["az"].toDouble(), o["el"].toDouble());
  };
  QLinearGradient sky(0, 0, 0, base);
  sky.setColorAt(0, QColor("#030818"));
  sky.setColorAt(.55, QColor("#0a1f40"));
  sky.setColorAt(1, QColor("#295276"));
  p->fillRect(boundingRect(), sky);
  QLinearGradient warm(0, 0, 0, base);
  warm.setColorAt(0, Qt::transparent);
  warm.setColorAt(.66, fade(QColor("#76558f"), dusk * .64));
  warm.setColorAt(.89, fade(QColor("#ed8586"), dusk * .9));
  warm.setColorAt(1, fade(QColor("#ffbc77"), dusk));
  p->fillRect(boundingRect(), warm);
  QLinearGradient blue(0, 0, 0, base);
  blue.setColorAt(0, fade(QColor("#0b4e92"), day));
  blue.setColorAt(1, fade(QColor("#87c7e2"), day));
  p->fillRect(boundingRect(), blue);
  QRadialGradient sunset(point(chart["sunAzimuth"].toDouble(), sun), h * .87);
  sunset.setColorAt(0, fade(QColor("#ffcd83"), dusk));
  sunset.setColorAt(1, Qt::transparent);
  p->fillRect(boundingRect(), sunset);
  double darkness = qBound(0., -sun / 12., 1.);
  if (atmosphere) {
    static const QImage valley(":/assets/valley.png");
    // The foreground stays anchored to the horizon across aspect ratios.
    const double plateWidth = qMax(w, h * 2.30);
    // Keep the ridge at a constant angle. Feather the daylight sky down
    // to the illustrated foreground instead of a hard seam at the horizon.
    static const QImage foreground = [] {
      QImage image =
          valley.convertToFormat(QImage::Format_ARGB32_Premultiplied);
      QPainter mask(&image);
      mask.setCompositionMode(QPainter::CompositionMode_DestinationIn);
      QLinearGradient blend(0, image.height() * .54, 0, image.height() * .666);
      blend.setColorAt(0, Qt::transparent);
      blend.setColorAt(1, Qt::black);
      mask.fillRect(image.rect(), blend);
      return image;
    }();
    QRectF target((w - plateWidth) / 2, 0, plateWidth, h);
    p->drawImage(target, foreground);
    p->save();
    p->setOpacity(darkness);
    p->drawImage(target, valley);
    p->restore();
    if (sun < -14)
      p->fillRect(boundingRect(),
                  fade(QColor("#010718"), qMin(.58, (-sun - 14) * .085)));
  }
  QMap<int, QPointF> catalogue;
  p->setPen(Qt::NoPen);
  for (auto v : chart["stars"].toArray()) {
    auto s = v.toObject();
    if (!s["clear"].toBool())
      continue;
    auto pos = at(s);
    catalogue[s["id"].toInt()] = pos;
    double r = qBound(.45, 2.5 - s["mag"].toDouble() * .45, 3.2) *
               qBound(.85, h / 800, 1.6);
    p->setBrush(fade(QColor("#e0f4ff"), darkness * qMin(1., r * .77)));
    p->drawEllipse(pos, r, r);
    if (r > 1.6) {
      QRadialGradient glow(pos, r * 6);
      glow.setColorAt(0, fade(QColor("#84caff"), .5 * darkness));
      glow.setColorAt(1, Qt::transparent);
      p->setBrush(glow);
      p->drawEllipse(pos, r * 6, r * 6);
    }
  }
  if (lines) {
    p->setPen(QPen(fade(accent, .29 * darkness), 1.1));
    for (auto v : chart["lines"].toArray()) {
      auto s = v.toObject();
      int a = s["a"].toInt(), b = s["b"].toInt();
      if (catalogue.contains(a) && catalogue.contains(b) &&
          abs(catalogue[a].x() - catalogue[b].x()) < 160 * scale)
        p->drawLine(catalogue[a], catalogue[b]);
    }
  }
  for (auto v : chart["objects"].toArray()) {
    auto o = v.toObject();
    if (!o["clear"].toBool())
      continue;
    auto pt = at(o);
    auto title = o["name"].toString();
    bool lunar = title == "Moon";
    double r = (lunar || title == "Sun") ? h * .024 : 3;
    p->setPen(Qt::NoPen);
    p->setBrush(gold);
    p->drawEllipse(pt, r, r);
    if (lunar) {
      p->setBrush(QColor("#263653"));
      p->drawEllipse(pt, r, r);
      p->setPen(QPen(QColor("#fff4ce"), 1.1));
      double phase =
          qDegreesToRadians(frame["moon"].toObject()["angle"].toDouble());
      for (int y = -int(r); y <= int(r); ++y) {
        double dx = sqrt(r * r - y * y) * (sin(phase) > 0 ? 1 : -1);
        p->drawLine(pt + QPointF(dx, y), pt + QPointF(dx * cos(phase), y));
      }
    }
    tag(p, pt + QPointF(r + 9, -7), title, Qt::white);
  }
  auto profile = chart["horizon"].toArray();
  auto limit = [&](double x) {
    int a = (qRound(facing + (x - w / 2) / scale) % 360 + 360) % 360;
    return profile.size() == 360 ? profile[a].toDouble() : 0.;
  };
  if (overlay)
    for (int i = 0; i < 2; ++i) {
      auto sat = liveStation(i);
      if (!sat["clear"].toBool() || (overlay > 1 && overlay != 2 + i))
        continue;
      QColor c = i ? gold : accent;
      // The supplied points are time ordered and already topocentric.
      auto arc = sat["arc"].toArray();
      double play = sample ? fmod(m_elapsed + 30., 120.) - 30. : 0.;
      auto pt = at(sat);
      p->setBrush(Qt::NoBrush);
      for (int j = 1; j < arc.size(); ++j) {
        auto first = arc[j - 1].toObject(), last = arc[j].toObject();
        auto a = at(first), b = at(last);
        if (abs(a.x() - b.x()) > w * .45)
          continue;
        double t0 = first["offset"].toDouble(), t1 = last["offset"].toDouble();
        if (t0 <= play && play <= t1 && t1 > t0)
          pt = a + (b - a) * ((play - t0) / (t1 - t0));
        if (first["el"].toDouble() < limit(a.x()) ||
            last["el"].toDouble() < limit(b.x()))
          continue;
        p->setPen(QPen(fade(c, t1 <= play ? .97 : .80), qMax(1., h / 760.),
                       t1 <= play ? Qt::SolidLine : Qt::DotLine));
        p->drawLine(a, b);
      }
      if (pt.x() < 0 || pt.x() > w || pt.y() < 0)
        continue;
      station(p, pt, i, c, qBound(.58, h / 1030., 1.5));
      tag(p, {qMin(w - 165., pt.x() + 19), qMax(24., pt.y() - 14)},
          (i ? QString("TIANGONG   ") : QString("ISS   ")) +
              frame["localClock"].toString().left(5),
          Qt::white, qMax(12, int(h / 62)));
    }
  if (!atmosphere)
    p->fillRect(QRectF(0, base, w, h - base), QColor("#071622"));
  if (profile.size() == 360) {
    QPainterPath skyline;
    skyline.moveTo(0, base);
    bool raised = false;
    for (int x = 0; x <= w; ++x) {
      auto obstruction = qMax(0., limit(x));
      raised |= obstruction > 0;
      skyline.lineTo(x, base - h * obstruction / 66.);
    }
    if (raised) {
      skyline.lineTo(w, base);
      skyline.closeSubpath();
      p->fillPath(skyline, QColor(2, 10, 23, 190));
      p->setPen(QPen(fade(accent, .6), 1.));
      p->drawPath(skyline);
    }
  }
  p->setPen(fade(Qt::white, .68));
  const QStringList dirs = {"N", "NE", "E", "SE", "S", "SW", "W", "NW"};
  p->setFont(QFont("Noto Sans", qMax(10, int(h / 69))));
  for (int i = -65; i <= 65; i += 5) {
    double x = w / 2 + scale * i;
    bool major = i % 45 == 0;
    p->setPen(QPen(fade(Qt::white, major ? .97 : .58), major ? 1.6 : 1.));
    p->drawLine(QPointF(x, h * .97), QPointF(x, h * (major ? .944 : .958)));
    if (major)
      p->drawText(QRectF(x - 44, h * .89, 88, h * .05), Qt::AlignCenter,
                  dirs[((facing + i + 360) % 360) / 45]);
  }
}
