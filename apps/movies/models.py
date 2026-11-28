from django.conf import settings
from django.db import models


class Genre(models.Model):
    tmdb_id = models.PositiveIntegerField(unique=True)
    name = models.CharField(max_length=100)

    class Meta:
        ordering = ["name"]

    def __str__(self) -> str:
        return self.name


class Movie(models.Model):
    tmdb_id = models.PositiveIntegerField(unique=True)
    title = models.CharField(max_length=255)
    release_date = models.DateField(null=True, blank=True)
    overview = models.TextField(
        null=True,
        blank=True,
        help_text="TMDB plot summary. Null until a sync has fetched it.",
    )
    poster_path = models.CharField(
        max_length=255,
        null=True,
        blank=True,
        help_text="TMDB poster path, e.g. /abc123.jpg.",
    )
    runtime = models.PositiveIntegerField(
        null=True,
        blank=True,
        help_text="Runtime in minutes.",
    )
    budget = models.PositiveBigIntegerField(
        null=True,
        blank=True,
        help_text="Budget in USD.",
    )
    revenue = models.PositiveBigIntegerField(
        null=True,
        blank=True,
        help_text="Worldwide box office revenue in USD.",
    )
    last_synced_at = models.DateTimeField(null=True, blank=True)
    sync_error = models.TextField(blank=True, default="")
    genres = models.ManyToManyField(Genre, related_name="movies", blank=True)

    class Meta:
        ordering = ["title"]

    def __str__(self) -> str:
        return f"{self.title} ({self.tmdb_id})"

    @property
    def poster_url(self) -> str | None:
        if not self.poster_path:
            return None
        return f"{settings.TMDB_IMAGE_BASE_URL.rstrip('/')}{self.poster_path}"

    def save(self, *args, **kwargs):
        old_tmdb_id = None
        if self.pk:
            old_tmdb_id = (
                type(self).objects.filter(pk=self.pk).values_list("tmdb_id", flat=True).first()
            )

        super().save(*args, **kwargs)

        if kwargs.get("raw"):
            return

        update_fields = kwargs.get("update_fields")
        if update_fields is not None and "tmdb_id" not in update_fields:
            return

        if self.tmdb_id and self.tmdb_id != old_tmdb_id:
            # Imported here to avoid a circular import at module load time.
            from .sync import sync_movie_metadata

            sync_movie_metadata(self)
