import { IsArray, IsBoolean, IsISO8601, IsOptional, IsString, ValidateNested } from 'class-validator';
import { Type } from 'class-transformer';

export class ReviewEventDto {
  @IsString()
  clientEventId: string;

  @IsString()
  cardId: string;

  @IsBoolean()
  known: boolean;

  @IsOptional()
  @IsBoolean()
  practiceMode?: boolean;

  @IsISO8601()
  answeredAt: string;
}

export class SubmitReviewsDto {
  @IsArray()
  @ValidateNested({ each: true })
  @Type(() => ReviewEventDto)
  events: ReviewEventDto[];
}
