import { Body, Controller, Post, Req, UseGuards } from '@nestjs/common';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';
import { ReviewService } from './review.service';
import { SubmitReviewsDto } from './review.dto';

@UseGuards(JwtAuthGuard)
@Controller('reviews')
export class ReviewController {
  constructor(private review: ReviewService) {}

  @Post()
  submit(@Req() req: any, @Body() dto: SubmitReviewsDto) {
    return this.review.submitReviews(req.user.id, dto.events);
  }
}
