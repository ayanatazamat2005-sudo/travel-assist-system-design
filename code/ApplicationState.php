<?php

declare(strict_types=1);

namespace TravelAssist\State;

use DomainException;

interface ApplicationState
{
    public function getName(): string;

    public function startReview(TravelApplication $application): void;

    public function approve(TravelApplication $application): void;

    public function reject(TravelApplication $application, string $reason): void;
}

final class NewApplicationState implements ApplicationState
{
    public function getName(): string
    {
        return 'new';
    }

    public function startReview(TravelApplication $application): void
    {
        $application->setState(new InReviewApplicationState());
    }

    public function approve(TravelApplication $application): void
    {
        throw new DomainException('Нельзя подтвердить новую заявку без проверки менеджером.');
    }

    public function reject(TravelApplication $application, string $reason): void
    {
        throw new DomainException('Нельзя отклонить новую заявку до начала проверки.');
    }
}

final class InReviewApplicationState implements ApplicationState
{
    public function getName(): string
    {
        return 'in_review';
    }

    public function startReview(TravelApplication $application): void
    {
        // Заявка уже находится на проверке
    }

    public function approve(TravelApplication $application): void
    {
        $application->setState(new ApprovedApplicationState());
    }

    public function reject(TravelApplication $application, string $reason): void
    {
        $application->setRejectionReason($reason);
        $application->setState(new RejectedApplicationState());
    }
}

final class ApprovedApplicationState implements ApplicationState
{
    public function getName(): string
    {
        return 'approved';
    }

    public function startReview(TravelApplication $application): void
    {
        throw new DomainException('Подтверждённую заявку нельзя вернуть в проверку.');
    }

    public function approve(TravelApplication $application): void
    {
        // Заявка уже подтверждена
    }

    public function reject(TravelApplication $application, string $reason): void
    {
        throw new DomainException('Нельзя отклонить уже подтверждённую заявку.');
    }
}

final class RejectedApplicationState implements ApplicationState
{
    public function getName(): string
    {
        return 'rejected';
    }

    public function startReview(TravelApplication $application): void
    {
        throw new DomainException('Отклонённую заявку нельзя вернуть в работу.');
    }

    public function approve(TravelApplication $application): void
    {
        throw new DomainException('Нельзя подтвердить отклонённую заявку.');
    }

    public function reject(TravelApplication $application, string $reason): void
    {
        throw new DomainException('Заявка уже отклонена.');
    }
}

final class TravelApplication
{
    private ApplicationState $state;
    private ?string $rejectionReason = null;

    public function __construct(
        public readonly int $id,
        public readonly string $touristName,
        public readonly string $destinationCountry
    ) {
        $this->state = new NewApplicationState();
    }

    public function setState(ApplicationState $state): void
    {
        $this->state = $state;
    }

    public function getStatus(): string
    {
        return $this->state->getName();
    }

    public function setRejectionReason(string $reason): void
    {
        $this->rejectionReason = trim($reason);
    }

    public function getRejectionReason(): ?string
    {
        return $this->rejectionReason;
    }

    public function startReview(): void
    {
        $this->state->startReview($this);
    }

    public function approve(): void
    {
        $this->state->approve($this);
    }

    public function reject(string $reason): void
    {
        $this->state->reject($this, $reason);
    }
}

// Пример проверки переходов по ADR-05:
$app = new TravelApplication(101, 'Аянат', 'Франция');
// Статус: new
$app->startReview();
// Статус: in_review
$app->approve();
// Статус: approved