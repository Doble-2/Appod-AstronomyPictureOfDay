import 'package:flutter_test/flutter_test.dart';
import 'package:nasa_apod/data/nasa_site.dart';
import 'package:nasa_apod/utils/image_proxy.dart';

Map<String, dynamic> article(
  String title,
  String content, {
  String date = '2026-10-26T00:05:00',
  String? featuredUrl,
}) =>
    {
      'date': date,
      'title': {'rendered': title},
      'content': {'rendered': content},
      if (featuredUrl != null)
        '_embedded': {
          'wp:featuredmedia': [
            {'source_url': featuredUrl},
          ],
        },
    };

void main() {
  const assets = 'https://assets.science.nasa.gov/content/dam/science/cds/apod/apod';

  test('reads a picture with its credit and text, as the site writes them', () {
    final day = parseApodArticle(article(
      'APOD: 2026 October 26 &#8211; M42: The Great Nebula in Orion',
      '<a href="$assets/2026/october/Orion_2000.jpg" target="_blank"><img decoding="async" src="https://assets.science.nasa.gov/dynamicimage/x/Orion_2000.jpg?w=1960&amp;h=2000&amp;fit=clip"></a>'
          '<th scope="row" class="label">Credit &amp; Copyright:</th> <td class="p-sm"> <a href="mailto:x">Roberto Palaia</a> </td>'
          '<p><strong>Explanation:</strong> The <a href="#">Great Nebula</a> isn&#8217;t far. Tomorrow\'s picture: open space</p>',
    ))!;
    expect(day['date'], '2026-10-26');
    expect(day['title'], 'M42: The Great Nebula in Orion');
    expect(day['media_type'], 'image');
    expect(day['url'], 'https://assets.science.nasa.gov/dynamicimage/x/Orion_2000.jpg?w=1280&fit=clip');
    expect(day['hdurl'], '$assets/2026/october/Orion_2000.jpg');
    expect(day['copyright'], 'Roberto Palaia');
    expect(day['explanation'], 'The Great Nebula isn’t far.');
  });

  test('cleans the longer credit wording of older days', () {
    final day = parseApodArticle(article(
      'APOD: 2016 January 1 &#8211; Comet Catalina Tails',
      '<a href="$assets/a.jpg"><img src="$assets/a.jpg?w=1"></a><th>Credit</th><td> Image Credit &amp; <a href="#">Copyright</a>: <a href="#">Jane Doe</a> </td>',
    ))!;
    expect(day['copyright'], 'Jane Doe');
  });

  test('keeps a 1995 GIF as it is, with no credit', () {
    final day = parseApodArticle(article(
      'APOD: 1995 June 16 &#8211; Neutron Star Earth',
      '<a href="$assets/1995/june/e_lens.gif"><img src="$assets/1995/june/e_lens.gif"></a>',
      date: '1995-06-16T00:00:00',
    ))!;
    expect(day['url'], '$assets/1995/june/e_lens.gif');
    expect(day.containsKey('copyright'), isFalse);
  });

  test('reads a video day', () {
    final day = parseApodArticle(article(
      'APOD: 2026 October 18 &#8211; Sonified: Eagle Nebula Pillars',
      '<iframe title="x" src="https://www.youtube.com/embed/abc?feature=oembed"></iframe>',
    ))!;
    expect(day['media_type'], 'video');
    expect(day['url'], 'https://www.youtube.com/embed/abc?feature=oembed');
    expect(day['title'], 'Sonified: Eagle Nebula Pillars');
  });

  test('reads a video file hosted by NASA', () {
    final day = parseApodArticle(article(
      'APOD: 2026 October 28 &#8211; The Mutual Occultation',
      '<video title="x" class="video-js"><source src="$assets/2026/october/occultation.mp4" type="video/mp4"></video>',
    ))!;
    expect(day['media_type'], 'video');
    expect(day['url'], '$assets/2026/october/occultation.mp4');
  });

  test('drops the next-day teaser, however the apostrophe is written', () {
    for (final apostrophe in ["'", '&#8217;', '’']) {
      final day = parseApodArticle(article(
        'APOD: 2026 May 1 &#8211; Moon',
        '<img src="$assets/a.jpg"><p><strong>Explanation:</strong> The Sun.Tomorrow${apostrophe}s picture: open space</p>',
      ))!;
      expect(day['explanation'], 'The Sun.');
    }
  });

  test('searches both ways a day can be written', () {
    expect(apodSearchTerms(DateTime(1996, 6, 5)), ['APOD: 1996 June 5', 'APOD: 1996 June 05']);
    expect(apodSearchTerms(DateTime(2021, 11, 25)), ['APOD: 2021 November 25']);
  });

  test('asks for pictures on the path that actually resizes them', () {
    expect(
      resizableImageUrl('https://assets.science.nasa.gov/content/dam/science/cds/a.jpg'),
      'https://assets.science.nasa.gov/dynamicimage/assets/science/cds/a.jpg?w=1280&fit=clip',
    );
    expect(resizableImageUrl('https://assets.science.nasa.gov/content/dam/a.GIF'), 'https://assets.science.nasa.gov/content/dam/a.GIF');
  });

  test('ignores articles that are not APOD, or have nothing to show', () {
    expect(parseApodArticle(article('Hubble Sees a Galaxy', '<img src="$assets/a.jpg">')), isNull);
    expect(parseApodArticle(article('APOD: 2026 May 1 &#8211; Empty', '<p>No media</p>')), isNull);
  });

  test('strips colon-delimited APOD date prefix without breaking inner colons', () {
    final day = parseApodArticle(article(
      'APOD: 2026 December 6: Parker: Sounds of the Solar Wind',
      '<video><source src="$assets/2026/december/SolarWindSounds_Parker.mp4" type="video/mp4"></video>',
      featuredUrl: 'https://assets.science.nasa.gov/dynamicimage/assets/science/cds/apod/apod/2026/december/SolarWindSounds_Parker_first_frame.jpg',
    ))!;
    expect(day['title'], 'Parker: Sounds of the Solar Wind');
    expect(day['media_type'], 'video');
    expect(
      day['thumbnail_url'],
      'https://assets.science.nasa.gov/dynamicimage/assets/science/cds/apod/apod/2026/december/SolarWindSounds_Parker_first_frame.jpg?w=1280&fit=clip',
    );
  });

  test('ignores generic NASA news fallback thumbnail on featuredmedia', () {
    final day = parseApodArticle(article(
      'APOD: 1999 December 5 &#8211; Rhea: Saturns Second Largest Moon',
      '<a href="$assets/1999/december/rhea2_vg2_big.gif"><img src="$assets/1999/december/rhea2_vg2_big.gif"></a>',
      featuredUrl: 'https://assets.science.nasa.gov/dynamicimage/assets/science/astro/programs/cosmic-origins/images/misc/news-thumbnail.png',
    ))!;
    expect(day.containsKey('thumbnail_url'), isFalse);
  });

  test('apodMediaThumbnailUrl resolves images, YouTube watch/embed URLs, and video thumbnails', () {
    expect(
      apodMediaThumbnailUrl({
        'media_type': 'image',
        'url': 'https://assets.science.nasa.gov/dynamicimage/x/a.jpg?w=1280&fit=clip',
      }, width: 640),
      'https://assets.science.nasa.gov/dynamicimage/x/a.jpg?w=640&fit=clip',
    );
    expect(
      apodMediaThumbnailUrl({
        'media_type': 'video',
        'url': 'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
      }),
      'https://img.youtube.com/vi/dQw4w9WgXcQ/hqdefault.jpg',
    );
    expect(
      apodMediaThumbnailUrl({
        'media_type': 'video',
        'url': 'https://assets.science.nasa.gov/content/dam/video.mp4',
        'thumbnail_url': 'https://assets.science.nasa.gov/dynamicimage/thumb.jpg?w=1280&fit=clip',
      }, width: 320),
      'https://assets.science.nasa.gov/dynamicimage/thumb.jpg?w=320&fit=clip',
    );
    expect(
      apodMediaThumbnailUrl({
        'media_type': 'video',
        'url': 'https://player.vimeo.com/video/12345',
      }),
      isNull,
    );
  });
}
