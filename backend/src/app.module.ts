import { Module } from '@nestjs/common';
import { CommonModule } from './common/common.module';
import { AuthModule } from './auth/auth.module';
import { CatalogModule } from './catalog/catalog.module';
import { ReviewModule } from './review/review.module';
import { StudyModule } from './study/study.module';
import { StatsModule } from './stats/stats.module';
import { SettingsModule } from './settings/settings.module';
import { SyncModule } from './sync/sync.module';

@Module({
  imports: [
    CommonModule,
    AuthModule,
    CatalogModule,
    ReviewModule,
    StudyModule,
    StatsModule,
    SettingsModule,
    SyncModule,
  ],
})
export class AppModule {}
